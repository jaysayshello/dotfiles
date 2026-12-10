-- Workspaces stay numbered 1, 2, 3... on each monitor with no gaps, like spaces on macOS:
-- when a workspace goes away, the ones after it move down a number. Two workspaces are
-- always 1 and 2, never 3 and 4. They keep their order, windows and focus.
--
-- Omarchy gives each monitor a block of ten ids (the first monitor 1-10, the next 11-20);
-- each block is closed up on its own. A guest workspace from an unplugged monitor, outside
-- the block, is left alone. Nothing moves while jay.overview holds the numbers, so cards
-- don't jump under a drag; the overview closing closes the gaps it left.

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
    for slot, id in ipairs(own) do
      local target = base + slot
      if id ~= target then
        -- A guest holds the number: stop, rather than put the rest out of order.
        if hl.get_workspace(target) then break end
        hl.dispatch(hl.dsp.workspace.change_id({ workspace = tostring(id), id = target }))
      end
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
