# Declarative NetBird gateway container on pce.
#
# NetBird runs in userspace netstack mode, so it needs no TUN device and installs
# no routes on pce. Its own SOCKS5 proxy is forwarded by NixOS containers
# (systemd-nspawn) to pce:1080; pce trusts only tailscale0 for that port, which
# is how gossamer's jumphost SSH reaches it (modules/home/work/juspay.nix).
{ config, flake, pkgs, ... }:

let
  self = flake.inputs.self;

  netbirdGateway = pkgs.writeShellApplication {
    name = "netbird-gateway";
    runtimeInputs = [ pkgs.netbird ];
    text = ''
      key=/run/secrets/netbird-setup-key
      until [ -s "$key" ]; do
        echo "netbird-gateway: waiting for the mounted setup key" >&2
        sleep 2
      done

      export NB_STATE_DIR=/var/lib/netbird
      export NB_USE_NETSTACK_MODE=true
      export NB_ENABLE_NETSTACK_LOCAL_FORWARDING=true
      export NB_DISABLE_SSH_CONFIG=true
      export NB_SOCKS5_LISTENER_ADDRESS=0.0.0.0
      export NB_SOCKS5_LISTENER_PORT=1080

      exec netbird up --foreground-mode --log-file console --setup-key-file "$key"
    '';
  };
in
{
  # Decrypted on pce; bind-mounted read-only into the container.
  age.secrets.netbird-setup-key.file = self + /secrets/netbird-setup-key.age;

  containers.netbird = {
    autoStart = true;
    privateNetwork = true;
    hostAddress = "10.100.0.1";
    localAddress = "10.100.0.2";

    # systemd-nspawn's --port proxy: pce:1080 -> container:1080.
    forwardPorts = [
      {
        containerPort = 1080;
        hostPort = 1080;
        protocol = "tcp";
      }
    ];

    bindMounts."/run/secrets/netbird-setup-key" = {
      hostPath = config.age.secrets.netbird-setup-key.path;
      isReadOnly = true;
    };

    config = {
      networking.hostName = "netbird";
      system.stateVersion = "26.05";

      # The nspawn port proxy connects from the host veth address.
      networking.firewall.allowedTCPPorts = [ 1080 ];

      systemd.services.netbird-gateway = {
        description = "NetBird netstack SOCKS5 gateway";
        wantedBy = [ "multi-user.target" ];
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];
        serviceConfig = {
          ExecStart = "${netbirdGateway}/bin/netbird-gateway";
          Restart = "on-failure";
          RestartSec = 10;
          StateDirectory = "netbird";
        };
      };

      environment.systemPackages = [ pkgs.netbird ];
    };
  };

  # Container egress: NAT the private veth so NetBird can reach its management
  # and relay servers.
  networking.nat = {
    enable = true;
    internalInterfaces = [ "ve-netbird" ];
  };

  # Only the tailnet may reach the forwarded SOCKS port.
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 1080 ];
}
