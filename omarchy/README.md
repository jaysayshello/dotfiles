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
| `omarchy/hypr/bindings.lua` | `~/.config/hypr/bindings.lua` |
| `omarchy/hypr/scripts/*.sh` | `~/.config/hypr/scripts/` |
| `omarchy/plugins/jay.overview/` | `~/.config/omarchy/plugins/jay.overview` (enabled for you) |
| `dotfiles/omp/config.yml` | `~/.omp/agent/config.yml` |
| `dotfiles/omp/themes/*.json` | `~/.omp/agent/themes/` |
| `dotfiles/omp/extensions/*` | `~/.omp/agent/extensions/` |
| `dotfiles/omp/skills/*/` | `~/.omp/agent/skills/` (a skill already there is left alone) |

- `yabai.lua` ports `.desktop_yabai` and `.skhdrc` (cmd → Super, alt → Alt, ctrl → Ctrl).
- `balanced.lua` is a tiling layout that keeps every window the same size, like yabai's `auto_balance on`.
- `bindings.lua` has personal extras:
  - `Ctrl + A/D` moves focus between Herdr panes first, then between windows.
  - `Super + Q/E` goes to the previous/next workspace.
  - `Super + T` opens a new browser tab and `Super + N` a new browser window.
  - `Super + W` closes the tab, or the window in apps without tabs.
  - `Super + D` opens the overview.
- `jay.overview` is a workspace overview like Mission Control. After editing it, run `omarchy restart shell`.

## omp

- Install omp first: `omarchy pkg add oh-my-pi`. The pacman package keeps it updated through `omarchy update`, so Linux has no copy of the macOS hourly `omp update` LaunchAgent.
- `dotfiles/omp/config.yml` is gitignored because it can name work skills. On the first run, `install.sh` creates it from your existing `~/.omp/agent/config.yml`, or from `config.yml.example` if you don't have one.
- These are not tracked: auth, `mcp.json` (MCP servers and their headers), sessions, memory, and skills outside `dotfiles/omp/skills`. Set these up again on each machine.
- Some skills use the macOS `pbcopy` command. On Omarchy that command is `wl-copy`.
