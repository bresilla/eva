-- What Tsugumori's desktop lays over a skin package's drawings, by the
-- name the package draws under (an archetype or a widget): a button's
-- feedback under the pointer and a press (skins.eva-tsugumori.interaction,
-- built the first time it is reached), and the boot pass a popup's panel
-- plays as it opens. Each is called with the control's state, its spec
-- and the slots the package drew.
local morf = require("morf")

local POPUPS = { "Popup", "popover", "popover_menu", "dialog", "alert_dialog", "about_dialog", "preferences_dialog",
  "shortcuts_dialog", "bottom_sheet", "side_sheet", "drawer", "command_palette", "lightbox", "notification_popup",
  "tour_step" }

return function(theme, feedback)
  local boot = require("skins.eva-tsugumori.boot")(theme)
  local QUIET = { tooltip = true, toast = true, snackbar = true, rich_tooltip = true }
  local D = {}

  function D.Press(t, spec, slots)
    if slots.badge == nil and feedback then slots.badge = feedback(t, spec.id) end
  end

  local function popup(t, spec, slots)
    local ground, widget = slots.background, spec.named or spec.widget
    if ground == nil or type(ground) == "function" or QUIET[widget] then return end
    local pass, was = nil, false
    morf.effect("tsugumori.popup.boot", function()
      local open = t.open and true or false
      if open == was then return end
      was = open
      if not open then if pass then pass.stop(true) end return end
      if require("themes.session").restoring then return end
      pass = pass or boot.new(ground, "popup-" .. tostring(widget), { register = false, length = 8, reach = 8 })
      pass.play(60)
    end, { owner = ground })
  end
  for _, name in ipairs(POPUPS) do D[name] = popup end

  return D
end
