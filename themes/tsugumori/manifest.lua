return {
  api = 1, id = "tsugumori", name = "Tsugumori", morf = ">=0.3.0",
  -- Its own rail and frame; every other view is the shared layout's.
  views = { rail = "themes.tsugumori.views.rail", frame = "themes.tsugumori.views.frame" },
  tokens = require("themes.tsugumori.tokens"),
  motion = "themes.tsugumori.motion",
  components = "themes.tsugumori.components",
  lock = "themes.tsugumori.lock", greet = "themes.tsugumori.greet",
}