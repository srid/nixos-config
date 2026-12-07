# Juspay-specific configuration using the work jump host module


{ flake, lib, pkgs, ... }:
let
  inherit (flake.inputs) jumphost-nix;
  homeMod = flake.inputs.self + /modules/home;

  # The jumphost is a NetBird peer; SSH reaches it through the SOCKS5 proxy
  # run by the declarative NetBird container on pce
  # (modules/nixos/linux/netbird-gateway.nix).
  # Use the peer's NetBird IP: the netstack SOCKS does not resolve
  # *.netbird.cloud.
  jumphostHost = "100.118.10.7"; # rasam-01.netbird.cloud
  netbirdGateway = "pce.rooster-blues.ts.net";
  # netcat-openbsd is broken on Darwin; Apple nc speaks the same -X 5 -x.
  socksNc =
    if pkgs.stdenv.hostPlatform.isDarwin then "/usr/bin/nc"
    else lib.getExe pkgs.netcat-openbsd;
in
{
  imports = [
    "${jumphost-nix}/module.nix"
    "${homeMod}/agenix.nix"
    ./juspay-run.nix
    # "${homeMod}/claude-code/juspay.nix"  # Disabled: not using Claude Code at Juspay
  ];

  programs.jumphost = {
    enable = true;
    host = "nix-infra@${jumphostHost}";

    sshHosts = {
      "ssh.bitbucket.juspay.net".user = "git";
    };

    git = {
      baseCodeDir = "~/juspay";
      email = "sridhar.ratnakumar@juspay.in";
    };

    socks5Proxy = {
      enable = true;
    };
  };

  # Reach the jumphost through the NetBird gateway's SOCKS5, and keep the
  # launchd/systemd ssh -D tunnel from going silent-dead.
  programs.ssh.settings.${jumphostHost} = {
    Port = 2222;
    ProxyCommand = "${socksNc} -X 5 -x ${netbirdGateway}:1080 %h %p";
    ForwardAgent = true;
    ServerAliveInterval = 30;
    ServerAliveCountMax = 3;
    ExitOnForwardFailure = "yes";
  };

  home.shellAliases = {
    jcurl = "curl --socks5-hostname localhost:1080";
  };
}
