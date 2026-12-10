-- yabai + skhd window management, ported from github.com/jaysayshello/dotfiles
-- (dotfiles/yabai/.desktop_yabai and dotfiles/skhd/.skhdrc).
--
-- Modifier mapping: cmd -> SUPER, alt -> ALT, ctrl -> CTRL. Binds the skhdrc puts on
-- ctrl + shift + alt (warp, send to space, new space, shrink) use CTRL + SHIFT + ALT here too.
-- To turn all of this off, comment out require("hypr.yabai") in ~/.config/hypr/hyprland.lua.

local win = os.getenv("HOME") .. "/.config/hypr/scripts/yabai-window.sh"

-- layout bsp + auto_balance on: the "balanced" Lua layout (hypr/balanced.lua) keeps every
-- tiled window the same size. Registered before it is named below.
local balanced = require("hypr.balanced")

------------------------------------------------------------------------------
-- yabairc
------------------------------------------------------------------------------
hl.config({
  general = {
    layout = "lua:balanced", -- layout bsp, auto_balance on
    gaps_in = 4, -- window_gap 08 (Hyprland applies gaps_in on each side, so 4 + 4)
    -- top_padding 256 / right_padding 128 / bottom_padding 64 / left_padding 128 (desktop profile)
    gaps_out = { top = 256, right = 128, bottom = 64, left = 128 },
    -- window_border off is not ported: Omarchy's border is the focus highlight.
  },

  decoration = {
    shadow = { enabled = false }, -- window_shadow off
  },

  -- For workspaces switched to Omarchy's dwindle tiling, which doesn't balance.
  dwindle = {
    force_split = 2, -- window_placement second_child
    default_split_ratio = 1.0, -- split_ratio 0.50
  },

  input = {
    follow_mouse = 2, -- focus_follows_mouse off (click to focus; scroll still reaches the hovered window)
  },

  cursor = {
    no_warps = true, -- mouse_follows_focus off
  },
})

-- mouse_modifier fn: fn can't be a modifier on Linux, so Omarchy's SUPER + drag (move)
-- and SUPER + right-drag (resize) stay as they are.
-- On balanced workspaces Hyprland can't resize a tiled window itself, so these
-- move the balanced splits too: SUPER + right-drag a window (the edges nearest
-- the cursor), or drag the gap between two windows. Both binds are
-- non-consuming: Omarchy's resize and clicks in apps still get the press.
local function drag_bind(keys, description, mode)
  hl.bind(keys, function() balanced.drag_start(mode) end, { description = description, non_consuming = true })
  hl.bind(keys, balanced.drag_stop, { release = true, transparent = true, ignore_mods = true, non_consuming = true })
end
drag_bind("SUPER + mouse:273", "Resize balanced split (drag)", "window")
drag_bind("mouse:272", "Resize balanced split (drag the gap)", "border")

------------------------------------------------------------------------------
-- skhdrc
------------------------------------------------------------------------------

-- focus window
o.bind("ALT + H", "Focus window west", hl.dsp.focus({ direction = "l" }))
o.bind("ALT + J", "Focus window south", hl.dsp.focus({ direction = "d" }))
o.bind("ALT + K", "Focus window north", hl.dsp.focus({ direction = "u" }))
o.bind("ALT + L", "Focus window east", hl.dsp.focus({ direction = "r" }))
-- Ctrl + A / D also focus west / east (takes those keys from apps: select all, EOF in shells).
-- In a Herdr window they move between Herdr panes first, then on to the next window.
local pane_or_window = os.getenv("HOME") .. "/.config/hypr/scripts/focus-pane-or-window.sh"
o.bind("CTRL + A", "Focus pane or window west", pane_or_window .. " left")
o.bind("CTRL + D", "Focus pane or window east", pane_or_window .. " right")

-- swap window
o.bind("SHIFT + ALT + H", "Swap window west", hl.dsp.window.swap({ direction = "l" }))
o.bind("SHIFT + ALT + J", "Swap window south", hl.dsp.window.swap({ direction = "d" }))
o.bind("SHIFT + ALT + K", "Swap window north", hl.dsp.window.swap({ direction = "u" }))
o.rebind("SHIFT + ALT + L", "Swap window east", hl.dsp.window.swap({ direction = "r" })) -- was: Copy URL from Web App
-- Ctrl + H / L move the window one place left / right on its workspace (a swap with the
-- neighbour). Takes those keys from apps: Backspace in terminals, the address bar in Chrome.
-- The Herdr desktop app keeps them for its own pane swap (tmux-keys.swap-left/right).
local function swap_or_send(key, direction)
  return function()
    local w = hl.get_active_window()
    if w and w.class == "herdr-app" then
      hl.dispatch(hl.dsp.send_key_state({ mods = "CTRL", key = key, state = "down" }))
      hl.timer(function()
        hl.dispatch(hl.dsp.send_key_state({ mods = "CTRL", key = key, state = "up" }))
      end, { timeout = 50, type = "oneshot" })
      return
    end
    hl.dispatch(hl.dsp.window.swap({ direction = direction }))
  end
end
o.bind("CTRL + H", "Move window left on workspace", swap_or_send("H", "l"))
o.bind("CTRL + L", "Move window right on workspace", swap_or_send("L", "r"))

-- move (warp) window
o.bind("CTRL + SHIFT + ALT + H", "Warp window west", hl.dsp.window.move({ direction = "l" }))
o.bind("CTRL + SHIFT + ALT + J", "Warp window south", hl.dsp.window.move({ direction = "d" }))
o.bind("CTRL + SHIFT + ALT + K", "Warp window north", hl.dsp.window.move({ direction = "u" }))
o.bind("CTRL + SHIFT + ALT + L", "Warp window east", hl.dsp.window.move({ direction = "r" }))

-- floating window: fill screen / left half / right half
o.bind("SHIFT + ALT + UP", "Float window: fill screen", win .. " grid 1:1:0:0:1:1")
o.bind("SHIFT + ALT + LEFT", "Float window: left half", win .. " grid 1:2:0:0:1:1")
o.bind("SHIFT + ALT + RIGHT", "Float window: right half", win .. " grid 1:2:1:0:1:1")

-- create desktop, move window and follow focus / create desktop and follow focus
o.bind("CTRL + SHIFT + ALT + N", "Move window to new workspace", hl.dsp.window.move({ workspace = "empty" }))
o.bind("SUPER + ALT + N", "New workspace", hl.dsp.focus({ workspace = "empty" }))
-- (destroy desktop, SUPER + ALT + W: Hyprland removes empty workspaces by itself, and
-- hypr/workspaces.lua closes the gap it leaves, as macOS renumbers spaces)
require("hypr.workspaces")

-- fast focus desktop
o.bind("SUPER + ALT + X", "Focus recent workspace", hl.dsp.focus({ workspace = "previous_per_monitor" }))
o.bind("SUPER + ALT + Z", "Focus previous workspace", hl.dsp.focus({ workspace = "m-1" }))
o.bind("SUPER + ALT + C", "Focus next workspace", hl.dsp.focus({ workspace = "m+1" }))
for workspace = 1, 10 do
  local key = "code:" .. tostring(workspace + 9) -- 1..9, 0
  -- SUPER + ALT + 1-5 were: Switch to group window 1-5
  o.rebind("SUPER + ALT + " .. key, "Focus workspace " .. workspace, o.workspaces.focus(workspace))
end

-- send window to desktop and follow focus
o.bind("CTRL + SHIFT + ALT + X", "Send window to recent workspace", hl.dsp.window.move({ workspace = "previous_per_monitor" }))
o.bind("CTRL + SHIFT + ALT + Z", "Send window to previous workspace", hl.dsp.window.move({ workspace = "m-1" }))
o.bind("CTRL + SHIFT + ALT + C", "Send window to next workspace", hl.dsp.window.move({ workspace = "m+1" }))

-- focus monitor (yabai's display 1-3 are Hyprland monitor ids 0-2)
o.bind("CTRL + ALT + Z", "Focus previous monitor", hl.dsp.focus({ monitor = "-1" }))
o.bind("CTRL + ALT + C", "Focus next monitor", hl.dsp.focus({ monitor = "+1" }))
for display = 1, 3 do
  o.bind("CTRL + ALT + " .. display, "Focus monitor " .. display, hl.dsp.focus({ monitor = tostring(display - 1) }))
end
-- send window to monitor (CTRL + SUPER + ...) is not ported: those keys are Omarchy's bar panels,
-- capture menu, agents and zoom. Use Omarchy's SUPER + SHIFT + CTRL + arrows instead.

-- move floating window. A tiled window can't move this way, so it gets the key instead: Herdr's
-- tab view and settle (Ctrl+Shift+A/S), a terminal's Ctrl+Shift+W.
local function move_or_send(key, x, y)
  return function()
    local w = hl.get_active_window()
    if w and w.floating then
      hl.dispatch(hl.dsp.window.move({ x = x, y = y, relative = true }))
      return
    end
    hl.dispatch(hl.dsp.send_key_state({ mods = "CTRL SHIFT", key = key, state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = "CTRL SHIFT", key = key, state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end
end
o.bind("SHIFT + CTRL + A", "Move window left", move_or_send("A", -20, 0), { repeating = true })
o.bind("SHIFT + CTRL + S", "Move window down", move_or_send("S", 0, 20), { repeating = true })
o.bind("SHIFT + CTRL + W", "Move window up", move_or_send("W", 0, -20), { repeating = true })
o.bind("SHIFT + CTRL + D", "Move window right", move_or_send("D", 20, 0), { repeating = true })

-- increase window size
o.bind("SHIFT + ALT + A", "Grow window left", hl.dsp.window.resize({ x = -50, y = 0, relative = true }), { repeating = true })
o.bind("SHIFT + ALT + S", "Grow window down", hl.dsp.window.resize({ x = 0, y = 50, relative = true }), { repeating = true })
o.bind("SHIFT + ALT + W", "Grow window up", hl.dsp.window.resize({ x = 0, y = -50, relative = true }), { repeating = true })
o.rebind("SHIFT + ALT + D", "Grow window right", hl.dsp.window.resize({ x = 50, y = 0, relative = true }), { repeating = true }) -- was: Download Video from Web App

-- decrease window size
o.bind("CTRL + SHIFT + ALT + A", "Shrink window left", hl.dsp.window.resize({ x = 50, y = 0, relative = true }), { repeating = true })
o.bind("CTRL + SHIFT + ALT + S", "Shrink window down", hl.dsp.window.resize({ x = 0, y = -50, relative = true }), { repeating = true })
o.bind("CTRL + SHIFT + ALT + W", "Shrink window up", hl.dsp.window.resize({ x = 0, y = 50, relative = true }), { repeating = true })
o.bind("CTRL + SHIFT + ALT + D", "Shrink window right", hl.dsp.window.resize({ x = -50, y = 0, relative = true }), { repeating = true })

-- set insertion point in focused container
o.bind("CTRL + ALT + H", "Insert next window west", hl.dsp.layout("preselect l"))
o.bind("CTRL + ALT + J", "Insert next window south", hl.dsp.layout("preselect d"))
o.bind("CTRL + ALT + K", "Insert next window north", hl.dsp.layout("preselect u"))
o.bind("CTRL + ALT + L", "Insert next window east", hl.dsp.layout("preselect r"))

-- rotate tree (closest dwindle has: swap the two halves of the split)
o.bind("ALT + R", "Swap split halves", hl.dsp.layout("swapsplit"))
-- (mirror tree x/y-axis has no dwindle equivalent)

-- toggle desktop offset (padding + gaps)
o.bind("ALT + A", "Toggle padding and gaps", "omarchy-hyprland-window-gaps-toggle")

-- toggle window zoom-fullscreen / native fullscreen (zoom-parent has no dwindle equivalent)
o.bind("ALT + F", "Toggle zoom fullscreen", hl.dsp.window.fullscreen({ mode = "maximized" }))
o.bind("SHIFT + ALT + F", "Toggle native fullscreen", hl.dsp.window.fullscreen({ mode = "fullscreen" }))

-- toggle window split type
o.bind("ALT + E", "Toggle window split", hl.dsp.layout("togglesplit"))

-- float / unfloat window and center on screen (desktop size 2000x1500). Tiled again, it goes
-- back to its old place on a balanced workspace (hypr/balanced.lua).
o.rebind("SUPER + SHIFT + E", "Float and center window", function() -- was: Email
  balanced.float_toggle(hl.get_active_window(), 2000, 1500)
end)

-- toggle sticky (Hyprland pins floating windows to every workspace)
o.bind("ALT + S", "Toggle sticky (pin)", hl.dsp.window.pin())

-- toggle sticky, topmost and resize to picture-in-picture size
o.bind("ALT + P", "Picture in picture", win .. " pip")

-- change layout of desktop
o.bind("CTRL + ALT + A", "Workspace layout: bsp (balanced)", os.getenv("HOME") .. "/.config/hypr/scripts/workspace-balanced.sh")
o.bind("CTRL + ALT + D", "Workspace layout: float", "omarchy-hyprland-workspace-layout-toggle floating")
-- SUPER + L toggles scrolling, where a window made wider pushes the others off the screen,
-- on and off; off is balanced (was: Cycle workspace layout through dwindle, floating and
-- scrolling, and SUPER + ALT + L back through them).
local scrolling_toggle = os.getenv("HOME") .. "/.config/hypr/scripts/workspace-scrolling-toggle.sh"
o.rebind("SUPER + L", "Toggle scrolling layout", scrolling_toggle)
o.rebind("SUPER + ALT + L", "Toggle scrolling layout", scrolling_toggle)

-- toggle window fade
o.bind("ALT + Q", "Toggle window transparency", "omarchy-hyprland-window-transparency-toggle")

-- Keep the keybindings table in the dotfiles README up to date: write it again after every
-- config load, once every bind file has loaded.
local keybindings_readme = os.getenv("HOME") .. "/.config/hypr/scripts/keybindings-readme.sh"
local function write_keybindings_readme()
  hl.exec_cmd(keybindings_readme)
end
hl.on("hyprland.start", write_keybindings_readme)
hl.on("config.reloaded", write_keybindings_readme)
