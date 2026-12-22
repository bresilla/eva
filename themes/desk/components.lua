-- The desktop kit under a skin package: the desktop's components (a
-- theme's own desktop drawings, else the shared kit, themes.desk.kit), the
-- package drawing morf's controls and display widgets, and each part of
-- the desktop the package draws (themes.kit.vocabulary, PARTS) in the
-- desktop's part's place; each of eva's widgets is drawn as the package's
-- widget of its kind; a toast's ground is the package's, its parts and the
-- history eva's own. Under a theme of eva's own (`own`) the package paints
-- in the wallpaper's scheme (themes.desk.colours, themes.desk.extend).
local ui = require("morf.ui")

local function empty() return ui.Item {} end
-- Leaves a package's notification only the ground of its toast; the history
-- and its rows, which name their own `ground`, are drawn as eva's.
local function bare_notification(S, _, draw)
  local bare, own = {}, require("themes.desk.notification_ground")(draw)
  for slot, drawn in pairs(S.Notification or {}) do bare[slot] = drawn end
  local toast = bare.background
  function bare.background(t, spec, node)
    if spec.ground ~= nil or not toast then return own.background(t, spec, node) end
    return toast(t, spec, node)
  end
  bare.urgency, bare.icon, bare.close, bare.progress = empty, empty, empty, empty
  S.Notification = bare
  S.NotificationList = require("themes.desk.history_dress")(draw)
end

return function(theme)
  local M = require(theme.appearance.desktop or "themes.desk.kit")(theme)
  local id, own = theme.appearance.skin, theme.appearance.own
  local vocabulary = require("themes.kit.vocabulary")
  vocabulary.register(M.skins)
  local packages = require("lib.kit.skin_package")
  local options = { use = false, after = { bare_notification } }
  if own then
    local loaded = packages.load(id)
    options.P = require("themes.desk.colours")(theme, loaded and loaded.tokens,
      function() return require("config").get("appearance.high_contrast") end)
    options.after = { require("themes.desk.extend")(theme, M) }
  end
  local made = packages.make(id, options)
  for _, part in ipairs(vocabulary.PARTS) do
    local drawn = made.skins["desk_" .. part]
    if type(drawn) == "function" and M[part] ~= nil then M[part] = vocabulary.part(part, drawn) end
  end
  theme.appearance.drawn = made.skins
  vocabulary.glue(M.skins)(made.skins)
  M.skins, M.skin_motion, M.theme, M.tokens, M.package = made.skins, made.package.motion, made.theme, made.tokens, made
  M.motion, M.draw = made.motion, made.draw
  return M
end
