-- Material's day grid: a calendar's month of day discs, the one Selection
-- widget of eva's that the skin package does not draw. It keeps the
-- archetype's layout and moves the chosen disc between the days.
local morf = require("morf")
local ui = require("morf.ui")
local draw = require("lib.kit.draw")

return function(S, theme, M)
  local function C() return theme.color end

  local function quick() return { duration = theme.duration.small, easing = theme.ease.standard } end

  local function label_of(v)
    if type(v) == "table" then return tostring(v.label or v.name or v.text or v.caption or v.title or "") end
    return tostring(v)
  end

  local function nothing() return ui.Item {} end

  local seq = 0

  local function key(name) seq = seq + 1 return "eva.material.selection." .. name .. "." .. seq end

  local N = 18

  local function eased(curve, u) return morf.easing.value(curve, math.max(0, math.min(1, u))) end

  --- Moves `node` from box `a` to box `b` ({x, y, w, h}): on each axis the
  --- leading edge on the emphasized-decelerate curve in the first 55 %,
  --- the trailing one on the standard curve from a fifth of the way.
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
            local k = leading and eased(theme.ease.emphasized_decel, u / 0.55)
              or eased(theme.ease.standard, (u - 0.2) / 0.8)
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

  --- An invisible track following the current entry's box through
  --- `fit(x, y, w, h)`; it squashes as it lands (M.STRETCH).
  local function glide(t, fit, on_move)
    local track = ui.Item { visible = function() return t.current > 0 end, stretch = M.STRETCH }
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
        local duration = math.floor(math.min(560, 340 + far * 0.6))
        running = travel(track, { track.x or last[1], track.y or last[2], track.width or last[3],
          track.height or last[4] }, box, duration)
        if on_move then on_move(duration) end
      end
      last = box
    end, { owner = track })
    return track
  end

  local function round(h) return h / 2 end

  --- The moving layer: a field box of `radius` (a number or a function of
  --- the track's height) in `color` on `track`, `extra` nodes inside it.
  local function plate(track, radius, color, extra)
    for _, node in ipairs(extra or {}) do ui.reparent(node, track) end
    return ui.Item { anchors = { fill = true },
      ui.Sdf { anchors = { fill = true },
        ui.SdfShape { shape = "box", track = track, fill_color = color,
          radius = type(radius) == "function" and function() return radius(track.height or 0) end or radius } },
      track }
  end

  local function delegated(spec, slots)
    if spec.delegate then slots.indicator = nothing() end
    return slots
  end

  --- The date picker's days: the chosen one a primary disc that runs
  --- across the weeks and squashes where it lands.
  function S.day_grid(t, spec)
    local function size() return math.max(0, math.min(t.current_width, t.current_height) - 2) end
    local track = glide(t, function(x, y, w, h) local d = math.max(0, math.min(w, h) - 2) return x + (w - d) / 2, y + (h - d) / 2, d, d end)
    return delegated(spec, {
      background = nothing(),
      indicator = plate(track, round, function() return C().primary end),
      item = function(_, value, s)
        if label_of(value) == "" or (type(value) == "table" and value.blank) then return ui.Item {} end
        return ui.Item { anchors = { fill = true },
          draw.surface { anchors = { center_in = true }, width = size, height = size, size = "full",
            radius = function() return size() / 2 end, visible = function() return size() > 0 end,
            fill = function() return (s.hovered() and not s.current()) and C().onSurface:alpha(0.08) or C().onSurface:alpha(0) end,
            focus = function() return t.visual_focus and s.current() end, focus_width = 2,
            focus_color = function() return C().secondary end },
          M.text { anchors = { center_in = true }, text = label_of(value), font_size = theme.size.small,
            color = function() return s.current() and C().onPrimary or C().onSurface end, behavior = { color = quick() } } }
      end,
    })
  end
end
