-- eva's glyphs and labels on its auth surfaces, in `tokens`' faces: its
-- icon face (filled unless `props.fill` is false) and its auth face.
local ui = require("morf.ui")

return function(tokens)
  local G = {}
  function G.icon(name, size, color, props)
    props = props or {}
    local fill = props.fill ~= false
    props.fill = nil
    props.text, props.font_family, props.font_size, props.color = name, tokens.icon_font, size, color
    props.axes = { FILL = fill and 1 or 0 }
    if props.accessible_hidden == nil then props.accessible_hidden = true end
    return ui.Text(props)
  end
  function G.text(props)
    props.font_family = props.font_family or tokens.auth_font or tokens.font
    return ui.Text(props)
  end
  return G
end
