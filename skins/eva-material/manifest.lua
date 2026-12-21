-- eva's Material theme: its skin package (skin.lua, morf's material in the
-- wallpaper's scheme) with the desktop's own parts: eva's widgets as
-- Material draws them, the shared desktop kit, lock, greeter, battery, rail
-- and frame.
return {
  api = 1, id = "material", name = "Material", morf = ">=0.3.0",
  skin = "eva-material", own = true,
  tokens = require("skins.eva-material.tokens"),
  motion = "skins.eva-material.motion",
  components = "themes.desk.components",
  lock = "skins.eva-material.lock", greet = "skins.eva-material.greet",
  views = { rail = "skins.eva-material.views.rail", frame = "skins.eva-material.views.frame" },
}
