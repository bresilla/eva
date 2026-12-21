-- eva's workspace rail in Tsugumori: Material's slots, Tsugumori's rail view.
local material = require("skins.eva-material.draw.rail")
return function(S, theme, draw)
  material(S, theme, draw, "skins.eva-tsugumori.views.rail")
end
