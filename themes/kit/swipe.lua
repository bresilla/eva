-- A surface let go with a swipe: lib.kit.gesture's `swipe`, felt as it
-- commits or latches open, with `moved`, a signal of how far it stands
-- from rest.
--
--     local swipe = require("themes.kit.swipe").new(card, {
--       ways = { left = true, right = true }, on_dismiss = function(way) close() end })
--
-- It moves the node's `translate_x` and `translate_y` through claims of
-- its own (lib.kit.gesture's `axis`, on `spec.spring`), which yield to the
-- surface's claims; the surface keeps its opacity. The node takes the pans
-- itself unless `spec.routed`, when its holder hands them to
-- `swipe.on_panned`.
local morf = require("morf")
local gesture = require("lib.kit.gesture")
local motion = require("lib.kit.motion")

local M = {}

local count = 0

-- The shell's spatial spring; the lock and the greeter have none.
local function spring()
  local theme = package.loaded.theme
  return theme and theme.spring.spatial or motion.spring { stiffness = 320, damping_ratio = 1 }
end

local function buzz(kind)
  local haptics = package.loaded.haptics
  if haptics then haptics.fire(kind) end
end

-- The axes of `node`, each made on its first move: a rest it springs to
-- and a hand that holds it while it is dragged.
local function axes(node, name, spec)
  local jumping = morf.signal(name .. ".jumping", false)
  local on = {}
  return function(axis)
    if on[axis] then return on[axis], jumping end
    local rest = morf.signal(name .. "." .. axis, 0)
    on[axis] = { rest = rest, hand = gesture.axis {
      node = node, property = "translate_" .. axis, spring = spec.spring or spring(),
      instant = function() return jumping:get() end,
      out = function() return false end,
      away = function() return rest:get() end,
    } }
    return on[axis], jumping
  end
end

--- `gesture.swipe(node, spec)`, its handle given `moved`.
function M.new(node, spec)
  count = count + 1
  local name = "eva.swipe." .. count
  local moved = morf.signal(name .. ".moved", 0)
  local axis_of = axes(node, name, spec)
  local jump = false
  local own = {}
  for key, value in pairs(spec) do own[key] = value end
  own.motion = { dismiss = function(_, o)
    moved:set(o.offset)
    local a, jumping = axis_of(o.axis)
    if o.release then
      a.held = false
      -- The release's speed is in distances a second; the hand takes px/s.
      local from = node["translate_" .. o.axis] or 0
      local function go()
        a.rest:set(o.offset)
        a.hand.release((o.release.velocity or 0) * (o.offset - from), o.release.on_done)
      end
      if jumping:get() then a.later = go else go() end
    elseif jump then
      a.held = false
      a.hand.stop()
      jumping:set(true)
      a.rest:set(o.offset)
      morf.time.timer(1, function()
        jumping:set(false)
        local later = a.later
        a.later = nil
        if later then later() end
      end, false)
    else
      if not a.held then a.hand.grab() a.held = true end
      a.hand.drag(o.offset)
    end
  end }
  own.on_dismiss = function(way) buzz("commit") if spec.on_dismiss then spec.on_dismiss(way) end end
  own.on_revealed = function(way) if way then buzz("toggle") end if spec.on_revealed then spec.on_revealed(way) end end
  -- A routed swipe leaves the node's own pans alone: lib.kit.gesture sets
  -- `on_panned` on a stand-in that reads the node.
  local target = node
  if spec.routed then target = setmetatable({}, { __index = function(_, key) return node[key] end }) end
  local s = gesture.swipe(target, own)
  -- Put at once where they say, not carried there.
  for _, key in ipairs { "reset", "arrive" } do
    local run = s[key]
    s[key] = function(...)
      jump = true
      run(...)
      jump = false
    end
  end
  -- A finger's press comes as a pan as well: `touched()` says the press
  -- that follows is one, and the pan carries it.
  local finger, press = false, s.press
  function s.touched() finger = true end
  function s.press(x, y)
    if finger then finger = false return end
    press(x, y)
  end
  s.moved = moved
  return s
end

return M
