-- eva's lock and greeter parts under Pixel (skins.eva-material.draw.parts,
-- square): each press washed in the accent under a hairline, with the
-- skin's feedback over it; a face on a plate cut in steps.
local ui = require("morf.ui")
local unicase = require("lib.util.unicase")
local has = require("lib.kit.archetypes.press").has
local G = require("skins.eva-material.glyph")(require("skins.eva-pixel.tokens"))

local STEPS = "M12 0H88V4H92V8H96V12H100V88H96V92H92V96H88V100H12V96H8V92H4V88H0V12H4V8H8V4H12Z"
local LOOK = { tokens = "skins.eva-pixel.tokens", square = true, size = "medium", radius = 6, plate = "large", feedback = true, wash = .08, edge = .2, chip_wash = .1,
  chip_edge = .24 }

return function(S, theme, draw)
  require("skins.eva-material.draw.parts")(S, theme, draw, LOOK)
  local P, get = theme.P, draw.get
  local avatar = S.avatar
  function S.avatar(spec, ...)
    if not has(spec, "auth") then return avatar(spec, ...) end
    local size, image = get(spec.size) or 52, get(spec.custom_image)
    if image == "" then image = nil end
    local function plate(fill) return ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = STEPS, fill_color = fill } end
    return ui.Item { id = spec.id, width = size, height = size, plate(function() return P().accent_fill end),
      image and ui.Image { anchors = { fill = true }, source = image, fill_mode = "preserve_aspect_crop", mask = plate("#ffffff") }
      or G.text { anchors = { center_in = true }, font_weight = 500, font_size = math.floor(size * .42),
        color = function() return P().accent_ink end,
        text = function()
          if get(spec.show_initials) == false then return "" end
          return unicase.upper(unicase.first(tostring(get(spec.text) or "")))
        end } }
  end
end
