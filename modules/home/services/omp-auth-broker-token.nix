# omp auth broker bearer token. One secret for the broker and every client;
# the agent-distro module symlinks it to ~/.omp/auth-broker.token.
{ flake, config, ... }:
let
  inherit (flake) inputs;
  homeMod = inputs.self + /modules/home;
in
{
  imports = [ "${homeMod}/agenix.nix" ];

  age.secrets.omp-auth-broker-token = {
    file = inputs.self + /secrets/omp-auth-broker-token.age;
    # The default HM path is a ${XDG_RUNTIME_DIR} string; tokenFile needs a
    # real path the out-of-store symlink can point at.
    path = "${config.home.homeDirectory}/.local/state/agenix/omp-auth-broker-token";
    mode = "0400";
  };

  services.agent-distro.omp.authBroker.tokenFile =
    config.age.secrets.omp-auth-broker-token.path;
}
