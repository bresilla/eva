-- Instrument pieces for lists and keys: L-bracket corners, the list
-- selection (a plate with an accent edge, brackets, a hatched strip at its
-- far end and one scanline pass when it lands) and bracketed key caps.
-- Brought over from the Futuristic theme.
local morf = require("morf")
local ui = require("morf.ui")
local unicase = require("lib.util.unicase")

return function(theme, kit)
  local C = theme.color
  local stripes = require("skins.eva-tsugumori.stripes")
  local common = require("themes.kit_common")
  local get = common.get
  local H = {}
  local STRENGTH = { faint = .13, quiet = .24, idle = .4, mark = .72, hot = 1 }
  local function line(strength) local a = STRENGTH[strength] return function() return C.primary:alpha(a) end end
  H.line = line

  --- Four L-brackets on the corners of whatever box they sit in: `length`
  --- (8), `weight` (1), `inset` (0), `color`. `H.marked` returns the node and
  --- its four marks (top-left, top-right, bottom-left, bottom-right).
  function H.corners(spec) return (H.marked(spec)) end
  function H.marked(spec)
    spec = spec or {}
    local l, t, i = spec.length or 8, spec.weight or 1, spec.inset or 0
    local color = spec.color or line("mark")
    local h = t / 2
    local function mark(anchors, d)
      anchors.left_margin, anchors.right_margin, anchors.top_margin, anchors.bottom_margin = i, i, i, i
      return ui.Path { anchors = anchors, width = l, height = l, view_box = { 0, 0, l, l }, d = d,
        fill_color = "transparent", stroke_color = color, stroke_width = t, stroke_cap = "square" }
    end
    local marks = {
      mark({ left = true, top = true }, ("M%g %g V%g H%g"):format(h, l, h, l)),
      mark({ right = true, top = true }, ("M0 %g H%g V%g"):format(h, l - h, l)),
      mark({ left = true, bottom = true }, ("M%g 0 V%g H%g"):format(h, l - h, l)),
      mark({ right = true, bottom = true }, ("M0 %g H%g V0"):format(l - h, l - h)),
    }
    return ui.Item { id = spec.id, anchors = { fill = true }, opacity = spec.opacity, visible = spec.visible,
      table.unpack(marks) }, marks
  end
  -- Each mark's way outwards along its corner's diagonal.
  H.OUTWARD = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }

  -- The keyboard's focus as it moves: the box of the reticle on show, or
  -- of the one that just went, for a moment.
  local focus = { on = nil, gone = nil, clear = nil }
  local box = require("skins.eva-tsugumori.marks").box
  local function corners(x, y, w, h) return { { x, y }, { x + w, y }, { x, y + h }, { x + w, y + h } } end

  --- Corner brackets shown while `on()`. Each time they come up they slide
  --- over from the corners of the reticle the focus just left, or, with
  --- none, close in from `spec.reach` (6) px out: a reticle locking on.
  function H.reticle(spec, on)
    local node, marks = H.marked(spec)
    node.visible = false
    local reach, was, running = spec.reach or 6, false, nil
    morf.effect("tsugumori.reticle", function()
      local now = on() and true or false
      if now == was then return end
      was = now
      if running then running:stop() running = nil end
      node.visible = now
      if not now then
        if focus.on == node then
          local x, y, w, h = box(node)
          focus.on, focus.gone = nil, x and corners(x, y, w, h) or nil
          if focus.clear then focus.clear:cancel() end
          focus.clear = morf.time.timer(120, function() focus.gone, focus.clear = nil, nil end, false)
        end
        return
      end
      local from
      if focus.on and focus.on ~= node then
        local x, y, w, h = box(focus.on)
        from = x and corners(x, y, w, h) or nil
      else from = focus.gone end
      focus.on = node
      local x, y, w, h = box(node)
      local here = x and corners(x, y, w, h) or nil
      local tracks = {}
      for i, mark in ipairs(marks) do
        for axis, property in ipairs { "translate_x", "translate_y" } do
          local start = H.OUTWARD[i][axis] * reach
          if from and here then start = from[i][axis] - here[i][axis] end
          tracks[#tracks + 1] = { node = mark, property = property, from = start, to = 0,
            duration = from and here and 260 or 220, easing = from and here and "out_cubic" or "out_expo" }
        end
      end
      running = morf.animation.play { { parallel = tracks }, on_finished = function() running = nil end }
    end, { owner = node })
    return node
  end

  --- The highlight under a list's chosen row: `track` (the item that moves
  --- from row to row), `color` (the plate), `ended` (whether the row shows
  --- something at its end, which the striped strip leaves clear), `id`.
  function H.selection(spec)
    local track = spec.track
    local color = spec.color or function() return C.primary:alpha(.1) end
    local scan = kit.draw.flat { anchors = { left = true, right = true }, height = 1, z = 2,
      color = function() return C.primary end, opacity = 0 }
    local ended = spec.ended
    local strip = ui.Item { id = spec.id and spec.id .. "-strip" or nil,
      anchors = { right = true, top = true, bottom = true, right_margin = 10, top_margin = 8, bottom_margin = 8 },
      width = 64, z = 1, clip = true, visible = ended and function() return not ended() end or true,
      stripes.box { width = 64, height = 64, gap = 7, weight = 2.5, color = function() return C.primary:alpha(.5) end } }
    local brackets, marks = H.marked { length = 7, color = line("hot") }
    for _, child in ipairs {
      kit.draw.flat { anchors = { left = true, top = true, bottom = true }, width = 3, z = 2,
        color = function() return C.primary end },
      brackets,
      strip,
      scan,
    } do ui.reparent(child, track) end
    local settle_timer, running
    local plate = ui.Sdf { id = spec.id, anchors = { fill = true }, z = -1,
      ui.SdfShape { shape = "box", radius = 0, track = track, fill_color = color },
      -- A pass still waiting when the list goes would reach for nodes that
      -- are gone.
      on_destroyed = function() if settle_timer then settle_timer:cancel() settle_timer = nil end end,
    }
    -- Once the track stops moving, one pass of the scanline down the row.
    morf.effect("tsugumori.selection." .. tostring(spec.id or track.id or "list"), function()
      local _ = track.layout_y, track.layout_height
      if settle_timer then settle_timer:cancel() end
      settle_timer = morf.time.timer(70, function()
        settle_timer = nil
        if running then running:stop() end
        local h = track.layout_height or 0
        if h <= 0 then return end
        local tracks = {
          { node = scan, property = "translate_y", from = 0, to = h - 1, duration = 220, easing = "out_quart" },
          { node = scan, property = "opacity", duration = 260, keyframes = {
            { at = 0, value = .9 }, { at = .7, value = .6 }, { at = 1, value = 0 } } },
        }
        -- The brackets lock on as it lands.
        for i, mark in ipairs(marks) do
          tracks[#tracks + 1] = { node = mark, property = "translate_x", from = H.OUTWARD[i][1] * 6, to = 0,
            duration = 240, easing = "out_expo" }
          tracks[#tracks + 1] = { node = mark, property = "translate_y", from = H.OUTWARD[i][2] * 4, to = 0,
            duration = 240, easing = "out_expo" }
        end
        running = morf.animation.play { { parallel = tracks }, on_finished = function() running = nil end }
      end, false)
    end, { owner = plate })
    return plate
  end

  --- A key hint cap: a tinted plate with an accent bar, L-brackets and the
  --- key in caps. `text`, `height` (22), `width` (fits the key).
  function H.keycap(spec)
    local h = spec.height or 22
    local size = math.max(10, math.floor(h * .5))
    local key = kit.text { text = function() return unicase.upper(tostring(get(spec.text) or "")) end, font_size = size,
      font_weight = 600, letter_spacing = .5, color = kit.ink("hi"), anchors = { vertical_center = true },
      height = h, vertical_alignment = "center" }
    local function W() return get(spec.width) or math.max(h + 2, (key.layout_width or 0) + 15) end
    key.x = function() return math.floor((W() + 3 - (key.layout_width or 0)) / 2) end
    return ui.Item { id = spec.id, x = spec.x, y = spec.y, anchors = spec.anchors, width = W, height = h,
      kit.draw.surface { anchors = { fill = true }, size = "none", fill = function() return C.primary:alpha(.07) end,
        border = { width = 1, color = line("idle") } },
      kit.draw.flat { x = 2, y = 3, width = 2, height = h - 6, color = function() return C.primary:alpha(.8) end },
      H.corners { length = math.min(5, math.floor(h / 4)), color = line("hot") },
      key,
    }
  end

  return H
end
