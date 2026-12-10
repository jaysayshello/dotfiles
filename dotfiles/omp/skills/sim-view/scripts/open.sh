#!/usr/bin/env bash
# Open SimView on jay-omarchy: close the old window, then run Jay's ubika-sim. Run it on either
# machine; from the Mac it goes over SSH to jay@jay-omarchy.
set -euo pipefail

remote='
export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-1} PATH=$HOME/.local/bin:$PATH
export HYPRLAND_INSTANCE_SIGNATURE=$(ls "$XDG_RUNTIME_DIR/hypr" | head -1)
for a in $(hyprctl clients -j | jq -r ".[] | select(.class | startswith(\"chrome-vikams-macbook-air\")) | .address"); do
  hyprctl dispatch "hl.dsp.window.close({ window = \"address:$a\" })" >/dev/null
done
sleep 1
ubika-sim
sleep 6
hyprctl clients -j | jq -r ".[] | select(.class | startswith(\"chrome-vikams-macbook-air\")) | \"open: \" + .title"
'
if [ "$(uname -s)" = Darwin ]; then ssh -o BatchMode=yes jay@jay-omarchy "$remote"; else bash -c "$remote"; fi
