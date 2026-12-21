-- eva's Material: morf's material skin in the wallpaper's scheme. Beside
-- it, eva's dress for it (manifest.lua: its tokens, desktop motion, widgets
-- and the parts only eva draws: rail, frame, lock and greeter).
return {
  api = 1, id = "eva-material", name = "eva Material", extends = "material",
  about = "Material in the wallpaper's colours, with eva's desktop",
  palette = "skins.eva-material.palette",
  motion = "skins.eva-material.verbs",
  draw = { "skins.eva-material.draw.rail", "skins.eva-material.draw.bar" },
}
