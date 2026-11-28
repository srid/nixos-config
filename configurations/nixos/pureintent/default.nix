{ flake, lib, pkgs, ... }:

let
  inherit (flake) inputs;
  inherit (inputs) self;
  homeMod = self + /modules/home;
in
{
  nixos-unified.sshTarget = "srid@pureintent";
  # nixos-unified.sshTarget = "srid@192.168.2.134";

  imports = [
    self.nixosModules.default
    (self + /k8s/odu-lane.nix)
    (self + /modules/nixos/cache.nix)
    ./configuration.nix
    ./kolu.nix
    (self + /modules/nixos/linux/beszel.nix)
    (self + /modules/nixos/linux/gc.nix)
    (self + /modules/nixos/linux/llm-debugging.nix)
    (self + /modules/nixos/linux/atuin.nix)
    # Single-node K3s cluster running odu.
    (self + /k8s)
    (self + /k8s/apps/odu)
    (self + /k8s/apps/prometheus)
    (self + /k8s/apps/grafana)
  ];

  # Ethernet address (enp1s0); the Wi-Fi interface has a different one.
  k8s.nodeIP = "192.168.2.43";

  # Inlined from the retired shared `my-workstation` profile. Remote access is
  # what must survive: openssh + tailscale, and the sudo rule that
  # `just activate` (over SSH, unprivileged user) depends on.
  nixos-unified.localPrivilegeMode = "sudo-nixos-rebuild";
  security.sudo.extraRules = [
    {
      users = [ flake.config.me.username ];
      commands = [
        {
          command = "/run/current-system/sw/bin/nixos-rebuild switch *";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  services.openssh.enable = true;
  services.tailscale.enable = true;

  # odu CI lane, as on croissant. Builders need only SSH access and Nix; the
  # odu cache in the K3s pod on this host is a separate thing and does not use
  # this user. This host is listed in the lane inventory
  # (modules/home/cli/odu.nix).
  users.users.ci.openssh.authorizedKeys.keys = [
    flake.config.me.sshKey
    # srid on this very host, for lanes started here.
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEnWriRB3c/G+O4/N5ALnOQBdBTp9LeGC6HNYTZCCGS2 srid@pureintent"
  ];
  # A dedicated sshd for the odu CI lane. The K3s host guard (k8s/network.nix)
  # rejects pod traffic to every host port except 6443/10250/2222, so the lane
  # dials this one on the pod network's gateway (10.42.0.1) instead of the
  # host's port 22. Only `ci` may log in, and only by key.
  systemd.services.sshd-odu-lane = {
    description = "sshd for the odu CI lane";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.openssh}/bin/sshd -D -e -p 2222 -o ListenAddress=10.42.0.1 -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no -o AllowUsers=ci -o PidFile=/run/sshd-odu-lane.pid";
      Restart = "on-failure";
    };
  };

  # tailscaled installs its rules via iptables-nft, which live in a different
  # table from the nftables firewall incus requires.
  networking.firewall.trustedInterfaces = [ "tailscale0" ];

  # User services must start at boot without a login session.
  users.users.${flake.config.me.username}.linger = true;

  nix.settings = {
    sandbox = "relaxed";
    extra-experimental-features = [ "impure-derivations" "ca-derivations" ];
  };
  programs.nix-ld.enable = true; # for claude code / vscode server

  # https://github.com/NixOS/nixpkgs/issues/180175
  systemd.services.NetworkManager-wait-online.enable = false;

  home-manager.sharedModules = [
    "${homeMod}/cli/ssh-agent-forwarding.nix"
    "${homeMod}/cli/controlpersist.nix"
    "${homeMod}/cli/atuin.nix"
    # LITELLM_API_KEY for Juspay's gateway (agenix → ~/.bashrc). Kolu's
    # terminals run on this host now, so agents started there need it.
    "${homeMod}/work/litellm.nix"
    flake.inputs.agent-distro.homeManagerModules.default
    "${homeMod}/services/omp-auth-broker-token.nix"
    {
      services.agent-distro.omp.authBroker.serve = {
        enable = true;
        port = 8765;
      };
    }

    # "${homeMod}/services/dropbox.nix"
    # "${homeMod}/services/obsidian.nix"
  ];

  # Prefer compressed in-RAM swap so page faults under build + Claude fleet
  # load become decompression instead of QLC disk I/O thrashing.
  # https://github.com/srid/nixos-config/issues/121
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };
  # Drop disk swap (install partition + prior 32G swapfile). Overflow onto a
  # DRAM-less QLC drive is what stalls the box; better to OOM-kill the runaway
  # process (earlyoom below) than thrash.
  swapDevices = lib.mkForce [ ];

  # Workaround `nixos-rebuild switch` hanging at "reloading the following units:
  # dbus-broker.service". The reload step stalls (broker has long-lived clients
  # holding the bus); skip reload/restart during activation. Bus policy changes
  # land on next boot instead. Same applies to the per-user broker
  # (`Failed to reload user unit dbus-broker.service` → exit 4).
  systemd.services.dbus-broker.reloadIfChanged = lib.mkForce false;
  systemd.services.dbus-broker.restartIfChanged = lib.mkForce false;
  systemd.user.services.dbus-broker.reloadIfChanged = lib.mkForce false;
  systemd.user.services.dbus-broker.restartIfChanged = lib.mkForce false;
}
