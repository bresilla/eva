-- eva's window switcher (the WindowSwitcher archetype): the windows' cards
-- on a plate in the surface's tone, and the current one a swell of the
-- plate's own field, ringed and running to the next card. An application
-- with more windows than one shows a stack and their number. `look` (from
-- another dress) gives `ring(C)`, the ring's colour, and `round(r)`, the
-- corners it cuts.
local ui = require("morf.ui")

local SEAM = 18
local MATERIAL = { ring = function(C) return C.primary end, round = function(r) return r end }

return function(S, _, draw, look)
  look = look or MATERIAL
  local regions, rings = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
  local function eva() return require("theme") end
  local function radius() return look.round(require("themes.layouts.parts").control_round(2 * eva().space.xl)) end

  -- The swell joins the plate's field once both are drawn.
  local function join(t)
    local region, ring = regions[t], rings[t]
    if not region or not ring or region.swell then return end
    region.swell = region.surface { track = ring, radius = radius(),
      fill = function() return eva().color.secondaryContainer end }
  end

  S.WindowSwitcher.background = function(t)
    local plate = ui.Item { anchors = { fill = true } }
    local region = draw.region { anchors = { fill = true, margins = -2 * eva().space.xl },
      seam = { profile = "circular", blend = SEAM }, shadow = { color = "#00000060", blur = 12 } }
    region.surface { track = plate, radius = radius(), fill = function() return eva().color.surfaceContainer end }
    regions[t] = region
    join(t)
    return ui.Item { anchors = { fill = true }, plate, region.node }
  end

  S.WindowSwitcher.highlight = function(t)
    local theme = eva()
    local spatial, swell = theme.spring.spatial, theme.space.s
    local ring = ui.Item { z = 4, visible = function() return t.current > 0 end,
      x = function() return t.current_x - swell end, y = function() return t.current_y - swell end,
      width = function() return t.current_width + 2 * swell end,
      height = function() return t.current_height + 2 * swell end,
      behavior = { x = spatial, y = spatial, width = spatial, height = spatial },
      stretch = theme.stretch and theme.stretch.drawer or nil,
      draw.surface { anchors = { fill = true }, radius = radius(), fill = "transparent",
        border = { width = 2, color = function() return look.ring(theme.color) end } } }
    rings[t] = ring
    join(t)
    return ring
  end

  S.WindowSwitcher.item = function(_, spec)
    return function(i, entry, s)
      local theme, kit = eva(), require("kit")
      local L, card, shots = require("themes.layouts.parts"), require("themes.layouts.window_card"), require("window_shots")
      local C, sp, r = theme.color, theme.space, radius()
      local count = math.floor(tonumber(entry.count) or 1)
      local function w() return s.area.width end
      local function h() return s.area.height end
      local function has() return shots.source(entry.address) ~= "" end
      local function stacked(depth)
        return draw.surface { x = depth * sp.xs, y = -depth * sp.xs, z = -depth, width = w, height = h, radius = r,
          visible = count > depth, fill = function() return C.surfaceContainerHighest end }
      end
      local picture = draw.clip({ anchors = { fill = true },
        draw.surface { anchors = { fill = true }, radius = r, fill = function() return C.surfaceContainerHigh end },
        ui.Item { anchors = { center_in = true }, width = 48, height = 48, visible = function() return not has() end,
          card.icon(entry.class, entry.initial_class, 48) },
        ui.Image { anchors = { fill = true }, fill_mode = "stretch", visible = has,
          source = function() return shots.source(entry.address) end } }, nil, r)
      local function pill() return math.max(20 + 2 * sp.s, math.min(math.max(40, w() - 2 * sp.s), 280)) end
      local caption = draw.surface { anchors = { bottom = true, horizontal_center = true, bottom_margin = sp.s }, z = 2,
        width = pill, height = 28, radius = look.round(L.control_round(28)),
        fill = function() return C.surfaceContainerHighest:alpha(.92) end,
        ui.Item { x = sp.s, y = 4, width = 20, height = 20, card.icon(entry.class, entry.initial_class, 20) },
        kit.text { x = sp.s * 2 + 20, y = 0, height = 28, vertical_alignment = "center",
          width = function() return math.max(0, pill() - 20 - 3 * sp.s) end, elide = "right",
          text = tostring(entry.title or ""), font_size = L.SIZE.body, color = kit.ink("hi") } }
      local badge = draw.surface { id = spec.id and (spec.id .. "-count-" .. i) or nil, z = 3,
        width = sp.xl, height = sp.xl, radius = look.round(sp.xl / 2), visible = count > 1,
        anchors = { top = true, right = true, top_margin = sp.xs, right_margin = sp.xs },
        fill = function() return C.primary end,
        L.label { anchors = { center_in = true }, text = tostring(count), color = function() return C.onPrimary end } }
      return ui.Item { anchors = { fill = true }, stacked(2), stacked(1), picture, caption, badge }
    end
  end

  S.WindowSwitcher.title = function() return ui.Item { visible = false } end
  S.WindowSwitcher.content = function() return ui.Item { anchors = { fill = true } } end
end
