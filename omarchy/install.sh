#!/bin/bash
# Link the Omarchy (Hyprland) configs in this repo into ~/.config, the way
# install.sh links the macOS ones. Safe to re-run. Then add
#   require("hypr.yabai")
# to ~/.config/hypr/hyprland.lua, after require("hypr.bindings").
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"

link() {
  local src=$1 dest=$2
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    mv "$dest" "$dest.bak.$(date +%s)"
    echo "  backed up $dest"
  fi
  mkdir -p "$(dirname "$dest")"
  ln -sfn "$src" "$dest"
}

link "$REPO/omarchy/hypr/yabai.lua" ~/.config/hypr/yabai.lua
link "$REPO/omarchy/hypr/balanced.lua" ~/.config/hypr/balanced.lua
link "$REPO/omarchy/hypr/bindings.lua" ~/.config/hypr/bindings.lua
link "$REPO/omarchy/hypr/scripts/yabai-window.sh" ~/.config/hypr/scripts/yabai-window.sh
link "$REPO/omarchy/hypr/scripts/workspace-balanced.sh" ~/.config/hypr/scripts/workspace-balanced.sh
link "$REPO/omarchy/hypr/scripts/focus-pane-or-window.sh" ~/.config/hypr/scripts/focus-pane-or-window.sh
link "$REPO/omarchy/plugins/jay.overview" ~/.config/omarchy/plugins/jay.overview

hyprctl reload >/dev/null && hyprctl configerrors
omarchy plugin enable jay.overview >/dev/null
echo "Linked. Run 'omarchy restart shell' if the overview plugin changed."
