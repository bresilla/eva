-- eva's dress over Material's shell archetypes (the notification history's
-- slots are themes/desk/history_dress.lua's): a quick tile is a pill
-- while off and a rounded rectangle while on, its corners morphing on the
-- fast spring as it is pressed and on the spatial one as its state
-- changes; its chevron sits on a round wash under the pointer.
local ui = require("morf.ui")

return function(S, _, draw)
  local face = require("themes.desk.quick_face")

  S.QuickTile = function(t, spec, node)
    local theme = require("theme")
    local C = theme.color
    local h = spec.height or 56
    local LIT, OFF = math.max(8, math.floor(h * 0.28)), h / 2
    local function on() return t.active == true end
    local function down() return t.down == true end
    local ground = draw.surface { id = spec.id and spec.id .. "-shape", anchors = { fill = true }, size = "full",
      radius = OFF, control = node, t = t, focus = true, fill_motion = theme.spring.effects,
      fill = function()
        local base, ink = C.surfaceContainerHighest, C.onSurface
        if on() then base, ink = C.primary, C.onPrimary end
        if down() then return base:mix(ink, 0.12) end
        if t.hovered then return base:mix(ink, 0.08) end
        return base
      end }
    -- (Claims of one class go in byte order: the press first.)
    ui.claims(draw.surface_of(ground).layers.plate, {
      a_pressed = { when = down, motion = theme.spring.fast,
        set = { radius = function() return on() and math.floor(LIT * 0.6) or math.floor(OFF * 0.6) end } },
      b_lit = { when = on, motion = theme.spring.spatial, set = { radius = LIT } },
      rest = { motion = theme.spring.spatial, set = { radius = OFF } },
    })
    local fg = face.ink(t)
    local chevron = ui.Item { anchors = { right = true, top = true, bottom = true, top_margin = 8, bottom_margin = 8,
        right_margin = 8 }, width = (spec.detail_width or 40) - 8, visible = function() return t.has_detail end,
      draw.surface { anchors = { fill = true }, size = "full", radius = 10,
        fill_motion = { duration = theme.duration.small, easing = theme.ease.standard },
        fill = function() return fg():alpha(t.detail_hovered and 0.12 or 0) end },
      require("kit").icon("chevron_right", 22, fg, { anchors = { center_in = true } }) }
    local icon, label = face.slots(t, spec)
    return { background = ground, indicator = ui.Item {}, icon = icon, label = label, detail = chevron,
      content = ui.Item { anchors = { fill = true } } }
  end

  S.Notification = require("themes.desk.notification_ground")(draw)
  S.NotificationList = require("themes.desk.history_dress")(draw)

  -- An on-screen display's faces and ground are eva's own (the levels view
  -- carries them, the frame's field grounds them): its slots stay empty.
  local function none() return ui.Item {} end
  S.Osd = { background = none, icon = none, track = none, fill = none, value_label = none,
    content = function() return ui.Item { anchors = { fill = true } } end }
end
