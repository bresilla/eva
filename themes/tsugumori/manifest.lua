-- eva's Tsugumori: a package extending morf's tsugumori. eva's drawings
-- and the desktop's own parts (components with the hud, curtains and phase
-- art, lock, greeter, rail, frame) come first, in eva's wallpaper scheme;
-- morf's package draws what they leave.
return {
  api = 1, id = "tsugumori", name = "Tsugumori", morf = ">=0.3.0",
  skin = "tsugumori", own = true,
  views = { rail = "themes.tsugumori.views.rail", frame = "themes.tsugumori.views.frame" },
  tokens = require("themes.tsugumori.tokens"),
  motion = "themes.tsugumori.motion",
  components = "themes.desk.components", desktop = "themes.tsugumori.components",
  lock = "themes.tsugumori.lock", greet = "themes.tsugumori.greet",
}
