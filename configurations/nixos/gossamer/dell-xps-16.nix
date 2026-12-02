# Dell XPS 16 DA16260 (2026), Intel Panther Lake.
{ flake, ... }:
{
  imports = [ flake.inputs.nixos-hardware.nixosModules.common-gpu-intel ];

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # iwlwifi's EHT RX path drops BE200/BE211 links to MCS 0/NSS 1 once Wi-Fi 7
  # is negotiated. Omarchy 4.6 falls back to HE (Wi-Fi 6) on this exact laptop;
  # remove when Intel fixes the firmware/driver.
  boot.extraModprobeConfig = "options iwlwifi disable_11be=Y";

  hardware.intelgpu = {
    # Panther Lake uses Xe rather than the module's default i915 driver.
    driver = "xe";
    # Modern Intel GPUs use iHD for VA-API video acceleration; omit legacy i965.
    vaapiDriver = "intel-media-driver";
    # Xe already loads automatically; early graphics in the initrd are unnecessary.
    loadInInitrd = false;
  };

  # Let Dell's firmware adapt charging to plugged-in/battery usage patterns.
  boot.kernelModules = [ "dell_wmi_sysman" "dell_laptop" ];
  systemd.services.dell-keyboard-auto-backlight = {
    description = "Enable Dell ambient-light keyboard illumination";
    wantedBy = [ "multi-user.target" ];
    after = [
      "systemd-modules-load.service"
      "systemd-backlight@leds:dell::kbd_backlight.service"
    ];
    unitConfig.ConditionPathExists = "/sys/class/leds/dell::kbd_backlight/als_enabled";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    # Let firmware handle light sensing and the existing input/idle timeout.
    # This model ignores als_setting writes; leave its threshold to firmware.
    script = ''
      backlight=/sys/class/leds/dell::kbd_backlight
      printf 1 > "$backlight/als_enabled"
      test "$(cat "$backlight/als_enabled")" = 1
    '';
  };

  systemd.services.dell-adaptive-charging = {
    description = "Select Dell Adaptive battery charging";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" ];
    unitConfig.ConditionPathExists = "/sys/class/firmware-attributes/dell-wmi-sysman/attributes/PrimaryBattChargeCfg/current_value";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      setting=/sys/class/firmware-attributes/dell-wmi-sysman/attributes/PrimaryBattChargeCfg/current_value
      if [ "$(cat "$setting")" != Adaptive ]; then
        printf '%s' Adaptive > "$setting"
      fi
      test "$(cat "$setting")" = Adaptive
    '';
  };

}
