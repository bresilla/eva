-- eva's Pixel palette: the wallpaper's scheme (skins.eva-material's) over
-- morf's pixel palette.
local made = require("skins.eva-material.palette").over(require("skins.pixel.palette"))
return setmetatable({}, { __call = function(_, inputs) return made(inputs) end })
