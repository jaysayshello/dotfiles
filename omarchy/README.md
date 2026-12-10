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

## omp

- Install omp first: `omarchy pkg add oh-my-pi`. The pacman package keeps it updated through `omarchy update`, so Linux has no copy of the macOS hourly `omp update` LaunchAgent.
- `dotfiles/omp/config.yml` is gitignored because it can name work skills. On the first run, `install.sh` creates it from your existing `~/.omp/agent/config.yml`, or from `config.yml.example` if you don't have one.
- These are not tracked: auth, `mcp.json` (MCP servers and their headers), sessions, memory, and skills outside `dotfiles/omp/skills`. Set these up again on each machine.
- Some skills use the macOS `pbcopy` command. On Omarchy that command is `wl-copy`.
