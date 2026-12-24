-- eva's password marks in Material: each typed letter a shape of its own,
-- which springs up out of a disc as it is typed and sinks back into one.
local shapes = require("lib.theme.shapes")

local MARKS = { "cookie9", "pentagon", "soft_burst", "cookie4", "sunny", "triangle", "flower", "oval" }

return function(S, theme)
  local spatial = theme.motion.spring
  function S.AuthForm.dot()
    return function(i, s)
      local name = MARKS[(i - 1) % #MARKS + 1]
      return shapes.Shape { anchors = { fill = true }, color = function() return theme.P().accent_fill end,
        shape = function() return s.on() and name or "circle" end,
        scale = function() return s.on() and 1 or 0.2 end, rotation = function() return s.on() and 0 or -60 end,
        behavior = { morph_progress = spatial, scale = spatial, rotation = spatial } }
    end
  end
end
