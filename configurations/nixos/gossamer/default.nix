{ flake, ... }:

let
  inherit (flake) inputs;
  inherit (inputs) self;
  homeMod = self + /modules/home;
in
{
  nixos-unified.sshTarget = "srid@gossamer";

  # Omarchy's camera/power package revisions live in the kernel input.
  nixpkgs.overlays = [ flake.inputs.linux-omarchy-nix.overlays.default ];

  imports = [
    self.nixosModules.default
    ./configuration.nix
    ./apple-studio-display.nix
    ./audio.nix
    ./camera.nix
    ./chrome
    ./iphone.nix
    ./crash-capture.nix
    ./dell-xps-16.nix
    ./geforce-now.nix
    ./desktop
    (self + /modules/nixos/linux/deskflow)
    ./deskflow.nix
    ./auth-broker.nix
    ./tailscale.nix
    (self + /modules/nixos/cache.nix)
    (self + /modules/nixos/linux/devbox.nix)
    (self + /modules/nixos/linux/gc.nix)
    (self + /modules/nixos/linux/gtk3-xdg-output-uaf.nix)
  ];

  home-manager.sharedModules = [
    ./olai.nix
    "${homeMod}/gui/1password.nix"
    "${homeMod}/cli/ssh-agent-forward.nix"
    "${homeMod}/cli/atuin.nix"
    # odu CI lane list (~/.config/odu/hosts.json); the kolu-ci-* lanes need
    # pu's ssh aliases (~/.pu-state), ci@croissant works over the tailnet.
    "${homeMod}/cli/odu.nix"
    "${homeMod}/work/juspay.nix"
    "${homeMod}/work/litellm.nix"
    "${homeMod}/services/drishti"
    {
      services.drishti.hosts = [
        "localhost"
        "petit"
        "pureintent"
        "naiveintent"
        "pce"
        "croissant"
      ];
    }
  ];

  # Kolu now runs on pureintent (see configurations/nixos/pureintent/kolu.nix).

  # Reachable over SSH so pureintent (and CI lanes) can get in, and so this
  # box can be deployed from elsewhere. Srid's main key arrives via
  # modules/nixos/shared/primary-as-admin.nix; pureintent's own key is added
  # here because that headless box has no 1Password agent to offer the main one.
  services.openssh.enable = true;
  users.users.${flake.config.me.username}.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEnWriRB3c/G+O4/N5ALnOQBdBTp9LeGC6HNYTZCCGS2 srid@pureintent"
  ];

  zramSwap.enable = true;
}
