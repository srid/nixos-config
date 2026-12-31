{ writeShellApplication, niri, jq, coreutils }:
writeShellApplication {
  name = "niri-display-tool";
  runtimeInputs = [ niri jq coreutils ];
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

    cmd="''${1:-layout}"
    outputs="$(niri msg --json outputs)"
    laptop="$(jq -r '[to_entries[] | select(.key | startswith("eDP-"))][0].key // empty' <<<"$outputs")"
    studio="$(jq -r '[to_entries[] | select(any(.value.modes[]?; .width >= 5120))][0].key // empty' <<<"$outputs")"
    uperfect="$(jq -r '[to_entries[] | select(any(.value.modes[]?; .width == 3840 and .height == 2400))][0].key // empty' <<<"$outputs")"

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
        # The Studio Display exposes a spare MST head with only 2560x2880
        # modes; it is never a usable display. Catch it by mode, not connector.
        if [[ -n "$studio" ]]; then
          tiles="$(jq -r \
            --arg studio "$studio" \
            --arg uperfect "$uperfect" \
            --arg laptop "$laptop" '
              [ to_entries[]
                | select(.key != $studio and .key != $uperfect and .key != $laptop)
                | select(any(.value.modes[]?; .width == 2560 and .height == 2880))
                | .key
              ][]
            ' <<<"$outputs")"
          while IFS= read -r tile; do
            if [[ -n "$tile" ]]; then
              niri msg output "$tile" off
            fi
          done <<< "$tiles"
        fi

        if [[ -n "$laptop" ]]; then
          if [[ -n "$studio" ]]; then
            niri msg output "$laptop" off
          else
            niri msg output "$laptop" on
            niri msg output "$laptop" mode 3200x2000@120.000
            niri msg output "$laptop" scale 1.55
            niri msg output "$laptop" position set 0 0
          fi
        fi

        if [[ -n "$studio" ]]; then
          niri msg output "$studio" on
          niri msg output "$studio" mode 5120x2880@60.000
          niri msg output "$studio" scale 2.25
          niri msg output "$studio" position set 0 0
        fi

        if [[ -n "$uperfect" ]]; then
          niri msg output "$uperfect" on
          niri msg output "$uperfect" mode 3840x2400@59.994
          niri msg output "$uperfect" scale 2
          if [[ -n "$studio" ]]; then
            niri msg output "$uperfect" position set 2276 0
          else
            niri msg output "$uperfect" position set 2065 0
          fi
        fi
        ;;
      *)
        echo "usage: niri-display-tool [layout|move-workspace-to-studio|move-workspace-to-uperfect]" >&2
        exit 2
        ;;
    esac
  '';
  meta.description = "Configure Niri display layouts and move workspaces to the Studio Display";
}
