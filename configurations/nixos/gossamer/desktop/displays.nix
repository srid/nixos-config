{ flake, pkgs, ... }:
let
  laptop = {
    criteria = "eDP-1";
    status = "enable";
    mode = "3200x2000@120Hz";
    scale = 1.55;
    position = "0,0";
  };
  studio = {
    criteria = "DP-2";
    status = "enable";
    mode = "5120x2880@60Hz";
    scale = 2.25;
    position = "0,0";
  };
  dockedLaptop = {
    inherit (laptop) criteria;
    status = "disable";
  };
  # Portable UPerfect: 3840x2400 on a ~16" panel, about 283 PPI, so 2x reads
  # like a 1080p laptop screen; at 1x everything was tiny. No mode: its
  # preferred mode (3840x2400@59.994) is kept, which an explicit 60Hz would miss.
  uperfect = {
    criteria = "Invalid Vendor Codename - RTK Monitor 0x10101010";
    status = "enable";
    scale = 2.0;
  };
in
{
  # DDC/CI, for an external monitor's own brightness (the UPerfect has no
  # backlight device). The udev rule grants it to a local seat; the group
  # covers an ssh session. ddcutil probes /sys/class/drm/*/ddc on its own.
  hardware.i2c.enable = true;
  environment.systemPackages = [ pkgs.ddcutil ];
  users.users.${flake.config.me.username}.extraGroups = [ "i2c" ];

  home-manager.sharedModules = [
    {
      services.kanshi = {
        enable = true;
        systemdTarget = "niri.service";
        # First matching profile wins. Disable the spare MST tile only when the
        # real Studio Display is present, leaving other DP-1 monitors usable.
        settings = [
          {
            profile = {
              name = "studio-uperfect";
              outputs = [
                studio
                {
                  inherit (uperfect) criteria status scale;
                  position = "2276,0"; # right of the Studio Display
                }
                (
                  laptop
                  // {
                    position = "0,1280"; # below the Studio Display
                  }
                )
                {
                  criteria = "DP-1";
                  status = "disable";
                }
              ];
            };
          }
          {
            profile = {
              name = "studio-with-mst";
              outputs = [
                studio
                dockedLaptop
                {
                  criteria = "DP-1";
                  status = "disable";
                }
              ];
            };
          }
          {
            profile = {
              name = "studio";
              outputs = [
                studio
                dockedLaptop
              ];
            };
          }
          {
            profile = {
              name = "laptop-uperfect";
              outputs = [
                laptop
                {
                  inherit (uperfect) criteria status scale;
                  position = "2065,0"; # right of the laptop panel
                }
              ];
            };
          }
          {
            profile = {
              name = "laptop";
              outputs = [ laptop ];
            };
          }
        ];
      };
    }
  ];
}
