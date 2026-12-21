-- eva's verbs over Material's (lib.kit.motion): a popup's arrival is the
-- stack's own drip (themes/layouts/views/notifications.lua), so `notify`
-- leaves its card where the drip puts it; a switch on eva's rail flows its
-- blob.
return {
  notify = function() end,
  workspace = function(base, mark, o)
    local rail = require("skins.eva-material.views.rail").of(mark)
    if not rail then return base(mark, o) end
    rail.switch(o)
  end,
}
