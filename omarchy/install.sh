#!/bin/bash
# Set up this Omarchy machine from the repo: packages, the Hyprland and shell
# configs, Blip, audio and RGB fixes, system files and the omp agent config.
# Safe to re-run. See omarchy/README.md, which also lists the steps that need a
# person (sign-ins and SSH keys).
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"

# Packages first: later steps use openrgb, helium, claude and bun.
# omarchy pkg add and omarchy pkg aur add skip packages that are already installed.
repo_pkgs=() aur_pkgs=()
while read -r pkg; do
  case $pkg in
    '' | '#'*) ;;
    aur:*) aur_pkgs+=("${pkg#aur:}") ;;
    *) repo_pkgs+=("$pkg") ;;
  esac
done <"$REPO/omarchy/packages.txt"
omarchy pkg add "${repo_pkgs[@]}"
omarchy pkg aur add "${aur_pkgs[@]}"

# Copy a file into /etc. sudo asks for the password only when the file changed.
# Returns 1 when the file was already current, so the caller can skip a reload.
sys_install() {
  local src=$1 dest=$2
  cmp -s "$src" "$dest" && return 1
  sudo install -Dm644 "$src" "$dest"
}

same_json() { cmp -s <(jq -S . "$1") <(jq -S . "$2"); }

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
# Discord's microphone is muted while Superwhisper records, so a call does not hear the dictation.
link "$REPO/omarchy/audio/discord-dictation-mute" ~/.local/bin/discord-dictation-mute
link "$REPO/omarchy/audio/discord-dictation-mute.service" ~/.config/systemd/user/discord-dictation-mute.service
# ap-watch: watch the access point over the night for an uplink drop to 100 Mb/s (password: README).
link "$REPO/omarchy/network/ap-watch" ~/.local/bin/ap-watch
# Screen sharing keeps working after PipeWire restarts: the Hyprland portal restarts with it.
link "$REPO/omarchy/systemd/xdg-desktop-portal-hyprland.service.d/pipewire.conf" \
  ~/.config/systemd/user/xdg-desktop-portal-hyprland.service.d/pipewire.conf
# Audio: keep the KEF and LG HDMI sinks open (both drop out when an idle stream
# stops), and connect Bluetooth speakers with A2DP.
for f in "$REPO"/omarchy/audio/wireplumber/*.conf; do
  link "$f" ~/.config/wireplumber/wireplumber.conf.d/"$(basename "$f")"
done
# RGB: every OpenRGB device white at full brightness, started from autostart.lua (below).
link "$REPO/omarchy/rgb/pc-lights-white" ~/.local/bin/pc-lights-white
# owe follows the theme: a theme change pings its daemon.
link "$REPO/omarchy/hooks/theme-set.d/10-owe-sync" ~/.config/omarchy/hooks/theme-set.d/10-owe-sync
# mise global tools. Blip runs on bun.
link "$REPO/omarchy/mise/config.toml" ~/.config/mise/config.toml
# Blip (iMessage through a Mac): the launcher entry, notifications for every chat, and a sound.
link "$REPO/omarchy/blip/Blip.desktop" ~/.local/share/applications/Blip.desktop
link "$REPO/omarchy/blip/blip-allow-all" ~/.local/bin/blip-allow-all
link "$REPO/omarchy/blip/blip-sound-watch" ~/.local/bin/blip-sound-watch
for f in blip-sound.service blip-allow-all.service blip-allow-all.timer; do
  link "$REPO/omarchy/blip/$f" ~/.config/systemd/user/"$f"
done

# Two lines in Omarchy's own templates: the yabai binds, and the RGB lights at login.
grep -q 'require("hypr.yabai")' ~/.config/hypr/hyprland.lua ||
  sed -i '/^require("hypr.bindings")/a require("hypr.yabai") -- yabai/skhd window management port' \
    ~/.config/hypr/hyprland.lua
grep -q 'pc-lights-white' ~/.config/hypr/autostart.lua ||
  printf '\n-- Full-brightness white on fans, GPU, motherboard, RAM and keyboard (OpenRGB).\no.launch_on_start(os.getenv("HOME") .. "/.local/bin/pc-lights-white")\n' \
    >>~/.config/hypr/autostart.lua

# Helium keeps iCloud (and other) sign-ins across restarts: "Continue where you left off"
# keeps session cookies. A recommended policy, so Helium's settings can still change it.
# The name sorts after Omarchy's omarchy.json (RestoreOnStartup 5, a new tab), so this one wins.
sys_install "$REPO/omarchy/helium/keep-sessions.json" \
  /etc/chromium/policies/recommended/zz-jay-keep-sessions.json || true
# The Shure MV7+ DSP (the omarchy.mv7plus bar widget) needs hidraw access for the desktop user.
if sys_install "$REPO/omarchy/audio/62-shure-mv7plus.rules" /etc/udev/rules.d/62-shure-mv7plus.rules; then
  sudo udevadm control --reload && sudo udevadm trigger --subsystem-match=hidraw
fi
# OpenRGB reaches the RAM and motherboard lights over i2c.
if sys_install "$REPO/omarchy/rgb/i2c-dev.conf" /etc/modules-load.d/i2c-dev.conf; then
  sudo modprobe i2c-dev
fi
# The 1TB data drive at /mnt/data, which Docker waits for. Only when that drive is in the machine.
data_uuid=7462539b-a725-49e6-800a-06376cf47632
if [ -e "/dev/disk/by-uuid/$data_uuid" ]; then
  if ! grep -q "$data_uuid" /etc/fstab; then
    printf '# 1TB Intel NVMe data drive\nUUID=%s\t/mnt/data\text4\tdefaults,noatime,nofail\t0\t2\n' "$data_uuid" |
      sudo tee -a /etc/fstab >/dev/null
    sudo mkdir -p /mnt/data
    sudo systemctl daemon-reload
    sudo mount /mnt/data
  fi
  if sys_install "$REPO/omarchy/system/docker.service.d/mnt-data.conf" \
    /etc/systemd/system/docker.service.d/mnt-data.conf; then
    sudo systemctl daemon-reload
  fi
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

# Bar, dock and idle settings. Omarchy rewrites shell.json, so it is copied, not linked,
# and only over a stock or missing file, so a local change is never lost.
shell_json=~/.config/omarchy/shell.json
if [ ! -f "$shell_json" ] || same_json "$OMARCHY_PATH/config/omarchy/shell.json" "$shell_json"; then
  install -Dm600 "$REPO/omarchy/shell.json" "$shell_json"
elif ! same_json "$REPO/omarchy/shell.json" "$shell_json"; then
  echo "  $shell_json differs from omarchy/shell.json; copy it into the repo if the change is wanted"
fi

# Defaults: Helium as the browser, Claude Code as the agent, Superwhisper for dictation, 11px text.
[ "$(omarchy-cmd-default-browser)" = helium.desktop ] ||
  env -u BROWSER XDG_CURRENT_DESKTOP= xdg-settings set default-web-browser helium.desktop
[ "$(omarchy default agent)" = claude ] || omarchy-default-agent --select claude
[ "$(omarchy default dictation 2>/dev/null)" = superwhisper ] || omarchy default dictation superwhisper
grep -qx 'base-size = 11' ~/.config/omarchy/shell.toml 2>/dev/null || omarchy display text size 11

# Superwhisper: models, tone and shortcuts. Superwhisper rewrites its file, so the
# saved keys are merged in (the microphone history stays) and Superwhisper reloads.
sw=~/.config/superwhisper/preferences.json
if [ ! -f "$sw" ]; then
  install -Dm600 "$REPO/omarchy/superwhisper/preferences.json" "$sw"
else
  merged=$(jq -S -s '.[0] * .[1]' "$sw" "$REPO/omarchy/superwhisper/preferences.json")
  if [ "$merged" != "$(jq -S . "$sw")" ]; then
    printf '%s\n' "$merged" >"$sw"
    superwhisper general reload >/dev/null || true
  fi
fi

mise install --yes >/dev/null

hyprctl reload >/dev/null && hyprctl configerrors
omarchy plugin enable jay.overview >/dev/null
omarchy plugin enable jay.lock >/dev/null
omarchy plugin enable jay.dock >/dev/null
# Blip comes from its upstream repo, so `omarchy plugin update` keeps it current.
[ -d ~/.config/omarchy/plugins/nixfred.blip ] ||
  omarchy plugin add https://github.com/nixfred/blip.git --enable --yes
systemctl --user daemon-reload
systemctl --user enable --now usb-mic-watch.service discord-dictation-mute.service \
  blip-sound.service blip-allow-all.timer >/dev/null
echo "Linked. Run 'omarchy restart shell' if a plugin changed. Manual steps: omarchy/README.md."
