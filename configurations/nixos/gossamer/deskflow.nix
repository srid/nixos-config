{ ... }:

{
  services.deskflow = {
    enable = false;
    settings = {
      computer_gossamer = {
        halfDuplexCapsLock = false;
        halfDuplexNumLock = false;
        halfDuplexScrollLock = false;
        modifierAlt = "alt";
        modifierAltGr = "altgr";
        modifierCtrl = "ctrl";
        modifierMeta = "meta";
        modifierShift = "shift";
        modifierSuper = "super";
        name = "gossamer";
        switchCornerBottomLeft = false;
        switchCornerBottomRight = false;
        switchCornerSize = 0;
        switchCornerTopLeft = false;
        switchCornerTopRight = false;
        xtestIsXineramaUnaware = false;
      };
      computer_petit = {
        halfDuplexCapsLock = false;
        halfDuplexNumLock = false;
        halfDuplexScrollLock = false;
        modifierAlt = "alt";
        modifierAltGr = "altgr";
        modifierCtrl = "ctrl";
        modifierMeta = "meta";
        modifierShift = "shift";
        modifierSuper = "super";
        name = "petit";
        switchCornerBottomLeft = false;
        switchCornerBottomRight = false;
        switchCornerSize = 0;
        switchCornerTopLeft = false;
        switchCornerTopRight = false;
        xtestIsXineramaUnaware = false;
      };
      core = {
        computerName = "gossamer";
        coreMode = 2;
        lastVersion = "1.27.0.0";
      };
      gui = {
        enableUpdateCheck = false;
        logExpanded = true;
        shownFirstConnectedMessage = true;
        shownServerFirstStartMessage = true;
        startCoreWithGui = true;
      };
      internalConfig = {
        "hotkeys\\size" = 0;
        "screens\\1\\name" = "";
        "screens\\10\\name" = "";
        "screens\\11\\name" = "";
        "screens\\12\\name" = "";
        "screens\\13\\name" = "";
        "screens\\14\\name" = "";
        "screens\\15\\name" = "";
        "screens\\2\\name" = "";
        "screens\\3\\name" = "";
        "screens\\4\\name" = "";
        "screens\\5\\name" = "";
        "screens\\6\\name" = "";
        "screens\\7\\name" = "petit";
        "screens\\8\\name" = "gossamer";
        "screens\\9\\name" = "";
        "screens\\size" = 15;
      };
      log = { level = "Info"; };
      server = {
        clipboardSize = 3;
        defaultLockToComputerState = false;
        disableLockToComputer = false;
        enableClipboard = true;
        enableHeartbeat = false;
        enableSwitchDelay = false;
        enableSwitchDoubleTap = false;
        externalConfig = false;
        externalConfigFile = "/home/srid/.config/Deskflow/deskflow-server.conf";
        heartbeat = 5000;
        protocol = "barrier";
        relativeMouseMoves = false;
        switchDelay = 250;
        switchDoubleTap = 250;
        win32KeepForeground = true;
      };
    };
  };
}
