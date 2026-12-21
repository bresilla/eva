local ui = require("morf.ui")
return function(tokens, colors, scale)
  local text
  function text(props)
    local morph = props.morph
    props.active, props.morph = nil, nil
    props.font_family = props.font_family or tokens.auth_font or tokens.font
    props.font_size = props.font_size or scale(15)
    if props.color == nil then props.color = function() return colors.onSurface end end
    if morph then return require("lib.kit.motion").current().text_morph(props) end
    return ui.Text(props)
  end
  local function icon(name, size, color, props)
    props = props or {}
    props.text, props.font_family, props.font_size = name, tokens.icon_font, size
    props.color = color or function() return colors.onSurface end
    props.axes = props.axes or { FILL = 1 }
    return ui.Text(props)
  end
  return text, icon
end
