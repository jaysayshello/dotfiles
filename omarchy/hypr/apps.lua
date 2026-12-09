-- Apps that live on one workspace. Discord closes to the tray, so a click in the
-- dock opens a new window, and Hyprland puts it on the workspace in front of you.
-- This puts it back on the workspace it was last on instead, and goes there.
-- A window that is still open needs nothing: the dock already goes to it.
-- The workspaces are saved, so a Hyprland reload keeps them.

local classes = { discord = true }

local file = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/hypr/app-workspaces"
local last = {}

local function load()
  local f = io.open(file, "r")
  if not f then return end
  for line in f:lines() do
    local class, id = line:match("^(%S+)%s+(%d+)$")
    if class then last[class] = tonumber(id) end
  end
  f:close()
end

local function save()
  os.execute("mkdir -p '" .. file:match("^(.*)/") .. "'")
  local f = io.open(file, "w")
  if not f then return end
  for class, id in pairs(last) do f:write(class, " ", id, "\n") end
  f:close()
end

-- A regular workspace (not special:minimized or a scratchpad).
local function regular(workspace)
  return workspace and not workspace.special and workspace.id and workspace.id >= 1
end

local function remember(window, workspace)
  local class = window and (window.class or ""):lower()
  if not classes[class] or not regular(workspace) or last[class] == workspace.id then return end
  last[class] = workspace.id
  save()
end

load()

hl.on("window.open", function(window)
  local class = window and (window.class or ""):lower()
  if not classes[class] then return end
  local id = last[class]
  if id and regular(window.workspace) and window.workspace.id ~= id then
    hl.dispatch(hl.dsp.window.move({ workspace = tostring(id), follow = true, window = "address:" .. window.address }))
  else
    remember(window, window.workspace)
  end
end)

hl.on("window.move_to_workspace", remember)
