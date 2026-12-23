-- Pixel's workspace rail: its geometry, and the look "rail" a workspace
-- indicator takes (morf's Workspaces; its motion, verbs.lua). A pixel a
-- workspace, larger where there are windows; the active one is a bar of
-- the accent, and a switch sends a run of cells down the edge from the old
-- one to the new. The new number comes together on a card beside it.
-- Upright (a phone, `model.bottom`) it all runs along the bottom edge.
local morf = require("morf")
local ui = require("morf.ui")
local fx = require("skins.pixel.fx")
local theme = require("theme")
local kit = require("kit")
local C = theme.color

local V = {}
local rails, marks = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local WIDE = 6

function V.geometry(model)
  local w, h = model.desk_size()
  local item, gap = 14, 10
  local track = model.count * item + (model.count - 1) * gap
  local along = model.bottom and w or h
  local from = model.bottom and model.start() or 0
  return { w = w, h = h, item = item, gap = gap, top = from + math.floor((along - track) / 2),
    pill_x = math.floor(theme.LEFT / 2 - WIDE / 2), bud_x = theme.LEFT + 8 }
end

-- The desk's box in the indicator's space, which starts half a gap before
-- the first mark; `thick()` is the indicator's thickness.
local function canvas(model, thick)
  local function g() return V.geometry(model) end
  local props = { z = 1, width = function() return g().w end, height = function() return g().h end }
  if model.bottom then
    props.x = function() local G = g() return G.gap / 2 - G.top end
    props.y = function() return thick() - model.edge() end
  else
    props.x, props.y = 0, function() local G = g() return G.gap / 2 - G.top end
  end
  return ui.Item(props)
end

--- The rail of indicator `t` has no ground of its own: the frame is it.
function V.background(t, spec)
  rails[t] = { model = spec.rail }
  return ui.Item {}
end

--- Workspace `i`'s mark: 6 px where it has windows, 4 where it has none.
function V.item(t, i, s, thick)
  local model = rails[t].model
  local function id() return model.base(model.active()) + i - 1 end
  local function size() return (model.occupied(id()) or s.hovered()) and WIDE or 4 end
  local function middle() local g = V.geometry(model) return g.gap / 2 + g.item / 2 - size() / 2 end
  local function across()
    return (model.bottom and thick() - theme.BORDER / 2 or V.geometry(model).pill_x + WIDE / 2) - size() / 2
  end
  return kit.draw.flat { id = "rail-pill-" .. i, width = size, height = size,
    x = model.bottom and middle or across, y = model.bottom and across or middle,
    color = function() return s.hovered() and C.primary or C.onSurface end,
    opacity = function() return s.hovered() and 1 or model.occupied(id()) and .7 or .3 end,
    behavior = { opacity = { duration = theme.duration.small } } }
end

--- The accent of indicator `t`: the bar, the run a switch sends and the
--- card.
function V.indicator(t, _, thick)
  local model = rails[t].model
  local B, W, H = model.bottom, 132, 84
  local box = canvas(model, thick)
  local function g() return V.geometry(model) end
  local function centre(slot) local G = g() return G.top + (slot - 1) * (G.item + G.gap) + G.item / 2 end
  local function slot_of(id) return id - model.base(id) + 1 end
  local function band(props)
    if B then
      props.y, props.height = function() return model.edge() - theme.BORDER / 2 - WIDE / 2 end, WIDE
    else
      props.x, props.width = function() return g().pill_x end, WIDE
    end
    return props
  end

  local at = morf.signal("pixel.rail.at", t.current)
  local LONG = 22
  local function start() return centre(at:get()) - LONG / 2 end
  local bar = kit.draw.flat(band { id = "rail-selector", color = function() return C.primary end,
    [B and "x" or "y"] = start, [B and "width" or "height"] = LONG })
  ui.reparent(bar, box)
  local arrive = fx.dissolve(bar, { from = function(w, h) return w / 2, h / 2 end, cell = 2, open = "duration_normal" })

  -- The run: a lane between the two slots with a band of cells going down it.
  local cells = fx.wipe { cell = 3, anchors = { fill = true }, band = 30, fuzz = 60, at = 0 }
  local lane = fx.field(band { id = "rail-trace", visible = false, fill_color = function() return C.primary end, cells })
  ui.reparent(lane, box)
  local running
  local function run(from, to)
    if running then running:stop() running = nil end
    local d = fx.ms("duration_long")
    if from == to or d <= 0 then return end
    local a, b = centre(from), centre(to)
    local long = math.abs(b - a) + LONG
    lane[B and "x" or "y"], lane[B and "width" or "height"] = math.min(a, b) - LONG / 2, long
    cells.turn = B and (b > a and fx.WAY.right or fx.WAY.left) or (b > a and fx.WAY.down or fx.WAY.up)
    cells.at, lane.visible = 0, true
    running = morf.animation.play { { node = cells, property = "at", to = long + 110, duration = d, easing = fx.OUT },
      on_finished = function(reason) if reason == "completed" then running = nil lane.visible = false end end }
  end

  -- -------------------------------------------------------------- card --
  local function beside()
    local G = g()
    local size = B and W or H
    local from = B and model.start() or 0
    return math.max(from + 12, math.min(from + (B and G.w or G.h) - size - 12, centre(slot_of(model.active())) - size / 2))
  end
  local function out() return B and model.edge() - theme.BORDER - 8 - H or g().bud_x end
  local row = { x = 16, y = H - 20 }
  for i = 1, model.count do
    local function id() return model.base(model.active()) + i - 1 end
    row[#row + 1] = kit.draw.flat { x = (i - 1) * 10, width = 6, height = 6,
      color = function()
        if id() == model.active() then return C.primary end
        return C.onSurface:alpha(model.occupied(id()) and .6 or .16)
      end }
  end
  local card = ui.Item { id = "rail-swell", width = W, height = H, visible = false,
    x = B and beside or out, y = B and out or beside,
    kit.draw.surface { anchors = { fill = true }, size = "large", fill = function() return C.surface end,
      border = { width = 1, color = function() return C.outlineVariant end } },
    kit.text { id = "rail-value", x = 14, y = 10, height = 46, font_size = 52, vertical_alignment = "center", morph = true,
      text = function() return ("%d"):format(model.active()) end, color = function() return C.primary end },
    kit.label { x = 14, y = 14, width = W - 28, horizontal_alignment = "right", text = "Workspace", color = kit.ink("lo") },
    kit.label { x = 14, y = 32, width = W - 28, horizontal_alignment = "right",
      text = function() return model.occupied(model.active()) and "In use" or "Empty" end, color = kit.ink("hi") },
    ui.Item(row) }
  model.shape = ui.SdfShape { id = "rail-swell-background", shape = "box", track = card, opacity = 0 }
  ui.reparent(card, box)
  local front = fx.dissolve(card, { turn = B and fx.WAY.up or fx.WAY.right, cell = 4, ink = function() return C.primary end })
  local hide
  local function close(at_once)
    if hide then hide:cancel() hide = nil end
    if at_once then front.stop() card.visible = false return end
    front.play(false, function() card.visible = false end)
  end
  local function pop()
    if hide then hide:cancel() end
    if not card.visible then card.visible = true front.play(true) end
    hide = morf.time.timer(model.hold(), function() hide = nil close(false) end, false)
  end

  local last = model.active()
  morf.effect("pixel.rail.follow", function()
    local id, on = model.active(), model.enabled()
    local changed = id ~= last
    last = id
    if not on then close(true) elseif changed then pop() end
  end, { owner = box })
  rails[t].switch = function(o)
    if o.to == at:get() then return end
    local from = at:get()
    at:set(o.to)
    if (o.progress or 0) < 1 or not o.release or not o.release.land then
      run(from, o.to)
      arrive.play(true)
    end
  end
  marks[box] = rails[t]
  return box
end

--- The rail whose accent is `mark` (a `workspace` verb's target), or nil.
function V.of(mark) return marks[mark] end

return V
