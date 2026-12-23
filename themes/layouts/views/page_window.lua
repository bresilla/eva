-- A window of pages over the shell (shell/window_host.lua): Settings, Tools,
-- every page of its book over everything, the rest of the screen dimmed under
-- it. On a desk it stands in the middle, seven tenths of the screen each way
-- and roomier on a small one,
-- with the way round (search, categories, their pages) beside the page; on a
-- phone it fills the screen with one page at a time. The pages are the
-- model's builders.
local morf = require("morf")
local ui = require("morf.ui")
local theme = require("theme")
local kit = require("kit")
local P = require("themes.layouts.page")
local L = require("themes.layouts.parts")
local C, S = theme.color, theme.space

local V = { SHARE = 0.7, NAV_W = 280, PAGE_MAX = 760, MIN_W = 1040, MIN_H = 700, MARGIN = 48, SINGLE_W = 720 }

-- How pages move: on one spring, a page's width of travel kept short.
local MOVE, OFF, RISE = theme.spring.spatial, 24, 12
-- How far in from the page's left edge a pull back may start, and how far it
-- must go to count.
local BACK_EDGE, COMMIT = S.xxl + S.s, .35

--- Where the window stands on a screen `sw` by `sh`: x, y, width, height.
--- Seven tenths of a desk, and on a small one no less than MIN_W by MIN_H
--- while MARGIN stays clear round it.
function V.geometry(sw, sh, phone)
  if phone then return 0, 0, sw, sh end
  local w = math.max(math.floor(sw * V.SHARE), math.min(V.MIN_W, sw - 2 * V.MARGIN))
  local h = math.max(math.floor(sh * V.SHARE), math.min(V.MIN_H, sh - 2 * V.MARGIN))
  return math.floor((sw - w) / 2), math.floor((sh - h) / 2), w, h
end

--- Whether the window on a screen `sw` by `sh` shows one page at a time: on
--- a phone, and wherever it is narrower than SINGLE_W.
function V.single(sw, sh, phone)
  local _, _, w = V.geometry(sw, sh, phone)
  return phone or w < V.SINGLE_W
end

--- The pages, one on show at a time, each built the first time it opens and
--- kept. A pull in from the left edge goes back, the page it goes back to
--- showing beneath.
local function pages(model, w, h)
  local name = model.name
  local pull_x = model.peek
  local function pull() return pull_x:get() end
  local function peek() return math.min(1, pull() / math.max(1, w)) end
  local parents = {}
  for _, d in ipairs(model.DETAILS) do parents[d.key] = d.parent or "" end
  local function peek_key()
    if pull() <= 0 then return nil end
    local parent = parents[model.detail:get()] or ""
    return parent ~= "" and parent or nil
  end
  -- Which way the last move went: "in" to a page below the last, "out" to
  -- one above it, "across" to another; and the page it left, drawn a moment
  -- longer as it goes.
  local way = morf.signal("eva." .. name .. ".window.way", "in")
  local leaving = morf.signal("eva." .. name .. ".window.leaving", "")
  local last, gone = model.detail:get(), nil
  local function holds(route, key)
    for _, page in ipairs(model.navigation.path(route)) do
      if page.key == key then return true end
    end
    return false
  end
  local function toward(now)
    return holds(now, last) and "in" or holds(last, now) and "out" or "across"
  end
  -- The way to the page on show, whichever hears of it first.
  local function way_now()
    local now = model.detail:get()
    if now == last then return way:get() end
    return toward(now)
  end
  morf.effect("eva." .. name .. ".window.way", function()
    local now = model.detail:get()
    if now == last then return end
    way:set(toward(now))
    leaving:set(last)
    last = now
    if gone then gone:cancel() end
    gone = morf.time.timer(theme.duration.small + 80, function() gone = nil leaving:set("") end, false)
  end)
  -- The pages built so far, a row each: a page is built as it first opens.
  -- Those with actions for the head have a row in `acting` too.
  local built, acting, have = morf.list_model({}), morf.list_model({}), {}
  local function add(list, key)
    local rows = {}
    for index = 1, list:len() do rows[index] = list:get(index) end
    rows[#rows + 1] = { id = key }
    list:replace(rows, "id")
  end
  local function want(key)
    if key == "" or have[key] or parents[key] == nil then return end
    have[key] = true
    add(built, key)
    if model.has_actions and model.has_actions(key) then add(acting, key) end
  end
  morf.effect("eva." .. name .. ".window.pages", function()
    if model.opened:get() then want(model.detail:get()) end
  end)
  -- A book that forgets lets its pages go a second after the window shuts,
  -- once it has left the screen; each is built again as it opens.
  local made = {}
  if model.forget then
    local later
    morf.effect("eva." .. name .. ".window.forget", function()
      if later then later:cancel() later = nil end
      if model.opened:get() then return end
      later = morf.time.timer(1000, function()
        later, have, made = nil, {}, {}
        built:replace({}, "id")
        acting:replace({}, "id")
      end, false)
    end)
  end
  local function page(row)
    local key = row.id
    local function current() return model.detail:get() == key end
    local function peeked() return peek_key() == key end
    local function going() return leaving:get() == key end
    -- Where a page waits off show: behind a page gone into, ahead of one come
    -- back from, below one beside it.
    local function off_x()
      local now = way:get()
      return now == "in" and -OFF or now == "out" and OFF or 0
    end
    local function off_y() return way:get() == "across" and RISE or 0 end
    local first = way:get()
    local node = ui.Item {
      id = name .. "-detail-" .. key, width = w, height = h,
      visible = function() return current() or peeked() or going() end,
      scale = function()
        if current() then return 1 - .06 * peek() end
        return peeked() and .94 + .06 * peek() or 1
      end,
      z = function() return current() and 1 or 0 end,
      ui.Loader { anchors = { fill = true }, active = true, keep = true,
        source = function() return model.page_content(key, w, h) end },
    }
    -- A page pulled back is the finger's; a new one starts a step off its
    -- place, the way it came, and springs to it. The page it leaves fades
    -- first, and the new one after it.
    local arrived = morf.signal("eva." .. name .. ".window.arrived." .. key, false)
    morf.time.timer(1, function() arrived:set(true) end, false)
    ui.claims(node, { motion = MOVE,
      a_hand = { when = function() return pull() > 0 and current() and peek_key() ~= nil end,
        motion = { duration = 0 }, set = { translate_x = pull } },
      a_peek = { when = function() return peeked() and not current() end, motion = { duration = 0 },
        set = { opacity = function() return .4 + .6 * peek() end } },
      b_new = { when = function() return not arrived:get() end, motion = { duration = 0 }, set = {
        opacity = 0,
        translate_x = first == "in" and OFF or first == "out" and -OFF or 0,
        translate_y = first == "across" and RISE or 0 } },
      c_rest = { set = {
        translate_x = function() return (current() or peeked()) and 0 or off_x() end,
        translate_y = function() return (current() or peeked()) and 0 or off_y() end } },
      c_shown = { when = current, set = { opacity = 1 },
        motion = { duration = P.SWAP.inn, delay = P.SWAP.out, easing = theme.ease.emphasized_decel } },
      d_gone = { set = { opacity = 0 }, motion = { duration = P.SWAP.out, easing = theme.ease.standard_accel } } })
    return node
  end
  -- What a built page puts in the head beside the close control, while on show;
  -- `made_at` moves as a page's actions are made.
  local made_at = morf.signal("eva." .. name .. ".window.actions", 0)
  local function actions(row)
    local key = row.id
    made[key] = model.page_actions(key)
    morf.time.timer(1, function() made_at:set(made_at:get() + 1) end, false)
    return ui.Item { visible = function() return model.detail:get() == key end, made[key] }
  end
  local function shown_actions()
    made_at:get()
    return made[model.detail:get()]
  end
  local node = ui.Item { id = name .. "-detail", width = w, height = h, clip = true,
    ui.Repeater { model = built, delegate = page } }
  local gesture = require("lib.kit.gesture")
  local pulling
  node.on_panned = function(phase, dx, dy, vx, _, start_x)
    if phase == "begin" then
      pulling = false
      if not model.can_back() or dx <= 0 or math.abs(dx) <= math.abs(dy) * 1.2 then return false end
      if not start_x or start_x - (node.layout_x or 0) > BACK_EDGE then return false end
      want(parents[model.detail:get()] or "")
      pulling = true
      return true
    end
    if not pulling then return end
    if phase == "update" then pull_x:set(math.max(0, dx))
    else
      local done = phase == "end" and (dx >= w * COMMIT or gesture.fling(dx, vx) and (vx or 0) > 0)
      pulling = false
      pull_x:set(0)
      if done then
        require("haptics").fire("commit")
        model.back()
      end
    end
  end
  return node, model.has_actions and ui.Item { visible = function() return shown_actions() ~= nil end,
    width = function() local on = shown_actions() return on and on.layout_width or 0 end,
    height = function() local on = shown_actions() return on and on.layout_height or 0 end,
    ui.Repeater { model = acting, delegate = actions } } or nil, way_now
end

--- `model`: the window's book (shell/window_host.lua: `name`, the ids' prefix;
--- `title`; `registry`; the navigation's signals and `page_content`), plus
--- `phone` (the whole screen), `single` (one page at a time), `size()` (the
--- screen's) and `top` (what the screen's top keeps for itself). Returns
--- `node`, the `window` a press outside shuts, and `shown(open)`.
function V.build(model)
  local name, title = model.name, model.title
  local sw, sh = model.size()
  local x, y, w, h = V.geometry(sw, sh, model.phone)
  local PAD = S.l
  local top = PAD + (model.phone and model.top or 0)
  local nav_w = model.single and 0 or V.NAV_W
  local pane_x = model.single and PAD or 2 * PAD + nav_w + 1 + PAD
  local room = w - pane_x - PAD
  local pane_w = math.min(room, model.page_max or V.PAGE_MAX)
  pane_x = pane_x + math.floor((room - pane_w) / 2)
  local head_h = P.header_height { subtitle = " ", line = P.BUTTON_H }
  local body_y = top + head_h + P.GAP
  local body_h = h - body_y - PAD
  local names = {}
  for _, d in ipairs(model.DETAILS) do names[d.key] = d.name end

  local function key() return model.detail:get() end
  -- Under the title: what the page holds, else the way down to it.
  local function subtitle()
    local summary = (model.registry.BY_KEY[key()] or {}).summary
    if summary then return summary end
    return model.nested() and model.breadcrumb() or ""
  end
  -- The page's head and body, and beside them on a desk the way round.
  local function content()
    local body, page_actions, way_now = pages(model, pane_w, body_h)
    local close_x = w - PAD - P.BUTTON_H
    local close = L.icon_button { id = name .. "-close", icon = "close", name = "Close " .. title,
      width = P.BUTTON_H, height = P.BUTTON_H, on_clicked = model.close }
    local head_w = math.min(pane_w, close_x - S.s - pane_x)
    local head = P.header { id = name .. "-window-head", width = head_w, title_id = name .. "-page-title",
      title = function() return names[key()] or title end,
      subtitle = subtitle,
      back = model.back, back_id = name .. "-back", can_back = model.can_back, line = P.BUTTON_H, way = way_now,
      actions = page_actions and { page_actions } or nil,
      active = function() return require("presentation").active(name .. "." .. key())() end }
    local parts = { id = name .. "-window-content", anchors = { fill = true },
      ui.Item { x = pane_x, y = top, width = head_w, height = head_h, head },
      ui.Item { x = close_x, y = top, width = P.BUTTON_H, height = P.BUTTON_H, close },
      ui.Item { x = pane_x, y = body_y, width = pane_w, height = body_h, body } }
    if not model.single then
      local nav_h = h - 2 * PAD - P.BUTTON_H - P.GAP
      parts[#parts + 1] = ui.Column { x = PAD, y = top, width = nav_w, gap = P.GAP,
        ui.Item { width = nav_w, height = P.BUTTON_H,
          L.heading { id = name .. "-window-title", width = nav_w, text = title, elide = "right",
            y = math.floor((P.BUTTON_H - L.heading_h(L.SIZE.title)) / 2) + P.TITLE_NUDGE,
            active = function() return model.opened:get() end } },
        ui.Item { width = nav_w, height = nav_h, ui.Loader { anchors = { fill = true }, active = true,
          source = function() return require("themes").view("settings_home").navigation(model, nav_w, nav_h) end } } }
      parts[#parts + 1] = L.rule { x = 2 * PAD + nav_w, y = PAD, width = 1, height = h - 2 * PAD }
    end
    return ui.Item(parts)
  end

  -- The content is made the first time the window opens, or, where the model
  -- asks for it, ahead of that while the shell is idle.
  local wanted = morf.signal("eva." .. name .. ".window.built", model.opened:get())
  morf.effect("eva." .. name .. ".window.build", function()
    if model.opened:get() and not wanted:get() then wanted:set(true) end
  end)
  local keys = ui.Item { id = name .. "-window-keys", width = 1, height = 1 }
  -- Alt+Left and a mouse's back button go one page up, and shut the window
  -- from its home. The panels board keeps Alt with the arrows for its tiles.
  local function pop() return model.back() end
  local shortcuts = { back = pop,
    ["alt+Left"] = function() if key() == "panels" then return false end return pop() end }
  local window = ui.Item { id = name .. "-window", x = x, y = y, width = w, height = h,
    accessible_role = "dialog", accessible_name = title, shortcuts = shortcuts,
    -- Its empty parts take presses, so they reach nothing under it.
    ui.MouseArea { anchors = { fill = true }, z = -1 },
    (kit.window_ground or kit.surface) { id = name .. "-window-ground", anchors = { fill = true }, z = -1,
      radius = model.phone and 0 or kit.round(theme.ROUNDING), color = function() return C.surface end,
      border_width = model.phone and 0 or 1, border_color = kit.stroke("quiet") },
    ui.Item { anchors = { fill = true }, L.decor_box("corners", { length = 12 }) },
    ui.Loader { anchors = { fill = true }, keep = true, preload = model.preload ~= false,
      active = function() return wanted:get() end, source = content },
    keys }
  local function shown() return model.opened:get() and not (model.covered and model.covered()) end
  local drawn = theme.motion.appear(window, shown, { id = name .. "-window", content = false })

  -- The dim: round the window, or the whole of a screen it is not open on.
  local function elsewhere() return model.elsewhere ~= nil and model.elsewhere() end
  local function dim() return shown() or elsewhere() end
  local scrim = kit.surface { id = name .. "-scrim", anchors = { fill = true },
    color = function() return C.scrim:alpha(dim() and .55 or 0) end,
    behavior = { color = { duration = theme.duration.normal, easing = theme.ease.standard } } }
  local fading = morf.signal("eva." .. name .. ".window.fading", false)
  local fade
  morf.effect("eva." .. name .. ".window.fade", function()
    if fade then fade:cancel() fade = nil end
    if dim() then fading:set(true) return end
    fade = morf.time.timer(theme.duration.normal, function() fade = nil fading:set(false) end, false)
  end)
  local root = ui.Item { id = name .. "-window-root", anchors = { fill = true },
    visible = function() return dim() or drawn() or fading:get() end,
    scrim,
    ui.MouseArea { id = name .. "-scrim-area", anchors = { fill = true }, enabled = dim,
      accessible_name = "Close " .. title, on_clicked = model.dismiss or model.close, on_wheel = function() end },
    window }
  morf.effect("eva." .. name .. ".window.present", function() model.present(model.detail:get()) end, { owner = root })
  -- Open, the keys go to the window, unless the search takes them; a turn
  -- later, as a panel stepping aside hands focus back as it shuts.
  return { node = root, window = window,
    shown = function(open)
      morf.time.timer(1, function()
        local on = shown() and not model.searching()
        if on or keys.focused then keys.focus = on end
      end, false)
    end }
end

return V
