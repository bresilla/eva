-- eva's Material: morf's material package in the wallpaper's scheme,
-- with the desktop's own parts: eva's widgets as Material draws them, the
-- shared desktop kit, lock, greeter, battery, rail and frame.
return {
  api = 1, id = "material", name = "Material", morf = ">=0.3.0",
  skin = "material", own = true,
  tokens = require("themes.material.tokens"),
  motion = "themes.material.motion",
  components = "themes.desk.components",
  lock = "themes.material.lock", greet = "themes.material.greet",
  views = { rail = "themes.material.views.rail", frame = "themes.material.views.frame" },
}
