-- What Tsugumori's desktop lays over a skin package's drawings, by the name
-- it draws under: a button's feedback under the pointer and a press
-- (skins.eva-tsugumori.interaction, built when first reached) in place of
-- the package's own, and its leading edge lit hard while held; a switch's
-- block pours across its trough. Popups come in by the package's own popup
-- motion.
local morf = require("morf")
local ui = require("morf.ui")
local draw = require("lib.kit.draw")

return function(theme, feedback)
  local D = {}
  local PRESSED = { button = true, toggle_button = true }
  local REACH = 10

  --- A switch's block pours across: it reaches `REACH` px ahead as it
  --- leaves and draws its tail in as it lands.
  local function pour(t, knob)
    local was, running
    morf.effect("eva.tsugumori.pour." .. tostring(knob), function()
      local on = t.checked ~= (t.mirrored == true)
      if was ~= nil and was ~= on and not require("lib.kit.motion").style().reduced then
        if running then running:stop() end
        local K, d = knob.width, theme.duration.normal
        local lead = on and 0 or -REACH
        running = morf.animation.play { { parallel = {
          { node = knob, property = "width", duration = d, keyframes = {
            { at = 0, value = K }, { at = 0.4, value = K + REACH, easing = "out_cubic" }, { at = 1, value = K, easing = "in_out_cubic" } } },
          { node = knob, property = "translate_x", duration = d, keyframes = {
            { at = 0, value = 0 }, { at = 0.4, value = lead, easing = "out_cubic" }, { at = 1, value = 0, easing = "in_out_cubic" } } },
        } } }
      end
      was = on
    end, { owner = knob })
  end

  function D.Press(t, spec, slots)
    if feedback then slots.badge = feedback(t, spec.id) end
    local ground = slots.background
    if PRESSED[spec.widget] and ground ~= nil and type(ground) ~= "function" then
      ui.reparent(draw.flat { width = 3, anchors = { left = true, top = true, bottom = true },
        color = function() return theme.color.primary end,
        visible = function() return t.down == true end }, ground)
    end
    local knob = slots.indicator
    if spec.widget == "switch" and knob ~= nil and type(knob) ~= "function" then pour(t, knob) end
  end

  return D
end
