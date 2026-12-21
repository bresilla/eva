-- A quick tile's face under eva's themes, morf's QuickTile slots: its icon
-- (or a battery's glyph) and its title over its status, which step aside
-- while the tile is small. Each theme's dress adds its ground and chevron.
local ui = require("morf.ui")

local M = {}

--- The ink on a tile's ground: the theme's state ink, else the primary's
--- on-colour while it is on.
function M.ink(t)
  local kit, C = require("kit"), require("theme").color
  local function on() return t.active == true end
  if kit.state_ink then return kit.state_ink { on = on, tone = "primary", idle = C.onSurface } end
  return function() return on() and C.onPrimary or C.onSurface end
end

--- The `icon` and `label` slots for `t`, `spec`: `icon` (`icon_size` 22 at
--- `icon_x`), `fill`, `glyph` (a battery's status, fn) and `glyph_id`,
--- `small` (fn) and `half` (a small tile's width), `title` at `label_x`
--- (`heading` false: plain text, over `lines` lines when given) with
--- `title_id`, `scope`, `viewport` and `title_width`, `subtitle` (fn)
--- and `subtitle_width`.
function M.slots(t, spec)
  local kit, theme = require("kit"), require("theme")
  local C, S = theme.color, theme.space
  local fg = M.ink(t)
  local small = spec.small or function() return false end
  local half, glyph = spec.half or 0, spec.glyph
  local size, at = spec.icon_size or 22, spec.icon_x or S.l
  local function on() return t.active == true end
  local travel = theme.spring.spatial
  local icon = ui.Item { anchors = { fill = true },
    kit.icon(spec.icon, size, fg, { anchors = { vertical_center = true }, fill = spec.fill or on,
      visible = not glyph or function() return not glyph().present end,
      x = function() return small() and (half - size) / 2 or at end, behavior = { x = travel } }) }
  if glyph then
    ui.reparent(ui.Item { anchors = { vertical_center = true }, width = 28, height = 14,
      visible = function() return glyph().present end,
      x = function() return small() and (half - 28) / 2 or S.m end, behavior = { x = travel },
      require("lib.kit.widgets").battery(require("battery_status_model").widget(glyph,
        { id = spec.glyph_id, size = 14, color = fg, plain = on })) }, icon)
  end
  local title
  if spec.heading == false and spec.lines then
    title = kit.subtitle { width = spec.title_width, wrap = true, max_lines = spec.lines, text = spec.title,
      font_size = theme.size.small, color = fg }
  elseif spec.heading == false then
    title = kit.text { width = spec.title_width, elide = "right", text = spec.title, font_size = theme.size.small,
      font_weight = 500, color = fg }
  else
    title = kit.heading { id = spec.title_id, scope = spec.scope, level = "caption", viewport = spec.viewport,
      width = spec.title_width, elide = "right", text = spec.title, font_size = theme.size.normal,
      font_weight = 500, color = fg, ink = fg }
  end
  local label = ui.Column { x = spec.label_x or S.xxl + S.l, anchors = { vertical_center = true }, gap = 0,
    opacity = function() return small() and 0 or 1 end, behavior = { opacity = theme.spring.effects }, title }
  if spec.subtitle then
    ui.reparent(kit.subtitle { width = spec.subtitle_width, elide = "right", font_size = theme.size.small,
      color = function() return on() and fg():alpha(0.8) or C.onSurfaceVariant end, text = spec.subtitle }, label)
  end
  return icon, label
end

return M
