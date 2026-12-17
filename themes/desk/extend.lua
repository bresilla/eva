-- eva's drawings over a skin package painting in the wallpaper's scheme
-- (a skins.base.kit `after` file): each of eva's widgets as the theme
-- draws it, by name, else as its archetype's drawing, which knows every
-- name; and an avatar on the container pair its name hashes to, in the
-- theme's corners. morf's other widgets and its display widgets stay the
-- package's.
local AVATAR = { { "primaryContainer", "onPrimaryContainer" }, { "secondaryContainer", "onSecondaryContainer" },
  { "tertiaryContainer", "onTertiaryContainer" } }

local function avatar(S, draw, theme, round)
  local made = S.avatar
  if not made then return end
  function S.avatar(spec)
    local function role(n)
      local name, h = spec.text, 0
      if type(name) == "function" then name = name() end
      name = tostring(name or "")
      for i = 1, #name do h = (h * 31 + name:byte(i)) % 65521 end
      return theme.color[AVATAR[h % #AVATAR + 1][n]]
    end
    local function ink() return role(2) end
    local draw_text, draw_icon = draw.text, draw.icon
    function draw.text(props) props.color = ink return draw_text(props) end
    function draw.icon(name, size, _, props) return draw_icon(name, size, ink, props) end
    local ok, node = pcall(made, spec)
    draw.text, draw.icon = draw_text, draw_icon
    if not ok then error(node, 0) end
    node.color = function() return role(1) end
    node.gradient = function() return {} end
    node.radius = round((spec.size or 32) / 2)
    return node
  end
end

return function(theme, kit)
  local drawn, round = kit.skins, kit.round or function(r) return r end
  return function(S, _, draw)
    for group, names in pairs(require("themes.kit.widgets").NAMES) do
      for _, name in ipairs(names) do S[name] = drawn[name] end
      if drawn[group] ~= nil then S[group] = drawn[group] end
    end
    if drawn.Control ~= nil then S.Control = drawn.Control end
    avatar(S, draw, theme, round)
  end
end
