{ flake, ... }:

{
  home-manager.sharedModules = [
    flake.inputs.agent-distro.homeManagerModules.default
    "${flake.inputs.self + /modules/home/services/omp-auth-broker-token.nix}"
    {
      services.agent-distro.omp.authBroker.url = "http://pureintent.rooster-blues.ts.net:8765";
    }
  ];
}
