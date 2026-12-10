-- Keep only your personal keybinding overrides here. Add new bindings with
-- o.bind or replace defaults with o.rebind.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable only the preinstalled app/webapp bindings, set this in the same
-- place in ~/.config/hypr/hyprland.lua:
--   omarchy_preinstalled_bindings = false

-- Add a new binding. xdg-terminal-exec opens the default terminal.
-- o.bind("SUPER + SHIFT + R", "SSH", "xdg-terminal-exec -e ssh your-server")

-- Change an existing binding. o.rebind takes the same arguments as o.bind.
-- This example replaces the default file manager with Flea.
-- o.rebind("SUPER + SHIFT + F", "File manager", { launch = "flea" })

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { panel = "omarchy.emojis" })

-- SUPER + W closes the tab, or the window when it has no tabs, like Cmd+W on macOS
-- (was: Close window; SUPER + Q still closes the whole window).
-- Tabbed apps get their own close-tab key and close the window themselves on the
-- last tab: Ctrl+W in browsers, Ctrl+Shift+W in tabbed terminals and the Herdr
-- desktop app (herdr/omarchy/herdr-app/keys.json). Anything else
-- (foot, other apps without tabs) has its window closed.
-- Same down/up key sending as Omarchy's universal copy/paste (default/hypr/bindings/clipboard.lua).
local function send_key(mods, key)
  hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "down" }))
  hl.timer(function()
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = key, state = "up" }))
  end, { timeout = 50, type = "oneshot" })
end

-- Plain substrings of the lowercased window class.
local tabbed_browsers = { "chrome", "chromium", "brave", "microsoft-edge", "vivaldi", "helium", "firefox", "librewolf", "zen" }
local tabbed_terminals = { "ghostty", "kitty", "wezterm", "herdr-app" }

local function class_matches(class, names)
  for _, name in ipairs(names) do
    if class:find(name, 1, true) then return true end
  end
  return false
end

o.rebind("SUPER + W", "Close tab or window", function()
  local window = hl.get_active_window()
  if not window then return end
  local class = (window.class or ""):lower()
  if class_matches(class, tabbed_browsers) then
    send_key("CTRL", "W")
  elseif class_matches(class, tabbed_terminals) then
    send_key("CTRL SHIFT", "W")
  else
    hl.dispatch(hl.dsp.window.close())
  end
end)

-- SUPER + D opens the workspace overview, like Mission Control (shell plugin jay.overview).
o.bind("SUPER + D", "Workspace overview", { panel = "jay.overview" })

-- SUPER + Q / E move to the previous / next workspace on this monitor
-- (SUPER + Q was: Close window; SUPER + W now closes windows, tab first).
o.rebind("SUPER + Q", "Previous workspace", hl.dsp.focus({ workspace = "m-1" }))
o.bind("SUPER + E", "Next workspace", hl.dsp.focus({ workspace = "m+1" }))

-- SUPER + T opens a new tab, like Cmd+T on macOS: Ctrl+T in the browser, Ctrl+Shift+T in
-- tabbed terminals and the Herdr desktop app. Elsewhere it does nothing (was: Toggle window floating/tiling; floating is
-- SUPER + SHIFT + E, the yabai float-and-center bind).
o.rebind("SUPER + T", "New tab", function()
  local window = hl.get_active_window()
  if not window then return end
  local class = (window.class or ""):lower()
  if class_matches(class, tabbed_browsers) then
    send_key("CTRL", "T")
  elseif class_matches(class, tabbed_terminals) then
    send_key("CTRL SHIFT", "T")
  end
end)

-- SUPER + N opens a new browser window (the default browser, Chrome), from any app but the
-- Herdr desktop app, where it makes a new space as Cmd+N does on the Mac (Ctrl+Shift+N).
o.bind("SUPER + N", "New browser window", function()
  local window = hl.get_active_window()
  if window and window.class == "herdr-app" then
    send_key("CTRL SHIFT", "N")
  else
    hl.dispatch(hl.dsp.exec_cmd("omarchy-launch-browser --new-window"))
  end
end)

-- SUPER + SHIFT + R reloads the page without the cache, like Cmd+Shift+R on macOS: Ctrl+Shift+R
-- in the browser. Elsewhere it does nothing.
o.bind("SUPER + SHIFT + R", "Reload page without cache", function()
  local window = hl.get_active_window()
  if not window then return end
  if class_matches((window.class or ""):lower(), tabbed_browsers) then
    send_key("CTRL SHIFT", "R")
  end
end)

-- SUPER + SHIFT + 3 snips a region (was: Move window to workspace 3). code:12 is the 3 key.
o.rebind("SUPER + SHIFT + code:12", "Screenshot region", "omarchy-capture-screenshot region")
-- Not needed: SUPER + SHIFT + 4 (move window to workspace 4) and
-- SUPER + SHIFT + ALT + 3 / 4 (move window silently to workspace 3 / 4). code:13 is the 4 key.
hl.unbind("SUPER + SHIFT + code:13")
hl.unbind("SUPER + SHIFT + ALT + code:12")
hl.unbind("SUPER + SHIFT + ALT + code:13")

-- CTRL + SHIFT + H / L send the active window to the workspace on the left / right of this
-- monitor, like CTRL + SHIFT + ALT + Z / C. Hyprland takes these keys first, so the Herdr
-- desktop app no longer gets ctrl-shift-h (t3-chrome.bars) or ctrl-shift-l (layout.switch).
o.bind("CTRL + SHIFT + H", "Send window to previous workspace", hl.dsp.window.move({ workspace = "m-1" }))
o.bind("CTRL + SHIFT + L", "Send window to next workspace", hl.dsp.window.move({ workspace = "m+1" }))

-- ALT + SPACE is push-to-talk, not Omarchy's dictation toggle. omarchy-dictation sends it to the
-- default backend (Superwhisper). o.bind_hold stops on release even when Alt comes up first.
-- Superwhisper's own hold and toggle shortcuts are off, so only this binding records.
hl.unbind("ALT + SPACE")
o.bind_hold("ALT + SPACE", "Start dictation (push-to-talk)", "omarchy-dictation start",
  "Stop dictation (push-to-talk)", "omarchy-dictation stop")

-- Discord opens again on the workspace it was last on (hypr/apps.lua).
require("hypr.apps")
