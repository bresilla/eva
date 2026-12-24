-- The desktop kit under libadwaita's own package, after GNOME Shell: a
-- view switcher's pill for the tabs, heavy numerals, symbolic marks on
-- plain discs, status rows in the ink, and coloured avatars.
local ui = require("morf.ui")
local common = require("themes.kit_common")
local unicase = require("lib.util.unicase")
local get = common.get

-- GNOME's standalone colours, on a light and on a dark ground.
local SIGNALS = {
  ok = { "#007c3d", "#78e9ab" }, warn = { "#905400", "#ffc252" }, alert = { "#c30000", "#ff938c" },
  info = { "#007184", "#7bdff4" }, extra = { "#8939a4", "#dc8add" },
}
local MARKS = { ok = "check", warn = "priority_high", alert = "priority_high", info = "info_i" }

return function(theme)
  local M = require("themes.desk.calm")(theme)
  M.gnome = true
  M.WEIGHT = { display = 800, name = 700, title = 700 }

  local function wash(share) return function() return theme.color.onSurface:alpha(share) end end
  local function dark()
    local c = theme.color.surface
    return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b < 0.5
  end

  -- ----------------------------------------------------------- colours --

  function M.signal(kind)
    local pair = SIGNALS[kind]
    if not pair then return function() return theme.color.primary end end
    local light, night = require("morf").color(pair[1]), require("morf").color(pair[2])
    return function() return dark() and night or light end
  end
  local alert, warn = M.signal("alert"), M.signal("warn")
  function M.level(value, from, to)
    from, to = from or 70, to or 90
    return function()
      local v = tonumber(get(value)) or 0
      return v >= to and alert() or v >= from and warn() or theme.color.primary
    end
  end

  -- ------------------------------------------------------------- marks --

  local function kind_of(spec)
    return function() local k = get(spec.kind) return MARKS[k] and k or "info" end
  end

  --- A status mark: its symbol in the kind's colour on a disc of the ink,
  --- an alert's on a disc of its own.
  function M.emblem(spec)
    local size, kind = spec.size or 48, kind_of(spec)
    local function tone() return spec.color and get(spec.color) or M.signal(kind())() end
    return ui.Item { id = spec.id, x = spec.x, y = spec.y, anchors = spec.anchors, width = size, height = size,
      M.draw.surface { anchors = { fill = true }, size = "full",
        fill = function() return kind() == "alert" and tone() or theme.color.onSurface:alpha(0.1) end },
      M.icon(function() return MARKS[kind()] end, math.floor(size * 0.5),
        function() return kind() == "alert" and theme.color.surface or tone() end, { anchors = { center_in = true } }) }
  end

  --- A small label: the ink on a thin wash of it, unless it has a colour.
  local chip = M.chip
  function M.chip(spec)
    if not spec.filled then spec.color = spec.color or M.ink("hi") end
    return chip(spec)
  end

  -- A status row: the mark, a bold word and a dim line, on a plain card.
  local function banner(spec, default)
    local w, h, kind = spec.width, spec.size or default, kind_of(spec)
    local mark = h - 16
    local x = mark + 18
    local words = ui.Column { x = x, anchors = { vertical_center = true }, gap = 0,
      M.text { text = spec.title, width = w - x - 10, elide = "right", font_size = theme.size.small, font_weight = 700,
        color = M.ink("hi") } }
    if spec.subtitle then
      ui.reparent(M.text { text = spec.subtitle, width = w - x - 10, elide = "right", font_size = theme.size.small - 2,
        color = M.ink("lo") }, words)
    end
    return ui.Item { id = spec.id, x = spec.x, y = spec.y, width = w, height = h,
      M.draw.surface { anchors = { fill = true }, radius = 12,
        fill = function() return kind() == "alert" and alert():alpha(0.14) or theme.color.onSurface:alpha(0.06) end,
        fill_motion = { duration = theme.duration.small } },
      M.emblem { x = 8, y = 8, size = mark, kind = kind, color = spec.color },
      words }
  end
  function M.status_line(spec) return banner(spec, 46) end
  function M.status(spec) return banner(spec, 40) end

  --- A person: libadwaita's avatar, coloured by `name`, or their picture.
  function M.portrait(spec)
    return require("lib.kit.widgets").avatar { id = spec.id, x = spec.x, y = spec.y, anchors = spec.anchors,
      size = spec.size, text = unicase.upper(unicase.first(tostring(spec.name or "?"))), custom_image = spec.face or nil }
  end

  -- -------------------------------------------------------------- tabs --

  --- The panels' tabs, a view switcher: an icon beside each name in one
  --- pill, the current one on a raised plate that springs to the next.
  function M.skins.tabs(t, spec)
    local id, row_width = spec.tab_id or spec.id, spec.width_of or spec.width
    local list = type(spec.items) == "function" and spec.items() or spec.items
    local growing = spec.growing == true
    local pad, high, inset = growing and 0 or (spec.pad or 11), 40, 3
    local top = math.floor(((spec.height or 64) - high) / 2)
    local function span() return math.max(1, (get(row_width) or 0) - 2 * (spec.pad or 11)) end
    local function slot() return (span() - 2 * inset) / math.max(1, #list) end
    local name = "eva." .. tostring(id) .. ".switcher"
    local travelled = require("morf").signal(name .. ".travelled", false)
    local function place() return pad + inset + (math.max(1, t.current) - 1) * slot() end
    local plate = ui.Item { id = id and id .. "-tab-indicator", y = top + inset, height = high - 2 * inset, width = slot,
      stretch = { stiffness = 320, damping = 22, scale = 0.08, max = 0.16 } }
    ui.claims(plate, {
      placed = { when = function() return not travelled:get() end, motion = { duration = 0 }, set = { x = place } },
      moved = { motion = theme.spring.spatial, set = { x = place } } })
    local first
    require("morf").effect(name, function()
      local now = t.current
      if first and now ~= first then travelled:set(true) end
      first = first or now
    end, { owner = plate })
    local field = ui.Item { anchors = { fill = true },
      M.draw.surface { x = pad, y = top, width = span, height = high, size = "full", fill = wash(0.08) },
      ui.Sdf { id = id and id .. "-tab-field", anchors = { fill = true },
        ui.SdfShape { id = id and id .. "-tab-indicator-shape", shape = "box", radius = 9999, track = plate,
          fill_color = function() return dark() and theme.color.onSurface:alpha(0.18) or require("morf").color("#ffffff") end } } }
    return {
      indicator = plate, background = field,
      container = function() return ui.Item { anchors = { fill = true } } end,
      place = function(i)
        return { y = top, height = high, width = slot, x = function() return pad + inset + (i - 1) * slot() end }
      end,
      item = function(i, entry, s)
        local tag = spec.item_id and spec.item_id(i, entry) or ("tab-" .. i)
        local function ink() return theme.color.onSurface:alpha((s.current() or s.hovered()) and 1 or 0.7) end
        local row = ui.Row { anchors = { center_in = true }, gap = 7, align = "center",
          M.centred(20, 20, entry.icon_build and entry.icon_build(s.current, tag .. "-icon")
            or M.icon(entry.icon, 18, ink, { id = tag .. "-icon", fill = s.current })) }
        if not spec.icons_only then
          ui.reparent(M.text { text = entry.name, font_size = theme.size.small + 1, font_weight = 700, color = ink }, row)
        end
        return ui.Item { anchors = { fill = true },
          M.draw.surface { anchors = { fill = true, margins = inset }, size = "full",
            fill = function() return theme.color.onSurface:alpha(s.hovered() and not s.current() and 0.07 or 0) end,
            fill_motion = { duration = theme.duration.small },
            focus = function() return t.visual_focus and s.current() end, focus_width = 2,
            focus_color = function() return theme.color.primary end },
          row }
      end,
    }
  end

  return M
end
