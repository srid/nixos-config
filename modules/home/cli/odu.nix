# odu as a local coordinator: the CI lane inventory (~/.config/odu/hosts.json)
# and the dedicated CI key that reaches `ci@` on those lanes (config.nix).
#
# `pu`-managed CI boxes can join hosts.json by their ssh alias (from
# ~/.pu-state/*/ssh_config); none are listed now. Underlying pu machine names:
#   kolu-ci-2  dev-x86-64-linux-17
#   kolu-ci-3  dev-x86-64-linux-14
#   kolu-ci-5  dev-x86-64-linux-05
#   kolu-ci-6  idliv2
#   kolu-ci-7  dev-x86-64-linux-04
#   kolu-ci-8  dev-x86-64-linux-08
#   kolu-ci-9  dev-x86-64-linux-05
#   kolu-ci-10 dev-x86-64-linux-07
{ config, flake, lib, ... }:
let
  lanes = flake.config.ciLanes;
in
{
  imports = [ ../agenix.nix ];

  # force: overwrite any pre-existing hosts.json (and stale .hm-backup) so
  # activation never fails on collision across NixOS / darwin / standalone HM.
  xdg.configFile."odu/hosts.json" = {
    force = true;
    text = builtins.toJSON (lib.mapAttrs
      (_: map (lane: "ci@${lane.name}"))
      (lib.groupBy (lane: lane.value.system) (lib.attrsToList lanes)));
  };

  age.secrets."odu-ci-ssh" = {
    file = ../../../secrets/odu-ci-ssh.age;
    path = "${config.home.homeDirectory}/.ssh/odu-ci";
    mode = "0400";
  };
  # Only `ci@<lane>`: the same hosts as other users keep their usual keys.
  programs.ssh.settings."Match user ci host ${lib.concatStringsSep "," (lib.attrNames lanes)}" = {
    IdentityFile = "~/.ssh/odu-ci";
    IdentitiesOnly = "yes";
  };
}
