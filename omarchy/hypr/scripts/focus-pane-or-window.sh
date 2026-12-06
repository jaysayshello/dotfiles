#!/bin/bash
# Ctrl+A / Ctrl+D: in a window running Herdr, move between Herdr panes; at the last pane
# that way, or in any other window, move to the next window (like vim-tmux-navigator).
# Hyprland takes the keys before Herdr sees them, so this asks Herdr over its CLI.
# Usage: focus-pane-or-window.sh <left|right|up|down>
set -u
dir=${1:-}
case $dir in left) hdir=l ;; right) hdir=r ;; up) hdir=u ;; down) hdir=d ;; *) exit 1 ;; esac

# The herdr client under the focused window, if any: a breadth-first walk of its processes.
active=$(hyprctl activewindow -j)
# The Herdr desktop app has Ctrl+A/D of its own (panes, and the Pull requests list at the left
# edge, as on the Mac): hand it the key. A synthetic key doesn't trigger this bind again.
if [ "$(printf '%s' "$active" | jq -r '.class // empty')" = herdr-app ]; then
  case $dir in left) key=A ;; right) key=D ;; *) key= ;; esac
  if [ -n "$key" ]; then
    hyprctl dispatch "hl.dsp.send_key_state({ mods = \"CTRL\", key = \"$key\", state = \"down\" })" >/dev/null
    sleep 0.05
    hyprctl dispatch "hl.dsp.send_key_state({ mods = \"CTRL\", key = \"$key\", state = \"up\" })" >/dev/null
    exit 0
  fi
fi
herdr_pid=""
pid=$(printf '%s' "$active" | jq -r '.pid // empty')
queue=$pid
while [ -n "$queue" ] && [ -z "$herdr_pid" ]; do
  next=""
  for p in $queue; do
    if [ "$(cat "/proc/$p/comm" 2>/dev/null)" = herdr ]; then herdr_pid=$p; break; fi
    next="$next $(pgrep -P "$p" | tr '\n' ' ')"
  done
  queue=${next# }
  queue=${queue% }
done

if [ -n "$herdr_pid" ]; then
  # Talk to the same session as that client: its --session, else the default session.
  session=$(tr '\0' '\n' <"/proc/$herdr_pid/cmdline" | awk 'prev == "--session" { print; exit } { prev = $0 }')
  args=()
  [ -z "$session" ] || args=(--session "$session")
  # It exits 0 at the last pane too; result.focus.changed says whether focus moved.
  if herdr "${args[@]}" pane focus --direction "$dir" --current 2>/dev/null \
    | jq -e '.result.focus.changed == true' >/dev/null; then
    exit 0
  fi
fi
hyprctl dispatch "hl.dsp.focus({ direction = \"$hdir\" })" >/dev/null
