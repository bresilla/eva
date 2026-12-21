-- eva's dress over Tsugumori's shell archetypes (the notification history's
-- slots are themes/desk/history_dress.lua's, ringed): a quick tile is a square
-- plate that keeps its corners. A press sinks it a step on the press
-- spring; turned on, a wash of the accent runs out from the left edge on
-- the fast spring and the accent edge and registration marks register. Its
-- chevron sits in a hairline square that lights under the pointer.
local ui = require("morf.ui")

return function(S, _, draw)
  local face = require("themes.desk.quick_face")

  -- Registration marks on the top-left and bottom-right corners.
  local function marks(kit, l, color, opacity)
    local d = kit.mark_path(l)
    local function corner(anchors, rotation)
      return ui.Path { anchors = anchors, width = l, height = l, view_box = { 0, 0, l, l }, d = d,
        rotation = rotation, fill_color = color }
    end
    return ui.Item { anchors = { fill = true }, opacity = opacity,
      corner({ left = true, top = true }, 0), corner({ right = true, bottom = true }, 180) }
  end

  -- The feedback the pointer and a press give a target (interaction.lua).
  local attach
  local function feedback(node, id)
    attach = attach or require("skins.eva-tsugumori.interaction")(require("theme"))
    return attach(node, id)
  end

  S.QuickTile = function(t, spec, node)
    local theme, kit = require("theme"), require("kit")
    feedback(node, spec.id)
    local stroke = require("skins.eva-tsugumori.strokes")
    local C = theme.color
    local function tone() return C.primary end
    local function on() return t.active == true end
    local function down() return t.down == true end
    local function lit() return on() and 1 or 0 end
    local ground = ui.Item { anchors = { fill = true },
      draw.surface { id = spec.id and spec.id .. "-shape", anchors = { fill = true }, radius = 0, control = node,
        t = t, focus = true, fill = function() return C.surfaceContainerHigh end,
        border = { width = 1, color = function()
          if on() then return tone():alpha(.6) end
          return t.hovered and stroke(C, "hover") or stroke(C, "idle")
        end },
        translate_x = function() return down() and 2 or 0 end,
        translate_y = function() return down() and 2 or 0 end,
        behavior = { stroke_color = theme.spring.effects, translate_x = theme.spring.press,
          translate_y = theme.spring.press } },
      draw.flat { id = spec.id and spec.id .. "-shape-wash", anchors = { left = true, top = true, bottom = true },
        width = function() return on() and (node.layout_width or 0) or 0 end,
        color = function() return tone():alpha(.16) end, behavior = { width = theme.spring.fast } },
      draw.flat { anchors = { fill = true, margins = 3 }, color = function() return tone():alpha(.14) end,
        opacity = function() return down() and 1 or 0 end, behavior = { opacity = theme.spring.effects } },
      draw.flat { width = 3, anchors = { top = true, bottom = true, left = true }, color = tone, opacity = lit,
        behavior = { opacity = theme.spring.effects } },
      marks(kit, 8, tone, lit) }
    local fg = face.ink(t)
    local chevron = ui.Item { anchors = { right = true, top = true, bottom = true, top_margin = 8, bottom_margin = 8,
        right_margin = 8 }, width = (spec.detail_width or 40) - 8, visible = function() return t.has_detail end,
      draw.surface { anchors = { fill = true }, radius = 0,
        fill = function() return fg():alpha(t.detail_hovered and 0.12 or 0) end,
        border = { width = 1, color = function()
          return t.detail_hovered and stroke(C, "focus") or stroke(C, "idle")
        end },
        behavior = { stroke_color = { duration = 140 } } },
      kit.icon("chevron_right", 22, fg, { anchors = { center_in = true } }) }
    local icon, label = face.slots(t, spec)
    return { background = ground, indicator = ui.Item {}, icon = icon, label = label, detail = chevron,
      content = ui.Item { anchors = { fill = true } } }
  end

  -- A notification card carries the acquire cue's marks over its ground;
  -- a row of the history does not.
  S.Notification = require("themes.desk.notification_ground")(draw)
  local ground = S.Notification.background
  S.Notification.background = function(t, spec, node)
    local made = ground(t, spec, node)
    if spec.ground then return made end
    feedback(node, spec.id)
    if spec.id then require("skins.eva-tsugumori.notification_acquire").mark(node, spec.id) end
    return made
  end
  S.NotificationList = require("themes.desk.history_dress")(draw, { chrome = true })

  -- An on-screen display's faces and ground are eva's own (the levels view
  -- carries them, the frame's field grounds them): its slots stay empty.
  local function none() return ui.Item {} end
  S.Osd = { background = none, icon = none, track = none, fill = none, value_label = none,
    content = function() return ui.Item { anchors = { fill = true } } end }
end
