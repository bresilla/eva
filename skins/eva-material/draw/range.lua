-- eva's media position in Material: a wave that runs while something plays
-- and settles into a line when it stops, up to an upright handle, then the
-- rest of the track and a stop dot. Every other range is the package's.
local ui = require("morf.ui")

local WAVE, HIGH, LINE = 38, 34, 12

-- `width` px of a line swinging `amp` px about the middle of `LINE`.
local function line(width, amp)
  local half = WAVE / 2
  return "M0 6" .. (" q%g %g %g 0 q%g %g %g 0"):format(half / 2, -2 * amp, half, half / 2, 2 * amp, half)
    :rep(math.ceil(width / WAVE))
end

return function(S, theme, draw)
  local P, get = theme.P, draw.get
  local package = S.Range
  local function clamp01(v) return math.max(0, math.min(1, tonumber(v) or 0)) end
  local function accent() return P().accent_fill end

  local function seek_bar(t, spec)
    local eva = require("theme")
    local id = spec.id or "media-seek"
    local function W() return math.max(1, get(spec.width) or t.width) end
    local function at() return clamp01(t.visual_position) end
    local function playing() return get(spec.active) ~= false and spec.playing ~= nil and spec.playing() == true end
    local function fill_width() return math.max(1e-3, at() * W() - 6) end
    local function rest_x() return math.min(W(), at() * W() + 6) end
    local function rest_width() return math.max(0, W() - rest_x()) end
    local function handle_x() return math.max(0, math.min(W() - 4, at() * W() - 2)) end
    local fill = ui.Item { id = id .. "-wave", x = 0, y = 0, height = LINE, clip = true, width = fill_width(),
      visible = function() return at() * W() > 6 end,
      ui.Path { width = function() return W() + WAVE end, height = LINE,
        view_box = function() return { 0, 0, W() + WAVE, LINE } end,
        d = function() return line(W() + WAVE, 0) end, morph_to = function() return line(W() + WAVE, 4) end,
        morph_progress = function() return playing() and 1 or 0 end,
        fill_color = "transparent", stroke_width = 5, stroke_cap = "round", stroke_color = accent,
        behavior = { morph_progress = { duration = 420, easing = eva.ease.standard } },
        loop = function()
          if not playing() then return nil end
          return { translate_x = { from = 0, to = -WAVE, duration = 1300, easing = "linear" } }
        end } }
    local rest = draw.surface { y = 13, height = 8, size = "full", x = rest_x(), width = rest_width(),
      visible = function() return rest_width() > 0 end,
      fill = function() return P().accent_soft end }
    local handle = draw.surface { id = id .. "-handle", y = 0, height = HIGH, width = 4, size = "full", x = handle_x(),
      scale_x = function() return (t.down or t.dragging) and eva.give.handle or 1 end,
      behavior = { scale_x = eva.spring.press }, fill = accent }
    local previous = at()
    require("themes.kit_common").follow_range(t, handle, {
      { node = fill, values = { width = fill_width } },
      { node = rest, values = { x = rest_x, width = rest_width } },
      { node = handle, values = { x = handle_x } },
    }, function()
      local value = at()
      local flowing = playing() and not t.dragging and value > previous and value - previous < .03
      previous = value
      return { duration = flowing and 1000 or 180, easing = flowing and "linear" or "out_cubic" }
    end)
    return {
      track = ui.Item { id = id .. "-track", width = W, height = HIGH },
      fill = ui.Item { y = 11, width = W, height = LINE, fill },
      background = ui.Item { width = W, height = HIGH, rest,
        draw.surface { x = function() return math.max(0, W() - 6) end, y = 15, width = 4, height = 4, size = "full",
          fill = accent } },
      handle = handle,
    }
  end

  function S.Range(t, spec, node, send)
    if spec.named == "seek_bar" then return seek_bar(t, spec) end
    return package(t, spec, node, send)
  end
end
