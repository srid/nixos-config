# Deskflow

Declarative [Deskflow](https://deskflow.org/) for niri/Wayland in one NixOS
module. The module carries the Home Manager package, config, and GUI
auto-start as an inline Home Manager module, plus the niri InputCapture
portal and the tailnet firewall opening.

## What it configures

- Installs `pkgs.deskflow` (override with `services.deskflow.package`) in
  the user profile.
- Writes `~/.config/Deskflow/Deskflow.conf` from
  `services.deskflow.settings` with `force = true`, so activation overwrites
  GUI edits.
- Starts the **GUI** at login via the `deskflow` user service. With
  `gui.startCoreWithGui = true`, the GUI starts the core/server itself; do
  not run a separate core unit.
- Packages `niri-input-portal` and registers it with
  `xdg-desktop-portal` for `InputCapture` and `Clipboard` on niri.
- Opens `24800/tcp` on `tailscale0` for Deskflow clients on the tailnet.
  Add another firewall interface if clients need to connect over LAN.

## Usage

Import the module and a host settings file:

```nix
{
  imports = [
    (self + /modules/nixos/linux/deskflow)
    ./deskflow.nix
  ];
}
```

```nix
# configurations/nixos/gossamer/deskflow.nix
{
  services.deskflow = {
    enable = true;
    settings = {
      core = {
        computerName = "gossamer";
        coreMode = 2; # server
      };
      gui.startCoreWithGui = true;

      # QSettings-style screen slots; escape backslashes in Nix strings.
      internalConfig = {
        "screens\\7\\name" = "petit";
        "screens\\8\\name" = "gossamer";
        "screens\\size" = 15;
      };
    };
  };
}
```

`autoStart = false` keeps the package and config but disables the login
service. `settings` accepts sections of string/int/bool values only.

## niri input release

Deskflow captures input through the niri portal. Bind the portal's release
helper so a captured pointer/keyboard can be released from niri:

```nix
let
  niriInputPortal = pkgs.callPackage ../../../../modules/nixos/linux/deskflow/niri-input-portal.nix { };
in
{
  Mod+Shift+Escape allow-inhibiting=false {
    spawn "${niriInputPortal}/bin/niri-input-portal" "--release";
  }
}
```

Gossamer's binding and settings live in
`configurations/nixos/gossamer/{desktop/niri.nix,deskflow.nix}`.

## Verify

```sh
systemctl --user status deskflow
journalctl --user -u deskflow -b --no-pager
ss -ltn | grep 24800
```

To change the server layout or screen names, edit
`services.deskflow.settings`; GUI changes do not survive activation because
the generated config is force-written.
