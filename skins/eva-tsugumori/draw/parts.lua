-- eva's lock and greeter parts under Tsugumori (skins.eva-material.draw.parts,
-- square): each press washed in the accent with a hairline, lit in it, the
-- skin's feedback over it; a face a bevelled plate with an accent stroke on
-- two corners.
local ui = require("morf.ui")
local has = require("lib.kit.archetypes.press").has
local unicase = require("lib.util.unicase")
local G = require("skins.eva-material.glyph")(require("skins.eva-tsugumori.tokens"))

local BEVEL = "M14 0 H100 V86 L86 100 H0 V14 Z"
local LOOK = { tokens = "skins.eva-tsugumori.tokens", square = true, feedback = true,
  wash = .07, edge = .10, chip_wash = .08, chip_edge = .18 }

return function(S, theme, draw)
  require("skins.eva-material.draw.parts")(S, theme, draw, LOOK)
  local P = theme.P
  local function get(v) if type(v) == "function" then return v() end return v end

  local avatar = S.avatar
  function S.avatar(spec, ...)
    if not has(spec, "auth") then return avatar(spec, ...) end
    local size = get(spec.size) or 52
    local image = get(spec.custom_image)
    if image == "" then image = nil end
    return ui.Item { id = spec.id, width = size, height = size,
      ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = BEVEL,
        fill_color = function() return P().accent_soft end },
      image and ui.Image { x = 4, y = 4, width = size - 8, height = size - 8, source = image,
        fill_mode = "preserve_aspect_crop",
        mask = ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = BEVEL, fill_color = "#ffffff" } }
      or G.text { anchors = { center_in = true }, font_weight = 400, font_size = math.floor(size * .42),
        color = function() return P().accent_soft_ink end,
        text = function()
          if get(spec.show_initials) == false then return "" end
          return unicase.upper(unicase.first(tostring(get(spec.text) or "")))
        end },
      ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 },
        d = "M0 28 V14 L14 0 H36 M64 100 H86 L100 86 V72", fill_color = "#00000000", stroke_width = 1.25,
        stroke_color = function() return P().accent_fill end, opacity = .6 } }
  end
end
