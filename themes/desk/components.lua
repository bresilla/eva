-- The desktop kit under a skin package: a desktop's components (the
-- theme's own, else Material's) in eva's live colours, and each part of
-- the desktop the package draws (themes.kit.vocabulary, PARTS) in the
-- desktop's part's place. Under a theme of eva's own (`own`) its drawings
-- and defaults come first and the package draws the controls they leave,
-- made the first time one is drawn; otherwise the package draws every
-- control and eva's other widgets are the desktop's.
local contract = require("lib.kit.contract")

-- Under a theme of eva's own: a stand-in for each of morf's controls that
-- neither eva's skins nor its archetype's draw, eva's own names left out,
-- in eva's own table (a link along the skin chain costs every lookup).
local function under(M, id)
  local vocabulary, made = require("themes.kit.vocabulary"), nil
  local function real(name)
    if not made then
      vocabulary.register(M.skins)
      made = require("lib.kit.skin_package").make(id, { use = false })
    end
    return made.skins[name]
  end
  for archetype, entry in pairs(contract.archetypes) do
    for _, widget in ipairs(entry.widgets) do
      local name = widget.name
      if M.skins[name] == nil and M.skins[archetype] == nil and not vocabulary.desktop(name) then
        M.skins[name] = function(t, spec, node, send)
          local drawn = real(name)
          if type(drawn) == "function" then return drawn(t, spec, node, send) end
          local slots = {}
          for slot, fill in pairs(drawn or {}) do slots[slot] = fill(t, spec, node, send) end
          return slots
        end
      end
    end
  end
end

return function(theme)
  local M = require(theme.appearance.desktop or "themes.material.components")(theme)
  local id = theme.appearance.skin
  if theme.appearance.own then
    under(M, id)
    return M
  end
  local vocabulary = require("themes.kit.vocabulary")
  vocabulary.register(M.skins)
  local made = require("lib.kit.skin_package").make(id, { use = false })
  for _, part in ipairs(vocabulary.PARTS) do
    local own = made.skins["desk_" .. part]
    if type(own) == "function" and M[part] ~= nil then M[part] = vocabulary.part(part, own) end
  end
  theme.appearance.drawn = made.skins
  vocabulary.glue(M.skins)(made.skins)
  M.skins, M.skin_motion, M.theme, M.package = made.skins, made.package.motion, made.theme, made
  return M
end
