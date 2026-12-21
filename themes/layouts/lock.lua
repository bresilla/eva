-- Shared lock composition. Skins supply surfaces and motion only;
-- authentication and password storage belong to the controller.
local morf = require("morf")
local ui = require("morf.ui")
local shapes = require("lib.theme.shapes")
return function(ctx)
local ui = ctx.ui or ui
local skin = ctx.auth_skin or {}
local message, bad, clear = ctx.message, ctx.bad, ctx.clear
local HELD = ctx.HELD
local main_output = ctx.main_output
local text = ctx.text
local icon = ctx.icon
local C = ctx.C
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
local me = ctx.me
local typed = ctx.typed
local shake = ctx.shake
local MAX_DOTS = ctx.MAX_DOTS
local open_sheet = ctx.open_sheet
local FINGER = ctx.FINGER
local FONT = ctx.FONT
local ICONS = ctx.ICONS
local key = ctx.key
local parts = ctx.parts
local prefs = parts.prefs
local pattern = ctx.pattern
return function(W, H, NAME)
  local desktop = ctx.desktop.for_output(NAME)
  -- In a window there is one screen, and it is the one.
  local function main() return not HELD or main_output:get() == NAME end
  local s = ctx.s or require("themes.auth_metrics")(W, H, ctx.keyboard_attached())
  local base_text = text
  local function text(props)
    props.font_size = props.font_size or s(15)
    return base_text(props)
  end

  -- -------------------------------------------------------------- geometry --

  local geometry=require("themes.auth_layout")(W,H,s)
  local BORDER = geometry.border
  local ROUND = geometry.round
  local SHORT = geometry.short
  -- The on-screen keyboard: on a phone, or wherever no keyboard is attached.

  local SW = geometry.sheet_width
  local AV = s(52)
  local FIELD_W, FIELD_H = SW-s(48), geometry.field_height

  local function dismiss()
    if not main() or busy:get() or stage:get()~="sheet" then return end
    clear()
    escape()
  end
  local function send(event)
    if event.text then type_text(event.text)
    elseif event.key=="backspace" then backspace()
    elseif event.key=="enter" then submit()
    elseif event.key=="escape" then escape() end
  end
  local kb=require("themes.auth_keyboard").new {
    prefix="lock",output=NAME,width=W,height=H,border=BORDER,embedded_width=FIELD_W,
    main=main,keyboard_attached=ctx.keyboard_attached,busy=busy,stage=stage,pull=pull,
    claim=function() main_output:set(NAME) end,open_sheet=open_sheet,clear=clear,escape=escape,action=skin.action,
    on_hide=dismiss,on_tap=parts.on_tap,
    hidden=function() return pattern.shown()~=nil end,
    on_show=function() if pattern.shown() then ctx.use_method("password") end end,
    look=(skin.keyboard_look or function(v) return v end) {
      panel=function() return C.surfaceContainer end,
      key=function() return C.surfaceContainerHighest end,key_dim=function() return C.surfaceContainerHigh end,
      accent=function() return C.primary end,on_accent=function() return C.onPrimary end,
      text=function() return C.onSurface end,dim=function() return C.onSurfaceVariant end,
      press=function() return C.secondaryContainer end,font=FONT,icons=ICONS,radius=skin.key_radius,
    },
    send=send,
  }
  -- A scrambled number pad takes the keyboard's place: its keys send what the
  -- keyboard's do, so a PIN goes the way a password goes.
  if prefs.keypad=="digits" and prefs.scramble==true then
    ui.reparent(require("themes.phone_pad").scrambled {
      prefix="lock-pin",send=send,panel=function() return C.surfaceContainer end,
      look={C=C,text=base_text,icon=icon,action=ui.MouseArea,
        round=function(r) return skin.key_radius and math.min(r,skin.key_radius) or r end},
      width=function() return kb.node.layout_width or W end,
      height=function() return kb.node.layout_height or 0 end,
      shown=function() return kb.active() and not bad:get() end,
      enabled=function() return not busy:get() end,
    },kb.node)
  end
  local content_height=kb.content_height
  local form
  local formed=morf.signal("lock.formed."..NAME,0)
  local function sheet_h() formed:get() return form and form.height() or 1 end

  -- The swell's height as it stands: a bud at rest, the sheet up, a swipe
  -- in between.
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
    if st == "closed" or st == "opening" or not main() then return BORDER end
    return BORDER + BUD_H + (sheet_h() - BUD_H) * up()
  end
  local function swell_w()
    local st = stage:get()
    if st == "closed" or st == "opening" then return BUD_W end
    return BUD_W + (SW - BUD_W) * up()
  end
  local GROW = skin.grow or { duration = 420, easing = "out_back" }
  local SETTLE = skin.settle or { duration = 340, easing = "out_cubic" }
  -- Follows a finger at once, and eases the rest of the way.
  local function swell_motion() return pull:get() > 0 and stage:get() == "rest" and { duration = 60 } or GROW end
  local function leaving() return stage:get() == "opening" end
  local function opened() return stage:get() == "closed" or leaving() end

  -- ------------------------------------------------------------- the frame --

  -- The frame and the swell are one distance field: the swell is a box that
  -- rises out of the frame's bottom edge and melts into it where they meet.
  local frame = ui.Sdf {
    anchors = { fill = true },
    ui.SdfShape {
      shape = "box", x = 0, y = 0, width = W, height = content_height,
      fill_color = function() return C.surface end,
    },
    -- The opening in the frame: the whole screen while the lock comes in and
    -- goes.
    ui.SdfShape {
      id = "lock-opening",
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
        id = "lock-swell",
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

  local backdrop=require("themes.auth_backdrop")(setmetatable({scene_leaving=leaving},{__index=ctx}),s,"lock")

  -- ------------------------------------------------------------ at rest --

  local function with(base, extra)
    for k, v in pairs(extra) do base[k] = v end
    return base
  end
  local function resting() return stage:get() == "rest" or stage:get() == "sheet" end

  -- A compact row above the clock, centered independently from the date.
  local weather
  do
    if prefs.weather and desktop.weather_available() then
      local now_w = desktop.weather
      weather = ui.Row {
        id="lock-weather",gap=s(8),align="center",
        visible=function() return now_w().temperature~=nil end,
        icon(desktop.weather_symbol, s(26),
          function() return C.onSurfaceVariant end),
        text {
          id="lock-weather-temperature",
          font_size = s(22), color = function() return C.onSurfaceVariant end,
          text = function()
            local n = now_w()
            return n.temperature and ("%d°"):format(math.floor(n.temperature + 0.5)) or ""
          end,
        },
      }
    end
  end

  -- What is playing, as a row: art in a turning cookie, the title, controls.
  local media_row
  do
    if prefs.media and desktop.media_available() then
      local active, control = desktop.player, desktop.control
      local function button(id, name, action, strong)
        local area
        area = ui.MouseArea {
          id = id, width = s(44), height = s(44), cursor = "pointer",
          on_clicked = function() control(action) end,
          scale = function() return (area and area.pressed) and 0.9 or 1 end,
          behavior = { scale = require("lib.kit.motion").spring { stiffness = 700, damping = 18 } },
          ui.Rect {
            anchors = { fill = true }, radius = s(22),
            color = function() return strong and C.primary or C.surfaceContainerHighest end,
          },
          icon(name, s(22), strong and C.onPrimary or C.onSurface, { anchors = { center_in = true } }),
        }
        return area
      end
      local art = desktop.artwork
      local RW, RH = math.min(s(560), W - 2 * s(40)), s(84)
      local cookie12 = skin.avatar_path or shapes.path("cookie12", { segments = false })
      media_row = ui.Rect {
        id = "lock-media", width = RW, height = RH, radius = RH / 2,
        color = function() return C.surfaceContainer:alpha(0.82) end,
        visible = function() return not SHORT and main() and (active().title or "") ~= "" end,
        ui.Item {
          x = s(12), anchors = { vertical_center = true }, width = s(60), height = s(60),
          ui.Path {
            anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = cookie12,
            fill_color = function() return C.secondaryContainer end,
          },
          ui.Image {
            anchors = { fill = true }, fill_mode = "preserve_aspect_crop", source = art,
            visible = function() return art() ~= "" end,
            mask = ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = cookie12, fill_color = "#ffffff" },
          },
          loop = function()
            if skin.static_art or not active().playing then return nil end
            return { rotation = { to = 360, duration = 30000, loops = 1, hold = true } }
          end,
        },
        ui.Column {
          x = s(86), anchors = { vertical_center = true }, gap = s(2),
          text { width = RW - s(86) - s(170), elide = "right", font_size = s(16), font_weight = 600,
            text = function() return active().title or "" end },
          text { width = RW - s(86) - s(170), elide = "right", font_size = s(14),
            color = function() return C.onSurfaceVariant end,
            text = function() return active().artist or "" end },
        },
        ui.Row {
          anchors = { right = true, right_margin = s(14), vertical_center = true }, gap = s(8),
          button("lock-media-previous", "skip_previous", "previous"),
          button("lock-media-play", function() return active().playing and "pause" or "play_arrow" end, "play_pause", true),
          button("lock-media-next", "skip_next", "next"),
        },
      }
    end
  end

  local view = { ui = ui, s = s, C = C, icon = icon, text = text }
  local button = require("themes.layouts.auth.button")

  -- What the machine is doing, in the corner: this screen only if it is the
  -- one being used.
  local TOP = BORDER + s(16)
  local status_row = require("themes.layouts.auth.status").row(view, {
    prefix = "lock", status = parts.status,
    mode = prefs.status.mode ~= false and parts.notifications.mode or nil,
    visible = function() return main() and not leaving() end,
    anchors = { right = true, right_margin = BORDER + s(22), top = true, top_margin = TOP },
  })

  local notifications = require("themes.layouts.auth.notifications").build(view, {
    model = parts.notifications, style = prefs.notifications.style,
    width = H > W and W - 2 * s(32) or math.min(s(560), W - 2 * s(40)), rows = H > W and 4 or SHORT and 0 or 3,
    now = function() return morf.time.now() end,
    visible = function() return main() and parts.notifications.count() > 0 end,
  })

  -- Widgets get the drawing tools and nothing else, and a failing one is left out.
  local UPRIGHT = H > W
  local widgets = { id = "lock-widgets", gap = s(16),
    visible = function() return main() and not SHORT and stage:get() == "rest" and not parts.card_open:get() end }
  for _, widget in ipairs(parts.widgets) do
    local ok, node = pcall(widget.build, { ui = ui, s = s, C = C, text = text, icon = icon,
      id = "lock-widget-" .. widget.id })
    if ok and node then widgets[#widgets + 1] = node end
  end
  -- Under the notifications when upright, else down the left side.
  local widget_stand
  if UPRIGHT then
    widgets.align = "start"
    widget_stand = ui.Row(widgets)
  else
    widgets.x = BORDER + s(104)
    widgets.anchors = { vertical_center = true }
    widget_stand = ui.Column(widgets)
  end

  -- The chosen line under the date.
  local line = text { id = "lock-line", text = parts.emergency.text(), width = math.max(1, W - s(64)),
    horizontal_alignment = "center", elide = "right", font_size = s(17), font_weight = 500,
    color = C.onSurfaceVariant, visible = function() return main() and parts.emergency.text() ~= "" end }

  -- The time at rest sits a third of the way down; with the sheet up it
  -- steps aside above it, smaller.
  local CLOCK_Y = prefs.clock.position == "top" and BORDER + s(56) or geometry.clock_y
  -- Hidden under the sheet, and through the fade that follows it.
  local covered=false
  local glance = ui.Column {
    id = "lock-glance",
    visible=function()
      if stage:get()=="sheet" then covered=true elseif not leaving() then covered=false end
      return not main() or not covered
    end,
    width = math.max(1,W-s(64)),
    anchors = { horizontal_center = true }, gap = s(6), align = "center",
    y = function()
      if stage:get() == "sheet" and main() then
        return math.max(s(40), math.floor((content_height() - BORDER - sheet_h()) / 2 - geometry.clock_sheet_offset))
      end
      return CLOCK_Y
    end,
    scale = function() return (stage:get() == "sheet" and main()) and 0.72 or 1 end,
    opacity = function()
      if main() and parts.card_open:get() then return 0 end
      return resting() and (not main() or stage:get() ~= "sheet" or content_height() - sheet_h() > s(220)) and 1 or 0
    end,
    behavior = { y = GROW, scale = GROW, opacity = { duration = 320 } },
    weather or ui.Item {visible=false},
    (skin.clock or text) {
      id = "lock-clock", text = function() return clock:get() end, morph = true,
      font_size = math.floor(geometry.clock_size * prefs.clock.size),
      font_weight = skin.clock_weight or 600, color = C.primary,
    },
    text {id="lock-date",text=function() return day:get() end,width=math.max(1,W-s(64)),
      elide="right",horizontal_alignment="center",font_size=s(22),color=C.onSurfaceVariant},
    line,
    ui.Item { width = 1, height = s(34) },
    media_row or ui.Item { width = 1, height = 1 },
    notifications,
    UPRIGHT and widget_stand or ui.Item { width = 1, height = 1 },
  }

  -- Where the way in is: a chevron bobbing over the bud, and what to do.
  local hint = ui.Column {
    anchors = { horizontal_center = true },
    y = function() return content_height() - BORDER - BUD_H - s(74) end, gap = s(2), align = "center",
    opacity = function() return (not SHORT and main() and stage:get() == "rest" and pull:get() < 0.1) and 1 or 0 end,
    behavior = { opacity = { duration = 260 } },
    icon("keyboard_arrow_up", s(30), function() return C.onSurfaceVariant end, {
      -- A few bobs when the screen comes to rest, then still.
      loop = function()
        if SHORT or not main() or stage:get() ~= "rest" then return nil end
        return { translate_y = { from = 0, to = -s(6), duration = 900, alternate = true, loops = 6, easing = "in_out_sine" } }
      end,
    }),
    text {
      id = "lock-hint",
      text = function()
        local left = parts.grace.left:get()
        if left > 0 then return ("Any key opens it for %d s"):format(left) end
        return (FINGER and "Touch the sensor, or " or "") .. (FINGER and "swipe up" or "Swipe up") .. " to unlock"
      end,
      font_size = s(14), color = function() return C.onSurfaceVariant end,
    },
  }

  -- The shortcuts stand in the bottom corners, the first half left, the rest
  -- right. What is listed was checked as the lock started.
  local corner_y = function() return content_height() - BORDER - s(104) end
  local function corner(side, from, to, list)
    local row = { id = "lock-shortcuts-" .. side, gap = s(10), y = corner_y,
      visible = function() return main() and stage:get() == "rest" end }
    if side == "left" then row.x = BORDER + s(24)
    else row.anchors = { right = true, right_margin = BORDER + s(24) } end
    for index = from, to do
      local item = list[index]
      row[#row + 1] = button.round(view, { id = "lock-shortcut-" .. item.id, name = item.name, icon = item.icon,
        size = s(56), on = item.on, visible = item.shown, on_clicked = function() parts.shortcuts.press(item.id) end })
    end
    return ui.Row(row)
  end
  local shortcut_list = parts.shortcuts.list()
  local split = math.ceil(#shortcut_list / 2)
  local left_corner, right_corner = corner("left", 1, split, shortcut_list),
    corner("right", split + 1, #shortcut_list, shortcut_list)

  -- Power, off unless chosen: each must be held, and logind must answer yes.
  local power_row
  if parts.power then
    local row = { id = "lock-power", gap = s(10), x = BORDER + s(22), y = TOP - s(6),
      visible = function() return main() and stage:get() == "rest" end }
    local login = require("models.auth_power")
    for _, id in ipairs(login.ORDER) do
      if parts.power.available(id) then
        local action = login.ACTIONS[id]
        row[#row + 1] = button.round(view, { id = "lock-power-" .. id, name = action.name, icon = action.icon,
          hold = 800, on_clicked = function()
            local ok, why = parts.power.run(id)
            if not ok then say(why or "That did not work", true) end
          end })
      end
    end
    power_row = ui.Row(row)
  end

  -- The way to the emergency card, over the hint.
  local emergency_chip = button.chip(view, { id = "lock-emergency", icon = "emergency", text = "Emergency",
    name = "Emergency", width = s(148), on_clicked = parts.open_card,
    visible = function()
      return main() and stage:get() == "rest" and not parts.card_open:get() and parts.emergency.available()
    end })
  local emergency_at = ui.Item { width = s(148), height = s(40), anchors = { horizontal_center = true },
    y = function() return content_height() - BORDER - BUD_H - s(126) end, emergency_chip }
  local emergency_card = require("themes.layouts.auth.emergency").card(view, {
    model = parts.emergency, width = math.min(s(480), W - 2 * s(32)),
    open = function() return main() and parts.card_open:get() end,
    close = parts.close_card,
    say = function(words) parts.card_said:set(words or "") end,
    said = function() return parts.card_said:get() end,
    y = function() return math.max(s(40), math.floor(content_height() * .2)) end,
  })

  -- -------------------------------------------------------------- the sheet --

  local cookie = skin.avatar_path or shapes.path("cookie9", { segments = false })
  local face = prefs.avatar and me.face or nil
  local avatar = skin.avatar and skin.avatar(prefs.avatar and me or { initial = me.initial }, AV,
    function() return true end, "lock-avatar") or ui.Item {
    width = AV, height = AV,
    -- Only the cookie turns: a face or an initial stays upright on it.
    ui.Path {
      anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = cookie,
      fill_color = function() return C.primaryContainer end,
      -- It turns while authenticating; at rest it is still.
      loop = function()
        if not busy:get() then return nil end
        return { rotation = { to = 360, duration = 2400, hold = true } }
      end,
    },
    face and ui.Image {
      anchors = { fill = true }, fill_mode = "preserve_aspect_crop", source = face,
      mask = ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = cookie, fill_color = "#ffffff" },
    } or text {
      anchors = { center_in = true }, text = prefs.name and (me.initial or "?") or "", font_size = s(22),
      font_weight = 600, color = C.onPrimaryContainer,
    },
  }

  -- The sheet's line: what PAM says, then the wait, patty's lockout or tries
  -- left, then the Caps Lock warning.
  local patty = require("lib.shell.auth.patty")
  local function locked_out() return pattern.kind:get() ~= "" and pattern.locked:get() > 0 end
  local function sheet_line()
    local value = message:get()
    if busy:get() and value == "" then return pattern.shown() and "Checking pattern…" or "Checking password…" end
    if value ~= "" then return value end
    local wait = parts.tries.waiting()
    if wait > 0 then return ("Too many tries. Wait %d s"):format(wait) end
    if locked_out() then
      return ("Pattern locked for %d min — use your password"):format(patty.minutes(pattern.locked:get()))
    end
    if pattern.shown() then
      local left = pattern.left:get()
      if left >= 0 and left < patty.TRIES then return left == 1 and "1 try left" or (left .. " tries left") end
      return ""
    end
    if parts.keyboard.caps() then return "Caps Lock is on" end
    local failed = parts.tries.count()
    if failed > 0 then return failed == 1 and "1 failed attempt" or (failed .. " failed attempts") end
    return ""
  end

  local field=require("themes.auth_form").password {
    prefix="lock",ui=ui,s=s,C=C,width=FIELD_W,height=FIELD_H,text=text,icon=icon,
    typed=typed,shake=shake,bad=bad,busy=busy,max_dots=MAX_DOTS,
    submit=submit,focus=function() kb.show(prefs.keypad=="digits" and "numbers" or nil) end,
  }
  local patterns=require("themes.layouts.auth.pattern")
  local entry=patterns.entry(view,{prefix="lock",width=FIELD_W,field=field,field_h=FIELD_H,entry=pattern,
    grid=math.min(FIELD_W,UPRIGHT and s(640) or s(340)),cell_h=UPRIGHT and s(104) or s(58),skin=skin,
    busy=busy,bad=bad,shake=shake,typed=typed,max_dots=MAX_DOTS,submit=submit,send=send,
    on_start=function() main_output:set(NAME) ctx.pattern_start() end,on_done=ctx.drawn})
  local METHOD_W=s(200)
  local method=patterns.switch(view,{prefix="lock",entry=pattern,width=METHOD_W,on_clicked=ctx.use_method})

  form=require("themes.auth_form").sheet {
    prefix="lock",output=NAME,ui=ui,s=s,C=C,skin=skin,width=SW,screen_width=W,
    border=BORDER,top=BORDER+s(12),footer=0,keyboard=kb,
    text=text,heading=ctx.heading,avatar=avatar,
    name=not prefs.name and "Locked" or me.label ~= "" and me.label or me.name,
    active=function() return main() and stage:get()=="sheet" end,
    visible=function() return main() and (stage:get()=="sheet" or stage:get()=="opening") end,
    entry_height=entry.height,
    entry=entry.node,
    message=text {id="lock-message",width=FIELD_W,height=s(24),elide="right",font_size=s(14),
      text=sheet_line,
      color=function()
        if bad:get() or parts.tries.waiting()>0 then return C.error end
        if message:get()=="" and locked_out() then return C.error end
        return parts.keyboard.caps() and message:get()=="" and not pattern.shown() and C.tertiary or C.onSurfaceVariant
      end},
    method={node=method,width=METHOD_W,visible=pattern.taken},
    session=#parts.keyboard.list()>1 and button.chip(view,{id="lock-layout",icon="keyboard",name="Keyboard layout",
      text=parts.keyboard.current,on_clicked=parts.keyboard.step}) or nil,
  }
  local sheet=form.node
  formed:set(formed:get()+1)

  -- ------------------------------------------------------------ the screen --

  -- Touch uses the shared recognizer. Mouse drags and touchpad scrolling
  -- offer the same deliberate reveal on a laptop without a touchscreen.
  local pointer_from_rest=false
  local scroll_distance,scroll_time=0,0
  local function contains(node,x,y)
    return x>=node.layout_x and x<node.layout_x+node.layout_width
      and y>=node.layout_y and y<node.layout_y+node.layout_height
  end
  local reveal=kb.surface {
    id="lock-open",anchors={fill=true},z=-1,on_key_pressed=key,
    on_clicked=function(x,y,_,_,button)
      if button and button~="left" then return end
      if stage:get()=="sheet" and not contains(sheet,x,y)
        and not (kb.active() and contains(kb.node,x,y)) then dismiss() end
    end,
    on_pressed=function(_,_,_,_,pressed)
      if pressed and parts.take_grace() then return end
      pointer_from_rest=pressed=="left" and stage:get()=="rest" and not busy:get()
      if pointer_from_rest then main_output:set(NAME) end
    end,
    on_drag_finished=function(_,_,dx,dy)
      if pointer_from_rest and not busy:get() and dy < -48 and -dy > math.abs(dx)*1.2 then open_sheet() end
      pointer_from_rest=false
      pull:set(0)
    end,
    on_wheel=function(_,_,px,py,sx,sy)
      if stage:get()~="rest" or busy:get() then scroll_distance=0 return end
      px,py=px or 0,py or 0
      if py==0 then px,py=(sx or 0)*40,(sy or 0)*40 end
      if py>=0 or math.abs(py)<=math.abs(px)*1.2 then scroll_distance=0 return end
      local now=morf.time.now_ms()
      if now-scroll_time>400 then scroll_distance=0 end
      scroll_time=now
      scroll_distance=scroll_distance-py
      if scroll_distance>=48 then
        scroll_distance=0 main_output:set(NAME) open_sheet()
      end
    end,
  }
  reveal.on_dragged=function(_,_,dx,dy)
    if pointer_from_rest and stage:get()=="rest" then
      pull:set(math.abs(dy)>math.abs(dx)*1.2 and math.min(1,math.max(0,-dy)/360) or 0)
    end
  end

  -- Opaque from the first frame: a lock that let the desk show through for
  -- a moment would not be a lock, and morf will not hold one that could.
  local root = ui.Rect {
    anchors = { fill = true },
    clip=true,
    color = C.surface:alpha(1),
    kb.content {
      backdrop,
      ui.Item {
        id = "lock-scene", anchors = { fill = true },
        opacity = function() return leaving() and 0 or 1 end,
        behavior = { opacity = require("themes.reveal").MOTION },
        skin.chrome and skin.chrome(W, H, s, "lock") or ui.Item {},
        frame,band,status_row,power_row or ui.Item {},glance,UPRIGHT and ui.Item {} or widget_stand,
        hint,left_corner,right_corner,emergency_at,sheet,emergency_card,
      },
    },
    not kb.embedded and kb.node or ui.Item {}, kb.edge,
    reveal,
    -- Lit dark and dim, on a panel that can stay lit. Under the wake shield.
    require("themes.phone_wake").always_on() and prefs.always_on.enabled
      and require("themes.layouts.auth.ambient").build(view, {
        clock = clock, day = day, width = W, height = H,
        shown = require("themes.phone_wake").ambient,
        notifications = prefs.always_on.notifications and parts.notifications or nil,
        title = prefs.always_on.music and desktop.media_available()
          and function() return desktop.player().title or "" end or nil,
      }) or ui.Item {},
  }
  require("themes.phone_wake").attach(root,{prefix="lock",output=NAME,width=W,height=H,
    rest=function() clear() if stage:get()=="sheet" then escape() end pull:set(0) end})

  -- contains_pointer includes the password field, keyboard and other children;
  -- hovering a child must not be mistaken for leaving this monitor.
  morf.effect("lock.pointer." .. NAME, function()
    if root.contains_pointer then main_output:set(NAME) end
  end, {owner=root})
  return root

end

end
