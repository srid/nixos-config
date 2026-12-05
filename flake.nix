{
  description = "Srid's NixOS / nix-darwin configuration";


  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";

    # Principle inputs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nix-darwin.url = "github:LnL7/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager/master";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nixos-hardware.url = "github:NixOS/nixos-hardware";
    nixos-hardware.inputs.nixpkgs.follows = "nixpkgs";
    nix-flatpak.url = "github:gmodena/nix-flatpak/latest";
    nixos-unified.url = "github:srid/nixos-unified";
    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";
    agenix.url = "github:ryantm/agenix";
    agenix.inputs = {
      darwin.follows = "nix-darwin";
      home-manager.follows = "home-manager";
      nixpkgs.follows = "nixpkgs";
    };
    # Software inputs
    github-nix-ci.url = "github:juspay/github-nix-ci";
    nixos-vscode-server.flake = false;
    nixos-vscode-server.url = "github:nix-community/nixos-vscode-server";
    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";
    # vira.url = "github:juspay/vira/github";
    vira.url = "github:juspay/vira";
    # landrun-nix.url = "github:srid/landrun-nix";
    landrun-nix.url = "github:adrian-gierakowski/landrun-nix/darwin-implementation-via-sandbox-exec";
    jumphost-nix.url = "github:srid/jumphost-nix";
    jumphost-nix.flake = false;

    # Omarchy's kernel (linux-omarchy) as a package: kernel.org source plus
    # omarchy-pkgs' patches and config. Used by gossamer only.
    linux-omarchy-nix.url = "github:srid/linux-omarchy-nix";
    linux-omarchy-nix.inputs.nixpkgs.follows = "nixpkgs";

    kolu.url = "github:juspay/kolu";
    drishti.url = "github:srid/drishti";
    olai.url = "github:juspay/olai/pull/763/head";
    # odu's service: board, CI, cache, GitHub sign-in (server mode).
    odu.url = "github:juspay/odu/31a7f7434d2f86f1e2248b73f2f5fbb3a76b78cc";

    # Coding-agent launchers; the Juspay profile is installed by modules/home/work/coding-agents.nix.
    agent-distro.url = "github:juspay/agent-distro";
    # That profile (skills, kolu plugin, LiteLLM gateway settings) as a
    # `plugin.json` repository, pinned so a launch reads it offline.
    skills = { url = "github:juspay/skills"; flake = false; };

    xyne-boxes.url = "github:juspay/xyne-boxes/list-refresh-ssh-config";
    xyne-boxes.inputs.nixpkgs.follows = "nixpkgs";

    # Emanote & Imako
    emanote.url = "github:srid/emanote";
    imako.url = "github:srid/imako";
    disc-scrape.url = "github:srid/disc-scrape";

    # Devshell
    git-hooks.url = "github:cachix/git-hooks.nix";
    git-hooks.flake = false;
  };

  outputs = inputs@{ self, ... }:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
      imports = map
        (fn: ./modules/flake-parts/${fn})
        (builtins.attrNames (builtins.readDir ./modules/flake-parts));

      perSystem = { system, ... }: {
        _module.args.pkgs = import inputs.nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
      };
    };
}
