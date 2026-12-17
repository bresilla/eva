-- eva's Material: a package extending morf's material. eva's drawings
-- and the desktop's own parts (components, lock, greeter, battery, rail,
-- frame) come first, in eva's wallpaper scheme; morf's package draws
-- what they leave.
return {
  api = 1, id = "material", name = "Material", morf = ">=0.3.0",
  skin = "material", own = true,
  tokens = require("themes.material.tokens"),
  motion = "themes.material.motion",
  components = "themes.desk.components", desktop = "themes.material.components",
  lock = "themes.material.lock", greet = "themes.material.greet",
  views = { rail = "themes.material.views.rail", frame = "themes.material.views.frame" },
}
