-- eva's Tsugumori: morf's tsugumori skin in the wallpaper's scheme. Beside
-- it, eva's dress for it (manifest.lua: its tokens, desktop motion, widgets,
-- dress and the parts only eva draws: hud, curtains, phase art, rail, frame,
-- lock and greeter art, the auth clock).
return {
  api = 1, id = "eva-tsugumori", name = "eva Tsugumori", extends = "tsugumori",
  about = "Tsugumori in the wallpaper's colours, with eva's desktop",
  palette = "skins.eva-tsugumori.palette",
  motion = "skins.eva-tsugumori.verbs",
  draw = {
    "skins.eva-tsugumori.draw.switcher",
    "skins.eva-tsugumori.draw.desks",
    "skins.eva-tsugumori.draw.launcher",
    "skins.eva-tsugumori.draw.desktop",
    "skins.eva-material.draw.keys",
    "skins.eva-material.draw.auth",
    "skins.eva-tsugumori.draw.auth",
    "skins.eva-material.draw.greeter",
    "skins.eva-tsugumori.draw.greeter",
    "skins.eva-tsugumori.draw.parts",
    "skins.eva-tsugumori.draw.rail",
    "skins.eva-tsugumori.draw.bar",
  },
}
