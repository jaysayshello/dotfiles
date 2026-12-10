---
name: sim-view
description: "Start, repair or open SimView: the iOS Simulator on vikram-mac, shown on jay-omarchy in the ubika-sim window (serve-sim through Tailscale). Use when the user says 'launch SimView', 'open the simulator', 'serve sim', 'simulator preview', or when the SimView window is closed, black, shows 'No simulator', does not take taps, or flickers."
---

# SimView

SimView shows the iOS Simulator of the Mac (vikram-mac, SSH host `ubika-ios`) on Jay's Linux machine (jay-omarchy). The user can see and tap the app from there.

```
simulator -> serve-sim 127.0.0.1:3200 -> proxy 127.0.0.1:3201 -> tailscale serve :8443 -> ubika-sim (jay-omarchy)
```

| Part | Where | Kept on by |
|---|---|---|
| serve-sim | Mac, `127.0.0.1:3200` | LaunchAgent `com.ubika.serve-sim` |
| Proxy | Mac, `127.0.0.1:3201`, `~/.local/share/serve-sim/proxy.mjs` | LaunchAgent `com.ubika.serve-sim-proxy` |
| Tailscale Serve | Mac, `https://vikams-macbook-air.tail03ff27.ts.net:8443` | `tailscale serve --bg` (kept after a restart) |
| ubika-sim | jay-omarchy, `~/.local/bin/ubika-sim` | a Chrome app window, title "Simulator - iPhone …" |

## Steps

Do these steps in this order. Stop when the user can see and tap the app.

1. Check the chain on the Mac:

   ```
   ~/.omp/agent/skills/sim-view/scripts/check.sh
   ```

   From jay-omarchy: `ssh ubika-ios '~/.omp/agent/skills/sim-view/scripts/check.sh'`.
2. If a line shows FAIL, run the same script with `--fix`. Then run it again without `--fix`.
3. If the LaunchAgents are not installed (a new Mac, or the files are gone), run `scripts/install.sh` on the Mac.
4. Open the window on jay-omarchy: `scripts/open.sh`. It closes the old window first.
5. Make sure that the window works. Take a screenshot of the window on jay-omarchy with `grim`, and examine it. The top bar must show `iPhone … · live`.

## Known problems

| Sign | Cause | Repair |
|---|---|---|
| The window is closed | The user closed it | `scripts/open.sh` |
| `ubika-sim: serve-sim answered HTTP 502` | serve-sim or the proxy stopped | `check.sh --fix` |
| "No simulator", or a black phone | No booted simulator | `check.sh --fix` boots one |
| Taps do nothing | DeviceHub is open and takes the touch input (`device_hub_input_shadowed`) | `check.sh --fix` quits DeviceHub and restarts serve-sim |
| The picture flickers when the screen changes | The page uses MJPEG: Chrome on jay-omarchy has no hardware H.264 decoder, and serve-sim asks for `prefer-hardware` | The proxy changes it to `no-preference`. `check.sh` shows the viewers on each stream; reload SimView if a viewer is on MJPEG |
| "host actions are only available to loopback clients" in the tools panel | Normal for a viewer on the tailnet | No repair |

## Rules

- Do not open DeviceHub or `Simulator.app`. Xcode 27 has no `Simulator.app`, and DeviceHub takes the touch input. Use `xcrun simctl` to boot, install and launch.
- Do not print, log or put the token in a command line. It is in `~/.config/serve-sim/preview-token` on the Mac. The scripts give it to curl in a header file.
- Do not use port 8443 or 3200 to 3201 for a different service: ubika-sim needs them.
- Do not stop serve-sim while the user taps the app, except to repair it.
- To give the touch input to a test from the Mac, tap through the tailnet URL (a non-loopback client), as SimView does.
