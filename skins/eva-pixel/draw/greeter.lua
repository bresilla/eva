-- eva's greeter under Pixel: each account on a plate cut in steps, which
-- the accent floods while it is the one chosen, its name under it; the
-- session a lined chip.
local ui = require("morf.ui")
local G = require("skins.eva-material.glyph")(require("skins.eva-pixel.tokens"))

return function(S, theme, draw)
  local P = theme.P
  local function line() return P().line end

  S.Greeter.background = function() return ui.Item { anchors = { fill = true } } end
  S.Greeter.user = function(_, spec)
    local size = spec.user_size or 96
    local face = spec.avatar_size or math.floor(size * .66)
    return function(_, entry, s)
      local chosen = s.current
      local function cut(fill)
        return draw.surface { anchors = { fill = true }, size = "large", fill = fill }
      end
      return ui.Item { anchors = { fill = true },
        ui.Item { anchors = { horizontal_center = true }, width = face, height = face,
          draw.surface { anchors = { fill = true }, size = "large", fill = function() return P().surface_raised end,
            border = { width = 1, color = function() return (chosen() or s.hovered()) and P().accent_fill or line() end },
            draw.pixel_lit({ anchors = { fill = true } }, "large", chosen) },
          entry.avatar and ui.Image { anchors = { fill = true, margins = 6 }, fill_mode = "preserve_aspect_crop",
            source = entry.avatar, mask = cut("#ffffff") }
          or G.text { anchors = { center_in = true }, font_size = math.floor(face * .5), font_weight = 500,
            color = function() return chosen() and P().accent_ink or P().ink_dim end, text = entry.initial or "?" } },
        G.text { anchors = { horizontal_center = true, bottom = true }, width = size,
          horizontal_alignment = "center", elide = "right", font_size = spec.name_size or 15,
          font_weight = function() return chosen() and 600 or 400 end,
          color = function() return chosen() and P().ink or P().ink_dim end, text = tostring(entry.name or "") } }
    end
  end
  S.Greeter.session = function(t, spec)
    local h = spec.session_height or 40
    local function ink() return P().ink end
    local label = G.text { elide = "right", horizontal_alignment = "center", font_size = h * 15 / 40, font_weight = 500,
      color = ink, text = function() return t.session_name ~= "" and t.session_name or "No sessions" end }
    local chip = draw.surface { anchors = { fill = true }, size = "medium", fill = function() return P().surface_raised end,
      border = { width = 1, color = line },
      ui.Row { anchors = { center_in = true }, gap = h / 5, align = "center",
        G.icon("desktop_windows", h * 18 / 40, ink), label,
        G.icon("unfold_more", h * 18 / 40, ink, { visible = function() return t.sessions > 1 end }) } }
    label.width = function() return math.max(1, (chip.layout_width or 0) - h * 2.2) end
    return chip
  end
end
