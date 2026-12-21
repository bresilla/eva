-- eva's drawing over a skin package painting in the wallpaper's scheme
-- (a skins.base.kit `after` file): an avatar on the container pair its
-- name hashes to, in the theme's corners; and what the desktop lays over
-- a drawing (`kit.dress`, by the archetype or widget it is drawn under).
local AVATAR = { { "primaryContainer", "onPrimaryContainer" }, { "secondaryContainer", "onSecondaryContainer" },
  { "tertiaryContainer", "onTertiaryContainer" } }

return function(theme, kit)
  local round = kit.round or function(r) return r end
  return function(S, _, draw)
    for name, dress in pairs(kit.dress or {}) do
      local drawn = S[name]
      if type(drawn) == "function" then
        S[name] = function(t, spec, node, send)
          local slots = drawn(t, spec, node, send)
          if type(slots) == "table" then dress(t, spec, slots) end
          return slots
        end
      end
    end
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
      node.radius = function()
        local size = spec.size
        if type(size) == "function" then size = size() end
        return round((size or 32) / 2)
      end
      return node
    end
  end
end
