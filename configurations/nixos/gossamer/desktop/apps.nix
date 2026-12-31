# Focus-or-launch command lines for the browser and its installed PWAs, shared
# by the compositor's binds and the shell's hot corner. This is not a module.
{ pkgs }:
let
  chrome = "${pkgs.google-chrome}/bin/google-chrome";
  focusOrLaunch = pkgs.lib.getExe pkgs.niri-focus-or-launch;
  # A PWA installed in the Default profile; its window app-id is
  # `chrome-<id>-Default`.
  pwa = id: [
    focusOrLaunch
    "chrome-${id}-Default"
    chrome
    "--profile-directory=Default"
    "--app-id=${id}"
  ];
in
{
  chrome = [
    focusOrLaunch
    "google-chrome"
    chrome
  ];
  # olai runs as a user service on this laptop (configurations/nixos/gossamer/olai.nix),
  # exposed as https://gossamer.rooster-blues.ts.net/ ("olai [gossamer]").
  olai = pwa "mjffbmcccchpeiihgnfodjiaiicfpljk";
  # Kolu runs on pureintent now.
  kolu = pwa "fmoabekojbnjmahgadhebdplndmfageo";
  xyneSpaces = pwa "nehccadabpmiepmbehdpbccnlmgeodmk";
}
