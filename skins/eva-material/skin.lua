-- eva's Material: morf's material skin in the wallpaper's scheme. Beside
-- it, eva's dress for it (manifest.lua: its tokens, desktop motion, widgets
-- and the parts only eva draws: rail, frame, lock and greeter).
return {
  api = 1, id = "eva-material", name = "eva Material", extends = "material",
  about = "Material in the wallpaper's colours, with eva's desktop",
  palette = "skins.eva-material.palette",
  motion = "skins.eva-material.verbs",
  draw = {
    "skins.eva-material.draw.switcher",
    "skins.eva-material.draw.desks",
    "skins.eva-material.draw.launcher",
    "skins.eva-material.draw.desktop",
    "skins.eva-material.draw.keys",
    "skins.eva-material.draw.auth",
    "skins.eva-material.draw.marks",
    "skins.eva-material.draw.range",
    "skins.eva-material.draw.greeter",
    "skins.eva-material.draw.parts",
    "skins.eva-material.draw.rail",
    "skins.eva-material.draw.bar",
  },
}
