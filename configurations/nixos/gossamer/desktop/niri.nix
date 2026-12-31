{ pkgs, lib, ... }:
let
  input = import ./input-preferences.nix;
  apps = import ./apps.nix { inherit pkgs; };
  displayTool = lib.getExe pkgs.niri-display-tool;
in
{
  # Backport only shared-memory screencasting for Kooha onto released Niri.
  # https://github.com/niri-wm/niri/pull/1791
  # Patch: base 9e72e4917ca31baf4010496bf7f4aaf78d34d236,
  # head 3871a3cd76a4168b2dc7c3da880fbe2702bd8900 (two capture files only).
  nixpkgs.overlays = [
    (_final: prev: {
      niri = prev.niri.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./niri-shm.patch ];
        env = old.env // {
          NIRI_BUILD_COMMIT = "Nixpkgs-shm-backport";
        };
      });
    })
  ];

  programs.niri = {
    enable = true;
    useNautilus = false;
  };
  # Niri starts Xwayland Satellite on demand for legacy X11 applications.
  environment.systemPackages = [
    pkgs.xwayland-satellite
    pkgs.foot
  ];

  home-manager.sharedModules = [
    (
      { config, ... }:
      let
        inherit (lib) mkOption types;
        cfg = config.desktop.niri;
        action = types.either types.str (types.listOf types.str);
        renderBind =
          key: bind:
          "  ${key}${lib.optionalString (bind.properties != "") " ${bind.properties}"} { ${
            if builtins.isList bind.action then
              "spawn ${lib.concatMapStringsSep " " builtins.toJSON bind.action}"
            else
              bind.action
          }; }";
        text = ''
          input {
            keyboard {
              xkb {
                layout "${input.keyboardLayout}"
                options "${input.keyboardOptions}"
              }
            }
            touchpad {
              tap
              dwt
              ${lib.optionalString input.naturalScrolling "natural-scroll"}
              scroll-factor ${toString input.touchpadScrollFactor}
            }
            mouse {
              ${lib.optionalString input.naturalScrolling "natural-scroll"}
            }
          }
          layout {
            gaps 12
            center-focused-column "on-overflow"
            default-column-width { proportion 0.5; }
            preset-column-widths {
              proportion 0.33333
              proportion 0.5
              proportion 0.66667
            }
            focus-ring {
              width 2
              active-color "#89b4fa"
            }
          }
          prefer-no-csd
          hotkey-overlay { skip-at-startup; }
          window-rule {
            match app-id="dev.noctalia.Noctalia"
            open-floating true
          }
          ${cfg.extraConfig}
          binds {
          ${lib.concatStringsSep "\n" (lib.mapAttrsToList renderBind cfg.binds)}
          }
        '';
      in
      {
        options.desktop.niri = {
          binds = mkOption {
            default = { };
            description = ''
              Niri key bindings by key combination. Every module contributes
              its own here, so that two of them claiming one key fail the
              evaluation instead of one silently overriding the other.
            '';
            example = {
              "Mod+Q" = "close-window";
              "Mod+Return" = [ "foot" ];
            };
            type = types.attrsOf (
              types.coercedTo action (action: { inherit action; }) (
                types.submodule {
                  options = {
                    action = mkOption {
                      type = types.uniq action;
                      description = "A Niri action, or the command line for `spawn`.";
                    };
                    properties = mkOption {
                      type = types.str;
                      default = "";
                      example = "repeat=false";
                      description = "Properties of the bind itself.";
                    };
                  };
                }
              )
            );
          };
          extraConfig = mkOption {
            type = types.lines;
            default = "";
            description = "Niri configuration outside its key bindings.";
          };
        };

        config = {
          desktop.niri.binds = {
            "Ctrl+Alt+U" = apps.chrome;
            "Ctrl+Alt+K" = apps.kolu;
            "Ctrl+Alt+L" = apps.olai;
            "Mod+Return" = [ "${pkgs.foot}/bin/foot" ];
            "Mod+E" = [ "${pkgs.kdePackages.dolphin}/bin/dolphin" ];
            "Mod+Q" = "close-window";
            "Mod+O" = "toggle-overview";
            "Mod+Shift+Slash" = "show-hotkey-overlay";
            "Mod+Left" = "focus-column-left";
            "Mod+Right" = "focus-column-right";
            "Mod+Up" = "focus-window-up";
            "Mod+Down" = "focus-window-down";
            "Mod+H" = "focus-column-left";
            "Mod+J" = "focus-window-or-workspace-down";
            "Mod+K" = "focus-window-or-workspace-up";
            "Mod+L" = "focus-column-right";
            "Mod+Shift+Left" = "move-column-left";
            "Mod+Shift+Right" = "move-column-right";
            "Mod+Shift+Up" = "move-window-up";
            "Mod+Shift+Down" = "move-window-down";
            "Mod+Shift+H" = "focus-monitor-left";
            "Mod+Shift+J" = "focus-monitor-down";
            "Mod+Shift+K" = "focus-monitor-up";
            "Mod+Shift+L" = "focus-monitor-right";
            "Mod+Page_Up" = "focus-workspace-up";
            "Mod+Page_Down" = "focus-workspace-down";
            "Mod+Shift+Page_Up" = "move-column-to-workspace-up";
            "Mod+Shift+Page_Down" = "move-column-to-workspace-down";
            "Mod+Shift+Ctrl+Up" = [
              displayTool
              "move-workspace-to-studio"
            ];
            "Mod+Shift+Ctrl+Right" = [
              displayTool
              "move-workspace-to-uperfect"
            ];
            "Mod+Ctrl+Left" = "focus-monitor-left";
            "Mod+Ctrl+Right" = "focus-monitor-right";
            "Mod+F" = "maximize-column";
            "Mod+Shift+F" = "fullscreen-window";
            "Mod+V" = "toggle-window-floating";
            "Mod+R" = "switch-preset-column-width";
            "Mod+Minus" = ''set-column-width "-10%"'';
            "Mod+Equal" = ''set-column-width "+10%"'';
            "Mod+F1" = [
              "${pkgs.asdbctl}/bin/asdbctl"
              "down"
            ];
            "Mod+F2" = [
              "${pkgs.asdbctl}/bin/asdbctl"
              "up"
            ];
            "Print" = "screenshot";
            "F9" = {
              action = [ "${pkgs.kooha}/bin/kooha" ];
              properties = "repeat=false";
            };
            "Ctrl+Alt+Delete" = "quit";
          };

          # Niri only reports a broken configuration once it is running;
          # refuse to build one instead.
          xdg.configFile."niri/config.kdl".source =
            pkgs.runCommand "niri-config.kdl"
              {
                nativeBuildInputs = [ pkgs.niri ];
                inherit text;
                passAsFile = [ "text" ];
              }
              ''
                niri validate --config "$textPath"
                cp "$textPath" "$out"
              '';
        };
      }
    )
  ];
}
