# Intel hardware ISP and OV08X40 tuning, following Omarchy's Panther Lake stack.
# https://github.com/omacom/omarchy-pkgs/pull/418
{ pkgs, lib, ... }:
{
  # Omarchy's camera HAL, binary tuning, and relay revisions are packaged in
  # the kernel input; this file keeps only the machine-specific wiring.
  # The overlay is applied once in default.nix.

  # Nixpkgs' PSYS driver already includes Omarchy's bus-registration fix.
  # Keep the in-tree ISYS/CVS drivers and the speaker GPIO fix in dell-xps-16.nix.
  hardware.ipu7 = {
    enable = true;
    platform = "ipu75xa";
  };
  boot.kernelModules = [ "intel_ipu7_psys" ];

  services.v4l2-relayd.instances.ipu7 = {
    cardLabel = "Built-in Front Camera (Intel ISP)";
    input = {
      # Intel's sensor tuning handles exposure, colour and noise reduction;
      # these image controls match Omarchy's tested configuration. Rotate the
      # upside-down sensor feed before exposing it to browsers.
      pipeline = lib.mkForce "icamerasrc device-name=ov08x40-uf sharpness=80 ev=-1 saturation=10 ! videoflip method=rotate-180";
      width = 3840;
      height = 2160;
      framerate = 30;
    };
    output.format = "NV12";
  };
  systemd.services.v4l2-relayd-ipu7 = {
    after = [ "systemd-modules-load.service" ];
    serviceConfig.RuntimeDirectory = "camera";
    serviceConfig.RestartSec = lib.mkForce "3s";
    # exclusive_caps exposes capture only once the relay opens its writer.
    # Refresh udev's capabilities then, so an existing desktop finds the camera.
    postStart = ''
      device=$(cat "$V4L2_DEVICE_FILE")
      for attempt in $(seq 1 50); do
        if ${pkgs.v4l-utils}/bin/v4l2-ctl -d "$device" --get-fmt-video >/dev/null 2>&1; then
          ${pkgs.systemd}/bin/udevadm trigger --action=change "/sys/class/video4linux/$(basename "$device")"
          exit 0
        fi
        sleep 0.1
      done
      echo "Camera relay did not expose a capture format" >&2
      exit 1
    '';
  };
  # Release the HAL before suspend and reopen it after resume, without
  # unloading the CVS driver or disrupting the sensor's media graph.
  systemd.services.camera-sleep = {
    wantedBy = [ "sleep.target" ];
    before = [ "sleep.target" ];
    unitConfig.StopWhenUnneeded = true;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.systemd}/bin/systemctl stop v4l2-relayd-ipu7.service";
      ExecStop = "${pkgs.systemd}/bin/systemctl --no-block start v4l2-relayd-ipu7.service";
    };
  };

  # Avoid two camera stacks competing for the same sensor. Browsers see the
  # processed V4L2 loopback feed; USB cameras remain available through V4L2.
  services.pipewire.wireplumber.extraConfig."10-camera" = {
    "wireplumber.profiles".main."monitor.libcamera" = "disabled";
  };
  # Hide unprocessed Bayer capture nodes from desktop applications. The root
  # relay can still access them. Do not use WirePlumber's device.disabled rule:
  # it can deadlock audio discovery in WirePlumber 0.5.17 (Omarchy #12720).
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/71-ipu7-hide-isys.rules" ''
      SUBSYSTEM=="video4linux", ATTR{name}=="Intel IPU7 ISYS Capture *", TAG-="uaccess", TAG-="seat", MODE="0600", GROUP="root"
    '')
  ];
}
