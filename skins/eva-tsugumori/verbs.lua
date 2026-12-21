-- eva's verbs over Tsugumori's: a switch on eva's rail slides its selector.
return {
  workspace = function(base, mark, o)
    local rail = require("skins.eva-tsugumori.views.rail").of(mark)
    if not rail then return base(mark, o) end
    rail.switch(o)
  end,
}
