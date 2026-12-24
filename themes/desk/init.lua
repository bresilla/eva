-- The desktop under a morf skin package eva has no theme of its own for:
-- Material's layouts, chrome and components in the package's colours,
-- faces and corners, its controls drawn by the package.
local packages = require("lib.kit.skin_package")

local M = {}

local function copy(from)
  local out = {}
  for key, value in pairs(from) do out[key] = value end
  return out
end

--- Material's sizes with the package's faces and corners: the frame's
--- corners grow from the package's card radius as Material's 25 from 18.
function M.tokens(loaded, base)
  local t, out = loaded.tokens, copy(base)
  local body = t.type and t.type.body or {}
  local mono = t.type and t.type.monospace or {}
  out.font = body.family or t.font or out.font
  out.auth_font = out.font
  out.mono = mono.family or t.mono or out.mono
  out.icon_font = t.icon_font or out.icon_font
  local card = (t.shape and t.shape.card_radius) or (t.radius and t.radius.large) or 18
  out.ROUNDING = math.floor(card * 25 / 18 + 0.5)
  out.SEAM = out.ROUNDING
  return out
end

--- The manifest eva loads for package `id`, or nil and why.
function M.manifest(id)
  local loaded, why = packages.load(id)
  if not loaded then return nil, why end
  local material = require("skins.eva-material.manifest")
  local made = copy(material)
  made.id, made.name, made.skin, made.own = id, loaded.name or id, id, nil
  made.password_mark = nil
  made.tokens = M.tokens(loaded, material.tokens)
  made.components, made.desktop = "themes.desk.components", "themes.desk.calm"
  if id == "adwaita" then
    made.desktop, made.lock, made.greet = "themes.desk.gnome", "themes.desk.gnome_lock", "themes.desk.gnome_greet"
  end
  return made
end

return M
