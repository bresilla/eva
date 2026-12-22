-- A skin package's roles under the Material names eva's components read,
-- over the wallpaper's scheme for the names it has none of; the package's
-- own drawings are put on the same light or dark.
local morf = require("morf")

-- Roles that stay see-through: what lies under them shows.
local SHEER = { shadow = true, scrim = true }

-- `color` as it looks on `ground`, opaque, since eva's components set their
-- own alpha on a role.
local function solid(color, ground)
  local a = color.a or 1
  if a <= 0 or a >= 1 then return color end
  return ground:mix(color:alpha(1), a)
end

return function(id, s)
  local loaded = require("lib.kit.skin_package").load(id)
  if not loaded then return s end
  local mode = s.mode == "light" and "light" or "dark"
  require("lib.kit.style").set_color_scheme(mode == "light" and "force_light" or "force_dark")
  local kit, roles = require("skins.base.kit"), require("themes.kit.vocabulary").ROLES
  local ok, P = pcall(function() return kit.named(kit.palettes(loaded.tokens), loaded.tokens, roles)(mode) end)
  if not ok then return s end
  local out = {}
  for name, value in pairs(s) do out[name] = value end
  for name in pairs(roles) do
    local value = P[name]
    if value ~= nil and type(value) ~= "boolean" then
      local ok, c = pcall(morf.color, value)
      if ok then out[name] = c end
    end
  end
  local ground = out.surface
  if ground and (ground.a or 1) >= 1 then
    ground = solid(out.surfaceContainer or ground, ground)
    for name in pairs(roles) do
      if out[name] ~= nil and not SHEER[name] then out[name] = solid(out[name], ground) end
    end
  end
  return out
end
