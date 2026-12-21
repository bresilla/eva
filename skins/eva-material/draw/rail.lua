-- eva's workspace rail (the Workspaces archetype drawn with `look = "rail"`,
-- `spec.rail` the rail's model): its ground, a mark a workspace and the
-- accent, as the theme's rail view draws them (`view`, Material's unless
-- another dress names its own). Other workspace indicators keep the drawing
-- that came before.
local ui = require("morf.ui")

return function(S, _, draw, view)
  view = view or "skins.eva-material.views.rail"
  S.Workspaces = S.Workspaces or {}
  local before = S.Workspaces
  local function slot(name, own)
    local prior = before[name]
    return function(t, spec, ...)
      if spec and spec.look == "rail" then return own(t, spec, ...) end
      if prior then return prior(t, spec, ...) end
    end
  end
  local function rail() return require(view) end
  local function reach(spec) return function() return draw.get(spec.item_height) end end

  S.Workspaces.background = slot("background", function(t, spec) return rail().background(t, spec, reach(spec)) end)
  S.Workspaces.indicator = slot("indicator", function(t, spec) return rail().indicator(t, spec, reach(spec)) end)
  S.Workspaces.item = slot("item", function(t, spec)
    return function(i, s) return rail().item(t, i, s, reach(spec)) end
  end)
  S.Workspaces.content = slot("content", function() return ui.Item { anchors = { fill = true } } end)
end
