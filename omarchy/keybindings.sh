#!/bin/bash
# Write every Hyprland keybinding (Omarchy's defaults and the ones in this repo) as a table
# into the Keybindings section of omarchy/README.md, between the keybindings markers.
# Hyprland runs this after each config reload (hypr/yabai.lua), so the table follows the
# binds; run it by hand after a change if Hyprland is not running.
set -euo pipefail

readme="$(dirname "$(readlink -f "$0")")/README.md"
binds=$(omarchy menu keybindings --print) || exit 0
[[ -n $binds ]] || exit 0

table=$(
  printf '| Keys | Action |\n|------|--------|\n'
  # "SUPER SHIFT + RETURN  → Browser" becomes "| `SUPER + SHIFT + RETURN` | Browser |".
  awk -F' *→ *' '{
    keys = $1; action = $2
    sub(/ +$/, "", keys); sub(/ +$/, "", action)
    i = index(keys, " + ")
    if (i > 0) {
      mods = substr(keys, 1, i - 1); key = substr(keys, i + 3)
      gsub(/ +/, " + ", mods); keys = mods " + " key
    }
    gsub(/\|/, "\\|", action)
    printf "| `%s` | %s |\n", keys, action
  }' <<<"$binds"
)

start='<!-- keybindings:start -->'
end='<!-- keybindings:end -->'
grep -qF "$start" "$readme" || exit 0
new=$(awk -v start="$start" -v end="$end" -v table="$table" '
  $0 == start { print; print table; skip = 1; next }
  $0 == end { skip = 0 }
  !skip { print }
' "$readme")
# Rewrite only on a change, so a reload with the same binds leaves the file alone.
[[ $new == "$(cat "$readme")" ]] || printf '%s\n' "$new" >"$readme"
