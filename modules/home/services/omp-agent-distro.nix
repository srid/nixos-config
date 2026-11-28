# Import agent-distro's Home Manager module for the authBroker options only.
# The standalone install (CLI shims and update timer) stays disabled; agents
# are run through kolu.
{ flake, ... }:
{
  imports = [ flake.inputs.agent-distro.homeManagerModules.default ];
}
