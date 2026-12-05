-- "balanced": a tiling layout that keeps every window the same size, like
-- yabai's auto_balance. The area is split along its longer side, the first
-- part taking floor(n/2) of the n windows and a matching share of the space,
-- then each part is split the same way. Three windows on a wide screen: one on
-- the left third, two stacked on the right two thirds. Windows keep their
-- order, so new ones land at the right/bottom (yabai's window_placement
-- second_child).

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

local function tile(targets, first, last, box)
  local n = last - first + 1
  if n <= 0 then return end
  if n == 1 then
    targets[first]:place(box)
    return
  end
  local k = math.floor(n / 2)
  local a, b = split(box, k / n)
  tile(targets, first, first + k - 1, a)
  tile(targets, first + k, last, b)
end

hl.layout.register("balanced", {
  recalculate = function(ctx)
    tile(ctx.targets, 1, #ctx.targets, ctx.area)
  end,
})
