# The odu pod's CI lane: its SSH key, the packages a run needs, and the
# substituter trust odu hands it. Host configs add only their extras.
{ lib, pkgs, ... }:
{
  users.users.ci = {
    isNormalUser = true;
    description = "odu CI lane";
    packages = [
      pkgs.git
      pkgs.just
    ];
    # The dedicated CI key (secrets/odu-ci-ssh.age). No admin key.
    openssh.authorizedKeys.keyFiles = [ ../secrets/odu-ci-ssh.pub ];
  };
  # odu hands CI runs the kolu-r2 substituter and its key; untrusted users
  # ignore both.
  nix.settings.trusted-users = lib.mkAfter [ "ci" ];
}
