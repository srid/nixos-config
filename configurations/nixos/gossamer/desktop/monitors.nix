# Shared display facts, consumed by niri-display-tool. This is not a module.
# An external display is recognised by a size it offers, not by its connector:
# the Studio Display and its spare MST head swap connectors between docks.
{
  laptop = {
    width = 3200;
    height = 2000;
    refresh = "120.000";
    scale = 1.55;
  };
  studio = {
    width = 5120;
    height = 2880;
    refresh = "60.000";
    scale = 2.25;
  };
  uperfect = {
    width = 3840;
    height = 2400;
    refresh = "59.994";
    scale = 2;
    # Percent, held on every layout. It has no backlight device, so this goes
    # over DDC/CI.
    brightness = 100;
  };
  # The Studio Display's second MST head offers only this size and is never a
  # usable display.
  studioSpareHead = {
    width = 2560;
    height = 2880;
  };
}
