-- Which popups have just arrived: a notification new since the last look
-- arrives through the theme's `notify` verb (lib.kit.motion) once its card
-- is on show, the stack open and neither DND nor a cover in the way, half a
-- second late while the stack is still opening. A card whose notification
-- changes, or a stack that shuts, lands its card at once.
local morf = require("morf")

--- Wires `cards` (the stack's, by slot) to `model`'s `list`, `opened`,
--- `dnd` and `covered`, `shown()` the notifications on show by slot;
--- the effect lives as long as `host`.
return function(host, cards, model, shown)
  local motion = require("kit").motion
  local function play(i, delay) motion.notify(cards[i], { progress = 1, release = { delay = delay } }) end
  local function land(i) motion.notify(cards[i], { progress = 1 }) end
  local slots, known, pending = {}, {}, {}
  local was_open = false
  for _, notification in ipairs(model.list:get()) do known[notification.id] = true end
  morf.effect("eva.notifications.arrivals", function()
    local present = {}
    for _, notification in ipairs(model.list:get()) do
      present[notification.id] = true
      if not known[notification.id] then pending[notification.id] = true end
    end
    known = present
    for id in pairs(pending) do if not present[id] then pending[id] = nil end end
    local suppressed = model.dnd:get() or model.covered:get() or not require("services").here()
    local opened = model.opened:get()
    if suppressed then pending = {} end
    for i, notification in ipairs(shown()) do
      local id = notification.id
      if slots[i] ~= id or not opened or suppressed then land(i) end
      slots[i] = id
      if opened and not suppressed and pending[id] then
        pending[id] = nil
        play(i, was_open and 0 or 500)
      end
    end
    for i = #shown() + 1, #cards do
      slots[i] = nil
      land(i)
    end
    if opened then pending = {} end
    was_open = opened
  end, { owner = host })
end
