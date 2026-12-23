-- Pixel's look of the shared lock and greeter: the frame, the bud and the
-- card cut in steps, a clock and a card that come together out of cells,
-- and a line of cells across the card for an answer, right or wrong.
local morf = require("morf")
local ui = require("morf.ui")
local fx = require("skins.pixel.fx")

return function(context)
  local ctx = setmetatable({}, { __index = context })
  local C = ctx.C
  local output = ctx.output_name or ""

  local skin = {
    corner = "steps", corner_steps = 3, frame_radius = 12, bud_radius = 12, sheet_radius = 12,
    blend = 0, key_radius = 6, static_art = true, clock_weight = 400, clock_short = 0.8,
    art_path = "M12 0H88V4H92V8H96V12H100V88H96V92H92V96H88V100H12V96H8V92H4V88H0V12H4V8H8V4H12Z",
    grow = { duration = 280, easing = "out_cubic" }, settle = { duration = 240, easing = "out_cubic" },
  }

  -- node behind a front of the plan o, in while shown() and out after it.
  local function appear(node, name, shown, o, delay)
    local front, was = fx.dissolve(node, o), shown()
    local there = morf.signal("pixel.auth." .. name .. "." .. output, was)
    there:set(was)
    node.visible = function() return shown() or there:get() end
    morf.effect("pixel.auth." .. name .. ".front." .. output, function()
      local now = shown()
      if now == was then return end
      was = now
      if now then there:set(true) front.play(true, nil, delay) else front.play(false, function() there:set(false) end) end
    end, { owner = node })
  end

  --- The clock and what stands under it: it breaks up as the card comes
  --- and together again after it.
  function skin.glance(node, main)
    appear(node, "glance", function()
      local s = ctx.stage:get()
      return s == "rest" or s == "sheet" and not main()
    end, { turn = fx.WAY.down, cell = 6 }, 60)
  end

  --- The whole scene on the way out: it breaks up from its middle.
  function skin.leave(node, leaving)
    local front, was = fx.dissolve(node, { from = function(w, h) return w / 2, h / 2 end, cell = 12, shut = "duration_short",
      ink = function() return C.primary end }), false
    morf.effect("pixel.auth.leave." .. output, function()
      local now = leaving()
      if now and not was then front.play(false) elseif was and not now then front.stop() end
      was = now
    end, { owner = node })
  end

  --- The card: it comes in from its foot; a line of cells crosses it when
  --- the answer is known.
  function skin.sheet(host, opts)
    local id, W = opts.role .. "-auth", opts.width
    local front = fx.dissolve(host, { turn = fx.WAY.up, cell = 6, ink = function() return C.primary end })
    local tone = morf.signal(id .. ".tone." .. output, "ok")
    local band = 48
    local wipe = fx.wipe { cell = 4, turn = fx.WAY.right, band = band, anchors = { fill = true } }
    local lit = fx.field { id = id .. "-line", z = 90, anchors = { fill = true }, visible = false,
      fill_color = function() return tone:get() == "bad" and C.error or C.primary end, wipe }
    ui.reparent(lit, host)
    local running
    local function sweep(kind)
      if running then running:stop() running = nil end
      local d = fx.ms("duration_long")
      if d <= 0 then return end
      tone:set(kind)
      wipe.at, lit.visible = 0, true
      running = morf.animation.play { { node = wipe, property = "at", to = W + band + 48, duration = d, easing = fx.THROUGH },
        on_finished = function(reason) if reason == "completed" then running = nil lit.visible = false end end }
    end
    local was, answer = false, nil
    morf.effect(id .. ".front." .. output, function()
      local on, stage, bad = opts.active(), ctx.stage:get(), ctx.bad:get()
      if on and not was then front.play(true) end
      was = on
      local now = (stage == "opening" or stage == "leaving") and "ok" or on and bad and "bad" or nil
      if now and now ~= answer then sweep(now) end
      answer = now
    end, { owner = host })
  end

  ctx.auth_skin = skin
  return ctx
end
