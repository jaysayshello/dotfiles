#!/bin/bash
# Put the active workspace back on the "balanced" layout (yabai: space --layout bsp),
# with every window the same size again (yabai: space --balance) after splits were dragged.
# Omarchy's own layout toggle only knows dwindle, floating and scrolling. Balanced
# is the default layout, so the workspace's saved Omarchy mode is dropped.
set -euo pipefail

ws=$(hyprctl activeworkspace -j | jq -r '.id')
[[ $ws =~ ^[0-9]+$ ]] || exit 0
rm -f "${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/workspace-layouts/$ws.lua"
hyprctl eval "o.workspace_mode({ workspace = \"$ws\", mode = \"lua:balanced\" })" >/dev/null
hyprctl dispatch 'hl.dsp.layout("balance")' >/dev/null
omarchy-shell -q omarchy.workspaces refresh || true
omarchy-shell -q omarchy.dock refresh || true
