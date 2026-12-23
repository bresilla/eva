-- Pixel's desktop motion: every panel, page and card is a front of pixels
-- (skins.pixel.fx). A drawer stands in its place at once and dissolves in
-- away from its edge behind a line of lit cells, its cards after it one by
-- one, and breaks up the way it came; a page is covered from the side of
-- the tab it goes to. A finger still slides a drawer by hand.
local morf = require("morf")
local ui = require("morf.ui")
local fx = require("skins.pixel.fx")
local ink = require("skins.eva-pixel.ink")

local AWAY = { top = fx.WAY.down, bottom = fx.WAY.up, left = fx.WAY.right, right = fx.WAY.left }

local function restoring() return require("themes.session").restoring end
local function middle(w, h) return w / 2, h / 2 end

return function(theme)
  local M = { liquid_cards = false }
  local fronts = setmetatable({}, { __mode = "k" })

  -- The front `node` dissolves behind, one a node.
  local function front(node, o)
    fronts[node] = fronts[node] or fx.dissolve(node, o)
    return fronts[node]
  end

  --- Nodes coming in one after another, or going together. Returns their
  --- handles and how long they take.
  function M.entries(entries, coming, opts)
    opts = opts or {}
    local handles, step = {}, opts.stagger or theme.stagger.step
    for k, entry in ipairs(entries) do
      local node = entry.node
      node.opacity, node.scale, node.translate_x, node.translate_y = 1, 1, 0, 0
      local f = front(node, { turn = fx.WAY.down, cell = 6, ink = ink.accent })
      if restoring() then f.stop()
      elseif coming then f.play(true, nil, (opts.delay or theme.stagger.delay) + (k - 1) * step)
      else f.play(false) end
      handles[k] = f
    end
    if coming then return handles, theme.duration.large + theme.stagger.delay + #entries * step end
    return handles, theme.duration.normal
  end

  --- Rows already in a list coming in again, each a beat after the one
  --- above. Returns the handles.
  function M.rows(nodes, opts)
    if restoring() then return {} end
    local handles = {}
    for k, node in ipairs(nodes) do
      morf.animation.play { { node = node, property = "opacity", from = 1, to = 1, duration = 1 } }
      local f = front(node, { turn = fx.WAY.right, cell = 3, open = "duration_normal" })
      f.play(true, nil, ((opts or {}).delay or 0) + math.min(k - 1, 10) * 24)
      handles[k] = f
    end
    return handles
  end

  --- A surface that comes and goes in place: it opens from its middle and
  --- closes back into it. Returns `drawn()`, whether it is on screen.
  function M.appear(node, shown)
    local f = fx.dissolve(node, { from = middle, cell = 8, ink = ink.accent })
    local there = morf.signal("eva.appear." .. tostring(node), shown())
    local was = shown()
    morf.effect("eva.appear." .. tostring(node), function()
      local now = shown()
      if now == was then return end
      was = now
      if now then there:set(true) f.play(true) else f.play(false, function() there:set(false) end) end
    end, { owner = node })
    local function drawn() return shown() or there:get() end
    node.visible = drawn
    return drawn
  end

  --- A surface coming up: a line of lit cells crosses it. `lock(delay)`
  --- plays it, `lock(nil)` stops it.
  function M.lock_on(host)
    local lit, line, running
    return function(delay)
      if running then running:stop() running = nil end
      if lit then lit.visible = false end
      if not delay or restoring() or fx.ms("duration_long") <= 0 then return end
      if not lit then
        line = fx.wipe { cell = 3, turn = fx.WAY.right, band = 14, anchors = { fill = true } }
        lit = fx.field { z = 95, anchors = { fill = true }, fill_color = ink.accent, visible = false, line }
        ui.reparent(lit, host)
      end
      line.at, lit.visible = 0, true
      running = morf.animation.play { { node = line, property = "at", duration = fx.ms("duration_long"), delay = delay,
        to = fx.across(0, host.layout_width or 0, host.layout_height or 0, 24) + 14, easing = fx.OUT },
        on_finished = function(reason) if reason == "completed" then running = nil lit.visible = false end end }
    end
  end

  --- The pages of `host` swapped under a cover of the ground, which runs in
  --- behind lit cells from the side of the page to come. The page brings
  --- itself in.
  function M.page_wipe(host, _, id)
    local CELL, BAND = 6, 22
    local cover = fx.wipe { cell = CELL, anchors = { fill = true } }
    local line = fx.wipe { cell = CELL, band = BAND, anchors = { fill = true } }
    local ground = fx.field { id = id .. "-page-cover", z = 90, anchors = { fill = true }, visible = false,
      fill_color = ink.ground, cover }
    local lit = fx.field { id = id .. "-page-line", z = 91, anchors = { fill = true }, visible = false,
      fill_color = ink.accent, line }
    ui.reparent(ground, host)
    ui.reparent(lit, host)
    local running, generation, last = nil, 0, nil
    return function(swap, immediate, destination)
      generation = generation + 1
      local own = generation
      if running then running:stop() running = nil end
      ground.visible, lit.visible = false, false
      local index = destination and destination.index
      local back = last and index and index < last
      last = index or last
      local d = fx.ms("duration_normal")
      if immediate or restoring() or d <= 0 then swap() return end
      local w, h = host.layout_width or 0, host.layout_height or 0
      local turn = back and fx.WAY.right or fx.WAY.left
      local far = fx.across(turn, w, h, CELL * fx.DEPTH)
      cover.turn, line.turn, cover.at, line.at = turn, turn, 0, 0
      ground.visible, lit.visible = true, true
      running = morf.animation.play { { parallel = {
        { node = cover, property = "at", to = far, duration = d, easing = fx.THROUGH },
        { node = line, property = "at", to = far + BAND, duration = d, easing = fx.THROUGH },
      } }, on_finished = function(reason)
        if reason ~= "completed" or own ~= generation then return end
        running = nil
        swap()
        morf.time.timer(1, function() if own == generation then ground.visible, lit.visible = false, false end end, false)
      end }
    end
  end

  --- A drawer's travel (shell/drawer.lua).
  function M.drawer(ctx)
    local panel, content, d = ctx.panel, ctx.spec.content, ctx.drawer
    local edge = d.edge
    local f = fx.dissolve(panel, ctx.floating and { from = middle, cell = 8, ink = ink.accent }
      or { turn = AWAY[edge], cell = 8, ink = ink.accent })
    -- The panel's ground while it dissolves, cut as its layer of the
    -- frame's field is, which stands in for it at rest.
    local corners = { shape = "box", anchors = { fill = true }, corner = "steps", corner_steps = theme.CORNER_STEPS }
    for _, at in ipairs { { "top", "left" }, { "top", "right" }, { "bottom", "left" }, { "bottom", "right" } } do
      corners[at[1] .. "_" .. at[2] .. "_radius"] = (edge == at[1] or edge == at[2]) and 0 or theme.ROUNDING
    end
    d.shape.corner, d.shape.corner_steps = "steps", theme.CORNER_STEPS
    local ground = ui.Sdf { z = -10, anchors = { fill = true }, visible = false, fill_color = ink.ground,
      ui.SdfShape(corners) }
    ui.reparent(ground, panel)
    local function solid(on) d.shape.opacity, ground.visible = on and 1 or 0, not on end
    solid(true)
    if ctx.floating then d.shape.opacity = d.open:get() and 1 or 0 end

    local out = morf.signal("eva.pixel.drawer." .. (d.name or "auth"), d.open:get())
    local axis = require("lib.kit.gesture").axis {
      node = panel, property = ctx.floating and "translate_x" or ctx.axis, motion = theme.settle.drawer,
      away = function() return ctx.floating and 0 or ctx.tucked() end, out = function() return out:get() end,
    }
    local generation = 0
    local function move(opening)
      generation = generation + 1
      local own = generation
      content.opacity = 1
      solid(false)
      ctx.reveal(opening)
      if opening then
        panel.visible = true
        out:set(true)
        axis.grab(0)
      end
      f.play(opening, function()
        if own ~= generation then return end
        if opening then solid(true) axis.release(0) return end
        panel.visible, ground.visible = false, false
        out:set(false)
        axis.release(0)
      end)
    end
    return {
      move = move,
      stop = function()
        generation = generation + 1
        axis.stop()
        f.stop()
        solid(true)
      end,
      grab = function(from)
        f.stop()
        panel.visible, content.opacity = true, 1
        solid(true)
        out:set(true)
        ctx.reveal(true)
        return axis.grab(from)
      end,
      drag = axis.drag,
      release = function(velocity, done)
        out:set(d.open:get())
        axis.release(velocity, function()
          panel.visible = d.open:get()
          ctx.reveal(d.open:get())
          done()
        end)
      end,
    }
  end

  return M
end
