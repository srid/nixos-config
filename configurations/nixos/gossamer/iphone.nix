# iPhone over USB: usbmuxd owns the device connection, and libimobiledevice
# provides idevicepair/ideviceinfo/idevicebackup2 for pairing and backups.
{ pkgs, ... }:
{
  services.usbmuxd.enable = true;
  environment.systemPackages = with pkgs; [ libimobiledevice ];
}
