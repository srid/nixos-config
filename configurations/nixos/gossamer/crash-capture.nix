# Crash capture: make the next hard freeze leave evidence.
#
# This machine freezes occasionally (2026-09-22, -09-23, -09-25, -09-29,
# 2026-10-09) and the journal simply stops: an unclean power loss with nothing
# in /sys/fs/pstore, even though efi_pstore is registered here and has captured
# panics before (/var/lib/systemd/pstore/1790117332). NixOS leaves every hook
# off: with panic_on_oops=0 and panic=0 an oops neither reboots nor persists,
# and with soft/hardlockup_panic=0 a lockup is silent. Turn them on so the next
# event becomes a *panic*: efi_pstore writes the dmesg into EFI variables,
# systemd-pstore archives it under /var/lib/systemd/pstore, and the machine
# comes back on its own 30s later instead of sitting there dead.
#
# Deliberately NOT kernel.panic_on_warn: this box throws benign-but-noisy
# warnings on the Thunderbolt teardown path (xhci_pci_remove → pci_disable_device,
# drivers/pci/pci.c:2198), and rebooting on those would be worse than the freeze.
{
  # No kdump. It was on from 2026-11-16 (that crash panicked yet left no pstore
  # record) to preload a crash kernel and keep the dead kernel's memory at
  # /proc/vmcore. It never yielded a dump, and on 2026-12-05 it made things
  # worse: a boot-time oops (list_del corruption as intel_ipu7_isys loaded,
  # right after an EC death) kexec'd into the crash kernel, which showed
  # nothing on screen and left a second pstore record 26 s later — a blank
  # screen across reboots instead of panic=30 bringing the machine back. The
  # journal (5 s sync below) caught that oops whole anyway. Lockups still
  # panic via the hard/softlockup_panic sysctls, which cover kdump's
  # nmi_watchdog=panic and softlockup_panic=1 kernel params.
  boot.crashDump.enable = false;

  boot.kernel.sysctl = {
    "kernel.panic_on_oops" = 1;
    "kernel.panic" = 30;
    "kernel.hardlockup_panic" = 1;
    "kernel.softlockup_panic" = 1;
    # Full Magic SysRq (NixOS default 16 = sync only). The 2026-12-05 freeze
    # was niri hanging with the kernel alive: no oops, no lockup, no xe
    # timeout, so none of the panics above fired. Alt+PrtScr+W dumps blocked
    # tasks (does niri's stack sit in xe/drm/dma_fence or its own code?) into
    # the journal; then Alt+PrtScr+S, U, B for a clean reboot, not a power-off.
    "kernel.sysrq" = 1;
  };

  # An unclean power loss keeps only what journald fsynced; the default
  # SyncIntervalSec=5m covers most of the interesting tail. 5s keeps the last
  # moments of the log — the exact window that has been empty on every freeze.
  services.journald.settings.Journal.SyncIntervalSec = "5s";
}
