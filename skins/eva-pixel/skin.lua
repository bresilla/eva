-- eva's Pixel: morf's pixel skin in the wallpaper's scheme. Beside it,
-- eva's dress for it (manifest.lua: its tokens, desktop motion, widgets,
-- rail and frame).
return {
  api = 1, id = "eva-pixel", name = "eva Pixel", extends = "pixel",
  about = "Pixel in the wallpaper's colours, with eva's desktop",
  palette = "skins.eva-pixel.palette",
  motion = "skins.eva-pixel.verbs",
  draw = {
    "skins.eva-pixel.draw.desktop",
    "skins.eva-material.draw.keys",
    "skins.eva-pixel.draw.auth",
    "skins.eva-pixel.draw.greeter",
    "skins.eva-pixel.draw.parts",
  },
}
