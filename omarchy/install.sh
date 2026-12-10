#!/bin/bash
# Link the Omarchy (Hyprland) configs in this repo into ~/.config, the way
# install.sh links the macOS ones, plus the omp agent config. Safe to re-run.
# See omarchy/README.md. After the first run, add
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
link "$REPO/omarchy/hypr/apps.lua" ~/.config/hypr/apps.lua
link "$REPO/omarchy/hypr/workspaces.lua" ~/.config/hypr/workspaces.lua
link "$REPO/omarchy/hypr/bindings.lua" ~/.config/hypr/bindings.lua
link "$REPO/omarchy/hypr/scripts/yabai-window.sh" ~/.config/hypr/scripts/yabai-window.sh
link "$REPO/omarchy/hypr/scripts/workspace-scrolling-toggle.sh" ~/.config/hypr/scripts/workspace-scrolling-toggle.sh
link "$REPO/omarchy/hypr/scripts/workspace-balanced.sh" ~/.config/hypr/scripts/workspace-balanced.sh
link "$REPO/omarchy/hypr/scripts/focus-pane-or-window.sh" ~/.config/hypr/scripts/focus-pane-or-window.sh
# Hyprland writes the keybindings table in omarchy/README.md with this after each reload.
link "$REPO/omarchy/keybindings.sh" ~/.config/hypr/scripts/keybindings-readme.sh
link "$REPO/omarchy/plugins/jay.overview" ~/.config/omarchy/plugins/jay.overview
link "$REPO/omarchy/plugins/jay.lock" ~/.config/omarchy/plugins/jay.lock
link "$REPO/omarchy/plugins/jay.dock" ~/.config/omarchy/plugins/jay.dock
link "$REPO/omarchy/focus/focus-mode" ~/.local/bin/focus-mode
# `block` / `unblock` turn focus mode on and off, in every terminal at once.
link "$REPO/omarchy/focus/focus-mode" ~/.local/bin/block
link "$REPO/omarchy/focus/focus-mode" ~/.local/bin/unblock
# A USB microphone that comes back silent after a KVM switch gets its stream restarted.
link "$REPO/omarchy/audio/usb-mic-watch" ~/.local/bin/usb-mic-watch
link "$REPO/omarchy/audio/usb-mic-watch.service" ~/.config/systemd/user/usb-mic-watch.service
# Screen sharing keeps working after PipeWire restarts: the Hyprland portal restarts with it.
link "$REPO/omarchy/systemd/xdg-desktop-portal-hyprland.service.d/pipewire.conf" \
  ~/.config/systemd/user/xdg-desktop-portal-hyprland.service.d/pipewire.conf
# Helium keeps iCloud (and other) sign-ins across restarts: "Continue where you left off"
# keeps session cookies. A recommended policy, so Helium's settings can still change it.
# Copied, not linked, as root owns /etc; sudo asks only when the file changed. The name
# sorts after Omarchy's omarchy.json (RestoreOnStartup 5, a new tab), so this one wins.
helium_policy=/etc/chromium/policies/recommended/zz-jay-keep-sessions.json
if ! cmp -s "$REPO/omarchy/helium/keep-sessions.json" "$helium_policy"; then
  sudo install -Dm644 "$REPO/omarchy/helium/keep-sessions.json" "$helium_policy"
fi

# omp: same layout as install.sh on macOS. omp itself is the oh-my-pi pacman
# package, so `omarchy update` updates it and there is no hourly update job.
OMP="$REPO/dotfiles/omp"
# The real config.yml is gitignored (it can name work skills). Seed it from the live file, else the example.
if [ ! -f "$OMP/config.yml" ]; then
  if [ -f ~/.omp/agent/config.yml ] && [ ! -L ~/.omp/agent/config.yml ]; then
    cp ~/.omp/agent/config.yml "$OMP/config.yml"
  else
    cp "$OMP/config.yml.example" "$OMP/config.yml"
  fi
fi
link "$OMP/config.yml" ~/.omp/agent/config.yml
for f in "$OMP"/themes/*.json; do link "$f" ~/.omp/agent/themes/"$(basename "$f")"; done
for f in "$OMP"/extensions/*; do link "$f" ~/.omp/agent/extensions/"$(basename "$f")"; done
# /reload restarts every idle omp session in the Herdr spaces, from any omp session (not only the orchestrator).
link "$REPO/herdr/orchestrator/.omp/extensions/herdr-reload.ts" ~/.omp/agent/extensions/herdr-reload.ts
# Only public skills live in the repo. A skill that already exists locally is left alone.
for skill in "$OMP"/skills/*/; do
  target=~/.omp/agent/skills/$(basename "$skill")
  if [ -L "$target" ] && [ "$(readlink "$target")" = "${skill%/}" ]; then
    continue
  elif [ -e "$target" ] || [ -L "$target" ]; then
    echo "  $target already exists locally, not linked"
  else
    mkdir -p ~/.omp/agent/skills
    ln -s "${skill%/}" "$target"
  fi
done

hyprctl reload >/dev/null && hyprctl configerrors
omarchy plugin enable jay.overview >/dev/null
omarchy plugin enable jay.lock >/dev/null
omarchy plugin enable jay.dock >/dev/null
systemctl --user daemon-reload
systemctl --user enable --now usb-mic-watch.service >/dev/null
echo "Linked. Run 'omarchy restart shell' if the overview plugin changed."
