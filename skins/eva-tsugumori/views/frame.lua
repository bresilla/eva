-- The Tsugumori desktop frame: the skin's square opening ruled along its
-- lip, the side rulers paced by the workspace rail, the rail's lip
-- swelling the frame. The rail and level pills sit in the side bands.
local theme = require("theme")
local V = {}

function V.insets(bar)
  bar = bar or { left = 0, top = 0, right = 0, bottom = 0 }
  return { left = theme.LEFT + bar.left, top = theme.BORDER + bar.top,
    right = theme.BORDER + bar.right, bottom = theme.BORDER + bar.bottom }
end

local PITCH = 8

--- The skin's ruler `own` with its sides paced by the rail: a tick every
--- PITCH px from half a gap above the first workspace, a long one between
--- every three workspaces.
function V.ruler(own)
  return function(edge, from, to)
    if edge ~= "left" and edge ~= "right" then return own(edge, from, to) end
    local rail = require("rail").geometry()
    local _, y = require("bar").desk()
    local origin = y + rail.top - rail.gap / 2
    local every = 3 * (rail.item + rail.gap) / PITCH
    local out = {}
    for k = math.ceil((from - origin) / PITCH), math.floor((to - origin) / PITCH) do
      local major = k % every == 0
      out[#out + 1] = { at = origin + k * PITCH, length = major and 5 or 2, major = major }
    end
    return out
  end
end

function V.build(model)
  local rail = require("skins.eva-tsugumori.views.rail")
  return require("themes.frame_host")(model, V.insets(), { rounding = require("kit").round(25),
    shapes = rail.extra_shapes })
end
return V
