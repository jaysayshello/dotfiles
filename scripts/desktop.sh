#!/bin/bash
set -euo pipefail

# Link, don't copy, so edits in the repo keep applying. Only the yabai config and the
# centering script change between modes; ~/.skhdrc is the same in both.
REPO="$(cd "$(dirname "$0")/.." && pwd)"
ln -sf "$REPO/dotfiles/yabai/.desktop_yabai" ~/.yabairc
ln -sf "$REPO/dotfiles/yabai/.desktop_yabai_center.sh" ~/.yabai_center.sh
ln -sf "$REPO/dotfiles/skhd/.skhdrc" ~/.skhdrc
yabai --restart-service || yabai --start-service
skhd --restart-service || skhd --start-service
bash "$(dirname "$0")/widgets.sh" desktop
