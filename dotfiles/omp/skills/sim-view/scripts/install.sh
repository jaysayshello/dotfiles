#!/usr/bin/env bash
# Install the SimView chain on the Mac (vikram-mac), or install it again: serve-sim and its proxy
# as LaunchAgents, and Tailscale Serve :8443 -> the proxy. Safe to run again.
#   simulator -> serve-sim (127.0.0.1:3200) -> proxy (127.0.0.1:3201) -> tailscale serve :8443
# The token stays in ~/.config/serve-sim/preview-token; this script never prints it.
set -euo pipefail

[ "$(uname -s)" = Darwin ] || { echo "Run this on the Mac." >&2; exit 1; }
# An SSH command gets no login shell, so Homebrew and Tailscale (/usr/local/bin) are not on PATH.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
here=$(cd "$(dirname "$0")/.." && pwd)
agents="$HOME/Library/LaunchAgents"
share="$HOME/.local/share/serve-sim"
node=$(command -v node) || { echo "Node is not on PATH." >&2; exit 1; }
mkdir -p "$share" "$agents"

if [ ! -s "$HOME/.config/serve-sim/preview-token" ]; then
  mkdir -p "$HOME/.config/serve-sim"
  (umask 077; LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 40 >"$HOME/.config/serve-sim/preview-token") || true
  echo "Made a new token. Jay's ubika-sim reads it from the Mac, so it needs no change."
fi

cp "$here/assets/proxy.mjs" "$share/proxy.mjs"
for name in com.ubika.serve-sim com.ubika.serve-sim-proxy; do
  sed -e "s#__HOME__#$HOME#g" -e "s#__NODE__#$node#g" "$here/assets/$name.plist" >"$agents/$name.plist"
  plutil -lint -s "$agents/$name.plist"
  launchctl bootout "gui/$(id -u)/$name" 2>/dev/null || true
  # bootout returns before the job is gone; a bootstrap before then fails with error 5.
  for _ in $(seq 1 20); do launchctl print "gui/$(id -u)/$name" >/dev/null 2>&1 || break; sleep 0.5; done
  launchctl bootstrap "gui/$(id -u)" "$agents/$name.plist"
done

timeout 20 tailscale serve --bg --https=8443 http://127.0.0.1:3201 >/dev/null
echo "Installed. Check it: $here/scripts/check.sh"
