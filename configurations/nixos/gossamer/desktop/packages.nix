{
  # Session helpers, built once for the compositor, the shell and Kanshi.
  nixpkgs.overlays = [
    (final: _prev: {
      niri-focus-or-launch = final.callPackage ./focus-or-launch.nix { };
      niri-display-tool = final.callPackage ./niri-display-tool.nix { };
    })
  ];
}
