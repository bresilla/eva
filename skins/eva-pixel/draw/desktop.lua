-- eva's dress over Pixel's shell drawings: a quick tile floods with the
-- accent from its start as it is turned on, its chevron on a stepped plate
-- under the pointer; the frame is the ground alone, joined to nothing; the
-- launcher, the overview's desks, the switcher and the bar are Material's
-- layouts in Pixel's corners.
local ui = require("morf.ui")

local function round(r) return math.min(r, 8) end

return function(S, theme, draw)
  local P = theme.P
  local face = require("themes.desk.quick_face")

  local LOOK = { round = round, ring = function(C) return C.primary end, instrument = false }
  for _, part in ipairs { "launcher", "desks", "switcher" } do
    require("skins.eva-material.draw." .. part)(S, theme, draw, LOOK)
  end
  require("skins.eva-material.draw.bar")(S, theme, draw, { round = round, motion = { duration = 140 },
    border = function(hovered)
      return { width = 1, color = function() return P().line:alpha(hovered() and 1 or 0) end }
    end })
  require("skins.eva-material.draw.rail")(S, theme, draw, "skins.eva-pixel.views.rail")

  S.QuickTile = function(t, spec, node)
    local function on() return t.active == true end
    local ground = draw.surface { id = spec.id and spec.id .. "-shape", anchors = { fill = true }, size = "medium",
      control = node, t = t, focus = true, fill_motion = draw.quick(),
      fill = function()
        local p = P()
        local base = p.surface_top
        return t.down and base:mix(p.ink, 0.12) or t.hovered and base:mix(p.ink, 0.06) or base
      end,
      border = { width = 1, color = function() local p = P() return on() and p.accent_fill or t.hovered and p.line_strong or p.line end },
      draw.pixel_lit({ anchors = { fill = true } }, "medium", on) }
    local fg = face.ink(t)
    local chevron = ui.Item { anchors = { right = true, top = true, bottom = true, top_margin = 8, bottom_margin = 8,
        right_margin = 8 }, width = (spec.detail_width or 40) - 8, visible = function() return t.has_detail end,
      draw.surface { anchors = { fill = true }, size = "small", fill_motion = draw.quick(),
        fill = function() return fg():alpha(t.detail_hovered and 0.14 or 0) end },
      require("kit").icon("chevron_right", 22, fg, { anchors = { center_in = true } }) }
    local icon, label = face.slots(t, spec)
    return { background = ground, indicator = ui.Item {}, icon = icon, label = label, detail = chevron,
      badge = draw.motion.feedback(t, {}), content = ui.Item { anchors = { fill = true } } }
  end

  S.Panel.frame = function(_, spec, node)
    return draw.frame(spec, { fill = function() return P().surface end, size = "none", edge = "smooth",
      seam = { profile = "quadratic", blend = 0 } }, node)
  end

  S.Notification = require("themes.desk.notification_ground")(draw)
  S.NotificationList = require("themes.desk.history_dress")(draw)
  local function none() return ui.Item {} end
  S.Osd = { background = none, icon = none, track = none, fill = none, value_label = none,
    content = function() return ui.Item { anchors = { fill = true } } end }
end
