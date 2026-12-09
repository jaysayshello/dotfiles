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
# One ps snapshot, then the breadth-first walk in awk. A pgrep per process cost about 8 ms each:
# a Chrome window (40+ processes) took a third of a second before focus moved.
pid=$(printf '%s' "$active" | jq -r '.pid // empty')
herdr_pid=""
[ -z "$pid" ] || herdr_pid=$(ps -e -o pid=,ppid=,comm= | awk -v root="$pid" '
  { comm[$1] = $3; kids[$2] = kids[$2] " " $1 }
  END {
    q = root
    while (q != "") {
      n = split(q, a, " "); q = ""
      for (i = 1; i <= n; i++) {
        if (comm[a[i]] == "herdr") { print a[i]; exit }
        q = q kids[a[i]]
      }
    }
  }')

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
