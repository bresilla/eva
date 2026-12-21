-- Notification history, in the page template (themes/layouts/page.lua) on
-- morf's notification centre: the panel's frame titles it "Notifications";
-- under that what silences them, a summary card (how many, from how many
-- apps, Clear all), then the centre -- a way to take the last clear back,
-- the scheduled summary and what waits for it, one card per application
-- under its shelf (Priority, Conversations, Notifications, Silent) with its
-- picture, name, the card's word and its lines (shut) or, opened, every
-- entry as a small status card with the sender's buttons, a reply field,
-- Dismiss, Copy and its tools; what is snoozed and what went lately --
-- then the way to the settings. The centre's cards, headings, undo row and
-- empty block are the dress's (themes/desk/history_dress.lua); rows are
-- keyed by their notification; grouping, expansion and actions are
-- shell/notification_history.lua's.
local morf = require("morf")
local ui = require("morf.ui")
local theme = require("theme")
local kit = require("kit")
local widgets = require("lib.kit.widgets")
local props = require("lib.kit.props")
local L = require("themes.layouts.parts")
local P = require("themes.layouts.page")
local F = require("themes.layouts.form")
local N = require("themes.layouts.notification_parts")
local text_of = require("themes.notification_text")
local S = theme.space
local V = {}
local plain, ago, kind_of = text_of.plain, text_of.ago, text_of.kind

function V.build(state, width, height)
  local model = state.notifs
  local W = type(width) == "number" and width or 408
  local INNER = P.inner(W)
  local GROUPS, LINES, ITEMS = 8, 4, state.PAGE
  local SNOOZED, DISMISSED, DIGEST = 4, 5, 4
  local LABEL_H = L.lh(L.role_size("label"))
  local BODY = theme.size.small
  local BODY_H = L.lh(BODY)
  local LINE = math.max(22, BODY_H)
  local APP_H = L.heading_h(L.role_size("section"))
  local HEAD_H = math.max(40, APP_H + LABEL_H + 2)
  -- An opened entry's card.
  local ITEM_SIZE = theme.size.small + 1
  local IT_Y = 8 + LABEL_H + 2
  local IB_Y = IT_Y + L.heading_h(ITEM_SIZE)
  local BTN_H = 30
  local PARTS_Y = IB_Y + BODY_H + 6
  local PART_X, PART_W = 12, INNER - 24
  local EMPTY_H = 2 * P.PAD + 56 + 42 + L.heading_h(L.role_size("caption")) + L.lh(L.SIZE.body)

  local list, center_node, center
  local function viewed(build)
    local made
    local function run() made = build() end
    if kit.with_viewport then kit.with_viewport(function() return list end, run) else run() end
    return made
  end
  local function group_kind(g)
    if not g then return "info" end
    if g.urgency == 2 then return "alert" end
    return kind_of(g.items[1])
  end
  local function hidden(n) return n ~= nil and model.redacted(n) end

  -- ------------------------------------------------------------- the rows --

  -- What the centre lists, keyed: the summary's rows, what waits for it,
  -- each application's notifications under its shelf, then what is
  -- snoozed and what went lately.
  local rows = { items = {}, sections = {}, by_key = {}, more = false }
  local serial = morf.signal("eva.history.rows", 0)
  local limit = morf.signal("eva.history.groups", GROUPS)
  local function current() serial:get() return rows end
  local function item_of(key) return current().by_key[key] end
  local function gather()
    local items, by_key, sections = {}, {}, {}
    local function put(item) items[#items + 1], by_key[item.key] = item, item end
    local shown = state.digest()
    if shown then
      sections[#sections + 1] = { key = "digest", id = "digest", title = "Your summary", counted = false,
        note = morf.time.format("%H:%M", shown.at) .. " · " .. tostring(shown.total),
        actions = { { name = "done", id = "digest-done", label = "Done", icon = "check" },
          { name = "clear", id = "digest-clear", label = "Clear them", icon = "clear_all" } } }
      for _, part in ipairs { { "conversation", shown.conversations }, { "app", shown.apps } } do
        for i = 1, math.min(DIGEST, #part[2]) do
          put { key = "digest-" .. part[1] .. "-" .. i, kind = "digest", word = part[1], group = "digest:" .. part[1],
            section = "digest", row = part[2][i] }
        end
      end
    end
    local held = state.digest_held()
    if #held > 0 then
      local due = state.digest_waiting()
      sections[#sections + 1] = { key = "waiting", id = "digest-waiting", icon = "summarize", collapsed = true,
        counted = false, title = ("%d for your summary"):format(#held),
        note = due and due.next and ("Next at " .. due.next) or "No time is set for it",
        actions = { { name = "now", id = "digest-now", label = "Show now" } } }
      for _, n in ipairs(held) do
        put { key = "held:" .. n.id, kind = "held", group = "eva:held", section = "waiting" }
      end
    end
    local groups, upto, shelves, count = state.groups(), limit:get(), {}, 0
    for i = 1, math.min(#groups, upto) do
      if not shelves[groups[i].shelf] then shelves[groups[i].shelf], count = true, count + 1 end
    end
    for shelf, title in ipairs(state.SHELVES) do
      if shelves[shelf] then
        sections[#sections + 1] = { key = "shelf-" .. shelf, id = "sidebar-shelf-" .. shelf, title = title,
          quiet = count < 2, plain = true,
          actions = shelf == 4 and { { name = "silent", id = "sidebar-clear-silent", label = "Clear silent" } } or nil }
      end
    end
    for i = 1, math.min(#groups, upto) do
      local g = groups[i]
      for _, n in ipairs(g.items) do
        put { key = n.id, kind = "entry", group = g.key, section = "shelf-" .. g.shelf, n = n, of = g }
      end
    end
    local function later(key, title, id, all, cap)
      if #all == 0 then return end
      sections[#sections + 1] = { key = key, id = id, title = title, counted = false }
      for k = 1, math.min(cap, #all) do
        put { key = key .. ":" .. all[k].id, kind = key, group = "eva:" .. key, section = key, n = all[k] }
      end
    end
    later("snoozed", "Snoozed", "sidebar-snoozed", state.snoozed(), SNOOZED)
    local all, recent = state.dismissed(), {}
    for k = #all, 1, -1 do recent[#recent + 1] = all[k] end
    later("recent", "Recently dismissed", "sidebar-dismissed", recent, DISMISSED)
    return { items = items, sections = sections, by_key = by_key, more = #groups > upto }
  end

  -- One line of a shut group: a mark, the summary, then the body, cut to fit.
  local function line(n_of, tag, shown)
    local function signal() return kit.signal(kind_of(n_of()))() end
    local summary = kit.heading { id = "sidebar-summary-" .. tag, scope = "sidebar.notifications", level = "caption",
      visible = shown, ink = signal, font_size = BODY, height = LINE,
      text = function() local n = n_of() return n and (hidden(n) and "New notification" or plain(n.summary)) or "" end,
    }
    local body = kit.text {
      text = function() local n = n_of() return n and not hidden(n) and plain(n.body) or "" end,
      font_size = BODY, elide = "right", height = LINE, vertical_alignment = "center",
      width = function() return math.max(0, INNER - 20 - (summary.layout_width or summary.width or 0) - 14) end,
      color = kit.ink("lo"),
    }
    return ui.Row {
      width = INNER, height = LINE, gap = 8, align = "center", visible = shown,
      ui.Item { width = 6, height = 6 },
      kit.draw.surface { width = 6, height = 6, radius = L.control_round(6), fill = signal },
      summary, body,
    }
  end

  -- An entry of an opened group: a small status card on the dress's ground.
  local function entry(n_of, tag, shown)
    local function kind() return kind_of(n_of()) end
    local function signal() return kit.signal(kind())() end
    local function act(action) return function() local n = n_of() if n then action(n) end end end
    local IW = INNER
    local function answers() local n = n_of() return n ~= nil and not hidden(n) and state.answers(n) end
    local function replying() local n = n_of() return n ~= nil and model.replying:get() == n.id end
    local function tooled() local n = n_of() return n ~= nil and model.tools:get() == n.id end
    local function has_chips() local n = n_of() return n ~= nil and not hidden(n) and #N.chips_of(n, model) > 0 end
    local function has_buttons() local n = n_of() return answers() and N.button_rows(n, model) > 0 end
    local STACK = {
      { "chips", function() return has_chips() and N.ROW_H or 0 end },
      { "buttons", function() return has_buttons() and N.button_rows(n_of(), model) * N.ROW_H or 0 end },
      { "reply", function() return replying() and N.ROW_H or 0 end },
      { "base", function() return BTN_H + S.s end },
      { "tools", function() return tooled() and N.ROW_H or 0 end },
    }
    local function below(part)
      local y = PARTS_Y
      for _, row in ipairs(STACK) do
        if row[1] == part then return y end
        y = y + row[2]()
      end
      return y
    end
    local function at(part) return function() return below(part) end end
    return ui.Item { width = IW, height = function() return below("end") + S.xs end, visible = shown,
      kit.label { x = 12, y = 8, width = IW - 24 - 70, elide = "right", color = signal,
        text = function()
          local n = n_of()
          if not n then return "" end
          local code = kit.code(n.id, "SD. ###/##.##")
          return text_of.word(kind()) .. (code ~= "" and ("  " .. code) or "")
        end },
      kit.label { anchors = { right = true, right_margin = 12 }, y = 8, width = 70, horizontal_alignment = "right",
        text = function() local n = n_of() return n and ago(n.time) or "" end },
      N.avatar { id = "sidebar-avatar-" .. tag, x = 12, y = IT_Y + 2, size = 26, n = n_of, kind = kind,
        hidden = function() return hidden(n_of()) end },
      kit.heading { id = "sidebar-item-title-" .. tag, scope = "sidebar.notifications", level = "caption", visible = shown,
        x = 48, y = IT_Y, width = IW - 60, elide = "right", ink = signal, font_size = ITEM_SIZE,
        text = function() local n = n_of() return n and (hidden(n) and "New notification" or plain(n.summary)) or "" end,
      },
      N.body { id = "sidebar-item-body-" .. tag, n = n_of, x = 48, y = IB_Y, width = IW - 60, height = BODY_H, elide = "right",
        font_size = BODY, color = kit.ink("lo"), raw = function(x) return hidden(x) and "Hidden" or x.body end },
      N.chips { id = "sidebar-chip-" .. tag, x = PART_X, y = at("chips"), width = PART_W, n = n_of, model = model,
        shown = has_chips },
      N.buttons { id = "sidebar-action-" .. tag, x = PART_X, y = at("buttons"), width = PART_W, n = n_of, model = model,
        shown = has_buttons },
      N.reply { id = "sidebar-reply-" .. tag, x = PART_X, y = at("reply"), width = PART_W, n = n_of, model = model,
        shown = replying },
      ui.Row { x = PART_X, y = at("base"), gap = S.s, align = "center",
        P.button { id = "sidebar-dismiss-" .. tag, icon = "close", label = "Dismiss", height = BTN_H,
          on_clicked = act(function(n) state.forget(n.id) end) },
        P.button { id = "sidebar-copy-" .. tag, icon = "content_copy", label = "Copy", height = BTN_H,
          on_clicked = act(function(n) state.copy(n) end) },
        L.icon_button { id = "sidebar-tools-" .. tag, width = BTN_H, height = BTN_H, icon = "more_horiz", size = 18,
          name = "Snooze, mute, rules", on = tooled, on_clicked = act(function(n) model.toggle_tools(n.id) end) },
      },
      N.tools { id = "sidebar-tool-" .. tag, x = PART_X, y = at("tools"), width = PART_W, n = n_of, model = model,
        shown = tooled },
    }
  end

  -- A notification's card: its line while its group is shut, its entry
  -- (built the first time it opens) while it is open. An open one swipes
  -- away and a long press opens its tools.
  local function row_card(key)
    local function n_of() local x = item_of(key) return x and x.n or nil end
    local function open() local x = item_of(key) return x ~= nil and state.is_open(x.group) end
    local opened
    local ready = morf.signal("eva.history.entry." .. tostring(key), false)
    local face = ui.Item { width = INNER, height = function()
        if open() and ready:get() then return opened.layout_height or 0 end
        return LINE
      end,
      line(n_of, key, function() return not open() end) }
    local function build()
      if opened then return end
      opened = viewed(function() return entry(n_of, key, open) end)
      ui.reparent(opened, face)
      ready:set(true)
      kit.bud({ opened }, true, { delay = 30 })
    end
    if open() then build() end
    morf.effect("eva.history.entry." .. tostring(key), function()
      if open() and not opened then morf.time.timer(1, build, false) end
    end, { owner = face })
    local swipe
    return { width = INNER, content = face, ground = function() return open() and "entry" or "line" end,
      on_panned = function(phase, ...)
        if not open() then return false end
        if not swipe then
          local card = center and center.card(key)
          if not card then return false end
          swipe = require("themes.kit.swipe").new(card, { routed = true, ways = { left = true, right = true },
            on_dismiss = function()
              local n = n_of()
              if n then state.forget(n.id) end
              morf.time.timer(theme.duration.normal, swipe.reset, false)
            end })
        end
        return swipe.on_panned(phase, ...)
      end,
      tone = function() return kit.signal(kind_of(n_of()))() end,
      on_long_pressed = function()
        local n = n_of()
        if not n or not open() then return end
        require("haptics").fire("long")
        model.toggle_tools(n.id)
      end }
  end

  -- A row of the scheduled summary: who or which app, and what it said last.
  local function digest_card(key, first)
    local function row() local x = item_of(key) return x and x.row or nil end
    local word = first.word == "conversation" and "message" or "notification"
    local function said(r)
      local n = r.latest
      if hidden(n) then return "New notification" end
      local body = plain(n.body or "")
      return body ~= "" and body or plain(n.summary or "")
    end
    local node = P.row { id = key, width = INNER, icon = first.word == "conversation" and "forum" or "apps",
      title = function() local r = row() return r and (hidden(r.latest) and r.app or plain(r.title)) or "" end,
      subtitle = function()
        local r = row()
        if not r then return "" end
        return (#r.items > 1 and ("%d %ss · "):format(#r.items, word) or "") .. said(r)
      end,
      on_clicked = function() local r = row() if r then state.digest_open(r) end end }
    return { width = INNER, ground = "row", content = ui.Item { width = INNER, height = P.ROW_H + P.ROW_GAP, node } }
  end

  -- A row of what is snoozed (Wake) or went lately (Restore).
  local function later_card(key, first)
    local function n_of() local x = item_of(key) return x and x.n or nil end
    local snoozed = first.kind == "snoozed"
    local id = (snoozed and "sidebar-snoozed-" or "sidebar-dismissed-")
    local node = P.row { id = id .. first.n.id, width = INNER, height = P.ROW_H, icon = "schedule",
      title = function() local n = n_of() return n and plain(n.summary) or "" end,
      subtitle = function()
        local n = n_of()
        if not n then return "" end
        if snoozed then return n.app .. " · back at " .. morf.time.format("%H:%M", n.wake_at or 0) end
        return n.app .. " · " .. ago(n.time)
      end,
      trailing = P.button { id = id .. "button-" .. first.n.id, label = snoozed and "Wake" or "Restore",
        on_clicked = function()
          local n = n_of()
          if not n then return end
          if snoozed then model.wake(n.id) else model.bring_back(n.id) end
        end } }
    return { width = INNER, ground = "row", content = ui.Item { width = INNER, height = P.ROW_H + P.ROW_GAP, node } }
  end

  local function card_of(key, first)
    return viewed(function()
      if first.kind == "entry" then return row_card(key) end
      if first.kind == "digest" then return digest_card(key, first) end
      if first.kind == "snoozed" or first.kind == "recent" then return later_card(key, first) end
      return { width = INNER, ground = "row", content = ui.Item { width = INNER, height = 0 } }
    end)
  end

  -- An application's head: picture, name, word and time, Clear and the
  -- disclosure with its count.
  local function app_head(s)
    local key = s.key
    local function g() local first = s.items()[1] return first and first.of or nil end
    local function kind() return group_kind(g()) end
    local function signal() return kit.signal(kind())() end
    local function is_open() return state.is_open(key) end
    local expand = kit.disclose_area({
      id = "sidebar-group-expand-" .. key,
      anchors = { right = true, vertical_center = true }, width = 52, height = 30, cursor = "pointer",
      ui.Row {
        anchors = { center_in = true }, gap = 2, align = "center",
        kit.text { text = function() return tostring(s.count()) end, font_size = theme.size.small, color = signal },
        kit.icon(function() return is_open() and "expand_less" or "expand_more" end, 18, signal),
      },
    }, is_open, function() state.toggle(key) end)
    kit.hover(expand, function(hovered) return signal():alpha(hovered and .2 or .07) end, L.control_round(30))
    local clear_app = ui.Item { anchors = { right = true, vertical_center = true, right_margin = 52 + S.xs },
      width = 30, height = 30,
      L.icon_button { id = "sidebar-clear-app-" .. key, width = 30, height = 30, icon = "delete_sweep", size = 18,
        name = "Clear this app", on_clicked = function() s.act("clear") end } }
    local text_w = INNER - 40 - 64 - 34
    return ui.Item { width = INNER, height = HEAD_H,
      N.avatar { id = "sidebar-group-avatar-" .. key, anchors = { vertical_center = true }, size = 28, kind = kind,
        n = function() local x = g() return x and x.items[1] or nil end,
        hidden = function() local x = g() return x ~= nil and hidden(x.items[1]) end },
      ui.Column { x = 40, anchors = { vertical_center = true }, gap = 2,
        kit.heading { scope = "sidebar.notifications", level = "section", visible = function() return g() ~= nil end,
          id = "sidebar-group-app-" .. key, ink = kit.ink("hi"), width = text_w, height = APP_H, elide = "right",
          text = function() local x = g() return x and x.app or "" end },
        kit.label { width = text_w, elide = "right", color = signal,
          text = function()
            local x = g()
            if not x then return "" end
            local code = kit.code(x.app, "GRP. ##-###")
            local when = x.items[1] and ago(x.items[1].time) or ""
            return text_of.word(kind()) .. (when ~= "" and ("  ·  " .. when) or "") .. (code ~= "" and ("  " .. code) or "")
          end },
      },
      clear_app, expand,
    }
  end
  local function head_of(s)
    if s.section == "digest" then
      local word = s.key == "digest:conversation" and "conversation" or "app"
      return F.note(INNER, word == "conversation" and "Conversations" or "Everything else",
        { id = "digest-" .. word .. "-heading" })
    end
    if not tostring(s.section or ""):match("^shelf%-") then return nil end
    return viewed(function() return app_head(s) end)
  end

  -- ---------------------------------------------------------- what silences --

  local focus = require("focus_model")
  local function quiet() return focus.reason() end
  local silenced = P.section { id = "sidebar-focus", width = W, visible = function() return quiet() ~= nil end,
    P.row { id = "sidebar-focus-row", width = INNER, icon = function()
        local mode = focus.active()
        return mode and mode.icon or "do_not_disturb_on"
      end,
      title = function() return focus.status() end, subtitle = "Only what it allows comes through",
      trailing = P.button { id = "sidebar-focus-off", label = "Turn off", visible = function() return focus.active() ~= nil end,
        on_clicked = function() focus.stop() end } } }

  -- ------------------------------------------------------------- summary --

  local alert = kit.signal("alert")
  local function tally()
    local apps, n = #state.groups(), state.count()
    return ("%d app%s · %d notification%s"):format(apps, apps == 1 and "" or "s", n, n == 1 and "" or "s")
  end
  local clear = P.button { id = "sidebar-clear", icon = "clear_all", label = "Clear all", on_clicked = state.clear }
  local summary = P.section { id = "sidebar-summary", width = W, title = "History",
    note = function() local c = kit.code("history.buffer", "BUF ##/99") return c ~= "" and c or "" end,
    visible = function() return state.count() > 0 end,
    P.row { id = "sidebar-summary-row", width = INNER, icon = "notifications",
      on = function()
        for _, g in ipairs(state.groups()) do if g.urgency == 2 then return true end end
        return false
      end,
      title = function()
        local n = state.count()
        return ("%d notification%s"):format(n, n == 1 and "" or "s")
      end,
      subtitle = tally, trailing = clear },
    kit.meter { width = INNER, height = 6, count = 20,
      value = function() return math.min(1, state.count() / 20) end,
      color = function()
        for _, g in ipairs(state.groups()) do if g.urgency == 2 then return alert() end end
        return kit.signal("accent")()
      end },
  }

  local settings = P.section { id = "sidebar-settings", width = W,
    P.row { id = "sidebar-settings-row", width = INNER, icon = "tune", title = "Notification settings",
      subtitle = "Sounds, apps, history", trailing = P.chevron(), on_clicked = state.settings } }

  -- --------------------------------------------------------------- the page --

  -- The page scrolls (P.page's shape; built by hand so the headings know the
  -- viewport they reveal in).
  local list_node, _, _, list_ctl
  list_node, list, _, list_ctl = kit.scroll({ id = "sidebar-history-list", width = W, height = height,
    clip = true })
  local pane = ui.Item { id = "sidebar-history", width = W, height = height, list_node }
  morf.effect("eva.history.rows", function()
    rows = gather()
    props.untracked(function() serial:set(serial:get() + 1) end)
  end, { owner = pane })

  local open_now = {}
  center_node, center = widgets.notification_center {
    id = "sidebar", width = W, padding = 0, header_height = 0, spacing = 0, empty_height = EMPTY_H + P.GAP,
    clear_button = false, headers = "always", page = ITEMS, group_by = "group",
    heading_scope = "sidebar.notifications", accessible_name = "Notifications",
    peek = function() return math.max(0, math.min(LINES, state.preview() or LINES)) end,
    items = function() return current().items end,
    sections = function() return current().sections end,
    has_more = function() return current().more end,
    undo = function() local u = state.undo() return u and u.count or 0 end,
    undo_label = function() local u = state.undo() return u and u.label or "" end,
    card = card_of, head = head_of,
    on_dismissed = function(key, reason)
      if reason ~= "cleared" and type(key) == "number" then state.forget(key) end
    end,
    on_group_toggled = function(key, on)
      open_now[key] = on
      local first = nil
      for _, x in ipairs(current().items) do if x.group == key then first = x break end end
      if first and first.kind == "entry" and state.is_open(key) ~= on then state.toggle(key) end
    end,
    on_undo = function() state.restore() end,
    on_section_action = function(_, name)
      if name == "done" then state.digest_done()
      elseif name == "clear" then state.digest_clear()
      elseif name == "now" then state.digest_now()
      elseif name == "silent" then state.clear_silent() end
    end,
    on_group_action = function(key, name) if name == "clear" then state.clear_app(key) end end,
    on_load_more = function(key) if key == nil then limit:set(limit:get() + GROUPS) end end,
  }
  -- The centre's groups open as the history's do; the summary's and the
  -- later rows always.
  morf.effect("eva.history.open", function()
    local now, _ = current(), center.t.serial
    local want = {}
    for _, x in ipairs(now.items) do
      if x.kind ~= "held" and want[x.group] == nil then want[x.group] = x.kind ~= "entry" or state.is_open(x.group) end
    end
    props.untracked(function()
      for key in pairs(open_now) do if want[key] == nil then open_now[key] = nil end end
      for key, on in pairs(want) do
        if (open_now[key] or false) ~= on then center.expand(key, on) end
      end
    end)
  end, { owner = pane })

  local listed = ui.Column { width = W, center_node }
  local column = ui.Column { width = W, gap = P.GAP, silenced, summary,
    ui.Column { width = W, listed, settings }, ui.Item { width = 1, height = P.GAP } }
  ui.reparent(column, list)
  list_ctl.set_content(column)

  --- Clears the history: the summary and the centre fade and shrink a
  --- touch, one after the other, then go.
  local clearing = false
  local running, leaving = {}, {}
  local function stop(handles)
    for _, handle in ipairs(handles) do handle:stop() end
  end
  local function animate_clear()
    clearing = true
    stop(running) running = {}
    if state.count() == 0 then return 0 end
    leaving = kit.bud({ summary, listed }, false, { leave_stagger = 35 })
    return 170 + 35
  end
  local function reset_clear()
    stop(leaving) leaving = {}
    clearing = false
    for _, node in ipairs { summary, listed } do
      node.scale, node.opacity, node.translate_x, node.translate_y = 1, 1, 0, 0
    end
    if state.active() then stop(running) running = kit.bud({ listed }, true, { delay = 0 }) end
  end

  local was = false
  morf.effect("eva.history.presentation", function()
    local active = state.active()
    if not clearing and active ~= was then
      stop(running) running = {}
      if active then running = kit.bud({ listed }, true, { delay = 90 }) end
    end
    was = active
  end, { owner = pane })
  return { node = pane, animate_clear = animate_clear, reset_clear = reset_clear }
end
return V
