-- eva's drawing over a skin package painting in the wallpaper's scheme
-- (a skins.base.kit `after` file): an avatar on the container pair its
-- name hashes to (`kit.avatar_role`), cut by the package's corners; the
-- battery's fill in the theme's signal colours (`kit.signal`); and what
-- the desktop lays over a drawing (`kit.dress`, by the archetype or
-- widget it is drawn under); the theme's pace for the frame's rulers
-- (`kit.frame_ruler`, over the skin's `S.frame_ruler`).
local AVATAR = { { "primaryContainer", "onPrimaryContainer" }, { "secondaryContainer", "onSecondaryContainer" },
  { "tertiaryContainer", "onTertiaryContainer" } }
-- The signal each of the battery's roles takes.
local SIGNAL = { good = "ok", warn = "warn", bad = "alert", info = "extra" }

return function(theme, kit)
  --- The role of the container pair `name` hashes to: `n` 1 its fill,
  --- 2 its ink.
  function kit.avatar_role(name, n)
    local h = 0
    if type(name) == "function" then name = name() end
    name = tostring(name or "")
    for i = 1, #name do h = (h * 31 + name:byte(i)) % 65521 end
    return AVATAR[h % #AVATAR + 1][n]
  end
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
    if kit.frame_ruler and S.frame_ruler then S.frame_ruler = kit.frame_ruler(S.frame_ruler) end
    local battery = S.battery
    if battery and kit.signal then
      local look = { tone = function(role) return kit.signal(SIGNAL[role]) end }
      function S.battery(spec, own) return battery(spec, own or look) end
    end
    local made = S.avatar
    if not made then return end
    function S.avatar(spec)
      local function role(n) return theme.color[kit.avatar_role(spec.text, n)] end
      local function ink() return role(2) end
      local draw_text, draw_icon = draw.text, draw.icon
      function draw.text(props) props.color = ink return draw_text(props) end
      function draw.icon(name, size, _, props) return draw_icon(name, size, ink, props) end
      local ok, node = pcall(made, spec, { gradient = function()
        local fill = role(1)
        return { angle = 180, stops = { fill, fill } }
      end })
      draw.text, draw.icon = draw_text, draw_icon
      if not ok then error(node, 0) end
      return node
    end
  end
end
