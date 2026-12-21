-- What Tsugumori's desktop lays over a skin package's drawings, by the
-- name the package draws under (an archetype or a widget): a button's
-- feedback under the pointer and a press (skins.eva-tsugumori.interaction,
-- built the first time it is reached). Each is called with the control's
-- state, its spec and the slots the package drew. Popups come in by the
-- package's own popup motion.
return function(_, feedback)
  local D = {}

  function D.Press(t, spec, slots)
    if slots.badge == nil and feedback then slots.badge = feedback(t, spec.id) end
  end

  return D
end
