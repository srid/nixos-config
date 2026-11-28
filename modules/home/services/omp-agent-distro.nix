# agent-distro per the PR's Home Manager one-liner. The pinned `inputs.skills`
# profile cannot be built in a pure eval (one of its plugins names a flake
# reference), so use the documented string reference, resolved at launch.
{ flake, ... }:
{
  imports = [ flake.inputs.agent-distro.homeManagerModules.default ];

  services.agent-distro = {
    enable = true;
    profiles = [ "github:juspay/skills" ];
  };
}
