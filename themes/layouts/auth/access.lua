-- The login screen's accessibility menu: a button, and the choices it opens.
local button = require("themes.layouts.auth.button")
local M = {}

--- `view`: `{ ui, s, C }`. `spec`: `access` (the model), `options`, `anchors`,
--- `x`, `y`, `visible`.
function M.panel(view, spec)
  local ui, s, C = view.ui, view.s, view.C
  local access = spec.access
  local WIDTH = s(280)
  local rows = { x = s(12), y = s(12), width = WIDTH - 2 * s(12), gap = s(4) }
  for _, option in ipairs(spec.options) do
    rows[#rows + 1] = button.row(view, { id = "greet-access-" .. option.key, icon = option.icon, text = option.name,
      name = option.name, width = WIDTH - 2 * s(12), on = function() return access.on(option.key) end,
      on_clicked = function() access.toggle(option.key) end })
  end
  local content = ui.Column(rows)
  return require("lib.kit.widgets").box {
    id = "greet-access-panel", variant = "card auth", width = WIDTH, radius = s(20), z = 40, x = spec.x, y = spec.y,
    anchors = spec.anchors, height = function() return (content.layout_height or 0) + 2 * s(12) end,
    visible = function() return access.open:get() and (not spec.visible or spec.visible()) end,
    color = function() return C.surfaceContainer end,
    ui.MouseArea { anchors = { fill = true } },
    content,
  }
end

function M.button(view, spec)
  return button.round(view, { id = "greet-access", name = "Accessibility", icon = "accessibility_new",
    on = function() return spec.access.open:get() end,
    on_clicked = function() spec.access.open:set(not spec.access.open:get()) end })
end

return M
