-- The probe's own heading on eva's desktop: uppercase, after a bar, in the
-- accent's ink unless the desktop gives one for its ground.
local ui = require("morf.ui")

return function(S, theme)
  function S.desk_heading(props, extras)
    local text = props.text
    props.text = function()
      local t = type(text) == "function" and text() or text
      return "| " .. string.upper(tostring(t or ""))
    end
    props.color = extras.ink or function() return theme.P().accent_text end
    return ui.Text(props)
  end
end
