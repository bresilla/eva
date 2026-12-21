-- eva's Tsugumori theme: its skin package (skin.lua, morf's tsugumori in
-- the wallpaper's scheme) with the desktop's own parts: eva's widgets as
-- Tsugumori draws them, its desktop drawings (the hud, curtains and phase
-- art), lock, greeter, rail and frame.
return {
  api = 1, id = "tsugumori", name = "Tsugumori", morf = ">=0.3.0",
  skin = "eva-tsugumori", own = true,
  views = { rail = "skins.eva-tsugumori.views.rail", frame = "skins.eva-tsugumori.views.frame" },
  tokens = require("skins.eva-tsugumori.tokens"),
  motion = "skins.eva-tsugumori.motion",
  components = "themes.desk.components", desktop = "skins.eva-tsugumori.desk",
  lock = "skins.eva-tsugumori.lock", greet = "skins.eva-tsugumori.greet",
}
