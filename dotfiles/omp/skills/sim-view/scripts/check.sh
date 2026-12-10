#!/usr/bin/env bash
# Check each part of the SimView chain on the Mac and print PASS or FAIL. With --fix, repair each
# part that fails, in order. Run it on the Mac; from jay-omarchy: ssh ubika-ios <path> [--fix].
set -uo pipefail

[ "$(uname -s)" = Darwin ] || { echo "Run this on the Mac (ssh ubika-ios)." >&2; exit 1; }
# An SSH command gets no login shell, so Homebrew and Tailscale (/usr/local/bin) are not on PATH.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
fix=0; [ "${1:-}" = --fix ] && fix=1
uid=$(id -u)
token_file="$HOME/.config/serve-sim/preview-token"
failed=0
pass() { printf '\033[32mPASS\033[0m %s\n' "$*"; }
fail() { printf '\033[31mFAIL\033[0m %s\n' "$*"; failed=1; }
note() { printf '     %s\n' "$*"; }
running() { launchctl print "gui/$uid/$1" 2>/dev/null | grep -q 'state = running'; }
listening() { lsof -nP -iTCP:"$1" -sTCP:LISTEN >/dev/null 2>&1; }
restart_serve_sim() {
  launchctl kickstart -k "gui/$uid/com.ubika.serve-sim"
  for _ in $(seq 1 40); do listening 3200 && break; sleep 2; done
  sleep 4
}
# The token goes to curl in a header file, never on a command line.
api() {
  local h; h=$(mktemp); chmod 600 "$h"
  printf 'Authorization: Bearer %s\n' "$(tr -d '\r\n' <"$token_file")" >"$h"
  curl -s -m 10 -H @"$h" "$@"; local rc=$?; rm -f "$h"; return $rc
}

# 1. A booted simulator
udid=$(xcrun simctl list devices booted -j | jq -r '[.devices[][] | select(.state == "Booted")][0].udid // empty')
if [ -n "$udid" ]; then
  pass "simulator booted ($(xcrun simctl list devices booted | grep -m1 "$udid" | sed -E 's/^ +//; s/ \(.*//'))"
else
  fail "no booted simulator"
  if [ $fix = 1 ]; then
    udid=$(xcrun simctl list devices available -j | jq -r '[.devices[][] | select(.name | test("^iPhone"))][0].udid')
    xcrun simctl boot "$udid" && xcrun simctl bootstatus "$udid" -b >/dev/null && note "booted $udid"
  fi
fi

# 2. DeviceHub closed: when it is open, it takes the touch input and taps from SimView do nothing
if pgrep -f 'DeviceHub.app/Contents/MacOS/DeviceHub' >/dev/null; then
  fail "DeviceHub is open: it takes the touch input of the simulator"
  if [ $fix = 1 ]; then
    osascript -e 'tell application id "com.apple.dt.Devices" to quit' >/dev/null 2>&1; sleep 3
    restart_serve_sim; note "quit DeviceHub and restarted serve-sim"
  fi
else
  pass "DeviceHub closed"
fi

# 3. serve-sim on 127.0.0.1:3200
if running com.ubika.serve-sim && listening 3200; then
  pass "serve-sim running on 3200"
else
  fail "serve-sim not running on 3200"
  [ $fix = 1 ] && { restart_serve_sim; note "restarted serve-sim"; }
fi

# 4. The proxy on 127.0.0.1:3201, with the H.264 fix in the page
if running com.ubika.serve-sim-proxy && listening 3201 && [[ "$(api http://127.0.0.1:3201/)" == *'hardwareAcceleration: "no-preference"'* ]]; then
  pass "proxy running on 3201, with the H.264 fix"
else
  fail "proxy not running on 3201, or the page has no H.264 fix"
  if [ $fix = 1 ]; then
    if launchctl print "gui/$uid/com.ubika.serve-sim-proxy" >/dev/null 2>&1; then
      launchctl kickstart -k "gui/$uid/com.ubika.serve-sim-proxy"; note "restarted the proxy"
    elif [ -f "$HOME/Library/LaunchAgents/com.ubika.serve-sim-proxy.plist" ]; then
      launchctl bootstrap "gui/$uid" "$HOME/Library/LaunchAgents/com.ubika.serve-sim-proxy.plist"; note "loaded the proxy"
    else
      "$(dirname "$0")/install.sh" >/dev/null; note "installed the chain (install.sh)"
    fi
    sleep 2
  fi
fi

# 5. Tailscale Serve :8443 -> the proxy
if tailscale serve status 2>/dev/null | grep -A1 ':8443' | grep -q '127.0.0.1:3201'; then
  pass "tailscale serve :8443 -> 3201"
else
  fail "tailscale serve :8443 does not go to the proxy (3201)"
  [ $fix = 1 ] && { timeout 20 tailscale serve --bg --https=8443 http://127.0.0.1:3201 >/dev/null; note "pointed :8443 at 3201"; }
fi

# 6. What serve-sim says: input not taken, and which stream the viewer uses
diag=$(api http://127.0.0.1:3200/api/diagnostics 2>/dev/null)
if [ -n "$diag" ]; then
  if [ "$(jq -r '.devices[0].device_hub_input_shadowed // false' <<<"$diag")" = true ]; then
    fail "serve-sim says the touch input is taken (device_hub_input_shadowed)"
    [ $fix = 1 ] && { restart_serve_sim; note "restarted serve-sim"; }
  else
    pass "touch input free"
  fi
  read -r avcc mjpeg < <(jq -r '.sessions[0].streams | "\(.avcc.open // 0) \(.mjpeg.open // 0)"' <<<"$diag")
  note "viewers: H.264 ${avcc:-0}, MJPEG ${mjpeg:-0} (a viewer on MJPEG only flickers: reload SimView)"
fi

exit $failed
