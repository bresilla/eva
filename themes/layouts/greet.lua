-- Shared greeter composition. Skins supply surfaces and motion only; no
-- password or greetd connection is stored here.
local morf = require("morf")
local ui = require("morf.ui")
local shapes = require("lib.theme.shapes")
return function(ctx)
local ui = ctx.ui or ui
local skin = ctx.auth_skin or {}
local message, bad = ctx.message, ctx.bad
local W = ctx.W
local H = ctx.H
local s = ctx.s
local C = ctx.C
local FONT = ctx.FONT
local ICONS = ctx.ICONS
local text = ctx.text
local icon = ctx.icon
local stage = ctx.stage
local pull = ctx.pull
local busy = ctx.busy
local say = ctx.say
local submit = ctx.submit
local type_text = ctx.type_text
local backspace = ctx.backspace
local escape = ctx.escape
local clock = ctx.clock
local day = ctx.day
local people = ctx.people
local person = ctx.person
local session = ctx.session
local list = ctx.list
local who = ctx.who
local which = ctx.which
local typed = ctx.typed
local shake = ctx.shake
local MAX_DOTS = ctx.MAX_DOTS
local open_sheet = ctx.open_sheet
local power = ctx.power
local step_person = ctx.step_person
local step_session = ctx.step_session
local choose = ctx.choose
local clear = ctx.clear
local key = ctx.key
local pattern = ctx.pattern
local main = ctx.main or function() return true end
local OUTPUT=ctx.output_name or ""
-- -------------------------------------------------------------- geometry --

local geometry=require("themes.auth_layout")(W,H,s)
local BORDER = geometry.border
local ROUND = geometry.round
local PORTRAIT = H > W
local SHORT = geometry.short
-- The on-screen keyboard: on a phone, or wherever no keyboard is attached.
local FOOTER = SHORT and s(60) or 0

local SW = geometry.sheet_width
local AV = s(52)
local FIELD_W, FIELD_H = SW-s(48), geometry.field_height

local kb=require("themes.auth_keyboard").new {
  prefix="greet",output=OUTPUT,width=W,height=H,border=BORDER,embedded_width=FIELD_W,
  main=main,keyboard_attached=ctx.keyboard_attached,busy=busy,stage=stage,pull=pull,
  claim=function() if ctx.claim then ctx.claim() end end,open_sheet=open_sheet,clear=clear,escape=escape,action=skin.action,
  hidden=function() return pattern.shown()~=nil end,
  on_show=function() if pattern.shown() then ctx.use_method("password") end end,
  look=(skin.keyboard_look or function(v) return v end) {
    panel=function() return C.surfaceContainer end,
    key=function() return C.surfaceContainerHighest end,key_dim=function() return C.surfaceContainerHigh end,
    accent=function() return C.primary end,on_accent=function() return C.onPrimary end,
    text=function() return C.onSurface end,dim=function() return C.onSurfaceVariant end,
    press=function() return C.secondaryContainer end,font=FONT,icons=ICONS,radius=skin.key_radius,
  },
  send=function(event)
    if event.text then type_text(event.text)
    elseif event.key=="backspace" then backspace()
    elseif event.key=="enter" then submit()
    elseif event.key=="escape" then escape() end
  end,
}
local content_height=kb.content_height
local form
local formed=morf.signal("greet.formed."..OUTPUT,0)
local function sheet_h() formed:get() return form and form.height() or 1 end

local BUD_W, BUD_H = s(132), s(16)
local function up()
  if not main() then return 0 end
  local st = stage:get()
  if st == "sheet" then return 1 end
  if st == "rest" then return pull:get() end
  return 0
end
local function swell_h()
  local st = stage:get()
  if st == "closed" or st == "leaving" or not main() then return BORDER end
  return BORDER + BUD_H + (sheet_h()+FOOTER - BUD_H) * up()
end
local function swell_w()
  local st = stage:get()
  if st == "closed" or st == "leaving" then return BUD_W end
  return BUD_W + (SW - BUD_W) * up()
end
local GROW = skin.grow or { duration = 420, easing = "out_back" }
local SETTLE = skin.settle or { duration = 340, easing = "out_cubic" }
if ctx.reduce_motion then GROW, SETTLE = { duration = 0 }, { duration = 0 } end
local function showing() return stage:get() == "rest" or stage:get() == "sheet" end
local function leaving() return stage:get() == "leaving" or stage:get() == "left" end
local function opened() return stage:get() == "closed" or leaving() end

-- ------------------------------------------------------------- the frame --

local frame = ui.Sdf {
  anchors = { fill = true },
  ui.SdfShape {
    shape = "box", x = 0, y = 0, width = W, height = content_height,
    fill_color = function() return C.surface end,
  },
  ui.SdfShape {
    id = "greet-opening",
    shape = "box", operation = "subtract", radius = ROUND,
    x = function() return opened() and 0 or BORDER end,
    y = function() return opened() and 0 or BORDER end,
    width = function() return opened() and W or W - 2 * BORDER end,
    height = function() return opened() and content_height() or content_height() - 2 * BORDER end,
    behavior = { x = SETTLE, y = SETTLE, width = SETTLE, height = SETTLE },
  },
}

-- The swell has a field of its own, in a band along the bottom edge: the
-- frame above stays still, and a swell growing redraws the band alone,
-- not the whole screen every frame (a 4K screen of field was the lag).
local function band_h() return math.min(content_height(), sheet_h() + s(90)) end
local band = ui.Item {
  visible=function() return stage:get()=="rest" end,
  x = 0, width = W,
  y = function() return content_height() - band_h() end,
  height = band_h,
  ui.Sdf {
    anchors = { fill = true },
    -- The frame's bottom edge, for the swell to melt into.
    ui.SdfShape {
      shape = "box", x = 0, width = W,
      y = function() return band_h() - BORDER end,
      height = BORDER + s(40),
      fill_color = function() return C.surface end,
    },
    ui.SdfShape {
      id = "greet-swell",
      shape = "box", operation = "smooth_union", blend = skin.blend or s(26),
      radius = function() return up() > 0.5 and s(38) or s(12) end,
      fill_color = function() return up() > 0.5 and (skin.sheet_color and skin.sheet_color() or C.surfaceContainer) or C.surface end,
      x = function() return math.floor((W - swell_w()) / 2) end,
      y = function() return band_h() - swell_h() end,
      width = swell_w,
      height = function() return swell_h() + s(40) end,
      behavior = { x = GROW, y = GROW, width = GROW, height = GROW, radius = SETTLE,
        fill_color = { duration = 240 } },
    },
  },
}

local backdrop=require("themes.auth_backdrop")(setmetatable({scene_leaving=leaving},{__index=ctx}),s,"greet")

-- ---------------------------------------------------------------- pieces --

local view = { ui = ui, s = s, C = C, icon = icon, text = text }
local button = require("themes.layouts.auth.button")
local function round_button(id, name, on_clicked, size)
  return button.round(view, { id = id, icon = name, on_clicked = on_clicked, size = size })
end

--- An account's face in a cookie (or its initial on one), `size` across.
local function face(p, size, shape, fill, ink)
  if skin.avatar then return skin.avatar(p, size, function() return true end, "greet-face-" .. p.name) end
  local path = shapes.path(shape, { segments = false })
  return ui.Item {
    width = size, height = size,
    ui.Path {
      anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = path,
      fill_color = fill,
    },
    p.face and ui.Image {
      anchors = { fill = true }, fill_mode = "preserve_aspect_crop", source = p.face,
      mask = ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = path, fill_color = "#ffffff" },
    } or text {
      anchors = { center_in = true }, font_size = math.floor(size * 0.42), font_weight = 600,
      color = ink, text = p.initial or "?",
    },
  }
end

-- ------------------------------------------------------------ at rest --

-- The accounts: morf's greeter, each drawn by the theme's dress; a press on
-- the chosen one brings the sheet. Its session chip goes on the sheet.
local PEOPLE_AV = SHORT and s(64) or s(84)
local PERSON, PEOPLE_GAP = PEOPLE_AV + s(44), s(24)
local users, names = {}, {}
for index, p in ipairs(people) do
  users[index] = { name = p.label ~= "" and p.label or p.name, avatar = p.face ~= "" and p.face or nil,
    initial = p.initial }
end
for index, sn in ipairs(list) do names[index] = sn.name end
local TOTAL = #people * PERSON + math.max(0, #people - 1) * PEOPLE_GAP
local chooser, _, _, session_area = require("lib.kit.widgets").greeter {
  id = "greet", users = users, sessions = names, width = TOTAL,
  user = function() return who:get() end, session = function() return which:get() end,
  user_size = PERSON, avatar_size = PEOPLE_AV, name_size = s(15), spacing = PEOPLE_GAP, session_height = s(40),
  enabled = function() return not busy:get() end, focus_policy = "none",
  on_user_changed = function(index) if ctx.claim then ctx.claim() end choose(index) end,
  on_user_activated = function() if ctx.claim then ctx.claim() end open_sheet() end,
  on_session_changed = function(index) step_session(index - which:get()) end,
}

local CLOCK_Y = geometry.clock_y
-- Hidden under the sheet, and through the fade that follows it.
local covered=false
local glance = ui.Column {
  id = "greet-glance",
  visible=function()
    if stage:get()=="sheet" then covered=true elseif not leaving() then covered=false end
    return not main() or not covered
  end,
  width=math.max(1,W-s(64)),
  anchors = { horizontal_center = true }, gap = s(6), align = "center",
  y = function()
    if main() and stage:get() == "sheet" then
      return math.max(s(40), math.floor((content_height() - BORDER - sheet_h()) / 2 - geometry.clock_sheet_offset))
    end
    return CLOCK_Y
  end,
  scale = function() return main() and stage:get() == "sheet" and 0.72 or 1 end,
  opacity = function() return showing() and (not main() or stage:get()~="sheet" or content_height()-sheet_h()>s(220)) and 1 or 0 end,
  behavior = { y = GROW, scale = GROW, opacity = { duration = 320 } },
  (skin.clock or text) { id = "greet-clock", text = function() return clock:get() end, morph = true,
    font_size = geometry.clock_size, font_weight = skin.clock_weight or 600, color = C.primary },
  text { text = function() return day:get() end,width=math.max(1,W-s(64)),elide="right",horizontal_alignment="center",font_size = s(22), color = C.onSurfaceVariant },
}
-- The accounts go when the sheet comes: it carries the chosen one.
local choosing = ui.Item {
  id = "greet-people",
  anchors = { horizontal_center = true },
  width = math.min(W-s(64), TOTAL),
  clip = true,
  height = PEOPLE_AV + s(44),
  y = function() return math.max(s(12),math.min(
    SHORT and content_height()-BORDER-s(64)-PEOPLE_AV-s(44) or CLOCK_Y + (PORTRAIT and s(210) or s(250)),
    content_height()-BORDER-s(64)-PEOPLE_AV-s(44))) end,
  -- Account selection and login share the monitor currently under the pointer.
  opacity = function() return main() and stage:get() == "rest" and 1 or 0 end,
  visible = function() return main() and stage:get()=="rest" end,
  translate_y = function() return main() and stage:get() ~= "rest" and s(40) or 0 end,
  behavior = { opacity = { duration = 260 }, translate_y = GROW },
  chooser,
}

local viewport=math.min(W-s(64), TOTAL)
chooser.translate_x=function()
  local center=(who:get()-.5)*PERSON+(who:get()-1)*PEOPLE_GAP
  return -math.max(0,math.min(TOTAL-viewport,center-viewport/2))
end

local hint = ui.Column {
  visible = main,
  anchors = { horizontal_center = true },
  y = function() return content_height() - BORDER - BUD_H - s(74) end, gap = s(2), align = "center",
  opacity = function() return (not SHORT and stage:get() == "rest" and pull:get() < 0.1) and 1 or 0 end,
  behavior = { opacity = { duration = 260 } },
  icon("keyboard_arrow_up", s(30), function() return C.onSurfaceVariant end, {
    loop = function()
      if SHORT or ctx.reduce_motion or stage:get() ~= "rest" then return nil end
      return { translate_y = { from = 0, to = -s(6), duration = 900, alternate = true, loops = 6, easing = "in_out_sine" } }
    end,
  }),
  text {
    text = (PORTRAIT or not ctx.keyboard_attached()) and "Swipe up to log in" or "Press Enter to log in",
    font_size = s(14), color = function() return C.onSurfaceVariant end,
  },
}

-- Power, in the top-right corner of the frame; the machine's name, top-left.
-- Each button stands only where logind does not refuse it. Beside them, what
-- the machine is doing and the accessibility menu.
local actions = ctx.power_actions
local access_parts = ctx.access and require("themes.layouts.auth.access")
local power_nodes = {
  id="greet-power",
  visible = main,
  anchors = SHORT and {right=true,right_margin=BORDER+s(12),bottom=true,bottom_margin=BORDER+s(8)}
    or { right = true, right_margin = BORDER + s(24), top = true, top_margin = BORDER + s(22) },
  gap = s(10), align = "center",
  opacity = function() return showing() and 1 or 0 end,
  behavior = { opacity = { duration = 320, delay = 200 } },
}
if ctx.status then
  power_nodes[#power_nodes + 1] = require("themes.layouts.auth.status").row(view, { prefix = "greet", status = ctx.status })
end
if ctx.access then power_nodes[#power_nodes + 1] = access_parts.button(view, { access = ctx.access }) end
local login = require("models.auth_power")
for _, id in ipairs(login.ORDER) do
  if not actions or actions.offered(id) then
    local action = login.ACTIONS[id]
    power_nodes[#power_nodes + 1] = round_button("greet-" .. id, action.icon, function() power(id, action.verb) end)
  end
end
if actions and actions.firmware_available() then
  power_nodes[#power_nodes + 1] = button.round(view, { id = "greet-firmware", name = "Firmware setup", icon = "developer_board",
    hold = 800, on_clicked = function() power("firmware", "start the firmware setup") end })
end
local power_row = ui.Row(power_nodes)
local access_panel = ctx.access and access_parts.panel(view, { access = ctx.access, options = ctx.access_options,
  anchors = SHORT and { right = true, right_margin = BORDER + s(12), bottom = true, bottom_margin = BORDER + s(68) }
    or { right = true, right_margin = BORDER + s(24), top = true, top_margin = BORDER + s(76) },
  visible = main }) or ui.Item {}
local host = ctx.hostname
local host_label = ui.Row {
  visible = function() return W>s(800) end,
  x = BORDER + s(28), y = BORDER + s(30), gap = s(10), align = "center",
  opacity = function() return showing() and 1 or 0 end,
  behavior = { opacity = { duration = 320, delay = 200 } },
  icon("computer", s(22), C.onSurfaceVariant),
  (ctx.heading or text) { id="greet-host", active=showing, font_size = s(18), font_weight = 600, color = C.onSurfaceVariant, text = host },
}

-- -------------------------------------------------------------- the sheet --

local field=require("themes.auth_form").password {
  prefix="greet",ui=ui,s=s,width=FIELD_W,height=FIELD_H,
  typed=typed,shake=shake,busy=busy,max_dots=MAX_DOTS,
  submit=submit,focus=function() kb.show() end,
}
local patterns=require("themes.layouts.auth.pattern")
local entry=patterns.entry(view,{prefix="greet",width=FIELD_W,field=field,field_h=FIELD_H,entry=pattern,
  grid=math.min(FIELD_W,PORTRAIT and s(640) or s(340)),cell_h=PORTRAIT and s(104) or s(58),skin=skin,
  busy=busy,bad=bad,shake=shake,typed=typed,max_dots=MAX_DOTS,submit=submit,
  send=function(event)
    if event.text then type_text(event.text)
    elseif event.key=="backspace" then backspace()
    elseif event.key=="enter" then submit() end
  end,
  on_start=function() if ctx.claim then ctx.claim() end ctx.pattern_start() end,on_done=ctx.drawn})
local METHOD_W=s(200)
local method=patterns.switch(view,{prefix="greet",entry=pattern,width=METHOD_W,on_clicked=ctx.use_method})

-- The session to start: a chip; a click (or F2) moves to the next.
local keyboard = ctx.keyboard
local has_layouts = keyboard and #keyboard.list() > 1
local CHIP_W = has_layouts and math.min(s(260), SW - s(48) - s(102)) or math.min(s(260), SW - s(48))
session_area.width, session_area.visible = function() return CHIP_W end, function() return true end
local session_chip = ui.Item { width = CHIP_W, height = s(40) }
ui.reparent(session_area, session_chip)
local chips = session_chip
if has_layouts then
  chips = ui.Row { gap = s(10), align = "center", session_chip,
    button.chip(view, { id = "greet-layout", icon = "keyboard", name = "Keyboard layout",
      text = keyboard.current, on_clicked = keyboard.step }) }
end

-- The chosen account, on the sheet: one face per account, the chosen shown.
local sheet_faces = { width = AV, height = AV }
for index, p in ipairs(people) do
  local f = face(p, AV, "cookie9", function() return C.primaryContainer end, C.onPrimaryContainer)
  f.visible = function() return who:get() == index end
  sheet_faces[#sheet_faces + 1] = f
end
local sheet_avatar = ui.Item(sheet_faces)

form=require("themes.auth_form").sheet {
  prefix="greet",output=OUTPUT,ui=ui,s=s,C=C,skin=skin,width=SW,screen_width=W,
  border=BORDER,top=SHORT and BORDER+s(12) or BORDER+s(82),footer=FOOTER,keyboard=kb,
  text=text,heading=ctx.heading,avatar=sheet_avatar,name=function() local p=person() return p.label ~= "" and p.label or p.name end,
  active=function() return main() and stage:get()=="sheet" end,
  visible=function() return main() and (stage:get()=="sheet" or stage:get()=="leaving") end,
  entry_height=entry.height,
  entry=entry.node,
  message=text {id="greet-message",width=FIELD_W,height=s(24),elide="right",font_size=s(14),
    text=function()
      local value=message:get()
      if busy:get() and value=="" then return pattern.shown() and "Checking pattern…" or "Checking password…" end
      if value=="" and keyboard and keyboard.caps() and not pattern.shown() then return "Caps Lock is on" end
      return value
    end,
    color=function()
      if bad:get() then return C.error end
      return keyboard and keyboard.caps() and message:get()=="" and C.tertiary or C.onSurfaceVariant
    end},
  session=chips,
  method={node=method,width=METHOD_W,visible=pattern.taken},
}
local sheet=form.node
formed:set(formed:get()+1)

local root = ui.Item {
  anchors = { fill = true },
  clip=true,
  kb.content {
    backdrop,
    ui.Item {
      id = "greet-scene", anchors = { fill = true },
      visible = function() return stage:get() ~= "left" end,
      opacity = function() return leaving() and 0 or 1 end,
      behavior = { opacity = require("themes.reveal").MOTION },
      skin.chrome and skin.chrome(W, H, s, "greet") or ui.Item {},
      frame,band,glance,choosing,hint,sheet,power_row,host_label,access_panel,
    },
  },
  not kb.embedded and kb.node or ui.Item {}, kb.edge,
  kb.surface {
    id = "greet-open",
    anchors = { fill = true }, z = -1,
    on_clicked = function() if ctx.claim then ctx.claim() end open_sheet() end,
    on_key_pressed = key,
  },
}
require("themes.phone_wake").attach(root,{prefix="greet",output=OUTPUT,width=W,height=H,
  rest=function() clear() if stage:get()=="sheet" then escape() end pull:set(0) end})
if ctx.claim then
  morf.effect("greet.pointer."..OUTPUT,function() if root.contains_pointer then ctx.claim() end end,{owner=root})
end
return root

end
