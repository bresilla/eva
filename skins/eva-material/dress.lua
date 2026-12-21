-- What Material's desktop lays over a skin package's drawings, by the name it
-- draws under, given the control's state, its spec and the slots drawn.
local ui = require("morf.ui")

return function(theme)
  local D = {}

  --- A scale's grip swells along its length while it is held.
  function D.Range(t, spec, slots)
    local grip = slots.handle
    if spec.widget ~= "scale" or grip == nil or type(grip) == "function" then return end
    local along = spec.orientation == "vertical" and "scale_x" or "scale_y"
    ui.claims(grip, { motion = theme.spring.fast,
      held = { when = function() return t.down == true end, set = { [along] = theme.give.grip } },
      rest = { set = { [along] = 1 } } })
  end

  --- A switch's knob stretches far as it travels and settles back round.
  function D.Press(_, spec, slots)
    local knob = slots.indicator
    if spec.widget ~= "switch" or knob == nil or type(knob) == "function" then return end
    knob.stretch = theme.stretch.thumb
  end

  return D
end
