{ flake, ... }:

let
  self = flake.inputs.self;
  homeMod = self + /modules/home;
in
{
  nixos-unified.sshTarget = "srid@naiveintent";

  imports = [
    self.nixosModules.default
    (self + /k8s/odu-lane.nix)
    (self + /modules/nixos/cache.nix)
    ./configuration.nix
    (self + /modules/nixos/linux/my-workstation.nix)
    # pu / xyne-boxes + juspay-run (needs jumphost SOCKS5 from juspay.nix)
    (self + /modules/nixos/linux/devbox.nix)
    (self + /modules/nixos/linux/gc.nix)
    (self + /modules/nixos/linux/docker.nix)
    (self + /modules/nixos/linux/incus/host.nix)
    (self + /modules/nixos/linux/llm-debugging.nix)
    (self + /modules/nixos/linux/kill-audit.nix)
  ];

  home-manager.sharedModules = [
    "${homeMod}/gui/1password.nix"
    "${homeMod}/cli/ssh-agent-forward.nix"
    # No 1Password app runs here, so its agent socket never exists; an
    # IdentityAgent pointing at it makes ssh ignore the agent forwarded to
    # this host over $SSH_AUTH_SOCK.
    ({ lib, ... }: {
      programs.ssh.settings."*".IdentityAgent = lib.mkForce null;
    })
    # LITELLM_API_KEY for Juspay's gateway
    "${homeMod}/work/litellm.nix"
    ({ config, ... }: {
      imports = [ "${homeMod}/agenix.nix" ];
      age.secrets."odu-ci-ssh" = {
        file = flake.inputs.self + /secrets/odu-ci-ssh.age;
        path = "${config.home.homeDirectory}/.ssh/odu-ci";
        mode = "0400";
      };
      programs.ssh.extraConfig = ''
        Match user ci
          IdentityFile ~/.ssh/odu-ci
          IdentitiesOnly yes
      '';
    })
    flake.inputs.agent-distro.homeManagerModules.default
    "${homeMod}/services/omp-auth-broker-token.nix"
    {
      services.agent-distro.omp.authBroker.url = "http://pureintent.rooster-blues.ts.net:8765";
    }
  ];

  zramSwap.enable = true;
  swapDevices = [{
    device = "/var/lib/swapfile";
    size = 64 * 1024; # 64GB in megabytes
  }];

  networking.firewall.allowedTCPPorts = [ 7692 ];

  # odu CI lane on the workstation. This host is listed in the lane
  # inventory (modules/home/cli/odu.nix).
}
