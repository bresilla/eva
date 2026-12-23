-- Pixel's desktop kit: the shared one (themes.desk.kit) with Pixel's own
-- cards, captions, charts and tabs. A card is a lined plate cut in steps; a
-- caption leads with a stair of three pixels; a chart is a straight line
-- over a fill that thins out in a dither; bars and radars are cut into
-- cells; a new number comes together over the old one.
local morf = require("morf")
local ui = require("morf.ui")
local channel = require("lib.util.channel")
local common = require("themes.kit_common")
local fx = require("skins.pixel.fx")
local get, clamp01 = common.get, common.clamp01

-- Rows 3 px high with a pixel between them, from the foot up.
ui.sdf_shape("pixel_rows", { params = {}, lua = [[
  function distance(p, half)
    local y = half.y - p.y
    return abs(y - floor(y / 4) * 4 - 1.5) - 1.5
  end
]] })

-- A square of 100 cut in three steps at each corner.
local STEPS = "M12 0H88V4H92V8H96V12H100V88H96V92H92V96H88V100H12V96H8V92H4V88H0V12H4V8H8V4H12Z"
local SVG = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><path d="%s"/></svg>'):format(STEPS)

return function(theme)
  local M = require("themes.desk.kit")(theme)
  M.quiet = false
  local C = theme.color
  local function line() return C.outlineVariant end

  -- ---------------------------------------------------------- outlines --

  --- Every expressive shape is the stepped square.
  function M.shape_path() return STEPS end
  function M.svg() return SVG end
  function M.shape(props)
    props.shape, props.duration, props.easing = nil, nil, nil
    props.view_box, props.d = { 0, 0, 100, 100 }, STEPS
    props.fill_color, props.color = props.color or props.fill_color, nil
    return ui.Path(props)
  end
  function M.sdf_shape(props)
    props.shape, props.duration, props.easing = nil, nil, nil
    props.source = SVG
    return ui.SdfShape(props)
  end

  -- -------------------------------------------------------------- text --

  --- A heading; a title comes together from its first letter each time its
  --- page is shown and as its words change.
  local heading = M.heading
  function M.heading(props)
    local still, level = props.still, props.level
    local active = props.active or props.scope and require("presentation").active(props.scope)
    local source, delay = props.text, props.reveal_delay and 120 or 0
    local node = heading(props)
    if still or (level ~= nil and level ~= "title") then return node end
    local front = fx.dissolve(node, { turn = fx.WAY.right, cell = 3 })
    local shown, words = nil, nil
    morf.effect("eva.pixel.heading." .. tostring(node), function()
      local on = active == nil or active() == true
      local now = tostring(get(source) or "")
      local fresh = on and (shown ~= true or now ~= words)
      shown, words = on, now
      if fresh and not require("themes.session").restoring then front.play(true, nil, delay) end
    end, { owner = node })
    return node
  end

  --- A number in a box `digits` wide, a new one coming together over the
  --- old.
  function M.morph_number(spec)
    local size, n = spec.size, spec.digits or 3
    return M.text { id = spec.id, x = spec.x, y = spec.y, anchors = spec.anchors, width = n * math.floor(size * 0.62 + 0.5),
      height = size, font_size = size, font_weight = spec.weight or 700, font_family = spec.font, color = spec.color,
      horizontal_alignment = "center", vertical_alignment = "center", morph = true,
      text = function()
        local s = tostring(spec.value() or "")
        return #s > n and s:sub(-n) or s
      end }
  end

  --- A small tag, 15 high.
  local chip = M.chip
  function M.chip(spec)
    local node = chip(spec)
    node.height = 15
    return node
  end

  -- A stair of three pixels in `color`, `px` each.
  local function stair(color, px, props)
    props.width, props.height, props.fill_color = 2 * px, 2 * px, color
    for i, at in ipairs { { 0, 0 }, { 0, 1 }, { 1, 1 } } do
      props[i] = ui.SdfShape { shape = "box", x = at[1] * px, y = at[2] * px, width = px, height = px }
    end
    return fx.field(props)
  end

  --- A caption row: the stair, the words, a row of dots to its end or to
  --- the note there.
  function M.caption(spec)
    local w = spec.width
    local words = M.label { x = 14, y = -2, height = 18, text = spec.text, size = theme.size.small - 1, font_weight = 600,
      color = M.ink("hi"), elide = "right", width = function() return math.max(0, (get(w) or 0) - 20) end }
    local measure = M.label { text = spec.text, size = theme.size.small - 1, font_weight = 600, height = 18, opacity = 0 }
    local note = spec.note and M.label { y = -2, height = 18, text = spec.note, anchors = { right = true },
      horizontal_alignment = "right" } or nil
    local function from() return 14 + (measure.layout_width or 0) + 8 end
    local function upto() return (get(w) or 0) - (note and (note.layout_width or 0) + 8 or 0) end
    return ui.Item { id = spec.id, x = spec.x, y = spec.y, width = w, height = 14, measure, words,
      stair(spec.color or M.signal("accent"), 3, { y = 4 }),
      fx.field { x = from, y = 8, height = 1, fill_color = line, width = function() return math.max(0, upto() - from()) end,
        visible = function() return upto() > from() end,
        ui.SdfShape { shape = "box", anchors = { fill = true }, repeat_cell = 1, repeat_gap = 3 } },
      note }
  end

  --- Label and value lines, a rule of dots under each.
  function M.facts(rows, width, row_h, label_w)
    row_h, label_w = row_h or 17, label_w or math.floor(width * 0.5)
    local size = math.min(theme.size.small - 1, math.floor(row_h * 0.72))
    local top = math.floor((row_h - size * 1.3) / 2)
    local node = { width = width, height = #rows * row_h }
    for k, row in ipairs(rows) do
      local y = (k - 1) * row_h
      node[#node + 1] = M.text { x = 2, y = y + top, text = (tostring(get(row[1]) or ""):gsub(":$", "")), font_size = size,
        color = M.ink("lo"), width = label_w - 4, elide = "right" }
      node[#node + 1] = M.text { x = label_w, y = y + top, text = row[2], font_size = size, font_weight = 500,
        color = M.ink("hi"), width = width - label_w - 2, elide = "left", horizontal_alignment = "right" }
      if k < #rows then
        node[#node + 1] = M.draw.flat { y = y + row_h - 1, width = width, height = 1, color = function() return line():alpha(0.5) end }
      end
    end
    return ui.Item(node)
  end

  -- -------------------------------------------------------- containers --

  local collector
  --- While a collector is set, each card is told to it too, for the order
  --- they come in; a card draws its own ground all the same.
  function M.collect(list) collector = list end

  --- A card: a plate cut in steps under a hairline.
  function M.card(props)
    props.size, props.radius = "large", nil
    if props.color == nil then props.color = function() return C.surfaceContainer end end
    if props.border_width == nil then props.border_width, props.border_color = 1, line end
    props.fill, props.color = props.color, nil
    props.border = { width = props.border_width, color = props.border_color }
    props.border_width, props.border_color = nil, nil
    if props.behavior and props.behavior.color then props.fill_motion, props.behavior.color = props.behavior.color, nil end
    local node = M.draw.surface(props)
    if collector then
      collector[#collector + 1] = { node = node, radius = 0, color = "transparent",
        shape = ui.SdfShape { shape = "box", track = node, opacity = 0 } }
    end
    return node
  end

  --- The ground of a window over the desk: a lined plate in the frame's
  --- corners.
  function M.window_ground(props)
    props.radius = props.radius > 0 and theme.ROUNDING or 0
    props.fill, props.color, props.size = props.color, nil, "window"
    props.border = { width = props.border_width, color = props.border_color }
    props.border_width, props.border_color = nil, nil
    return M.draw.surface(props)
  end

  --- A radius as Pixel cuts it: never past its largest corner.
  function M.round(r) return math.min(r, math.floor(theme.ROUNDING / 6 + 0.5) * 3) end

  --- The highlight under a list's chosen row: a stepped plate riding
  --- `track`, with a stair of the accent at its start.
  function M.selection(spec)
    local track = spec.track
    return ui.Sdf { id = spec.id, x = spec.x, y = spec.y, width = spec.width, height = spec.height,
      anchors = spec.anchors or (spec.width == nil and { fill = true } or nil), z = spec.z or -1,
      M.draw.box({ track = track, fill_color = spec.color or function() return C.onSurface:alpha(0.1) end }, "medium") }
  end

  --- The well a text input sits in: a lined plate whose line turns to the
  --- accent on focus as cells run along its foot, or to the error's.
  function M.field(spec)
    local w, h = spec.width, spec.height or 48
    local focused = spec.focused or function() return false end
    local bad = spec.error or function() return false end
    local function tone() return bad() and C.error or C.primary end
    local foot = fx.wipe { cell = 3, turn = 0, anchors = { fill = true }, fuzz = 60,
      at = function() return (focused() or bad()) and (get(w) or 0) + 80 or 0 end,
      behavior = { at = { duration = theme.duration.large, easing = fx.OUT } } }
    local node = { id = spec.id, x = spec.x, y = spec.y, anchors = spec.anchors, width = w, height = h, visible = spec.visible,
      M.draw.surface { anchors = { fill = true }, size = "medium", fill = function() return C.surfaceContainerLow end,
        border = { width = 1, color = function() return (focused() or bad()) and tone() or line() end },
        behavior = { stroke_color = { duration = theme.duration.small } } } }
    for _, child in ipairs(spec) do node[#node + 1] = child end
    node[#node + 1] = fx.field { height = 3, anchors = { left = true, right = true, bottom = true, left_margin = 6, right_margin = 6 },
      fill_color = tone, foot }
    return ui.Item(node)
  end

  --- What comes in with a list's row, and goes with it.
  function M.enter(index)
    return { opacity = 0, duration = theme.duration.small, easing = "steps(4)", delay = math.min((index or 1) - 1, 10) * 20 }
  end
  function M.leave() return { opacity = 0, duration = theme.duration.small, easing = "steps(4)" } end

  --- Pushes `node` out of the way of drawer `d` as it opens.
  function M.ride(name, node, d, distance)
    morf.effect("eva.ride." .. name, function()
      if d.manual then
        local far = distance()
        local follow = { node = d.panel, property = "translate_x", offset = far }
        if far >= 0 then follow.min = 0 else follow.max = 0 end
        ui.follow(node, "translate_x", follow)
        return
      end
      local to = d.open:get() and distance() or 0
      morf.animation.play { { node = node, property = "translate_x", to = to, duration = theme.duration.normal, easing = "out_cubic" } }
    end, { owner = node })
  end

  -- ------------------------------------------------------------ charts --

  -- `color` over a box, whole at the top and thinning to nothing at its
  -- foot in a dither, seen through `mask`.
  local function dither(color, share, h, mask)
    return fx.field { anchors = { fill = true }, fill_color = function() return get(color):alpha(share) end, mask = mask,
      fx.wipe { cell = 3, turn = fx.WAY.up, fuzz = h * 1.5, at = h * 1.32, anchors = { fill = true } } }
  end

  --- A history chart, its spec the shared kit's.
  function M.chart(spec)
    local w, h, PAD = spec.width, spec.height, 4
    local color = spec.color or M.signal("accent")
    local first, feed_first = channel.from(spec.first)
    local second, feed_second
    if spec.second then second, feed_second = channel.from(spec.second) end
    local function bottom() return get(spec.bottom) or 0 end
    local function top()
      if type(spec.top) == "function" then return math.max(bottom() + 1e-9, spec.top()) end
      if spec.top then return spec.top end
      local peak = math.max(bottom(), first:peak() or 0, second and second:peak() or 0)
      return math.max(peak * 1.15, bottom() + (spec.floor or 1))
    end
    local function plot(kind)
      return function()
        return { kind = kind, smooth = false, width = w, height = h, samples = spec.samples, bottom = bottom(), top = top(),
          pad_top = PAD, pad_bottom = PAD }
      end
    end
    local function trace(series, ink, width)
      return ui.Path { anchors = { fill = true }, view_box = { 0, 0, w, h }, series = series.id, plot = plot("line"),
        fill_color = "transparent", stroke_color = ink, stroke_width = width, stroke_cap = "butt", stroke_join = "miter" }
    end
    local box = { id = spec.id, width = w, height = h,
      M.draw.surface { anchors = { fill = true }, size = "medium", fill = function() return C.surfaceContainerLow end,
        border = { width = 1, color = line } },
      dither(color, (spec.emphasis or spec.hatch) and 0.7 or 0.5, h, ui.Path { width = w, height = h, view_box = { 0, 0, w, h },
        series = first.id, plot = plot("area"), fill_color = "#ffffff" }),
      second and trace(second, M.signal("extra"), 1.5) or nil }
    box[#box + 1] = trace(first, color, 2)
    box[#box + 1] = M.draw.flat { x = w - 7, width = 6, height = 6, color = M.ink("hi"),
      y = function()
        local v = clamp01(((first:last() or bottom()) - bottom()) / math.max(1e-9, top() - bottom()))
        return h - PAD - (h - 2 * PAD) * v - 3
      end,
      behavior = { y = { duration = theme.duration.normal, easing = "steps(6)" } } }
    if not spec.caption then box.x, box.y, box.anchors = spec.x, spec.y, spec.anchors end
    local node = ui.Item(box)
    feed_first(node)
    if feed_second then feed_second(node) end
    if not spec.caption then return node, top end
    return ui.Column { x = spec.x, y = spec.y, anchors = spec.anchors, gap = 6,
      M.caption { width = w, text = spec.caption, color = color,
        note = spec.scale and function() return spec.scale(top()) end or nil }, node }, top
  end

  --- Bars cut into cells, one bar a value.
  function M.spectrum(spec)
    local w, h = spec.width, spec.height
    local bars, feed = channel.from(spec.channel or spec.values, { size = 512 })
    local node = ui.Item { id = spec.id, x = spec.x, y = spec.y, anchors = spec.anchors, width = w, height = h,
      fx.field { anchors = { fill = true }, fill_color = spec.color or M.signal("accent"),
        ui.SdfShape { shape = "pixel_rows", anchors = { fill = true } },
        mask = ui.Path { width = w, height = h, view_box = { 0, 0, w, h }, series = bars.id, fill_color = "#ffffff",
          plot = { kind = "bars", width = w, height = h, gap = spec.gap or 2, radius = 0, min_bar = 3, mirror = spec.mirror == true } } } }
    feed(node)
    return node
  end

  --- The values as a straight-edged web over rings of the same shape, its
  --- fill a dither.
  function M.radar(spec)
    local s, axes = spec.size, spec.axes or 6
    local c, R = s / 2, s / 2 - 4
    local color = spec.color or M.signal("accent")
    local function web(at)
      local d = {}
      for k = 0, axes - 1 do
        local a, r = math.rad(360 * k / axes), at(k + 1)
        d[#d + 1] = ("%s%.1f %.1f"):format(k == 0 and "M" or "L", c + r * math.sin(a), c - r * math.cos(a))
      end
      return table.concat(d) .. "Z"
    end
    local function values()
      local v = get(spec.values) or {}
      return web(function(k) return R * math.max(0.08, clamp01(v[k] or 0)) end)
    end
    local rings = web(function() return R end) .. web(function() return R * 2 / 3 end) .. web(function() return R / 3 end)
    local function path(props)
      props.view_box = { 0, 0, s, s }
      if not props.width then props.anchors = { fill = true } end
      return ui.Path(props)
    end
    return ui.Item { id = spec.id, x = spec.x, y = spec.y, anchors = spec.anchors, width = s, height = s,
      path { d = rings, fill_color = "transparent", stroke_color = line, stroke_width = 1 },
      fx.field { anchors = { fill = true }, fill_color = function() return get(color):alpha(0.7) end,
        fx.wipe { cell = 3, turn = 0, fuzz = 4096, at = 2300, anchors = { fill = true } },
        mask = path { width = s, height = s, d = values, fill_color = "#ffffff" } },
      path { d = values, fill_color = "transparent", stroke_color = color, stroke_width = 2, stroke_join = "miter" } }
  end

  -- ---------------------------------------------------------- controls --

  --- The dashboard's and the panels' tabs, as the package draws a shell's:
  --- the current one on a plate of the accent that streaks to the next.
  function M.skins.tabs(t, spec)
    local s = {}
    for key, value in pairs(spec) do s[key] = value end
    s.tab_id, s.width_of = spec.tab_id or spec.id, spec.width_of or spec.width
    s.height, s.pad = spec.height or 64, spec.pad or 11
    return M.skins.shell_tabs(t, s)
  end

  M.dress = {}
  return M
end
