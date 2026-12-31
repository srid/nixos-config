{ writeShellApplication, niri, jq, coreutils, ddcutil }:
let
  m = import ./monitors.nix;
  mode = d: "${toString d.width}x${toString d.height}@${d.refresh}";
  # jq test on an output: it offers this display's size.
  offers = d: "any(.value.modes[]?; .width == ${toString d.width} and .height == ${toString d.height})";
  # Logical width: where an output placed to this display's right begins.
  logicalWidth = d: toString (builtins.ceil (d.width / d.scale));
in
writeShellApplication {
  name = "niri-display-tool";
  runtimeInputs = [ niri jq coreutils ddcutil ];
  text = ''
    if [[ -z "''${NIRI_SOCKET:-}" ]]; then
      runtime_dir="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
      for sock in "$runtime_dir"/niri.*.sock; do
        if [[ -S "$sock" ]]; then
          export NIRI_SOCKET="$sock"
          break
        fi
      done
    fi

    # place <output> <mode> <scale> <x>
    place() {
      niri msg output "$1" on
      niri msg output "$1" mode "$2"
      niri msg output "$1" scale "$3"
      niri msg output "$1" position set "$4" 0
    }

    cmd="''${1:-layout}"
    outputs="$(niri msg --json outputs)"
    laptop="$(jq -r '[to_entries[] | select(.key | startswith("eDP-"))][0].key // empty' <<<"$outputs")"
    studio="$(jq -r '[to_entries[] | select(${offers m.studio})][0].key // empty' <<<"$outputs")"
    uperfect="$(jq -r '[to_entries[] | select(${offers m.uperfect})][0].key // empty' <<<"$outputs")"

    case "$cmd" in
      move-workspace-to-studio)
        if [[ -z "$studio" ]]; then
          echo "Studio Display is not connected" >&2
          exit 1
        fi
        niri msg action move-workspace-to-monitor "$studio"
        ;;
      move-workspace-to-uperfect)
        if [[ -z "$uperfect" ]]; then
          echo "UPerfect is not connected" >&2
          exit 1
        fi
        niri msg action move-workspace-to-monitor "$uperfect"
        ;;
      layout)
        if [[ -n "$studio" ]]; then
          spare="$(jq -r \
            --arg studio "$studio" \
            --arg uperfect "$uperfect" \
            --arg laptop "$laptop" '
              [ to_entries[]
                | select(.key != $studio and .key != $uperfect and .key != $laptop)
                | select(${offers m.studioSpareHead})
                | .key
              ][]
            ' <<<"$outputs")"
          while IFS= read -r head; do
            if [[ -n "$head" ]]; then
              niri msg output "$head" off
            fi
          done <<< "$spare"
        fi

        if [[ -n "$laptop" ]]; then
          if [[ -n "$studio" ]]; then
            niri msg output "$laptop" off
          else
            place "$laptop" ${mode m.laptop} ${toString m.laptop.scale} 0
          fi
        fi

        if [[ -n "$studio" ]]; then
          place "$studio" ${mode m.studio} ${toString m.studio.scale} 0
        fi

        if [[ -n "$uperfect" ]]; then
          if [[ -n "$studio" ]]; then
            place "$uperfect" ${mode m.uperfect} ${toString m.uperfect.scale} ${logicalWidth m.studio}
          else
            place "$uperfect" ${mode m.uperfect} ${toString m.uperfect.scale} ${logicalWidth m.laptop}
          fi
          # Last, so that a slow or failed DDC exchange cannot hold up the
          # layout. The connector's own I2C bus identifies the monitor.
          bus="$(basename "$(readlink /sys/class/drm/card*-"$uperfect"/ddc)")"
          ddcutil --bus "''${bus#i2c-}" setvcp 10 ${toString m.uperfect.brightness} \
            || echo "niri-display-tool: could not set the UPerfect's brightness" >&2
        fi
        ;;
      *)
        echo "usage: niri-display-tool [layout|move-workspace-to-studio|move-workspace-to-uperfect]" >&2
        exit 2
        ;;
    esac
  '';
  meta.description = "Apply the Niri display layout and move workspaces to a named display";
}
