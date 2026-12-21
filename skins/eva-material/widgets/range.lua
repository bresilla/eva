-- Material's range slider (M3 Expressive): two upright handles on one
-- thick track, the primary between them and the container either side,
-- the pair read above, each part a field of the skin package's. A held
-- handle follows the hand at once and widens; the other stays where it is.
-- The behaviour is the archetype's.
local ui = require("morf.ui")

return function(S, theme, M)
  local function C() return theme.color end

  local function get(v) if type(v) == "function" then return v() end return v end

  local function clamp01(v) v = tonumber(v) or 0 return v < 0 and 0 or (v > 1 and 1 or v) end

  local TH, GAP, HW, HH = 16, 6, 4, 40

  function S.range_slider(t, spec)
    local draw = M.draw
    local W, H = tonumber(get(spec.width)) or 240, tonumber(get(spec.height)) or 56
    local cy = H - 22
    local x0, span = HW / 2, W - HW
    local function first() return x0 + span * clamp01(t.first_visual_position) end
    local function second() return x0 + span * clamp01(t.second_visual_position) end
    local function lo() return math.min(first(), second()) end
    local function hi() return math.max(first(), second()) end
    -- A part of the track from `a()` to `b()`, a circle once shorter than thick.
    local function part(a, b, color)
      local function width() return math.max(0, b() - a()) end
      local function height() return math.min(TH, width()) end
      return draw.surface { size = "full", fill = color, x = a, width = width, height = height,
        y = function() return cy - height() / 2 end, visible = function() return width() > 0.5 end }
    end
    -- Handle `index` at `at()`: held, it is the hand's at once; let go, it springs.
    local function handle(index, at)
      local function held() return t.dragging == true and t.active_handle == index end
      local bar = draw.surface { size = "full", fill = function() return C().primary end,
        y = cy - HH / 2, width = HW, height = HH,
        scale_x = function() return held() and theme.give.handle or 1 end,
        behavior = { scale_x = theme.spring.press } }
      local function place() return at() - HW / 2 end
      ui.claims(bar, { motion = theme.spring.spatial,
        hand = { when = held, motion = { duration = 0 }, set = { x = place } },
        rest = { set = { x = place } } })
      return bar
    end
    local function inactive() return C().secondaryContainer end
    local format = spec.format or function(v) return ("%d"):format(math.floor(v * 100 + 0.5)) end
    return {
      track = ui.Item { x = x0, y = cy - HH / 2, width = span, height = HH },
      background = ui.Item { width = W, height = H,
        part(function() return 0 end, function() return lo() - HW / 2 - GAP end, inactive),
        part(function() return hi() + HW / 2 + GAP end, function() return W end, inactive) },
      fill = part(function() return lo() + HW / 2 + GAP end, function() return hi() - HW / 2 - GAP end,
        function() return C().primary end),
      handle = handle(1, first),
      second_handle = handle(2, second),
      value_label = M.text { x = 0, y = 0, width = W, height = 20, horizontal_alignment = "right",
        vertical_alignment = "center", font_size = theme.size.small, color = function() return C().onSurfaceVariant end,
        text = function() return format(t.first or 0) .. " – " .. format(t.second or 0) end },
      ticks = draw.ring(t, 12),
    }
  end
end
