# Configuration for this repo
# See ./modules/flake-parts/config.nix for module options.
{
  me = {
    username = "srid";
    fullname = "Sridhar Ratnakumar";
    email = "srid@srid.ca";
    sshKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHQRxPoqlThDrkR58pKnJgmeWPY9/wleReRbZ2MOZRyd";
  };
  # odu CI lanes, reached as `ci@<name>` over the tailnet: the hosts importing
  # k8s/odu-lane.nix, plus petit, set up by hand. hostKey pins each lane's sshd
  # (`ssh-keyscan -t ed25519 <name>`).
  ciLanes = {
    croissant = { system = "x86_64-linux"; hostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINyvR3teMNb8tdNLXkLLfcPT6ntZjW9QRFQ1U+spbbkN"; };
    naiveintent = { system = "x86_64-linux"; hostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPBdMc145nH1JYFDF6q6gsSN/pqr3HCf1/BTgmOz6lod"; };
    pce = { system = "x86_64-linux"; hostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICjTooz9XMsZKQsUfSapKJrGnSIcqad76WYoIS5nITaB"; };
    petit = { system = "aarch64-darwin"; hostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA8Uu7FpAdu2E2WZQ1f4i+PofRM48+iv5NCeayXMCFWs"; };
  };
}
