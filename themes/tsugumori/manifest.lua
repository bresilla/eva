-- eva's Tsugumori: morf's tsugumori package in the wallpaper's scheme,
-- with the desktop's own parts: eva's widgets as Tsugumori draws them, its
-- desktop drawings (the hud, curtains and phase art), lock, greeter, rail
-- and frame.
return {
  api = 1, id = "tsugumori", name = "Tsugumori", morf = ">=0.3.0",
  skin = "tsugumori", own = true,
  views = { rail = "themes.tsugumori.views.rail", frame = "themes.tsugumori.views.frame" },
  tokens = require("themes.tsugumori.tokens"),
  motion = "themes.tsugumori.motion",
  components = "themes.desk.components", desktop = "themes.tsugumori.desk",
  lock = "themes.tsugumori.lock", greet = "themes.tsugumori.greet",
}
