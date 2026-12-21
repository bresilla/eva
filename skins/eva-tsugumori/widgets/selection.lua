-- Tsugumori's day grid: a calendar's month in framed cells, the one
-- Selection widget of eva's that the skin package does not draw. It keeps
-- the archetype's layout and moves one block between the days, a shutter,
-- not a spring.
local morf = require("morf")
local ui = require("morf.ui")
local unicase = require("lib.util.unicase")
local stripes = require("skins.eva-tsugumori.stripes")
local stroke = require("skins.eva-tsugumori.strokes")

return function(S, theme, M, hud)
  local C = theme.color

  local quick = { duration = 140, easing = "out_cubic" }

  local function label_of(v)
    if type(v) == "table" then return tostring(v.label or v.name or v.text or v.caption or v.title or "") end
    return tostring(v)
  end

  local function nothing() return ui.Item {} end

  local seq = 0

  local function key(name) seq = seq + 1 return "tsugumori.selection." .. name .. "." .. seq end

  local N = 14

  local function expo(u) return u >= 1 and 1 or 1 - 2 ^ (-10 * u) end

  local function cubic(u) return 1 - (1 - u) ^ 3 end

  --- Moves `node` from box `a` to box `b` ({x, y, w, h}): the leading edge
  --- of each axis on an exponential snap in the first 45 %, the trailing
  --- one on a cubic from a quarter of the way.
  local function travel(node, a, b, duration)
    local tracks = {}
    for _, axis in ipairs { { "x", "width", 1, 3 }, { "y", "height", 2, 4 } } do
      local l0, r0 = a[axis[3]], a[axis[3]] + a[axis[4]]
      local l1, r1 = b[axis[3]], b[axis[3]] + b[axis[4]]
      if l0 == l1 and r0 == r1 then
        node[axis[1]], node[axis[2]] = l1, r1 - l1
      else
        local forward = l1 >= l0
        local pos, len = {}, {}
        for i = 0, N do
          local u = i / N
          local function edge(from, to, leading)
            local k = leading and expo(math.min(1, u / 0.45)) or cubic(math.max(0, (u - 0.25) / 0.75))
            return from + (to - from) * k
          end
          local l = edge(l0, l1, not forward)
          local r = edge(r0, r1, forward)
          pos[#pos + 1] = { at = u, value = l }
          len[#len + 1] = { at = u, value = math.max(0, r - l) }
        end
        tracks[#tracks + 1] = { node = node, property = axis[1], duration = duration, keyframes = pos }
        tracks[#tracks + 1] = { node = node, property = axis[2], duration = duration, keyframes = len }
      end
    end
    if #tracks == 0 then return nil end
    return morf.animation.play { { parallel = tracks } }
  end

  --- A track (any node: it may draw) following the current entry's box
  --- through `fit(x, y, w, h)`.
  local function glide(t, fit, track)
    track = track or ui.Item {}
    track.visible = function() return t.current > 0 end
    local last, running
    morf.effect(key("glide"), function()
      local x, y, w, h = t.current_x, t.current_y, t.current_width, t.current_height
      if t.current < 1 or w <= 0 or h <= 0 then return end
      local box = { fit(x, y, w, h) }
      if not last then
        track.x, track.y, track.width, track.height = box[1], box[2], box[3], box[4]
      elseif box[1] ~= last[1] or box[2] ~= last[2] or box[3] ~= last[3] or box[4] ~= last[4] then
        if running then running:stop() end
        local far = math.abs(box[1] - last[1]) + math.abs(box[2] - last[2])
        running = travel(track, { track.x or last[1], track.y or last[2], track.width or last[3],
          track.height or last[4] }, box, math.floor(math.min(380, 220 + far * 0.4)))
      end
      last = box
    end, { owner = track })
    return track
  end

  local function inset(d) return function(x, y, w, h) return x + d, y + d, math.max(0, w - 2 * d), math.max(0, h - 2 * d) end end

  --- A square block on `track`: `fill` (a colour binding), `edge` (a
  --- frame colour), `hatch` (a hatched run inside, its colour), `corners`.
  local function block(track, o)
    o = o or {}
    local parts = {}
    if o.fill then
      parts[#parts + 1] = ui.Sdf { anchors = { fill = true },
        ui.SdfShape { shape = "box", radius = 0, track = track, fill_color = o.fill } }
    end
    if o.hatch then
      ui.reparent(ui.Item { anchors = { fill = true }, clip = true,
        stripes.box { width = 480, height = 120, gap = 7, weight = 2, color = o.hatch } }, track)
    end
    if o.edge then
      ui.reparent(ui.Rect { anchors = { fill = true }, color = "transparent", border_width = 1,
        border_color = o.edge }, track)
    end
    if o.corners then
      ui.reparent(hud().corners { length = o.corners, weight = 2, color = function() return C.primary end }, track)
    end
    parts[#parts + 1] = track
    return ui.Item { anchors = { fill = true }, table.unpack(parts) }
  end

  --- An entry's frame: a hairline brighter under the pointer, a faint
  --- wash pressed or hovered, the keyboard's brackets on the current one.
  local function frame(t, s, props)
    props = props or {}
    return ui.Item { anchors = props.anchors or { fill = true },
      ui.Rect { anchors = { fill = true }, color = function()
          return C.primary:alpha(s.down() and .18 or (s.hovered() and .055 or 0)) end,
        behavior = { color = quick } },
      props.bare and nil or ui.Rect { anchors = { fill = true }, color = "transparent", border_width = 1,
        border_color = function() return s.hovered() and stroke(C, "hover") or stroke(C, "quiet") end,
        behavior = { border_color = { duration = 180 } } },
      hud().corners { length = 5, weight = 2, color = function() return C.primary end,
        visible = function() return t.visual_focus and s.current() end } }
  end

  local function caps(text, props)
    props = props or {}
    props.text = unicase.caps(tostring(text))
    return M.menu_label(props)
  end

  local function delegated(spec, slots)
    if spec.delegate then slots.indicator = nothing() end
    return slots
  end

  --- A month on a hairline lattice; the blanks hatched; the chosen day a
  --- primary block that shutters across the weeks.
  function S.day_grid(t, spec)
    local track = glide(t, inset(1))
    return delegated(spec, {
      background = nothing(),
      indicator = block(track, { fill = function() return C.primary end }),
      item = function(_, value, s)
        local text = label_of(value)
        if text == "" or (type(value) == "table" and value.blank) then
          return ui.Item { anchors = { fill = true },
            ui.Item { anchors = { fill = true, margins = 1 }, clip = true,
              stripes.box { width = 80, height = 80, gap = 6, weight = 1, color = function() return stroke(C, "quiet") end } },
            ui.Rect { anchors = { fill = true }, color = "transparent", border_width = 1,
              border_color = function() return stroke(C, "quiet") end } }
        end
        local n = tonumber(text)
        return ui.Item { anchors = { fill = true },
          frame(t, s),
          caps(n and ("%02d"):format(n) or text, { anchors = { center_in = true },
            color = function() return s.current() and C.onPrimary or C.onSurface end }) }
      end,
    })
  end
end
