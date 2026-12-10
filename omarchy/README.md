# Omarchy (Linux)

Setup for an [Omarchy](https://omarchy.org/) machine: the same window-management binds as the macOS yabai/skhd setup, ported to Hyprland, plus the omp agent config.

## Install

```bash
git clone https://github.com/jaysayshello/dotfiles ~/Github/jaysayshello/dotfiles
~/Github/jaysayshello/dotfiles/omarchy/install.sh
```

The first time only, load the yabai binds by adding this line to `~/.config/hypr/hyprland.lua`, after `require("hypr.bindings")`:

```lua
require("hypr.yabai") -- yabai/skhd window management port
```

`install.sh` is safe to re-run. It uses symlinks, so edits in the repo apply right away. If a real file is already in the way, it is renamed to `<name>.bak.<timestamp>` first.

## What gets linked

| Repo path | Linked to |
|-----------|-----------|
| `omarchy/hypr/yabai.lua` | `~/.config/hypr/yabai.lua` |
| `omarchy/hypr/balanced.lua` | `~/.config/hypr/balanced.lua` |
| `omarchy/hypr/apps.lua` | `~/.config/hypr/apps.lua` |
| `omarchy/hypr/workspaces.lua` | `~/.config/hypr/workspaces.lua` (workspaces stay numbered 1, 2, 3... with no gaps) |
| `omarchy/hypr/bindings.lua` | `~/.config/hypr/bindings.lua` |
| `omarchy/hypr/scripts/*.sh` | `~/.config/hypr/scripts/` |
| `omarchy/plugins/jay.overview/` | `~/.config/omarchy/plugins/jay.overview` (enabled for you) |
| `omarchy/plugins/jay.lock/` | `~/.config/omarchy/plugins/jay.lock` (enabled for you, in place of `omarchy.lock`) |
| `omarchy/plugins/jay.dock/` | `~/.config/omarchy/plugins/jay.dock` (enabled for you, in place of `omarchy.dock`) |
| `omarchy/focus/focus-mode` | `~/.local/bin/focus-mode`, `~/.local/bin/block` and `~/.local/bin/unblock` |
| `dotfiles/omp/config.yml` | `~/.omp/agent/config.yml` |
| `dotfiles/omp/themes/*.json` | `~/.omp/agent/themes/` |
| `dotfiles/omp/extensions/*` | `~/.omp/agent/extensions/` |
| `herdr/orchestrator/.omp/extensions/herdr-reload.ts` | `~/.omp/agent/extensions/herdr-reload.ts` (`/reload` in every omp session) |
| `dotfiles/omp/skills/*/` | `~/.omp/agent/skills/` (a skill already there is left alone) |

- `yabai.lua` ports `.desktop_yabai` and `.skhdrc` (cmd → Super, alt → Alt, ctrl → Ctrl).
- `balanced.lua` is a tiling layout that keeps every window the same size, like yabai's `auto_balance on`.
- `apps.lua` opens Discord again on the workspace it was last on, and goes there. Discord closes to the tray, so the dock opens a new window, which Hyprland otherwise puts on the workspace in front of you.
- `bindings.lua` has personal extras:
  - `Ctrl + A/D` moves focus between Herdr panes first, then between windows.
  - `Super + Q/E` goes to the previous/next workspace.
  - `Super + T` opens a new browser tab and `Super + N` a new browser window.
  - `Super + W` closes the tab, or the window in apps without tabs.
  - `Super + D` opens the overview.
- `jay.overview` is a workspace overview like Mission Control. After editing it, run `omarchy restart shell`.
- `jay.lock` is a clone of Omarchy's lock screen. With stay-awake on (`Super + Ctrl + I`), the lock screen keeps the display on. With stay-awake off, it blanks the display after 5 seconds, as Omarchy does. The clone does not get Omarchy's lock screen updates; to go back, run `omarchy plugin remove jay.lock` and `omarchy plugin enable omarchy.lock`.
- `jay.dock` is a clone of Omarchy's dock. Quit in an app's menu ends the app's process (SIGTERM, then SIGKILL after 2 seconds), not only its windows. An app that runs on after its last window closes, such as Slack in the tray, stays in the dock until its process ends. A process that also shows another app's windows, such as Chrome with web apps, is not ended. The clone does not get Omarchy's dock updates; to go back, run `omarchy plugin remove jay.dock` and `omarchy plugin enable omarchy.dock`.
- `focus-mode` blocks Instagram and LinkedIn. Run `block` to turn focus mode on and `unblock` to turn it off; both ask for your password. While it is on, the sites show a splash page in the current theme's colors that says you are in focus mode. It sends the sites to `127.0.0.2` in `/etc/hosts`, where the `focus-mode-splash` service answers. HTTPS works through a local certificate authority added to Chrome's certificate database (`~/.local/share/pki/nssdb`); that authority can sign only for the blocked sites, and its key is deleted after it signs. To block more sites, edit `SITES` and `HOSTNAMES` in `focus-mode`.
- `helium/keep-sessions.json` keeps iCloud signed in after Helium closes. `install.sh` copies it to `/etc/chromium/policies/recommended/zz-jay-keep-sessions.json` (sudo asks for your password only when the file changed). It sets "Continue where you left off" in place of Omarchy's new tab page, which keeps the session cookies that iCloud uses, so Helium also opens your last tabs again. Change it in Helium's settings under On startup; the policy is only the default.

## Keybindings

Every bind on this machine: Omarchy's defaults and the binds in this repo. `omarchy/keybindings.sh` writes this table. Hyprland runs it after each config reload, so the table changes when a bind changes. Commit the table with the bind.

<!-- keybindings:start -->
| Keys | Action |
|------|--------|
| `SUPER + K` | Keybindings |
| `SUPER + SPACE` | Omarchy menu |
| `SUPER + RETURN` | Terminal |
| `SUPER + SHIFT + RETURN` | Browser |
| `SUPER + SHIFT + F` | File manager |
| `SUPER + ESCAPE` | System menu |
| `SUPER + CTRL + T` | Theme menu |
| `SUPER + SHIFT + CTRL + SPACE` | Theme menu |
| `SUPER + F` | Full screen |
| `SUPER + ALT + F` | Full width |
| `CTRL + ALT + DELETE` | Close all windows |
| `SUPER + CTRL + L` | Lock system |
| `ALT + E` | Toggle window split |
| `SUPER + J` | Toggle window split |
| `SUPER + O` | Pop window out (float & pin) |
| `SUPER + C` | Universal copy |
| `SUPER + V` | Universal paste |
| `SUPER + X` | Universal cut |
| `SUPER + CTRL + V` | Clipboard manager |
| `SUPER + CTRL + E` | Emojis |
| `SUPER + PRINT` | Color picker |
| `PRINT` | Screenshot |
| `SUPER + CTRL + ALT + C` | Screenshot |
| `SUPER + SHIFT + 3` | Screenshot region |
| `ALT + PRINT` | Screenrecording |
| `SUPER + SHIFT + CTRL + ALT + C` | Screenrecording with no audio |
| `SUPER + ALT + RETURN` | Tmux |
| `SUPER + CTRL + RETURN` | Herdr |
| `SUPER + SHIFT + ALT + B` | Browser (private) |
| `SUPER + SHIFT + B` | Browser |
| `SUPER + SHIFT + ALT + F` | File manager (cwd) |
| `SUPER + 0` | Switch to workspace 10 |
| `SUPER + 1` | Switch to workspace 1 |
| `SUPER + 2` | Switch to workspace 2 |
| `SUPER + 3` | Switch to workspace 3 |
| `SUPER + 4` | Switch to workspace 4 |
| `SUPER + 5` | Switch to workspace 5 |
| `SUPER + 6` | Switch to workspace 6 |
| `SUPER + 7` | Switch to workspace 7 |
| `SUPER + 8` | Switch to workspace 8 |
| `SUPER + 9` | Switch to workspace 9 |
| `SUPER + CTRL + TAB` | Former workspace |
| `SUPER + E` | Next workspace |
| `SUPER + Q` | Previous workspace |
| `SUPER + SHIFT + TAB` | Previous workspace |
| `SUPER + TAB` | Next workspace |
| `SUPER + SHIFT + 0` | Move window to workspace 10 |
| `SUPER + SHIFT + 1` | Move window to workspace 1 |
| `SUPER + SHIFT + 2` | Move window to workspace 2 |
| `SUPER + SHIFT + 5` | Move window to workspace 5 |
| `SUPER + SHIFT + 6` | Move window to workspace 6 |
| `SUPER + SHIFT + 7` | Move window to workspace 7 |
| `SUPER + SHIFT + 8` | Move window to workspace 8 |
| `SUPER + SHIFT + 9` | Move window to workspace 9 |
| `SUPER + SHIFT + ALT + 0` | Move window silently to workspace 10 |
| `SUPER + SHIFT + ALT + 1` | Move window silently to workspace 1 |
| `SUPER + SHIFT + ALT + 2` | Move window silently to workspace 2 |
| `SUPER + SHIFT + ALT + 5` | Move window silently to workspace 5 |
| `SUPER + SHIFT + ALT + 6` | Move window silently to workspace 6 |
| `SUPER + SHIFT + ALT + 7` | Move window silently to workspace 7 |
| `SUPER + SHIFT + ALT + 8` | Move window silently to workspace 8 |
| `SUPER + SHIFT + ALT + 9` | Move window silently to workspace 9 |
| `SHIFT + ALT + H` | Swap window west |
| `SHIFT + ALT + J` | Swap window south |
| `SHIFT + ALT + K` | Swap window north |
| `SHIFT + ALT + L` | Swap window east |
| `SUPER + SHIFT + DOWN` | Swap window down |
| `SUPER + SHIFT + LEFT` | Swap window to the left |
| `SUPER + SHIFT + RIGHT` | Swap window to the right |
| `SUPER + SHIFT + UP` | Swap window up |
| `ALT + H` | Focus window west |
| `ALT + J` | Focus window south |
| `ALT + K` | Focus window north |
| `ALT + L` | Focus window east |
| `ALT + TAB` | Focus on next window |
| `CTRL + A` | Focus pane or window west |
| `CTRL + ALT + 1` | Focus monitor 1 |
| `CTRL + ALT + 2` | Focus monitor 2 |
| `CTRL + ALT + 3` | Focus monitor 3 |
| `CTRL + ALT + C` | Focus next monitor |
| `CTRL + ALT + TAB` | Focus on next monitor |
| `CTRL + ALT + Z` | Focus previous monitor |
| `CTRL + D` | Focus pane or window east |
| `SHIFT + ALT + TAB` | Focus on previous window |
| `SHIFT + CTRL + ALT + TAB` | Focus on previous monitor |
| `SUPER + ALT + 0` | Focus workspace 10 |
| `SUPER + ALT + 1` | Focus workspace 1 |
| `SUPER + ALT + 2` | Focus workspace 2 |
| `SUPER + ALT + 3` | Focus workspace 3 |
| `SUPER + ALT + 4` | Focus workspace 4 |
| `SUPER + ALT + 5` | Focus workspace 5 |
| `SUPER + ALT + 6` | Focus workspace 6 |
| `SUPER + ALT + 7` | Focus workspace 7 |
| `SUPER + ALT + 8` | Focus workspace 8 |
| `SUPER + ALT + 9` | Focus workspace 9 |
| `SUPER + ALT + C` | Focus next workspace |
| `SUPER + ALT + X` | Focus recent workspace |
| `SUPER + ALT + Z` | Focus previous workspace |
| `SUPER + DOWN` | Focus on below window |
| `SUPER + LEFT` | Focus on left window |
| `SUPER + RIGHT` | Focus on right window |
| `SUPER + UP` | Focus on above window |
| `SUPER + LEFT MOUSE BUTTON` | Move window |
| `SUPER + RIGHT MOUSE BUTTON` | Resize window |
| `SUPER + ALT + MINUS` | Expand window left a little |
| `SUPER + CTRL + MINUS` | Expand window left a lot |
| `SUPER + MINUS` | Expand window left |
| `SUPER + SHIFT + ALT + EQUAL` | Expand window down a little |
| `SUPER + SHIFT + CTRL + EQUAL` | Expand window down a lot |
| `SUPER + SHIFT + EQUAL` | Expand window down |
| `SHIFT + CTRL + ALT + A` | Shrink window left |
| `SHIFT + CTRL + ALT + D` | Shrink window right |
| `SHIFT + CTRL + ALT + S` | Shrink window down |
| `SHIFT + CTRL + ALT + W` | Shrink window up |
| `SUPER + ALT + EQUAL` | Shrink window left a little |
| `SUPER + CTRL + EQUAL` | Shrink window left a lot |
| `SUPER + EQUAL` | Shrink window left |
| `SUPER + SHIFT + ALT + MINUS` | Shrink window up a little |
| `SUPER + SHIFT + CTRL + MINUS` | Shrink window up a lot |
| `SUPER + SHIFT + MINUS` | Shrink window up |
| `SUPER + ALT + S` | Move window to scratchpad |
| `SUPER + SHIFT + ~` | Move window to Quake console |
| `SUPER + S` | Toggle scratchpad |
| `SUPER + ~` | Toggle Quake console |
| `SUPER + ALT + COMMA` | Dismiss last notification |
| `SUPER + COMMA` | Dismiss, invoke, or focus last notification |
| `SUPER + CTRL + ALT + COMMA` | Toggle silencing notifications |
| `SUPER + CTRL + COMMA` | Control notifications with the keyboard |
| `SUPER + SHIFT + ALT + COMMA` | Open notification history |
| `SUPER + SHIFT + COMMA` | Dismiss all notifications |
| `ALT + Q` | Toggle window transparency |
| `SUPER + CTRL + I` | Toggle locking on idle |
| `ALT + Alt_R` | Start dictation (push-to-talk) |
| `ALT + Alt_R` | Stop dictation (push-to-talk) |
| `ALT + A` | Toggle padding and gaps |
| `ALT + F` | Toggle zoom fullscreen |
| `ALT + P` | Picture in picture |
| `ALT + R` | Swap split halves |
| `ALT + SPACE` | Start dictation (push-to-talk) |
| `ALT + SPACE` | Stop dictation (push-to-talk) |
| `ALT + S` | Toggle sticky (pin) |
| `CTRL + ALT + A` | Workspace layout: bsp (balanced) |
| `CTRL + ALT + D` | Workspace layout: float |
| `CTRL + ALT + H` | Insert next window west |
| `CTRL + ALT + J` | Insert next window south |
| `CTRL + ALT + K` | Insert next window north |
| `CTRL + ALT + L` | Insert next window east |
| `CTRL + H` | Move window left on workspace |
| `CTRL + L` | Move window right on workspace |
| `CTRL + SPACE` | Direct input for the terminal prefix |
| `Escape` | Superwhisper: cancel |
| `LEFT MOUSE BUTTON` | Resize balanced split (drag the gap) |
| `mouse:275` | Superwhisper: mouse |
| `mouse:275` | Superwhisper: release |
| `SHIFT + ALT + A` | Grow window left |
| `SHIFT + ALT + D` | Download Video from Web App |
| `SHIFT + ALT + D` | Grow window right |
| `SHIFT + ALT + F` | Toggle native fullscreen |
| `SHIFT + ALT + L` | Copy URL from Web App |
| `SHIFT + ALT + LEFT` | Float window: left half |
| `SHIFT + ALT + RIGHT` | Float window: right half |
| `SHIFT + ALT + S` | Grow window down |
| `SHIFT + ALT + UP` | Float window: fill screen |
| `SHIFT + ALT + W` | Grow window up |
| `SHIFT + CTRL + ALT + C` | Send window to next workspace |
| `SHIFT + CTRL + ALT + H` | Warp window west |
| `SHIFT + CTRL + ALT + J` | Warp window south |
| `SHIFT + CTRL + ALT + K` | Warp window north |
| `SHIFT + CTRL + ALT + L` | Warp window east |
| `SHIFT + CTRL + ALT + N` | Move window to new workspace |
| `SHIFT + CTRL + ALT + X` | Send window to recent workspace |
| `SHIFT + CTRL + ALT + Z` | Send window to previous workspace |
| `SHIFT + CTRL + A` | Move window left |
| `SHIFT + CTRL + D` | Move window right |
| `SHIFT + CTRL + H` | Send window to previous workspace |
| `SHIFT + CTRL + L` | Send window to next workspace |
| `SHIFT + CTRL + S` | Move window down |
| `SHIFT + CTRL + W` | Move window up |
| `SUPER + ALT + BRACKETLEFT` | Make webcam overlay smaller |
| `SUPER + ALT + BRACKETRIGHT` | Make webcam overlay larger |
| `SUPER + ALT + Home` | Save window width |
| `SUPER + ALT + L` | Toggle scrolling layout |
| `SUPER + ALT + N` | New workspace |
| `SUPER + ALT + SLASH` | Monitor scaling down |
| `SUPER + ALT + SPACE` | Apps |
| `SUPER + A` | Select all |
| `SUPER + BACKSPACE` | Toggle transparency on a window |
| `SUPER + CTRL + 1` | Bar panel 1 |
| `SUPER + CTRL + 2` | Bar panel 2 |
| `SUPER + CTRL + 3` | Bar panel 3 |
| `SUPER + CTRL + 4` | Bar panel 4 |
| `SUPER + CTRL + 5` | Bar panel 5 |
| `SUPER + CTRL + 6` | Bar panel 6 |
| `SUPER + CTRL + 7` | Bar panel 7 |
| `SUPER + CTRL + 8` | Bar panel 8 |
| `SUPER + CTRL + 9` | Bar panel 9 |
| `SUPER + CTRL + A` | Audio |
| `SUPER + CTRL + ALT + B` | Show battery remaining |
| `SUPER + CTRL + ALT + D` | Calendar |
| `SUPER + CTRL + ALT + Delete` | Toggle laptop display mirroring |
| `SUPER + CTRL + ALT + E` | World clock |
| `SUPER + CTRL + ALT + F` | Toggle full screen desktop |
| `SUPER + CTRL + ALT + R` | Show reminders |
| `SUPER + CTRL + ALT + T` | Show time |
| `SUPER + CTRL + ALT + W` | Toggle weather |
| `SUPER + CTRL + ALT + Z` | Reset zoom |
| `SUPER + CTRL + BACKSPACE` | Toggle single-window square aspect |
| `SUPER + CTRL + B` | Bluetooth |
| `SUPER + CTRL + C` | Capture menu |
| `SUPER + CTRL + D` | Display |
| `SUPER + CTRL + Delete` | Toggle laptop display |
| `SUPER + CTRL + F` | Tiled full screen |
| `SUPER + CTRL + H` | Hardware menu |
| `SUPER + CTRL + N` | Network |
| `SUPER + CTRL + O` | Toggle menu |
| `SUPER + CTRL + PERIOD` | Transcode |
| `SUPER + CTRL + P` | Power |
| `SUPER + CTRL + PRINT` | Extract text (OCR) from screenshot |
| `SUPER + CTRL + R` | Set reminder |
| `SUPER + CTRL + SPACE` | Background switcher |
| `SUPER + CTRL + S` | Share |
| `SUPER + CTRL + W` | Background switcher |
| `SUPER + CTRL + X` | Agents |
| `SUPER + CTRL + Z` | Zoom in |
| `SUPER + D` | Workspace overview |
| `SUPER + Home` | Restore window width |
| `SUPER + I` | Switch input language |
| `SUPER + L` | Toggle scrolling layout |
| `SUPER + M` | Minimize window to the dock |
| `SUPER + N` | New browser window |
| `SUPER + RIGHT MOUSE BUTTON` | Resize balanced split (drag) |
| `SUPER + SHIFT + A` | ChatGPT |
| `SUPER + SHIFT + ALT + A` | Grok |
| `SUPER + SHIFT + ALT + DOWN` | Move workspace to down monitor |
| `SUPER + SHIFT + ALT + E` | New email |
| `SUPER + SHIFT + ALT + G` | WhatsApp |
| `SUPER + SHIFT + ALT + LEFT` | Move workspace to left monitor |
| `SUPER + SHIFT + ALT + M` | Music TUI |
| `SUPER + SHIFT + ALT + RIGHT` | Move workspace to right monitor |
| `SUPER + SHIFT + ALT + UP` | Move workspace to up monitor |
| `SUPER + SHIFT + ALT + X` | X Post |
| `SUPER + SHIFT + BACKSPACE` | Toggle window gaps |
| `SUPER + SHIFT + C` | Calendar |
| `SUPER + SHIFT + CTRL + A` | Agent |
| `SUPER + SHIFT + CTRL + DOWN` | Move window to down monitor |
| `SUPER + SHIFT + CTRL + G` | Google Messages |
| `SUPER + SHIFT + CTRL + LEFT` | Move window to left monitor |
| `SUPER + SHIFT + CTRL + R` | Clear reminders |
| `SUPER + SHIFT + CTRL + RIGHT` | Move window to right monitor |
| `SUPER + SHIFT + CTRL + UP` | Move window to up monitor |
| `SUPER + SHIFT + E` | Float and center window |
| `SUPER + SHIFT + G` | Signal |
| `SUPER + SHIFT + I` | Switch input language back |
| `SUPER + SHIFT + M` | Music |
| `SUPER + SHIFT + N` | Editor |
| `SUPER + SHIFT + O` | Obsidian |
| `SUPER + SHIFT + P` | Google Photos |
| `SUPER + SHIFT + Q / XF86Calculator` | Calculator |
| `SUPER + SHIFT + R` | Reload page without cache |
| `SUPER + SHIFT + S` | Google Maps |
| `SUPER + SHIFT + SLASH` | Passwords |
| `SUPER + SHIFT + SPACE` | Toggle top bar |
| `SUPER + SHIFT + T` | Activity |
| `SUPER + SHIFT + W` | Omawrite |
| `SUPER + SHIFT + X` | X |
| `SUPER + SHIFT + Y` | YouTube |
| `SUPER + SLASH` | Monitor scaling up |
| `SUPER + T` | New tab |
| `SUPER + W` | Close tab or window |
| `SUPER + ALT + DOWN` | Move window to group on bottom |
| `SUPER + ALT + G` | Move active window out of group |
| `SUPER + ALT + LEFT` | Move window to group on left |
| `SUPER + ALT + mouse_down` | Next window in group |
| `SUPER + ALT + mouse_up` | Previous window in group |
| `SUPER + ALT + RIGHT` | Move window to group on right |
| `SUPER + ALT + TAB` | Next window in group |
| `SUPER + ALT + UP` | Move window to group on top |
| `SUPER + CTRL + LEFT` | Move grouped window focus left |
| `SUPER + CTRL + RIGHT` | Move grouped window focus right |
| `SUPER + G` | Toggle window grouping |
| `SUPER + SHIFT + ALT + TAB` | Previous window in group |
| `SUPER + mouse_down` | Scroll active workspace forward |
| `SUPER + mouse_up` | Scroll active workspace backward |
| `ALT + TAB` | Reveal active window on top |
| `SHIFT + ALT + TAB` | Reveal active window on top |
| `ALT + XF86AudioLowerVolume` | Volume down precise |
| `ALT + XF86AudioPlay` | Next track |
| `ALT + XF86AudioRaiseVolume` | Volume up precise |
| `ALT + XF86MonBrightnessDown` | Brightness down precise |
| `ALT + XF86MonBrightnessUp` | Brightness up precise |
| `CTRL + XF86MonBrightnessDown` | Keyboard brightness down |
| `CTRL + XF86MonBrightnessUp` | Keyboard brightness up |
| `SHIFT + ALT + XF86AudioPlay` | Previous track |
| `SHIFT + XF86AudioMute` | Switch audio output |
| `SHIFT + XF86AudioPause` | Switch media source |
| `SHIFT + XF86AudioPlay` | Switch media source |
| `SHIFT + XF86MonBrightnessDown` | Brightness minimum |
| `SHIFT + XF86MonBrightnessUp` | Brightness maximum |
| `XF86AudioLowerVolume` | Volume down |
| `XF86AudioMicMute` | Mute microphone |
| `XF86AudioMute` | Mute |
| `XF86AudioNext` | Next track |
| `XF86AudioPause` | Pause |
| `XF86AudioPlay` | Play |
| `XF86AudioPrev` | Previous track |
| `XF86AudioRaiseVolume` | Volume up |
| `XF86Display` | Cycle workspace layout |
| `XF86Eject` | Eject media |
| `XF86KbdBrightnessDown` | Keyboard brightness down |
| `XF86KbdBrightnessUp` | Keyboard brightness up |
| `XF86KbdLightOnOff` | Keyboard backlight cycle |
| `XF86MonBrightnessDown` | Brightness down |
| `XF86MonBrightnessUp` | Brightness up |
| `XF86PowerOff` | Power menu |
| `XF86TouchpadOff` | Disable touchpad |
| `XF86TouchpadOn` | Enable touchpad |
| `XF86TouchpadToggle` | Toggle touchpad |
| `SUPER + ALT + K` | Tmux keybindings |
| `SUPER + CTRL + K` | Herdr keybindings |
<!-- keybindings:end -->

## omp

- Install omp first: `omarchy pkg add oh-my-pi`. The pacman package keeps it updated through `omarchy update`, so Linux has no copy of the macOS hourly `omp update` LaunchAgent.
- `dotfiles/omp/config.yml` is gitignored because it can name work skills. On the first run, `install.sh` creates it from your existing `~/.omp/agent/config.yml`, or from `config.yml.example` if you don't have one.
- These are not tracked: auth, `mcp.json` (MCP servers and their headers), sessions, memory, and skills outside `dotfiles/omp/skills`. Set these up again on each machine.
- Some skills use the macOS `pbcopy` command. On Omarchy that command is `wl-copy`.
