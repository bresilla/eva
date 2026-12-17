return {
  api = 1, id = "material", name = "Material", morf = ">=0.3.0",
  tokens = require("themes.material.tokens"),
  motion = "themes.material.motion",
  components = "themes.material.components",
  lock = "themes.material.lock", greet = "themes.material.greet",
  -- Its own rail and frame; every other view is the shared layout's.
  views = { rail = "themes.material.views.rail", frame = "themes.material.views.frame" },
}