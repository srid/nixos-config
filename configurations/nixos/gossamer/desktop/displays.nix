{ flake, pkgs, ... }:
let
  displayTool = pkgs.callPackage ./niri-display-tool.nix { };
in
{
  # DDC/CI, for an external monitor's own brightness (the UPerfect has no
  # backlight device). The udev rule grants it to a local seat; the group
  # covers an ssh session. ddcutil probes /sys/class/drm/*/ddc on its own.
  hardware.i2c.enable = true;
  environment.systemPackages = [ pkgs.ddcutil ];
  users.users.${flake.config.me.username}.extraGroups = [ "i2c" ];

  home-manager.sharedModules = [
    ({ config, ... }: {
      services.kanshi = {
        enable = true;
        systemdTarget = "niri.service";
      };
      # A catch-all profile lets one script decide the layout from the actual
      # outputs: connectors for the Studio Display and its MST head are not
      # stable, so match by capabilities (mode list) and connector type.
      xdg.configFile."kanshi/config".text = ''
        profile auto {
          ...output "*"
          exec ${displayTool}/bin/niri-display-tool layout
        }
      '';
      systemd.user.services.kanshi.Unit.X-Reload-Triggers = [
        "${config.xdg.configFile."kanshi/config".source}"
      ];
    })
  ];
}
