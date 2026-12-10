#!/bin/bash
# Toggle the active workspace between the "balanced" layout (the default) and Hyprland's
# scrolling layout, where a window made wider pushes the others off the screen.
# Scrolling is saved as the workspace's own layout, as Omarchy's layout toggle saves it,
# and hypr/workspaces.lua moves it with the workspace when the numbers close up.
set -euo pipefail

ws=$(hyprctl activeworkspace -j | jq -r '.id')
[[ $ws =~ ^[0-9]+$ ]] || exit 0

if [[ $(omarchy-hyprland-workspace-layout-current) == scrolling ]]; then
  exec "$(dirname "$0")/workspace-balanced.sh"
fi

apply="o.workspace_mode({ workspace = \"$ws\", mode = \"scrolling\" })"
hyprctl eval "$apply" >/dev/null
dir="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/workspace-layouts"
mkdir -p "$dir"
printf '%s\n' "$apply" >"$dir/$ws.lua"
omarchy-shell -q omarchy.workspaces refresh || true
omarchy-shell -q omarchy.dock refresh || true
