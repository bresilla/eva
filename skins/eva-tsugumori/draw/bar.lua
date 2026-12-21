-- eva's bar in Tsugumori: Material's (skins/eva-material/draw/bar.lua) with
-- square plates, each outlined in the accent's hairline, brighter under the
-- pointer, and given Tsugumori's press feedback.
local material = require("skins.eva-material.draw.bar")
local stroke = require("skins.eva-tsugumori.strokes")

return function(S, theme, draw)
  local feedback
  material(S, theme, draw, {
    round = function() return 0 end,
    border = function(hovered)
      return { width = 1, color = function() return stroke(require("theme").color, hovered() and "focus" or "idle") end }
    end,
    feedback = function(area)
      feedback = feedback or require("skins.eva-tsugumori.interaction")(require("theme"))
      feedback(area)
    end,
  })
end
