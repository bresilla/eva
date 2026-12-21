-- eva's on-screen keys, in every theme of eva's: each key a plate in the
-- colours the keyboard's `look` gives (lib.shell.osk's), rounded to
-- `look.radius` or about a quarter of its height, its legend centred (at
-- `look.legend` px, a glyph's too, else by its height) and the long press's
-- first offer small in its corner. With `look.hover` (a colour), the key
-- under the pointer wears the skin's hover (`draw.motion.hover`) in it.
-- The board's ground is the host's.
local ui = require("morf.ui")

return function(S, theme, draw)
  local P = theme.P
  local function get(v) if type(v) == "function" then return v() end return v end

  S.Keyboard.background = function() return ui.Item { anchors = { fill = true } } end
  S.Keyboard.key = function(_, spec)
    local look = spec.look or {}
    local function color(name, role)
      local v = look[name]
      if v == nil then return P()[role] end
      return get(v)
    end
    return function(key)
      local w, h = key.width, key.height
      local size, small = look.legend or math.floor(h * .42), math.floor(h * .26)
      local glyph = look.legend or math.floor(size * 1.15)
      local function down() return key.down and key.down() end
      local function strong() return key.accent or (key.lit and key.lit()) end
      local function ink() return strong() and color("on_accent", "accent_ink") or color("text", "ink") end
      local legend
      if key.icon and look.icons then
        legend = ui.Text { anchors = { center_in = true }, font_family = look.icons, font_size = glyph,
          axes = { FILL = 1 }, scale_x = key.mirror and -1 or 1, text = key.icon, color = ink }
      elseif key.icon then
        legend = draw.icon(key.icon, glyph, ink, { anchors = { center_in = true },
          scale_x = key.mirror and -1 or 1 })
      else
        local label = tostring(key.label and key.label() or "")
        legend = draw.text { anchors = { center_in = true }, text = key.label, font_family = look.font, color = ink,
          font_size = (key.kind == "char" or #label <= 2) and size or math.floor(size * .72) }
      end
      local face = draw.surface { anchors = { fill = true }, radius = look.radius or math.floor(h * .28),
        fill_motion = { duration = 90 },
        fill = function()
          if down() then return color("press", "accent_soft") end
          if strong() then return color("accent", "accent_fill") end
          if key.dim then return color("key_dim", "surface_raised") end
          return color("key", "track")
        end,
        legend,
        key.hint and draw.text { x = w - small - 4, y = 3, text = key.hint, font_family = look.font,
          font_size = small, color = function() return color("dim", "ink_dim") end } or ui.Item {} }
      if look.hover then
        local over = draw.motion.hover { size = "small", radius = look.radius, color = look.hover,
          at = function() if face.contains_pointer and not down() then return { 0, 0, get(w), get(h) }, key.id end end }
        ui.reparent(over, face)
        over.id, over.z, legend.z = key.id and (key.id .. "-hover") or nil, 0, 1
      end
      return face
    end
  end
end
