-- Tsugumori's workspace rail: its geometry, and the look "rail" a workspace
-- indicator takes (draw/rail.lua; its motion, verbs.lua). A marker a
-- workspace, matching the right edge's level pills; the active one slides
-- hard between slots with a tick landing after it, and a switch traces the
-- lip and stands a HUD card out of the frame. The geometry keeps the level
-- pills on the right edge aligned. Upright (a phone, `model.bottom`) the
-- markers run along the bottom edge and the card rises out of it. The
-- accent is drawn in the desk's space, round the indicator's span.
local morf = require("morf")
local ui = require("morf.ui")
local draw = require("lib.kit.draw")
local theme = require("theme")
local kit = require("kit")
local stripes = require("skins.eva-tsugumori.stripes")
local unicase = require("lib.util.unicase")
local C = theme.color
-- The few drawing helpers the rail uses.
local P = {}
local STRENGTH = { faint = .13, quiet = .24, idle = .4, mark = .72, hot = 1 }
function P.line(strength) local a = STRENGTH[strength] return function() return C.primary:alpha(a) end end
function P.signal() return function() return C.primary end end
function P.ink(kind)
  if kind == "lo" then return function() return C.onSurfaceVariant end end
  return function() return C.primary end
end
function P.label(props)
  local text = props.text
  props.text = function() local t = type(text) == "function" and text() or text return unicase.upper(tostring(t or "")) end
  props.font_family = props.font_family or theme.font
  props.color = props.color or P.ink("lo")
  return ui.Text(props)
end
function P.brackets(spec)
  local w, h, l = spec.width, spec.height, spec.length or 8
  local d = ("M0 %g V0 H%g M%g 0 H%g V%g M%g %g V%g H%g M%g %g H0 V%g"):format(
    l, l, w - l, w, l, w, h - l, h, w - l, l, h, h - l)
  return ui.Path { width = w, height = h, view_box = { 0, 0, w, h }, d = d, fill_color = "transparent",
    stroke_color = spec.color, stroke_width = 1, stroke_cap = "square" }
end
function P.hatch(spec)
  return stripes.box { x = spec.x, y = spec.y, width = spec.width, height = spec.height,
    gap = spec.spacing or 6, weight = spec.weight or 1.5, color = spec.color }
end
local V = {}
-- How long a switch's motion is the tweens': the tick lands within it.
local SETTLE = theme.duration.large + 200
-- Each indicator's rail: by its live state while it is drawn, and by its
-- mark for the `workspace` verb.
local rails, marks = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })

function V.geometry(model)
  local w, h = model.desk_size()
  local item, gap = 14, 10
  local track = model.count * item + (model.count - 1) * gap
  -- `top`: where the markers start along their edge (down the left one, or
  -- across the bottom one from the desk's left).
  local along = model.bottom and w or h
  local from = model.bottom and model.start() or 0
  return { w = w, h = h, item = item, gap = gap, top = from + math.floor((along - track) / 2),
    pill_x = theme.LEFT / 2 - 3, bud_x = theme.LEFT + 8 }
end

-- The desk's box in the indicator's space, whose span starts half a gap
-- before the first marker; `thick()` is the indicator's thickness.
local function canvas(model, thick, props)
  local function g() return V.geometry(model) end
  props = props or {}
  props.width = function() return g().w end
  props.height = function() return g().h end
  if model.bottom then
    props.x = function() local G = g() return G.gap / 2 - G.top end
    props.y = function() return thick() - model.edge() end
  else
    props.x = 0
    props.y = function() local G = g() return G.gap / 2 - G.top end
  end
  return ui.Item(props)
end

--- The rail of indicator `t` (`spec.rail`, the rail's model) has no
--- ground of its own: the frame's band is it.
function V.background(t, spec)
  rails[t] = { model = spec.rail }
  return ui.Item {}
end

--- Workspace `i`'s marker (`s`: its item's state): across its edge 6
--- wide, along it `item` long, in the middle of its slot.
function V.item(t, i, s, thick)
  local model = rails[t].model
  local function id() return model.base(model.active()) + i - 1 end
  local function g() return V.geometry(model) end
  local props = { id = "rail-pill-" .. i, size = "none",
    fill = function() return C.primary end,
    opacity = function()
      if s.hovered() then return 1 end
      return model.occupied(id()) and .65 or .28
    end,
    behavior = { opacity = { duration = 180 } } }
  if model.bottom then
    props.x, props.width, props.height = function() return g().gap / 2 end, function() return g().item end, 6
    props.y = function() return thick() - theme.BORDER / 2 - 3 end
  else
    props.x, props.width, props.height = function() return g().pill_x end, 6, function() return g().item end
    props.y = function() return g().gap / 2 end
  end
  return draw.surface(props)
end

--- The accent of indicator `t`: the selector, its tick, the trace and
--- the card.
function V.indicator(t, spec, thick)
  local model = rails[t].model
  local W, H = 176, 92
  local function geometry() return V.geometry(model) end
  local function center(id)
    local g = geometry()
    return g.top + (id - model.base(id)) * (g.item + g.gap) + g.item / 2
  end
  local shown = morf.signal("tsugumori.rail.shown", false)
  local box = canvas(model, thick, { z = 1 })

  -- A marker: across its edge 6 wide, along it `item` long, at `centre`.
  local B = model.bottom
  local function marker(props, centre)
    if B then
      props.y = function() return model.edge() - theme.BORDER / 2 - 3 end
      props.height = 6
      props.width = function() return geometry().item end
    else
      props.x = function() return geometry().pill_x end
      props.width = 6
      props.height = function() return geometry().item end
    end
    props.size, props.fill, props.color = "none", props.color, nil
    local node = draw.surface(props)
    return node, function() return centre() - geometry().item / 2 end
  end

  -- The active marker has the same shape as every workspace slot and slides
  -- hard; a thin tick follows it on a longer tween and lands under it. Their
  -- place is their slot's (`at`, which a switch moves): at once when the
  -- rail is resized, on the tweens while a switch moves it.
  local at = morf.signal("tsugumori.rail.at", t.current)
  local moving = morf.signal("tsugumori.rail.moving", false)
  local function slot_centre()
    local g = geometry()
    return g.top + (at:get() - 1) * (g.item + g.gap) + g.item / 2
  end
  local hard = { duration = theme.duration.normal, easing = theme.ease.emphasized }
  local late = { duration = theme.duration.large, easing = theme.ease.emphasized }
  local AX = B and "x" or "y"
  for _, mark in ipairs { { "rail-tick", .45, late }, { "rail-selector", 1, hard } } do
    local node, start = marker({ id = mark[1], opacity = mark[2], color = function() return C.primary end },
      slot_centre)
    ui.claims(node, {
      a_switch = { when = moving, motion = mark[3], set = { [AX] = start } },
      rest = { set = { [AX] = start } },
    })
    ui.reparent(node, box)
  end
  local settled
  local function slide_to(to)
    moving:set(true)
    at:set(to)
    if settled then settled:cancel() end
    settled = morf.time.timer(SETTLE, function()
      settled = nil
      moving:set(false)
    end, false)
  end

  -- A switch sends a bright segment along the opening's lip from the old
  -- slot to the new, its head leading a glowing tail, and it fades there.
  local SEG = 44
  local along = B and "x" or "y"
  local function streak(alpha, inset, thick)
    local props = { gradient = function()
      return { angle = B and 90 or 180, stops = { C.primary:alpha(0), C.primary:alpha(alpha) } } end }
    if B then props.y, props.height, props.width = inset, thick, SEG
    else props.x, props.width, props.height = inset, thick, SEG end
    return draw.flat(props)
  end
  local trace = ui.Item { id = "rail-trace", opacity = 0, visible = false,
    streak(.4, 0, 8), streak(1, B and 3 or 2, 3) }
  if B then
    trace.y, trace.height, trace.width = function() return model.edge() - theme.BORDER - 3 end, 8, SEG
  else
    trace.x, trace.width, trace.height = theme.LEFT - 5, 8, SEG
  end
  ui.reparent(trace, box)
  local tracing
  local function untrace()
    if tracing then tracing:stop() tracing = nil end
    trace.visible, trace.opacity = false, 0
  end
  local function trace_to(from, to)
    untrace()
    if from == to then return end
    local a, b = center(from), center(to)
    local ahead = b > a
    -- Flipped about its middle on the way back: the head leads.
    trace[B and "scale_x" or "scale_y"] = ahead and 1 or -1
    local function lead(at) return ahead and at - SEG or at end
    trace[along], trace.visible = lead(a), true
    tracing = morf.animation.play { { parallel = {
      { node = trace, property = along, from = lead(a), to = lead(b), duration = 320, easing = "out_cubic" },
      { node = trace, property = "opacity", duration = 560, keyframes = {
        { at = 0, value = 0 }, { at = .08, value = 1 }, { at = .55, value = 1 }, { at = .64, value = .45 },
        { at = .72, value = 1 }, { at = 1, value = 0 } } },
    } }, on_finished = function(reason)
      if reason == "completed" then tracing = nil trace.visible = false end
    end }
  end

  -- -------------------------------------------------------------- card --
  local digits = kit.text { id = "rail-value", x = 12, y = 26, height = 36, font_size = 32,
    font_family = theme.font, font_weight = 300, morph = true,
    text = function() return ("%02d"):format(model.active()) end, color = function() return C.primary end }
  local meter = ui.Item { id = "rail-meter", x = 12, y = H - 22, width = W - 24, height = 6 }
  local CELL_GAP = 2
  local cell_w = (W - 24 - CELL_GAP * (model.count - 1)) / model.count
  for i = 1, model.count do
    local function id() return model.base(model.active()) + i - 1 end
    ui.reparent(draw.flat { x = (i - 1) * (cell_w + CELL_GAP), width = cell_w, height = 6,
      color = function()
        if id() == model.active() then return C.primary end
        return model.occupied(id()) and C.primary:alpha(.4) or C.primary:alpha(.08)
      end }, meter)
  end
  -- Where the card hides, past its edge, and where it stands out of it.
  local function hidden() return B and model.edge() + 12 or -W - 12 end
  local function out() return B and model.edge() - theme.BORDER - 8 - H or geometry().bud_x end
  local slide = B and "y" or "x"
  local card = ui.Item { id = "rail-swell", width = W, height = H, visible = false, opacity = 0,
    -- It follows the active marker along its edge.
    behavior = B and { x = { duration = 380, easing = "out_cubic" } } or { y = { duration = 380, easing = "out_cubic" } },
    stretch = kit.STRETCH,
    draw.surface { width = W, height = H, size = "none", fill = "transparent",
      border = { width = 1, color = P.line("quiet") } },
    P.brackets { width = W, height = H, length = 8, color = P.line("hot") },
    -- Header strip: code block, status chip, a stud.
    draw.flat { x = 8, y = 8, width = 98, height = 11, color = function() return C.primary end },
    kit.heading { id = "rail-title", text = "Workspace", level = "caption", x = 12, y = 6, width = 92,
      font_size = 10, ink = function() return C.surface end,
      active = function() return shown:get() end, reveal_delay = 0, decode_lead = 160, decode_stagger = 20 },
    draw.surface { x = 112, y = 8, width = 44, height = 11, size = "none", fill = "transparent",
      border = { width = 1, color = P.signal("accent") } },
    P.label { x = 112, y = 6, width = 44, height = 14, font_size = 10, horizontal_alignment = "center",
      color = P.ink("accent"),
      text = function() return model.occupied(model.active()) and "ACTIVE" or "EMPTY" end },
    draw.flat { x = W - 15, y = 9, width = 7, height = 7, color = P.line("mark") },
    draw.flat { x = 8, y = 23, width = W - 16, height = 1, color = P.line("quiet") },
    digits,
    P.label { x = 64, y = 32, text = function() return ("/%02d"):format(model.base(model.active()) + model.count - 1) end,
      font_size = 10, color = P.ink("lo") },
    P.label { x = 104, y = 32, width = W - 112, font_size = 10, color = P.ink("accent"), elide = "right",
      text = function()
        local n = 0
        local b = model.base(model.active())
        for i = b, b + model.count - 1 do if model.occupied(i) then n = n + 1 end end
        return ("OCC %02d/%02d"):format(n, model.count)
      end },
    P.hatch { x = 104, y = 52, width = W - 116, height = 8, spacing = 5, weight = 1.5, color = P.line("mark") },
    meter,
  }
  -- Along its edge it follows the active marker, kept on the screen.
  local function beside()
    local g = geometry()
    local span, size = B and g.w or g.h, B and W or H
    local from = B and model.start() or 0
    return math.max(from + 12, math.min(from + span - size - 12, center(model.active()) - size / 2))
  end
  if B then card.x, card.y = beside, hidden() else card.x, card.y = hidden(), beside end
  local shape = ui.SdfShape { id = "rail-swell-background", shape = "box", radius = 0,
    operation = "smooth_union", blend = 6, track = card, opacity = 0 }
  model.shape = shape
  ui.reparent(card, box)
  local motion, hide
  -- The card boots as it stands out: its outline traces in, a scan crosses it.
  local boot = require("skins.eva-tsugumori.boot")(theme).new(card, "rail-card",
    { brackets = false, register = false, z = 10 })
  local function cancel()
    if hide then hide:cancel() hide = nil end
    if motion then motion:stop() motion = nil end
  end
  local function close(immediate)
    cancel() shown:set(false) boot.stop(not immediate)
    if immediate then
      card.visible, card.opacity, shape.opacity = false, 0, 0
      card[slide] = hidden()
      return
    end
    motion = morf.animation.play { { parallel = {
      { node = card, property = slide, to = hidden(), duration = 260, easing = "in_out_quint" },
      { node = card, property = "opacity", to = 0, duration = 180 },
      { node = shape, property = "opacity", to = 0, duration = 180 },
    } }, on_finished = function(reason) if reason == "completed" then card.visible = false end end }
  end
  local function pop()
    local fresh = not card.visible
    cancel() shown:set(true) card.visible = true
    if fresh then boot.play(80) end
    motion = morf.animation.play { { parallel = {
      { node = card, property = slide, to = out(), duration = 340, easing = "out_expo" },
      { node = card, property = "opacity", to = 1, duration = 180 },
      { node = shape, property = "opacity", to = 1, duration = 180 },
      { node = digits, property = "translate_y", from = -8, to = 0, duration = 280, easing = "out_cubic" },
      { node = digits, property = "opacity", from = 0, to = 1, duration = 180 },
    } } }
    hide = morf.time.timer(model.hold(), function() hide = nil close(false) end, false)
  end

  local last = model.active()
  morf.effect("tsugumori.rail.follow", function()
    local id, on = model.active(), model.enabled()
    local changed, before = id ~= last, last
    last = id
    if not on then close(true) untrace()
    elseif changed then
      pop()
      if not require("themes.session").restoring then trace_to(before, id) end
    end
  end, { owner = box })
  -- A switch's `workspace` verb slides the selector and its tick to the new
  -- slot; landed, they are there.
  rails[t].switch = function(o)
    if (o.progress or 0) < 1 then slide_to(o.to) else at:set(o.to) end
  end
  marks[box] = rails[t]
  return box
end

--- The rail whose accent is `mark` (a `workspace` verb's target), or nil.
function V.of(mark) return marks[mark] end

return V
