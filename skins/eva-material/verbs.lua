-- eva's verbs over Material's: a switch on eva's rail flows its blob.
return {
  workspace = function(base, mark, o)
    local rail = require("skins.eva-material.views.rail").of(mark)
    if not rail then return base(mark, o) end
    rail.switch(o)
  end,
}
