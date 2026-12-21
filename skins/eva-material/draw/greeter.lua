-- eva's greeter under Material: each account a face that turns into a
-- scalloped cookie on the primary container while chosen, larger, its name
-- under it, bold then; the session a chip on the secondary container.
local ui = require("morf.ui")
local shapes = require("lib.theme.shapes")
local spring = require("lib.kit.motion").spring
local G = require("skins.eva-material.glyph")(require("skins.eva-material.tokens"))

return function(S, theme, draw)
  local P = theme.P
  local function role(name, near) return function() local p = P() return p[name] or p[near] end end

  S.Greeter.background = function() return ui.Item { anchors = { fill = true } } end
  S.Greeter.user = function(_, spec)
    local size = spec.user_size or 96
    local face = spec.avatar_size or math.floor(size * .66)
    return function(_, entry, s)
      local chosen = s.current
      local circle = shapes.path("circle", { segments = false })
      return ui.Item { anchors = { fill = true },
        ui.Item { anchors = { horizontal_center = true }, width = face, height = face,
          scale = function()
            if chosen() then return 1.12 end
            return s.hovered() and 1.04 or .9
          end,
          behavior = { scale = spring { stiffness = 420, damping = 16 } },
          ui.Item { anchors = { fill = true },
            loop = function()
              if not chosen() then return nil end
              return { rotation = { to = 360, duration = 40000, loops = 1, hold = true } }
            end,
            shapes.Shape { anchors = { fill = true }, duration = 450, easing = "out_back",
              shape = function() return chosen() and "cookie12" or "circle" end,
              color = function() return chosen() and P().accent_soft or P().surface_raised end } },
          entry.avatar and ui.Image { anchors = { fill = true }, fill_mode = "preserve_aspect_crop", source = entry.avatar,
            mask = ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = circle, fill_color = "#ffffff" } }
          or G.text { anchors = { center_in = true }, font_size = math.floor(face * .4), font_weight = 600,
            color = function() return chosen() and P().accent_soft_ink or P().ink_dim end,
            text = entry.initial or "?" } },
        G.text { anchors = { horizontal_center = true, bottom = true }, width = size,
          horizontal_alignment = "center", elide = "right", font_size = spec.name_size or 15,
          font_weight = function() return chosen() and 600 or 400 end,
          color = function() return chosen() and P().ink or P().ink_dim end,
          text = tostring(entry.name or "") } }
    end
  end
  S.Greeter.session = function(t, spec)
    local h = spec.session_height or 40
    local ink = role("onSecondaryContainer", "secondary_soft_ink")
    local label = G.text { elide = "right", horizontal_alignment = "center", font_size = h * 15 / 40, font_weight = 500,
      color = ink, text = function() return t.session_name ~= "" and t.session_name or "No sessions" end }
    local chip = draw.surface { anchors = { fill = true }, size = "full", fill = role("secondaryContainer", "secondary_soft"),
      ui.Row { anchors = { center_in = true }, gap = h / 5, align = "center",
        G.icon("desktop_windows", h * 18 / 40, ink), label,
        G.icon("unfold_more", h * 18 / 40, ink, { visible = function() return t.sessions > 1 end }) } }
    label.width = function() return math.max(1, (chip.layout_width or 0) - h * 2.2) end
    return chip
  end
end
