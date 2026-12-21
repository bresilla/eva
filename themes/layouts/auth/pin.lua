-- A login sheet's PIN pad: morf's keyboard as one (widgets.osk, mode
-- "pin"), its twelve keys drawn by the theme's dress in the colours of a
-- phone's keys, each spoken by what it types, delete and enter by name.
local morf = require("morf")
local S = require("themes.spacing")
local M = {}

M.NAMES = { backspace = "Delete", enter = "Unlock" }

--- The keys of a PIN pad in a random order: nine digits, then delete, the tenth and
--- enter. `pick(n)` is a number from 1 to `n`, every one as likely.
function M.shuffled(pick)
  local digits = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }
  for i = #digits, 2, -1 do
    local j = pick(i)
    digits[i], digits[j] = digits[j], digits[i]
  end
  table.insert(digits, 10, "backspace")
  digits[#digits + 1] = "enter"
  return digits
end

--- `view`: `{ C, FONT, ICONS, skin }`. `spec`: `id` (each key
--- `<id>.key.pin.letters.<place>`), `width` and `key_height` (its keys `S.s`
--- apart and from its edges), `order` (fn, the twelve keys in their places),
--- `enabled` (fn) and `send(event)`. Gives the board and its handle.
function M.pad(view, spec)
  local C, skin = view.C, view.skin or {}
  local function plate() return C.surfaceContainerHigh end
  local function ink() return C.onSurface end
  return require("lib.kit.widgets").osk { id = spec.id, mode = "pin", width = spec.width, order = spec.order,
    names = M.NAMES, active = spec.enabled, send = spec.send,
    metrics = { gap = S.s, key_height = spec.key_height },
    look = { key = plate, key_dim = plate, accent = plate, text = ink, on_accent = ink,
      press = function() return C.secondaryContainer end, font = view.FONT, icons = view.ICONS,
      radius = skin.key_radius or math.floor(spec.key_height / 2), legend = S.xl + S.xs } }
end

--- A pad over the keyboard's ground, its digits in a new order each time it
--- comes up. `spec`: `id`, `width` and `height` (the ground's), `shown` (fn,
--- a new order at each rise), `enabled` (fn), `panel` (the ground's colour)
--- and `send(event)`, which hears `{ text }` or `{ key = "backspace" | "enter" }`.
function M.scrambled(view, spec)
  local ui = require("morf.ui")
  local pick = require("lib.shell.launcher.password").pick
  local order = morf.signal(spec.id .. ".order", M.shuffled(pick))
  local board = M.pad(view, { id = spec.id, width = spec.width, enabled = spec.enabled, send = spec.send,
    key_height = (spec.height - 2 * S.s - 3 * S.s) / 4, order = function() return order:get() end })
  local node = ui.Item { anchors = { fill = true }, z = 5,
    require("lib.kit.widgets").box { variant = "card auth", anchors = { fill = true }, color = spec.panel },
    ui.MouseArea { anchors = { fill = true } }, board }
  local was = false
  morf.effect(spec.id .. ".shuffle", function()
    local up = spec.shown()
    if up and not was then order:set(M.shuffled(pick)) end
    was = up
  end, { owner = node })
  return node
end

return M
