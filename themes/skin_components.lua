-- Shell component facade for bridged Morf skins: inherits Evaa's shell
-- primitives styled with the Morf skin's tokens, hairline card borders,
-- and corner radii while letting Morf's own skin draw kit widgets & motion.
return function(theme)
  local M = require("themes.material.components")(theme)
  local cap = theme.CARD_RADIUS or theme.ROUNDING or 12
  local btn = theme.BUTTON_RADIUS or math.min(cap, 6)
  local border_alpha = (theme.skin_shape and theme.skin_shape.border_opacity) or 0.16

  function M.round(r)
    if type(r) ~= "number" then return r end
    if r <= 0 then return 0 end
    if r >= 900 then return r end
    if r <= 12 then return math.min(r, btn) * (theme.corners or 1) end
    return math.min(r, cap) * (theme.corners or 1)
  end

  local base_card = M.card
  function M.card(props)
    props = props or {}
    if props.radius == nil then props.radius = M.round(cap) end
    if props.border_width == nil then props.border_width = 1 end
    if props.border_color == nil then
      props.border_color = function()
        return theme.color.onSurface:alpha(border_alpha)
      end
    end
    return base_card(props)
  end

  return M
end
