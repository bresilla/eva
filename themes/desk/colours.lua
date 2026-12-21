-- The wallpaper's scheme as a skin package's palette (skins.base.kit's
-- `P`): Adwaita's colour names and morf's roles in the scheme's live
-- colours (skins.eva-material.palette's `pick`), so a binding follows a
-- new wallpaper; the package's own palette for any other name its drawings
-- read.
local pick = require("skins.eva-material.palette").pick

--- The palette of `theme`'s scheme, for package `tokens` (its own palette
--- answers the names the scheme has none of); `strong()` is whether text
--- stands at full strength.
return function(theme, tokens, strong)
  local function dark()
    local c = theme.color.surface
    return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b < 0.5
  end
  local own
  local function fallback(name)
    if not tokens then return nil end
    own = own or require("skins.base.kit").palettes(tokens)
    local ok, p = pcall(own, dark() and "dark" or "light")
    return ok and p[name] or nil
  end
  local P = setmetatable({}, { __index = function(_, name)
    if name == "dark" then return dark() end
    if name == "strong" then return strong ~= nil and strong() == true end
    local value = pick(theme.color, dark(), name)
    if value ~= nil then return value end
    -- A role of the scheme by its own name, as eva's dress reads one.
    if name:find("%u") then return theme.color[name] end
    return fallback(name)
  end })
  return function() return P end
end
