-- eva's bar in Material: its panel's content edge to edge and the taskbar of
-- its windows, both made with `look = "bar"`, and each press of the bar's
-- (widget `bar_button`, `spec.radius` round, lit while `spec.lit()`): a wash
-- under the pointer, deeper pressed, the primary's while lit. A window is a
-- button with its icon and title over such a wash, lit while it has the
-- focus, and a mark on the bar's inner edge, wide for the focused window, a
-- dot for the rest. `own` (another dress's) rounds the plates its way
-- (`round(r)`), outlines them (`border(hovered)`) and adds its press
-- feedback (`feedback(area)`).
local ui = require("morf.ui")

return function(S, _, draw, own)
  own = own or {}
  -- eva's theme and kit, read once the shell has them.
  local function theme() return require("theme") end
  local function kit() return require("kit") end
  local function C() return theme().color end
  local function fade() return { duration = theme().duration.small, easing = theme().ease.standard } end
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

  -- A press's plate: the primary's while `lit()`, else the ink's under the
  -- pointer and deeper pressed (`props.on`'s, else `props.t`'s).
  local function plate(props, lit)
    local function on() return lit ~= nil and lit() == true end
    local t = props.t
    local hovered = props.on and props.on.hover or function() return t.hovered == true end
    props.fill_motion = fade()
    props.fill = function() return on() and C().primary:alpha(0.16) or C().onSurface:alpha(0) end
    props.states = {
      hover = function() return on() and C().primary:alpha(0.16) or C().onSurface:alpha(0.07) end,
      press = function() return on() and C().primary:alpha(0.22) or C().onSurface:alpha(0.13) end,
    }
    if own.border then props.border = own.border(hovered) end
    return draw.surface(props)
  end

  function S.bar_button(t, spec, node)
    if own.feedback then own.feedback(node) end
    return { background = plate({ anchors = { fill = true }, radius = round(spec.radius or 10), t = t, focus = true },
      spec.lit) }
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
        if own.feedback then own.feedback(s.area) end
        local function title() return (entry.title or "") ~= "" and entry.title or (entry.class or "") end
        return plate({ anchors = { fill = true }, radius = round(10), focus = s.cursor,
          on = { hover = s.hovered, press = s.pressed },
          ui.Row { x = 7, anchors = { vertical_center = true }, gap = 8, align = "center",
            icon(entry),
            kit().text { visible = spec.titles, elide = "right", text = title,
              font_size = theme().size.small, font_weight = 500,
              width = function() return math.max(0, (s.area.layout_width or 0) - size - 12) end,
              color = function() return s.focused() and C().onSurface or C().onSurfaceVariant end } } }, s.focused)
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
