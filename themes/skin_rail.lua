-- Clean workspace rail for bridged Morf skins with subtle indicator motion.
local ui = require("morf.ui")
local theme = require("theme")
local kit = require("kit")

local C = theme.color
local V = {}
local PILL_W = 4

function V.geometry(model)
  local w, h = model.desk_size()
  local scale = math.min(w, h) / 2160
  local along = model.bottom and w or h
  local track = math.floor(along * 0.45)
  local gap = math.max(3, math.floor(8 * scale + 0.5))
  local item = (track - gap * (model.count - 1)) / model.count
  return {
    w = w, h = h,
    top = (model.bottom and model.start() or 0) + math.floor((along - track) / 2),
    gap = gap, item = item,
    pill_x = math.max(1, math.floor((theme.LEFT - PILL_W) / 2)),
    bud_x = theme.LEFT + math.max(6, math.floor(12 * scale)),
  }
end

function V.build(model)
  local enabled = model.enabled
  local base = model.base
  local B = model.bottom
  local radius = math.min(PILL_W / 2, theme.BUTTON_RADIUS or 2)
  local fade_t = { duration = theme.duration.small, easing = theme.ease.standard }

  local pills = {}
  for i = 1, model.count do
    local function id() return base(model.active()) + i - 1 end
    local function at() local g = V.geometry(model) return g.top + (i - 1) * (g.item + g.gap) end
    local function item() return V.geometry(model).item end
    local pill = kit.surface {
      id = "rail-pill-" .. i,
      radius = radius,
      color = function()
        if model.active() == id() then return C.primary end
        if model.hovered and model.hovered(i) then return C.onSurface end
        return (model.occupied(id()) and C.onSurfaceVariant or C.outlineVariant):alpha(0.55)
      end,
      behavior = { color = fade_t },
    }
    if B then
      pill.x, pill.width, pill.height = at, item, PILL_W
      pill.y = function() return model.edge() - math.floor((theme.LEFT + PILL_W) / 2) end
    else
      pill.x = function() return V.geometry(model).pill_x end
      pill.width, pill.y, pill.height = PILL_W, at, item
    end
    pills[i] = pill
  end

  local root = ui.Item {
    id = "rail",
    accessible_role = "navigation",
    accessible_name = "Workspaces",
    anchors = { fill = true },
    visible = enabled,
    table.unpack(pills),
  }
  if not B then
    local leftbar = model.leftbar
    kit.ride("rail", root, leftbar.drawer,
      function() return theme.SIDE_W + theme.STRIP / 2 + theme.LEFT / 2 end)
  end
  local shape = ui.SdfShape { id = "rail-shape", shape = "box", width = 0, height = 0, opacity = 0 }
  return { node = root, shape = shape }
end

return V
