-- eva's greeter, in two stages like the lock -- a phone's, and a
-- desk's too.
--
-- At rest: the time, the date, and the accounts as a row of cookies -- the
-- chosen one scalloped and turning -- over eva's shapes drifting on
-- a deep surface, the machine's name and the power buttons in the corners,
-- and a bud on the frame's bottom edge. The arrows or a click choose the
-- account; Return, a key, a click on the chosen one or a swipe up swells the
-- bud into the sheet: the account, the password pill, the session to start
-- (a chip; F2), what greetd says, and on a phone the on-screen keyboard.
-- Escape on an empty field sinks it back to choose someone else.
--
-- greetd runs it on a Hyprland of its own, as the user `greeter`: the NixOS
-- module writes that compositor's configuration and its default_session.
-- Elsewhere any compositor with the layer shell does:
--
--     [default_session]
--     command = "Hyprland --config /etc/greetd/hyprland.lua"      (it runs `morf greet`)
--     user = "greeter"
--
-- Nested, in a session already logged into, it draws the same and says there
-- is no greetd to ask:   morf -c eva/greet
--
-- Its own file. What it shares with the lock is in the library: lib.auth
-- (greetd's conversation), lib.accounts, lib.sessions, lib.material, lib.osk.

local morf = require("morf")
local accounts = require("lib.services.accounts")
local sessions = require("lib.services.sessions")
local auth = require("lib.shell.auth")
local reveal = require("themes.reveal")
require("themes.ui_scale").apply()

-- `-- preview`: never talks to greetd, for pictures and tests.
local PREVIEW = morf.operands[1] == "preview"

local memory = require("models.greet_memory")
local access = require("models.auth_access").new()

local screen = morf.screens[1]
local W = (screen and screen.width) or 1920
local H = (screen and screen.height) or 1080
local function keyboard_attached()
  if access.on("keyboard") then return false end
  local ok, value = pcall(function() return require("models.keyboards").attached() end)
  return not ok or value
end
-- The metrics, a size larger where larger text is chosen.
local function metrics(width, height)
  local base = require("themes.auth_metrics")(width, height, keyboard_attached())
  if not access.on("large") then return base end
  return function(value) return base(value * 1.25) end
end
local s = metrics(W, H)

morf.surface.width = W
morf.surface.height = H
morf.surface.anchors = { top = true, left = true, right = true, bottom = true }
morf.surface.layer = "overlay"
morf.surface.keyboard_focus = "exclusive"
-- Colours mix as the shell's do: a translucent tint is as faint as it says.
morf.surface.blend = "srgb"
morf.surface.namespace = "eva-greet"

-- Visual design is selected independently from the wallpaper's palette.
local visual = require("themes").current
local C, palette = require("themes.auth_palette")("greet", function() return access.on("contrast") end)
require("themes").kit(C, function() return access.on("contrast") end)
local FONT, ICONS = visual.tokens.auth_font or visual.tokens.font, visual.tokens.icon_font
local text, icon = require("themes.typography")(visual.tokens, C, s)
local function WALLPAPER()
  local tool=palette:get()
  local path=morf.env("EVA_WALLPAPER") or (tool and tool.wallpaper) or ""
  return path~="" and morf.fs.exists(path) and path or ""
end

-- ------------------------------------------------------------------ state --

local people = accounts.list()
if #people == 0 then people = { { name = "", label = "Nobody to log in", initial = "?" } } end
local list = sessions.list()

-- Whoever came last, on the session they chose.
local function session_of(user) return memory.which(list, user) or sessions.default_index(list) end
local who = morf.signal("greet.who", memory.who(people) or 1)
local which = morf.signal("greet.session", session_of(people[who:get()].name))
local keyboard = require("models.keyboard_state").new("greet")
local power_actions = require("models.auth_power").new()
local MAX_DOTS = 20
local password = require("models.password").new("greet", MAX_DOTS)
local typed = password.typed
local busy = morf.signal("greet.busy", false)
local message = morf.signal("greet.message", "")
local bad = morf.signal("greet.bad", false)
local shake = morf.signal("greet.shake", 0)
-- "closed" (coming in), "rest" (choosing), "sheet" (the way in is open),
-- "leaving" (the password was right), "left" (only the wallpaper is drawn).
local stage = morf.signal("greet.stage", "closed")
local pull = morf.signal("greet.pull", 0)
local outputs

local function person() return people[who:get()] or people[1] end
local function session() return list[which:get()] end

local function say(words, wrong)
  message:set(words or "")
  bad:set(wrong == true)
end
local clear = password.clear

-- The chosen account's pattern, from the `.kind` file patty leaves for everyone.
local patty = require("lib.shell.auth.patty")
local pattern = require("models.pattern_entry").new { name = "greet", kind_only = true,
  user = function() return person().name end }
pattern.read()
local trace = pattern.trace
local via_pattern, wrong_drawn = false, nil
local function fresh()
  if wrong_drawn then wrong_drawn:cancel() wrong_drawn = nil trace.clear() end
  if bad:get() then say("") end
end

-- The dots go at once and everything fades off the wallpaper. Then nothing but
-- the picture is drawn, and `after` runs once that is on screen.
local function depart(after)
  clear()
  stage:set("leaving")
  morf.time.timer(reveal.LEAVE, function()
    stage:set("left")
    morf.time.timer(reveal.SETTLE, after, false)
  end, false)
end

-- Ends the compositor with this frame still mapped, then this process.
local function leave()
  local exit = morf.env("EVA_GREETER_EXIT")
  if not exit or exit == "" then morf.quit() return end
  morf.process.run({ exit }, { timeout_ms = 1000, max_output = 256 }, function() morf.quit() end)
end

local door = auth.greeter {
  enabled = not PREVIEW and morf.env("EVA_DRY_RUN") ~= "1",
  user = person().name,
  session = session(),
  on_busy = function(b) if b then busy:set(true) end end,
  on_info = function(words, wrong) say(words, wrong) end,
  on_failed = function(why)
    if stage:get() == "leaving" or stage:get() == "left" then stage:set("sheet") end
    say(why ~= "" and why or "Wrong password", true)
    clear()
    shake:set(1)
    morf.time.timer(70, function() shake:set(0) end, false)
    if via_pattern and trace.count() > 0 then
      if wrong_drawn then wrong_drawn:cancel() end
      wrong_drawn = morf.time.timer(900, function() wrong_drawn = nil trace.clear() end, false)
    end
    via_pattern = false
    if outputs then outputs.release() end
  end,
  -- The stack asks for something more (a code, a new password).
  on_prompt = function(words)
    via_pattern = false
    pattern.use("password")
    say(words, false)
    clear()
    if outputs then outputs.release() end
  end,
  on_verified = function(start)
    local chosen = session()
    memory.remember(person().name, chosen and chosen.id)
    depart(start)
  end,
  on_open = leave,
}
local NOT_GREETD = "Not started by greetd: nothing to log in to"

local function choose(index)
  if busy:get() then return end
  if index == who:get() or not people[index] then return end
  who:set(index)
  clear()
  say("")
  pattern.open()
  door:switch(person().name)
  which:set(session_of(person().name))
  door.session = session()
end
local function step_person(by)
  if #people < 2 then return end
  choose(((who:get() - 1 + by) % #people) + 1)
end
local function step_session(by)
  if busy:get() then return end
  if #list < 2 then return end
  which:set(((which:get() - 1 + by) % #list) + 1)
  door.session = session()
end

local idle
local function poke()
  if idle then idle:cancel() end
  idle = morf.time.timer(30000, function()
    idle = nil
    if stage:get() == "sheet" and typed:get() == 0 and trace.count() == 0 and not busy:get() then
      stage:set("rest")
      say("")
    end
  end, false)
end
local function open_sheet()
  if stage:get() ~= "rest" then return end
  pattern.open()
  stage:set("sheet")
  pull:set(0)
  if not door.available then say(NOT_GREETD, false) end
  poke()
end

local function submit_owned()
  -- A pointer handoff or Escape can clear a draft while the public grant
  -- travels between output runtimes. Release it without contacting greetd.
  if stage:get()~="sheet" or password.empty() then outputs.release() return end
  if not session() then
    say("No session installed to start", true)
    outputs.release()
    return
  end
  door.session = session()
  say("")
  door:submit(password.take())
end
local function submit()
  if busy:get() or stage:get() ~= "sheet" then return end
  local kind = pattern.shown()
  if kind == "grid" then
    local digits = trace.digits()
    if not patty.valid(digits) then
      trace.clear()
      say(digits == "" and "Draw your pattern" or "Connect at least 4 dots", false)
      return
    end
    password.clear()
    password.add(digits)
  elseif password.empty() then
    return
  end
  via_pattern = kind ~= nil
  outputs.submit()
end
local function drawn()
  if busy:get() or stage:get() ~= "sheet" then trace.clear() return end
  poke()
  submit()
end

-- Digits that fit the pattern go on it; the first that does not moves all
-- that was typed to the password field.
local function to_password(t)
  if pattern.shown() == "grid" then
    local digits = trace.digits()
    password.clear()
    password.add(digits)
  end
  pattern.use("password")
  return password.add(t)
end
local function type_text(t)
  fresh()
  local kind, digit = pattern.shown(), t:match("^%d$") and tonumber(t)
  local taken
  if kind == "grid" and digit then taken = trace.join(digit) or to_password(t)
  elseif kind == "keypad" and digit then taken = password.add(t)
  elseif kind then taken = to_password(t)
  else taken = password.add(t) end
  if taken then poke() end
end
local function backspace()
  if pattern.shown() == "grid" then trace.erase() else password.erase() end
  poke()
end
local function use_method(method)
  if busy:get() then return end
  clear()
  say("")
  pattern.use(method)
  poke()
end
local function escape()
  if trace.count() > 0 then fresh() trace.clear() say("") return end
  if not password.empty() then clear() say("") return end
  if stage:get() == "sheet" then stage:set("rest") say("") end
end

local function power(id, words)
  if PREVIEW then
    morf.log("info", "eva: greeter " .. id .. " (preview)")
    return
  end
  local ok, why
  if id == "firmware" then ok, why = power_actions.firmware()
  else ok, why = power_actions.run(id, { offered = true }) end
  if not ok then say(why or ("Could not " .. words), true) end
end

-- --------------------------------------------------------------- the time --

local function now(format) return morf.time.format(format, morf.time.now()) end
local clock = morf.signal("greet.clock", now("%H:%M"))
local day = morf.signal("greet.day", now("%A, %-d %B"))
morf.time.timer(1000, function()
  clock:set(now("%H:%M"))
  day:set(now("%A, %-d %B"))
end, true)

local function key(keysym, typed_text)
      local RETURN, KP_ENTER, BACKSPACE, ESCAPE = 0xff0d, 0xff8d, 0xff08, 0xff1b
      local LEFT, RIGHT, F2, F3 = 0xff51, 0xff53, 0xffbf, 0xffc0
      local st = stage:get()
      -- A real compositor key event proves this surface has the keyboard.
      -- The compositor may focus a different output before pointer entry.
      if outputs and not outputs.main() then outputs.claim() end
      if st ~= "rest" and st ~= "sheet" then return end
      -- The light follows the key a moment later.
      morf.time.timer(60, keyboard.look, false)
      if busy:get() then return end
      if keysym == ESCAPE then
        if access.open:get() then access.open:set(false) return end
        escape()
        return
      end
      if keysym == F2 then step_session(1) return end
      if keysym == F3 then keyboard.step() return end
      if st == "rest" then
        if keysym == LEFT then step_person(-1) return end
        if keysym == RIGHT then step_person(1) return end
        open_sheet()
        -- A character is the password's first; space, Return and the rest
        -- only open the sheet.
        if not (typed_text and typed_text ~= "" and typed_text:byte(1) > 32) then return end
      end
      if keysym == RETURN or keysym == KP_ENTER then
        submit()
      elseif keysym == BACKSPACE then
        backspace()
      elseif typed_text and typed_text ~= "" and typed_text:byte(1) >= 32 then
        type_text(typed_text)
      end
    end
local hostname = ""
do
  local ok, name = pcall(morf.fs.read, "/proc/sys/kernel/hostname")
  if ok and type(name) == "string" then hostname = name:match("^%s*(.-)%s*$") end
end
-- One fullscreen login surface on the compositor's main output. Authentication
-- and keyboard focus stay here; pointer movement never transfers ownership.
outputs = require("models.greet_canvas_outputs") {
  busy=function(value) busy:set(value) end,
  submit=submit_owned,
}
local context = {
  main=outputs.main,
  claim=outputs.claim,
  hostname = hostname,
  access = access,
  access_options = require("models.auth_access").OPTIONS,
  keyboard = keyboard,
  power_actions = power_actions,
  status = require("models.auth_status").new {
    active = function() return stage:get() == "rest" or stage:get() == "sheet" end, status = {},
  },
  tint = function() return access.on("contrast") and .85 or .4 end,
  message = message, bad = bad,
  W = W,
  H = H,
  s = s,
  C = C,
  WALLPAPER = WALLPAPER,
  FONT = FONT,
  ICONS = ICONS,
  text = text,
  icon = icon,
  stage = stage,
  pull = pull,
  busy = busy,
  say = say,
  submit = submit,
  type_text = type_text,
  backspace = backspace,
  escape = escape,
  clock = clock,
  day = day,
  people = people,
  person = person,
  session = session,
  list = list,
  who = who,
  which = which,
  keyboard_attached = keyboard_attached,
  typed = typed,
  shake = shake,
  MAX_DOTS = MAX_DOTS,
  open_sheet = open_sheet,
  power = power,
  step_person = step_person,
  step_session = step_session,
  choose = choose,
  clear = clear,
  key = key,
  pattern = pattern, drawn = drawn, use_method = use_method, pattern_start = fresh,
}
local ui=require("morf.ui")
local root=ui.Item {id="greet-output",anchors={fill=true}}
local child,built
morf.effect("greet.geometry",function()
  -- The surface's configure is the authority for its logical size. Output
  -- metadata may arrive before the compositor has settled and disagree.
  local width,height=root.layout_width or W,root.layout_height or H
  if width<=0 or height<=0 then return end
  width,height=math.floor(width+.5),math.floor(height+.5)
  local signature=tostring(width)..":"..tostring(height)..":"..access.signature()
  if signature==built then return end
  built=signature
  if child then ui.destroy(child,true) end
  local ctx=setmetatable({W=width,H=height,output_name="main",reduce_motion=access.on("motion")}, {__index=context})
  ctx.s=metrics(width,height)
  ctx.text,ctx.icon=require("themes.typography")(visual.tokens,C,ctx.s)
  child=require(visual.greet)(ctx)
  child.id="greet-view.main"
  child.anchors={fill=false}
  child.x,child.y,child.width,child.height=0,0,width,height
  ui.reparent(child,root)
end,{owner=root})
-- For a test or a picture: `morf ipc call stage sheet`.
morf.ipc.stage = function(to)
  if to == "sheet" then stage:set("rest") open_sheet() elseif to == "rest" then stage:set("rest") end
  if to == "leaving" and PREVIEW then depart(function() end) end
  return stage:get()
end
-- For a picture: `access open`, or an option to toggle.
if PREVIEW then
  morf.ipc.access = function(what)
    if what == "open" then access.open:set(true) else access.toggle(what) end
    return true
  end
  -- For a picture: a stroke half drawn, or a method chosen.
  morf.ipc.pattern = function(how)
    if how == "demo" then
      trace.clear()
      for _, n in ipairs { 1, 2, 3, 5 } do trace.join(n) end
      trace.finger:set({ .3, .85 })
    elseif how == "password" or how == "pattern" then
      use_method(how)
    end
    return { method = pattern.method:get(), kind = pattern.kind:get(), shown = pattern.shown() or "" }
  end
end

morf.time.timer(30, function() stage:set("rest") end, false)
