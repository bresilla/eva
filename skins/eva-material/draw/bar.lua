-- eva's bar in Material: its panel's content edge to edge and the taskbar of
-- its windows, both made with `look = "bar"`, and each press of the bar's
-- (widget `bar_button`, `spec.radius` round, lit while `spec.lit()`): a wash
-- under the pointer, deeper pressed, the primary's while lit. A window is a
-- button with its icon and title over such a wash, lit while it has the
-- focus, and a mark on the bar's inner edge, wide for the focused window, a
-- dot for the rest. A round plate squares up pressed and springs back.
-- `own` (another dress's) rounds the plates its way (`round(r)`, no
-- squaring then), outlines them (`border(hovered)`), fades them on its
-- `motion`, keeps them unchanged pressed (`flat_press`) and adds its
-- press feedback (`feedback(area, id)`). Each press also wears what eva's
-- skin draws a layout's own area with: its keyboard focus, and
-- Tsugumori's press feedback.
local morf = require("morf")
local ui = require("morf.ui")

return function(S, _, draw, own)
  own = own or {}
  -- eva's theme and kit, read once the shell has them.
  local function theme() return require("theme") end
  local function kit() return require("kit") end
  local function C() return theme().color end
  local function fade() return own.motion or { duration = theme().duration.small, easing = theme().ease.standard } end
  local function round(r) return own.round and own.round(r) or r end
  local function bar(spec) return spec ~= nil and spec.look == "bar" end

  -- Each of `slots` of archetype `name`: eva's bar's own, else the one before.
  local function over(name, slots)
    S[name] = S[name] or {}
    local before = S[name]
    for slot, drawn in pairs(slots) do
      local prior = before[slot]
      before[slot] = function(t, spec, ...)
        if bar(spec) then return drawn(t, spec, ...) end
        if prior then return prior(t, spec, ...) end
      end
    end
  end

  -- Each layer of surface `node` at radius `r`, squarer while `pressed()`,
  -- moving on the press spring.
  local function squares(node, r, pressed)
    local layers, running, last = {}, nil, nil
    for _, layer in pairs(draw.surface_of(node).layers) do layers[#layers + 1] = layer end
    morf.effect("eva.bar.press." .. tostring(node), function()
      local to = pressed() and r * 0.45 or r
      if to == last then return end
      local first = last == nil
      last = to
      if running then running:stop() running = nil end
      local bounce = theme().bounce.press
      if first or not bounce.easing then
        for _, layer in ipairs(layers) do layer.radius = to end
        return
      end
      local steps = {}
      for _, layer in ipairs(layers) do
        steps[#steps + 1] = { node = layer, property = "radius", to = to, duration = bounce.duration,
          easing = bounce.easing }
      end
      running = morf.animation.play { { parallel = steps } }
    end, { owner = node })
  end

  -- A press's plate: the primary's while `lit()`, else the ink's under the
  -- pointer and deeper pressed (`props.on`'s, else `props.t`'s).
  local function plate(props, lit)
    local function on() return lit ~= nil and lit() == true end
    local t, r = props.t, props.radius
    local pressed = props.on and props.on.press or function() return t.down == true end
    local hovered = props.on and props.on.hover or function() return t.hovered == true end
    props.fill_motion, props.motion = fade(), fade()
    props.fill = function() return on() and C().primary:alpha(0.16) or C().onSurface:alpha(0) end
    local function over() return on() and C().primary:alpha(0.16) or C().onSurface:alpha(0.07) end
    props.states = {
      hover = over,
      press = own.flat_press and over or function()
        return on() and C().primary:alpha(0.22) or C().onSurface:alpha(0.13)
      end,
    }
    if own.border then props.border, props.behavior = own.border(hovered), { stroke_color = fade() } end
    local node = draw.surface(props)
    if not own.round then squares(node, r, pressed) end
    return node
  end

  -- The slots eva's skin draws a layout's own area with, for `t` named `id`.
  local function area(t, id, node)
    return S.Press and S.Press(t, { widget = "area", id = id }, node) or {}
  end

  function S.bar_button(t, spec, node)
    if own.feedback then own.feedback(node, spec.id) end
    local slots = area(t, spec.id, node)
    slots.background = plate({ anchors = { fill = true }, radius = round(spec.radius or 10), t = t }, spec.lit)
    return slots
  end

  -- A window's button as a Press's live state reads it.
  local LIVE = { hovered = "hovered", down = "pressed", visual_focus = "cursor" }
  local function live(s)
    return setmetatable({}, { __index = function(_, key)
      if LIVE[key] then return s[LIVE[key]]() end
      return s.area[key]
    end })
  end

  local function icon(entry)
    local hit = entry.icon or {}
    if hit.name then return ui.Icon { width = 22, height = 22, name = hit.name, source_width = 44, source_height = 44 } end
    if hit.path then return ui.Image { width = 22, height = 22, source = hit.path, fill_mode = "preserve_aspect_fit" } end
    return kit().icon("select_window", 22, function() return C().onSurfaceVariant end)
  end

  over("Panel", { content = function() return ui.Item { anchors = { fill = true } } end })
  over("AppDock", {
    background = function() return ui.Item {} end,
    item = function(_, spec)
      local size = spec.item_size or 48
      return function(_, entry, s)
        local id = s.area.id
        if own.feedback then own.feedback(s.area, id) end
        local function title() return (entry.title or "") ~= "" and entry.title or (entry.class or "") end
        local marks = {}
        for _, fill in pairs(area(live(s), id, s.area)) do
          if type(fill) == "function" then fill = fill() end
          if fill then marks[#marks + 1] = fill end
        end
        return plate({ anchors = { fill = true }, radius = round(10),
          on = { hover = s.hovered, press = s.pressed },
          ui.Row { x = 7, anchors = { vertical_center = true }, gap = 8, align = "center",
            icon(entry),
            kit().text { visible = spec.titles, elide = "right", text = title,
              font_size = theme().size.small, font_weight = 500,
              width = function() return math.max(0, (s.area.layout_width or 0) - size - 12) end,
              color = function() return s.focused() and C().onSurface or C().onSurfaceVariant end } },
          table.unpack(marks) }, s.focused)
      end
    end,
    indicator = function(_, spec)
      return function(_, _, s)
        local function long() return s.focused() and 18 or 5 end
        return draw.surface { width = long, height = 3, radius = round(2), z = 1,
          x = function() return ((s.area.layout_width or 0) - long()) / 2 end,
          y = function()
            if spec.side and spec.side() == "bottom" then return 0 end
            return (s.area.layout_height or 0) - 3
          end,
          fill = function() return s.focused() and C().primary or C().onSurfaceVariant:alpha(0.7) end,
          behavior = { width = { duration = theme().duration.small }, x = { duration = theme().duration.small } } }
      end
    end,
    content = function() return ui.Item { anchors = { fill = true } } end,
  })
end
