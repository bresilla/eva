-- The desktop kit under a skin package: Material's components in eva's
-- live colours, every control the package draws by its own drawings, eva's
-- other widgets by Material's, and each part of the desktop the package
-- draws (themes.kit.vocabulary, PARTS) in Material's part's place.
return function(theme)
  local M = require("themes.material.components")(theme)
  local vocabulary = require("themes.kit.vocabulary")
  vocabulary.register(M.skins)
  local made = require("lib.kit.skin_package").make(theme.appearance.skin, { use = false })
  vocabulary.glue(M.skins)(made.skins)
  for _, part in ipairs(vocabulary.PARTS) do
    local own = made.skins["desk_" .. part]
    if type(own) == "function" and M[part] ~= nil then M[part] = vocabulary.part(part, own) end
  end
  theme.appearance.drawn = made.skins
  M.skins, M.skin_motion, M.theme, M.package = made.skins, made.package.motion, made.theme, made
  return M
end
