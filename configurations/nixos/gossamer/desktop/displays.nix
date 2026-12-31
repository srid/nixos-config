{ flake, pkgs, lib, ... }:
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
      # Kanshi only reports the hotplug; niri-display-tool decides the layout
      # from the outputs it finds. Kanshi keeps a profile for as long as it
      # still matches, so a single catch-all would run the tool once per
      # session. One profile per number of connected outputs makes every plug
      # and unplug switch profiles, and so run it again. Kanshi refuses the
      # same pattern twice in a profile, hence `*`, `**`, …: each matches any
      # output.
      xdg.configFile."kanshi/config".text = lib.concatMapStrings (n: ''
        profile outputs-${toString n} {
        ${
          lib.concatStrings (lib.genList (i: "  output \"${lib.strings.replicate (i + 1) "*"}\"\n") n)
        }  exec ${lib.getExe pkgs.niri-display-tool} layout
        }
      '') (lib.range 1 6);
      systemd.user.services.kanshi.Unit.X-Reload-Triggers = [
        "${config.xdg.configFile."kanshi/config".source}"
      ];
    })
  ];
}
