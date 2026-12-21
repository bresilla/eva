-- eva's greeter under Tsugumori: each account a bevelled plate, larger
-- and on the primary container while chosen, an accent stroke on two
-- corners that brightens then, its name in capitals after a faint light;
-- the session a square chip washed in the accent.
local ui = require("morf.ui")
local unicase = require("lib.util.unicase")
local spring = require("lib.kit.motion").spring
local G = require("skins.eva-material.glyph")(require("skins.eva-tsugumori.tokens"))

local BEVEL = "M14 0 H100 V86 L86 100 H0 V14 Z"

return function(S, theme, draw)
  local P = theme.P
  local function role(name, near) return function() local p = P() return p[name] or p[near] end end

  S.Greeter.user = function(_, spec)
    local size = spec.user_size or 96
    local face = spec.avatar_size or math.floor(size * .66)
    return function(_, entry, s)
      local chosen = s.current
      local function ink() return chosen() and P().ink or P().ink_dim end
      return ui.Item { anchors = { fill = true },
        ui.Item { anchors = { horizontal_center = true }, width = face, height = face,
          scale = function()
            if chosen() then return 1.12 end
            return s.hovered() and 1.04 or .9
          end,
          behavior = { scale = spring { stiffness = 420, damping = 16 } },
          ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = BEVEL,
            fill_color = function() return chosen() and P().accent_soft or P().surface_raised end,
            behavior = { fill_color = { duration = 160 } } },
          entry.avatar and ui.Image { x = 4, y = 4, width = face - 8, height = face - 8, source = entry.avatar,
            fill_mode = "preserve_aspect_crop",
            mask = ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = BEVEL, fill_color = "#ffffff" } }
          or G.text { anchors = { center_in = true }, font_size = math.floor(face * .42), font_weight = 400,
            color = function() return chosen() and P().accent_soft_ink or P().ink_dim end, text = entry.initial or "?" },
          ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 },
            d = "M0 28 V14 L14 0 H36 M64 100 H86 L100 86 V72", fill_color = "#00000000", stroke_width = 1.25,
            stroke_color = function() return P().accent_fill end,
            opacity = function() return chosen() and .6 or .15 end, behavior = { opacity = { duration = 180 } } } },
        ui.Row { anchors = { horizontal_center = true, bottom = true }, gap = 9, align = "center",
          draw.surface { width = 5, height = 5, size = "none", opacity = .18, fill = ink },
          G.text { font_size = spec.name_size or 15, font_weight = function() return chosen() and 600 or 400 end,
            color = ink, text = unicase.caps(tostring(entry.name or "")) } } }
    end
  end
  S.Greeter.session = function(t, spec)
    local h = spec.session_height or 40
    local ink = role("onSecondaryContainer", "secondary_soft_ink")
    local label = G.text { elide = "right", horizontal_alignment = "center", font_size = h * 15 / 40, font_weight = 500,
      color = ink, text = function() return t.session_name ~= "" and t.session_name or "No sessions" end }
    local chip = draw.surface { anchors = { fill = true }, size = "none",
      fill = function() return P().accent_fill:alpha(.08) end,
      border = { width = 1, color = function() return P().accent_fill:alpha(.18) end },
      ui.Row { anchors = { center_in = true }, gap = h / 5, align = "center",
        G.icon("desktop_windows", h * 18 / 40, ink), label,
        G.icon("unfold_more", h * 18 / 40, ink, { visible = function() return t.sessions > 1 end }) } }
    label.width = function() return math.max(1, (chip.layout_width or 0) - h * 2.2) end
    return chip
  end
end
