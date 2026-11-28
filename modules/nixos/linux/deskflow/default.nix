# Deskflow: the user package/config/GUI service plus the niri InputCapture
# portal and the tailnet port it needs. One module; the Home Manager part is
# the inline module at the bottom.
{ config, lib, pkgs, ... }:
let
  cfg = config.services.deskflow;
  niriInputPortal = pkgs.callPackage ./niri-input-portal.nix { };
in
{
  options.services.deskflow = {
    enable = lib.mkEnableOption "Deskflow";

    package = lib.mkPackageOption pkgs "deskflow" { };

    autoStart = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Start the Deskflow GUI at login. With `gui/startCoreWithGui = true` in
        `settings`, the GUI starts the core/server itself.
      '';
    };

    settings = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.attrsOf (lib.types.oneOf [ lib.types.str lib.types.int lib.types.bool ])
      );
      default = { };
      example = {
        core = {
          computerName = "gossamer";
          coreMode = 2;
        };
        gui.startCoreWithGui = true;
      };
      description = ''
        INI sections for `~/.config/Deskflow/Deskflow.conf`. Non-empty settings
        are force-written, so the GUI's own edits do not survive activation.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ niriInputPortal ];

    # Deskflow's Wayland input capture goes through the niri portal backend.
    xdg.portal.extraPortals = [ niriInputPortal ];
    xdg.portal.config.niri = {
      "org.freedesktop.impl.portal.InputCapture" = "niri-input";
      "org.freedesktop.impl.portal.Clipboard" = "niri-input";
    };
    systemd.user.services.niri-input-portal = {
      description = "niri InputCapture portal backend";
      serviceConfig = {
        Type = "dbus";
        BusName = "org.freedesktop.impl.portal.desktop.niri-input";
        ExecStart = "${niriInputPortal}/bin/niri-input-portal";
        Restart = "on-failure";
        Environment = [ "PATH=${lib.makeBinPath [ pkgs.niri ]}:/run/current-system/sw/bin" ];
      };
    };

    # Deskflow clients connect to the server's 24800/tcp. Keep it on the tailnet.
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 24800 ];

    home-manager.sharedModules = [
      ({ lib, ... }: {
        home.packages = [ cfg.package ];

        home.file = lib.optionalAttrs (cfg.settings != { }) {
          ".config/Deskflow/Deskflow.conf" = {
            force = true;
            text = lib.generators.toINI { } cfg.settings;
          };
        };

        systemd.user.services.deskflow = lib.mkIf cfg.autoStart {
          Unit = {
            Description = "Deskflow";
            After = [ "graphical-session.target" ];
          };
          Service = {
            ExecStart = "${cfg.package}/bin/deskflow";
            Restart = "on-failure";
            RestartSec = "5s";
          };
          Install.WantedBy = [ "default.target" ];
        };
      })
    ];
  };
}
