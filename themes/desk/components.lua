-- The desktop kit under a skin package: the desktop's components (a
-- theme's own desktop drawings, else the shared kit, themes.desk.kit), the
-- package drawing morf's controls and display widgets, and each part of
-- the desktop the package draws (themes.kit.vocabulary, PARTS) in the
-- desktop's part's place. Under a theme of eva's own (`own`) the package
-- paints in the wallpaper's scheme and eva's widgets keep the theme's
-- drawings (themes.desk.extend); otherwise each is drawn as the package's
-- widget of its kind.
return function(theme)
  local M = require(theme.appearance.desktop or "themes.desk.kit")(theme)
  local id, own = theme.appearance.skin, theme.appearance.own
  local vocabulary = require("themes.kit.vocabulary")
  vocabulary.register(M.skins, own)
  local packages = require("lib.kit.skin_package")
  local options = { use = false }
  if own then
    local loaded = packages.load(id)
    options.P = require("themes.desk.colours")(theme, loaded and loaded.tokens)
    options.after = { require("themes.desk.extend")(theme, M) }
  end
  local made = packages.make(id, options)
  for _, part in ipairs(vocabulary.PARTS) do
    local drawn = made.skins["desk_" .. part]
    if type(drawn) == "function" and M[part] ~= nil then M[part] = vocabulary.part(part, drawn) end
  end
  theme.appearance.drawn = made.skins
  if not own then vocabulary.glue(M.skins)(made.skins) end
  M.skins, M.skin_motion, M.theme, M.tokens, M.package = made.skins, made.package.motion, made.theme, made.tokens, made
  return M
end
