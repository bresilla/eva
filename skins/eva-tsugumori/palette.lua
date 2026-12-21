-- eva's Tsugumori palette: the wallpaper's scheme (skins.eva-material's)
-- over morf's tsugumori palette.
local made = require("skins.eva-material.palette").over(require("skins.tsugumori.palette"))
return setmetatable({}, { __call = function(_, inputs) return made(inputs) end })
