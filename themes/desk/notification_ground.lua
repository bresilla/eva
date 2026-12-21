-- A notification popup's slots under eva's themes (morf's Notification):
-- its ground in the theme's corners, the container tone tinted by its kind
-- (`spec.tone`), deeper and ringed while it is strong (`spec.strong`).
-- Its parts are eva's own content; the other slots stay empty.
local ui = require("morf.ui")

return function(draw)
  local function none() return ui.Item {} end
  return {
    background = function(t, spec, node)
      local theme, L = require("theme"), require("themes.layouts.parts")
      local C = theme.color
      local tone = spec.tone or function() return C.primary end
      local strong = spec.strong or function() return false end
      return draw.surface { id = spec.id and spec.id .. "-shape", anchors = { fill = true },
        radius = L.control_round(40), control = node, t = t, focus = true,
        fill_motion = { duration = theme.duration.small },
        fill = function()
          local base = t.hovered and C.surfaceContainerHigh or C.surfaceContainer
          return base:mix(tone(), strong() and .12 or .04)
        end,
        border = { width = function() return strong() and 2 or 0 end, color = tone } }
    end,
    urgency = none, icon = none, close = none, progress = none,
    content = function() return ui.Item { anchors = { fill = true } } end,
  }
end
