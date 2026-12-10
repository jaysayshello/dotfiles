-- Workspaces stay numbered 1, 2, 3... on each monitor with no gaps, like spaces on macOS:
-- when a workspace goes away, the ones after it move down a number. Two workspaces are
-- always 1 and 2, never 3 and 4. They keep their order, windows and focus.
--
-- Omarchy gives each monitor a block of ten ids (the first monitor 1-10, the next 11-20);
-- each block is closed up on its own. A guest workspace from an unplugged monitor, outside
-- the block, is left alone. Nothing moves while jay.overview holds the numbers, so cards
-- don't jump under a drag; the overview closing closes the gaps it left.
--
-- Omarchy saves a workspace's own layout (scrolling, floating) under its number, in
-- ~/.local/state/omarchy/workspace-layouts/<number>.lua, and Hyprland applies a layout by
-- number too. So a saved layout moves with its workspace to the new number, and a number
-- with no workspace loses its layout: a new workspace always starts on the default.

local paths = require("default.hypr.paths")

local MODES_DIR = paths.state_home .. "/omarchy/workspace-layouts"
-- The layout of a workspace with no saved one: general.layout in hypr/yabai.lua.
local DEFAULT_LAYOUT = "lua:balanced"

local function mode_file(id)
  return MODES_DIR .. "/" .. id .. ".lua"
end

-- The layout saved for a number, or nil for the default.
local function read_mode(id)
  local file = io.open(mode_file(id), "r")
  if not file then return nil end
  local text = file:read("a") or ""
  file:close()
  return text:match('mode = "([%w:_-]+)"')
end

-- Save `mode` for a number (nil: the default) and apply it, as Omarchy's layout toggle does.
local function set_mode(id, mode)
  if mode then
    local file = io.open(mode_file(id), "w")
    if file then
      file:write(string.format('o.workspace_mode({ workspace = "%d", mode = "%s" })\n', id, mode))
      file:close()
    end
  else
    os.remove(mode_file(id))
  end
  -- Floating keeps the tiled layout the number had, which may be another workspace's.
  if mode == "floating" then
    hl.workspace_rule({ workspace = tostring(id), layout = DEFAULT_LAYOUT })
  end
  o.workspace_mode({ workspace = tostring(id), mode = mode or DEFAULT_LAYOUT })
end

-- Set by jay.overview while it is open. Its layer can't tell: the shell unmaps and maps
-- the overlay again while it shows.
local held = false
local queue

-- `hyprctl dispatch 'jay_workspaces.hold(true)'` holds the numbers, false lets them close up.
jay_workspaces = {
  hold = function(on)
    return function()
      held = on == true
      if not held then queue() end
    end
  end,
}

local function compact()
  if held then return end
  for _, monitor in ipairs(hl.get_monitors() or {}) do
    local base = o.workspaces.workspace_id(monitor, 1) - 1
    local own = {}
    for _, workspace in ipairs(hl.get_workspaces() or {}) do
      local id = workspace.id
      if not workspace.special and id > base and id <= base + o.workspaces.slots
        and workspace.monitor and workspace.monitor.name == monitor.name then
        own[#own + 1] = id
      end
    end
    table.sort(own)
    local modes = {}
    for _, id in ipairs(own) do modes[id] = read_mode(id) end
    for slot, id in ipairs(own) do
      local target = base + slot
      if id ~= target then
        -- A guest holds the number: stop, rather than put the rest out of order.
        if hl.get_workspace(target) then break end
        hl.dispatch(hl.dsp.workspace.change_id({ workspace = tostring(id), id = target }))
        if modes[id] ~= read_mode(target) then set_mode(target, modes[id]) end
      end
    end
    for id = base + 1, base + o.workspaces.slots do
      if not hl.get_workspace(id) and read_mode(id) then set_mode(id, nil) end
    end
  end
end

-- Workspaces are created and removed from inside Hyprland's own bookkeeping, so close
-- the gaps once that returns, at most once per turn.
local queued = false
queue = function()
  if queued then return end
  queued = true
  hl.timer(function()
    queued = false
    compact()
  end, { type = "oneshot", timeout = 1 })
end

hl.on("workspace.removed", queue)
hl.on("workspace.created", queue)
hl.on("hyprland.start", queue)
hl.on("config.reloaded", queue)
