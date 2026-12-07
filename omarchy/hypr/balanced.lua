-- "balanced": a tiling layout that keeps every window the same size, like
-- yabai's auto_balance. The area is split along its longer side, the first
-- part taking floor(n/2) of the n windows and a matching share of the space,
-- then each part is split the same way. Three windows on a wide screen: one on
-- the left third, two stacked on the right two thirds. Windows keep their
-- order, so new ones land at the right/bottom (yabai's window_placement
-- second_child).
--
-- Splits can be moved with the mouse (drag_start/drag_stop, bound in yabai.lua).
-- Hyprland 0.57 gives Lua layouts no resize delta (resizeTarget only
-- recalculates), so a drag follows the cursor itself and sends layout messages.
-- Moved splits stay until a window opens or closes on the workspace, or until
-- the "balance" message; then every window is the same size again, as with
-- yabai's auto_balance.

local M = {}

local MIN_RATIO, MAX_RATIO = 0.1, 0.9
-- How far from a split line a click in the gap between windows still grabs it.
local BORDER_GRAB = 20

-- [workspace id] = { count = window count, ratios = { [node path] = ratio } }
local state = {}
-- The drag in progress: { workspace, axes = { { path, vertical, ratio, from } } }
local drag = nil

local function split(box, ratio)
  if box.w >= box.h then
    local w = math.floor(box.w * ratio + 0.5)
    return { x = box.x, y = box.y, w = w, h = box.h },
           { x = box.x + w, y = box.y, w = box.w - w, h = box.h }
  end
  local h = math.floor(box.h * ratio + 0.5)
  return { x = box.x, y = box.y, w = box.w, h = h },
         { x = box.x, y = box.y + h, w = box.w, h = box.h - h }
end

-- Splits box for targets first..last. Each leaf gets on_leaf(index, box); each
-- split gets on_node({ path, box, vertical, first, mid, last, line }), parents
-- before children. A node's path is its route from the root: "", "a", "ab", ...
local function walk(first, last, box, ratios, path, on_leaf, on_node)
  local n = last - first + 1
  if n <= 0 then return end
  if n == 1 then
    on_leaf(first, box)
    return
  end
  local k = math.floor(n / 2)
  local a, b = split(box, ratios[path] or k / n)
  local vertical = box.w >= box.h
  if on_node then
    on_node({
      path = path, box = box, vertical = vertical,
      first = first, mid = first + k - 1, last = last,
      line = vertical and b.x or b.y,
    })
  end
  walk(first, first + k - 1, a, ratios, path .. "a", on_leaf, on_node)
  walk(first + k, last, b, ratios, path .. "b", on_leaf, on_node)
end

local function workspace_id(targets)
  for _, target in ipairs(targets) do
    local workspace = target.window and target.window.workspace
    if workspace and workspace.id then return workspace.id end
  end
end

-- The workspace's moved splits, dropped when its window count changes.
local function ratios_of(targets)
  local id = workspace_id(targets)
  if not id then return {} end
  local entry = state[id]
  if not entry or entry.count ~= #targets then
    entry = { count = #targets, ratios = {} }
    state[id] = entry
  end
  return entry.ratios
end

local function inside(box, x, y)
  return x >= box.x and x < box.x + box.w and y >= box.y and y < box.y + box.h
end

-- A window's real rectangle; `at` and `size` are { x, y } or { [1], [2] }.
local function window_box(window)
  local at, size = window.at, window.size
  if type(at) ~= "table" or type(size) ~= "table" then return nil end
  return { x = at.x or at[1], y = at.y or at[2], w = size.x or size[1], h = size.y or size[2] }
end

-- Whether a window of the workspace (floating ones if only_floating) is under the cursor.
local function window_under(workspace, x, y, only_floating)
  for _, window in ipairs(hl.get_workspace_windows(tostring(workspace)) or {}) do
    if window.mapped and not window.hidden and (window.floating or not only_floating) then
      local box = window_box(window)
      if box and inside(box, x, y) then return true end
    end
  end
  return false
end

local function tree(ctx, ratios)
  local leaves, nodes = {}, {}
  walk(1, #ctx.targets, ctx.area, ratios, "", function(i, box) leaves[i] = box end,
    function(node) nodes[#nodes + 1] = node end)
  return leaves, nodes
end

-- "window": the splits on the window edges nearest the cursor, as dwindle does
-- (the deepest split that has the window on the cursor's side of its line).
-- "border": the splits whose lines run through the gap under the cursor.
local function grab(ctx, mode, x, y)
  local ratios = ratios_of(ctx.targets)
  local leaves, nodes = tree(ctx, ratios)
  local picked = {}

  if mode == "window" then
    local index
    for i, box in ipairs(leaves) do
      if inside(box, x, y) then index = i end
    end
    if not index then return nil end
    local box = leaves[index]
    local right = x >= box.x + box.w / 2
    local down = y >= box.y + box.h / 2
    for _, node in ipairs(nodes) do
      if index >= node.first and index <= node.last then
        local before = index <= node.mid
        if node.vertical and before == right then picked.x = node end
        if not node.vertical and before == down then picked.y = node end
      end
    end
  else
    for _, node in ipairs(nodes) do
      local b = node.box
      if node.vertical and math.abs(x - node.line) <= BORDER_GRAB and y >= b.y and y < b.y + b.h then
        picked.x = node
      elseif not node.vertical and math.abs(y - node.line) <= BORDER_GRAB and x >= b.x and x < b.x + b.w then
        picked.y = node
      end
    end
  end

  local axes = {}
  for _, node in pairs(picked) do
    local size = node.vertical and node.box.w or node.box.h
    local k = math.floor((node.last - node.first + 1) / 2)
    axes[#axes + 1] = {
      path = node.path,
      vertical = node.vertical,
      ratio = ratios[node.path] or k / (node.last - node.first + 1),
      from = node.vertical and x or y,
    }
    if size <= 0 then return nil end
  end
  if #axes == 0 then return nil end
  return { workspace = workspace_id(ctx.targets), axes = axes }
end

local function follow(ctx, x, y)
  if not drag or workspace_id(ctx.targets) ~= drag.workspace then return end
  local ratios = ratios_of(ctx.targets)
  local _, nodes = tree(ctx, ratios)
  for _, axis in ipairs(drag.axes) do
    for _, node in ipairs(nodes) do
      if node.path == axis.path and node.vertical == axis.vertical then
        local size = node.vertical and node.box.w or node.box.h
        local moved = ((node.vertical and x or y) - axis.from) / size
        ratios[axis.path] = math.max(MIN_RATIO, math.min(MAX_RATIO, axis.ratio + moved))
      end
    end
  end
end

hl.layout.register("balanced", {
  recalculate = function(ctx)
    local targets = ctx.targets
    walk(1, #targets, ctx.area, ratios_of(targets), "", function(i, box) targets[i]:place(box) end)
  end,

  -- "drag:window" / "drag:border" grab splits at the cursor, "drag:move" moves
  -- them to it, "drag:end" lets go, "balance" makes every window the same size.
  layout_msg = function(ctx, msg)
    if msg == "balance" then
      local id = workspace_id(ctx.targets)
      if id then state[id] = nil end
      return
    end
    local cursor = hl.get_cursor_pos()
    if msg == "drag:end" or not cursor then
      drag = nil
      return
    end
    local x, y = cursor.x, cursor.y
    if msg == "drag:move" then
      follow(ctx, x, y)
      return
    end
    local mode = msg:match("^drag:(%a+)$")
    if mode ~= "window" and mode ~= "border" then return false end
    drag = nil
    local id = workspace_id(ctx.targets)
    if not id or not inside(ctx.area, x, y) then return end
    -- A floating window under the cursor is Hyprland's own resize; a window at
    -- all means the click was not in a gap.
    if window_under(id, x, y, mode == "window") then return end
    drag = grab(ctx, mode, x, y)
  end,
})

local last_x, last_y
-- About 60 moves a second while a drag is on; a still cursor sends nothing.
local ticker = hl.timer(function()
  local workspace = hl.get_active_workspace()
  local cursor = hl.get_cursor_pos()
  if not drag or not cursor or not workspace or workspace.tiled_layout ~= "lua:balanced" then
    M.drag_stop()
    return
  end
  if cursor.x == last_x and cursor.y == last_y then return end
  last_x, last_y = cursor.x, cursor.y
  hl.dispatch(hl.dsp.layout("drag:move"))
end, { timeout = 16, type = "repeat" })
ticker:set_enabled(false)

-- mode: "window" (the splits beside the window under the cursor) or "border"
-- (a click in the gap between windows). Does nothing off a balanced workspace.
function M.drag_start(mode)
  local workspace = hl.get_active_workspace()
  if not workspace or workspace.tiled_layout ~= "lua:balanced" then return end
  hl.dispatch(hl.dsp.layout("drag:" .. mode))
  if drag then
    last_x, last_y = nil, nil
    ticker:set_enabled(true)
  end
end

function M.drag_stop()
  if not drag then return end
  drag = nil
  ticker:set_enabled(false)
end

return M
