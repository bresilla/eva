-- eva's overview desks (the Workspaces archetype drawn with `look = "desks"`):
-- each workspace a card in the surface's tone, the one looked at raised and
-- ringed, and the one something is dragged over ringed and grown. Other
-- workspace indicators keep the drawing that came before. `look` (from
-- another dress) gives `ring(C)`, the ring's colour, and `round(r)`.
local ui = require("morf.ui")

local MATERIAL = {
  ring = function() return require("kit").stroke("hot")() end,
  round = function(r) return r end,
}

return function(S, _, draw, look)
  look = look or MATERIAL
  S.Workspaces = S.Workspaces or {}
  local before = S.Workspaces
  local function slot(name, own)
    local prior = before[name]
    return function(t, spec, ...)
      if spec and spec.look == "desks" then return own(t, spec, ...) end
      if prior then return prior(t, spec, ...) end
    end
  end

  S.Workspaces.background = slot("background", function() return ui.Item { anchors = { fill = true } } end)
  S.Workspaces.indicator = slot("indicator", function() return ui.Item { visible = false } end)
  S.Workspaces.content = slot("content", function() return ui.Item { anchors = { fill = true } } end)
  S.Workspaces.item = slot("item", function()
    return function(_, s)
      local theme = require("theme")
      local C = theme.color
      local radius = look.round(require("themes.layouts.parts").control_round(2 * theme.space.xl) / 2)
      s.area.scale = function() return s.target() and 1.05 or 1 end
      return draw.surface { anchors = { fill = true }, radius = radius,
        fill = function() return s.current() and C.surfaceContainerHighest or C.surfaceContainer end,
        border = { width = function() return (s.target() or s.current()) and 2 or 0 end,
          color = function() return look.ring(C) end } }
    end
  end)
end
