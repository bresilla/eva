-- The desktop kit under a morf skin package eva has no theme of its own
-- for: the shared one (themes.desk.kit), plainer. Text and icons are in the
-- package's ink, its accent kept for what is chosen, pressed or measured; a
-- caption is a bold line; meters and gauges are a fill over a track.
local ui = require("morf.ui")

return function(theme)
  local M = require("themes.desk.kit")(theme)

  M.stop_dot = false
  local ink = M.ink
  function M.ink(kind) return ink(kind ~= "accent" and kind or "hi") end

  --- A caption row: the words in bold, a note at the right. 14 high.
  function M.caption(spec)
    local w = spec.width
    return ui.Item { id = spec.id, x = spec.x, y = spec.y, width = w, height = 14,
      M.label { x = 2, y = -2, height = 18, text = spec.text, size = theme.size.small - 1, font_weight = 700,
        color = M.ink("hi"), width = w - 128, elide = "right" },
      spec.note and M.label { anchors = { right = true }, y = -2, height = 18, text = spec.note,
        width = math.max(124, w - 80), elide = "right", horizontal_alignment = "right" } or nil,
    }
  end

  --- A bar: the value in `color` over its track, no gap and no stop dot.
  function M.bar(spec)
    return M.fill { id = spec.id, x = spec.x, y = spec.y, anchors = spec.anchors, width = spec.width,
      height = spec.stroke or 6, value = spec.value, color = spec.color, track = spec.track, motion = spec.motion }
  end

  return M
end
