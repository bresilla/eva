-- The buttons of the login screens: morf buttons of the style class `auth`,
-- drawn by the theme's dress (skins/eva-*/draw/parts.lua): round icon
-- buttons, and chips with a word. None takes focus: the keys are the screen's.
local widgets = require("lib.kit.widgets")
local M = {}

--- `view` is `{ s }`. `spec`: `id`, `name`, `icon`, `on_clicked`, `size`,
--- `hold` (ms: it counts only once held that long, filling as it goes), `on`
--- (fn: lit), `variant` (more classes: `raised`, `suggested`, `destructive`),
--- `visible`.
function M.round(view, spec)
  local size = spec.size or view.s(44)
  return widgets.button { id = spec.id, variant = "circular auth" .. (spec.variant and " " .. spec.variant or ""),
    icon = spec.icon, lit = spec.on, width = size, height = size, hold = spec.hold, accessible_name = spec.name,
    visible = spec.visible, on_clicked = spec.on_clicked, focus_policy = "none" }
end

--- A chip: `id`, `icon`, `text` (fn or string), `name`, `width`, `label_width`,
--- `on_clicked`, `visible`.
function M.chip(view, spec)
  return widgets.button { id = spec.id, variant = "pill auth", icon = spec.icon, label = spec.text,
    label_width = spec.label_width, width = spec.width or view.s(92), height = view.s(40),
    accessible_name = spec.name, visible = spec.visible, on_clicked = spec.on_clicked, focus_policy = "none" }
end

--- A row of a list: `id`, `icon`, `text`, `name`, `width`, `height`, `on`
--- (fn: lit), `on_clicked`.
function M.row(view, spec)
  return widgets.button { id = spec.id, variant = "auth", icon = spec.icon, label = spec.text, lit = spec.on,
    width = spec.width, height = spec.height or view.s(44), radius = view.s(12), accessible_name = spec.name,
    on_clicked = spec.on_clicked, focus_policy = "none" }
end

return M
