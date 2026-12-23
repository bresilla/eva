-- eva's Pixel theme: its skin package (skin.lua, morf's pixel in the
-- wallpaper's scheme) with the desktop's own parts: eva's widgets as Pixel
-- draws them, its desktop motion, rail and frame.
return {
  api = 1, id = "pixel", name = "Pixel", morf = ">=0.3.0",
  skin = "eva-pixel", own = true, plain = true,
  views = { rail = "skins.eva-pixel.views.rail", frame = "skins.eva-pixel.views.frame" },
  tokens = require("skins.eva-pixel.tokens"),
  motion = "skins.eva-pixel.motion",
  components = "themes.desk.components", desktop = "skins.eva-pixel.desk",
  lock = "skins.eva-pixel.lock", greet = "skins.eva-pixel.greet",
}
