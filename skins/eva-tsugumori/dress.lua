-- What Tsugumori's desktop lays over a skin package's drawings, by the name
-- it draws under: a button's feedback under the pointer and a press
-- (skins.eva-tsugumori.interaction, built when first reached) in place of
-- the package's own, and its leading edge lit hard while held. Popups come
-- in by the package's own popup motion.
local ui = require("morf.ui")
local draw = require("lib.kit.draw")

return function(theme, feedback)
  local D = {}
  local PRESSED = { button = true, toggle_button = true }

  function D.Press(t, spec, slots)
    if feedback then slots.badge = feedback(t, spec.id) end
    local ground = slots.background
    if PRESSED[spec.widget] and ground ~= nil and type(ground) ~= "function" then
      ui.reparent(draw.flat { width = 3, anchors = { left = true, top = true, bottom = true },
        color = function() return theme.color.primary end,
        visible = function() return t.down == true end }, ground)
    end
  end

  return D
end
