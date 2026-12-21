-- The bar, supplied with shared readings and actions: a panel along an edge
-- (widgets.panel, on the screen frame) whose start, centre and end sections
-- hold the zones' modules, each placed by bar_layout.lua and arranged on the
-- board in the Bar page. A desk has it framed, with the clock in the middle. A
-- phone has a status bar: the time at the left and the status at the right,
-- unframed, with a finger's height to press.
--
-- A module is built once, the first time it is on the board, and kept; its place
-- and size follow on springs, so rearranging moves what is there. The dress
-- draws the panel and the windows' taskbar (`look = "bar"`) and each press's
-- wash (widget `bar_button`).
local morf = require("morf")
local ui = require("morf.ui")
local theme = require("theme")
local kit = require("kit")
local widgets = require("lib.kit.widgets")
local battery_status = require("battery_status_model")
local responsive = require("responsive")
local layout = require("bar_layout")
local C = theme.color
local V = { horizontal = 40, vertical = 48 }
local S = theme.space

function V.build(model)
  local FORM = responsive.form()
  local PHONE, DESK = FORM == "phone", FORM == "desk"
  -- How tall a press is, and the band the icons sit in.
  local ITEM = DESK and 34 or responsive.target()
  local ICONS_H = S.xl
  local GLYPH = 20
  -- An icon's width, the overflow dot's, the percentage's and the battery's.
  local SLOT, DOT, PERCENT = S.xl, S.s, 40
  local BATTERY = 16
  local TECH = 22
  local PAD = responsive.corner()
  local stamp = model.stamp
  local function ink() return C.onSurface end
  local function reading() return model.reading:get() end
  local function lanes() return responsive.lanes(model.side() == "top" and V.horizontal or 0) end
  local function small(id) return model.board.small(id) end

  local modules = require("themes").view("bar_modules").context {
    model = model, ITEM = ITEM, ICONS_H = ICONS_H, GLYPH = GLYPH, DESK = DESK, small = small, ink = ink,
  }
  local dress, press = modules.dress, modules.press

  -- The logo: the author's mark, in the theme's colour. A click opens the
  -- launcher.
  local mark = require("logo")
  local function logo(m, vertical)
    local area = press({
      id = "bar-logo" .. (vertical and "-v" or ""), width = ITEM, height = ITEM, cursor = "pointer",
      accessible_name = "Launcher", on_clicked = model.toggle_launcher,
      ui.Item {
        anchors = { center_in = true }, width = 24, height = 24,
        ui.Path {
          x = 24 * mark.offset_x / 100, y = 0, width = 24 * mark.scale_x, height = 24,
          view_box = mark.view_box, d = mark.d,
          fill_color = kit.ink("accent"),
        },
      },
    }, ITEM / 2)
    dress(area, m, vertical)
    return { node = area, size = function() return ITEM end }
  end

  -- --------------------------------------------------------- windows --
  -- The windows of the workspace on show, after Dash to Panel: a taskbar
  -- (widgets.taskbar) whose dress draws a button a window, its icon and its
  -- title (when `bar.titles` is on and the bar lies along), a pill behind
  -- the focused one and a mark on the bar's inner edge. A click focuses a
  -- window, a right or long press opens its menu, a rest names it. More
  -- than fit scroll along the lane, a wheel notch a window at a time.
  local titles = model.titles
  local TITLE_W = 140
  -- What the buttons show but the focus: the taskbar makes them again
  -- when it changes, and follows the focus without.
  local untracked = require("lib.kit.props").untracked
  local looks = morf.signal("eva.bar.windows.looks", "")
  morf.effect("eva.bar.windows.looks", function()
    local keys = {}
    for i = 1, model.rows:len() do
      local row = model.rows:get(i)
      local icon = row.icon or {}
      keys[i] = table.concat({ tostring(row.address), row.title or "", row.class or "",
        icon.name or icon.path or "" }, "\t")
    end
    local now = table.concat(keys, "\n")
    if untracked(looks.get, looks) ~= now then looks:set(now) end
  end)
  local function entries()
    looks:get()
    return untracked(function()
      local out = {}
      for i = 1, model.rows:len() do out[i] = model.rows:get(i) end
      return out
    end)
  end
  local function address(i)
    local row = i >= 1 and i <= model.rows:len() and model.rows:get(i) or nil
    return row and row.address
  end
  local function windows(_, vertical, length)
    local function wide() return titles() and ITEM + 8 + TITLE_W or ITEM + 6 end
    local list = widgets.taskbar {
      id = "bar-windows-list" .. (vertical and "-v" or ""), look = "bar", side = model.side, titles = titles,
      edge = function()
        local side = model.side()
        if vertical then return side == "right" and "right" or "left" end
        return side == "bottom" and "bottom" or "top"
      end,
      magnify = 1, item_size = ITEM, spacing = 8, padding = 0,
      visible = function() return model.rows:len() > 0 end,
      item_width = wide,
      items = entries,
      focused = function()
        for i = 1, model.rows:len() do if model.rows:get(i).focused then return i end end
        return 0
      end,
      item_id = function(_, entry) return "bar-window-" .. tostring(entry.address) end,
      item_tooltip = function(_, entry)
        return { text = entry.title, when = function() return model.on() and true or false end }
      end,
      tooltip_delay = 500,
      on_activated = function(i) local at = address(i) if at then model.focus(at) end end,
      on_context = function(i) local at = address(i) if at then model.window_menu(at) end end,
    }
    local lane = require("lib.kit.archetypes.scroll").make("scroll_view", {
      id = "bar-windows" .. (vertical and "-v" or ""),
      width = vertical and ITEM or length, height = vertical and length or ITEM, clip = true,
      sideways = not vertical, scroll_policy_x = not vertical and "never" or nil,
      scroll_policy_y = not vertical and "never" or nil,
      snap = "none", item_size = function() return wide() + 6 end, list })
    return { node = lane, flex = true,
      size = function() return (vertical and list.layout_height or list.layout_width) or 0 end }
  end

  -- ----------------------------------------------------------- status --
  -- The status says, and does nothing on its own: any of it opens the quick
  -- settings, at their top. What is not there takes no place; what comes
  -- and goes opens and shuts its gap along the row.
  local CLOSED = 0.01
  local function slot(id, shown, vertical, size, child)
    local along = vertical and "height" or "width"
    local spec = { id = id, clip = true, [vertical and "width" or "height"] = ICONS_H,
      opacity = function() return shown() and 1 or 0 end,
      behavior = { [along] = theme.spring.spatial, opacity = theme.spring.effects },
      child }
    spec[along] = function() return shown() and size or CLOSED end
    return ui.Item(spec)
  end
  -- Under a desk's press area: the wheel's own way in, with its setting. A
  -- touchpad turns no notches, only pixels: this many are one.
  local NOTCH_PX = 15
  local function wheel(kind, turned)
    if not DESK then return ui.Item {} end
    return ui.MouseArea { id = "bar-wheel-" .. kind, anchors = { fill = true }, z = -1,
      visible = function() return model.wheel_on(kind:match("^%a+")) end,
      on_wheel = function(_, _, _, pixels, _, steps)
        turned((steps and steps ~= 0) and steps or (pixels or 0) / NOTCH_PX)
      end }
  end
  local function fixed(vertical)
    local r = reading()
    local size = vertical and ICONS_H or 2 * BATTERY + 2 * S.xs
    if r.network_icon ~= "" then size = size + SLOT end
    if r.mobile_icon ~= "" then size = size + SLOT + ((r.technology ~= "" and not vertical) and TECH or 0) end
    return size
  end
  -- The indicators the privacy module has not taken over.
  local status_keys = require("status_model").PRIVATE
  local function privacy_placed() return model.board.zone_of("privacy") ~= nil end
  local function indicators()
    local placed, out = privacy_placed(), {}
    for _, item in ipairs(reading().indicators) do
      if not (placed and status_keys[item.key]) then out[#out + 1] = item end
    end
    return out
  end
  -- The percentage's room: none on a side bar, without a battery, or by the
  -- setting, unless the battery is low.
  local function percent_room(vertical)
    local b = reading().battery
    if vertical or not b.present then return 0 end
    if require("config").get("bar.percent") == false and not b.low then return 0 end
    return PERCENT
  end
  local function status(m, vertical, length)
    local v = vertical and "-v" or ""
    local function plan()
      local r = reading()
      local sizes = { icon = SLOT, dot = DOT, fixed = fixed(vertical), percent = percent_room(vertical), level = r.battery.level }
      return require("status_model").arrange(indicators(), length() - S.l, sizes)
    end
    local nodes = { gap = 0, align = "center" }
    nodes[#nodes + 1] = slot("bar-dot" .. v, function() return plan().dot end, vertical, DOT,
      kit.surface { anchors = { center_in = true }, width = S.xs + S.xxs, height = S.xs + S.xxs, radius = 3, color = ink })
    for _, key in ipairs(model.keys) do
      local function shown()
        if status_keys[key] and privacy_placed() then return false end
        return reading().icons[key] ~= nil and not plan().hidden[key]
      end
      nodes[#nodes + 1] = slot("bar-" .. key .. v, shown, vertical, SLOT,
        kit.icon(function() return reading().icons[key] or "" end, GLYPH, ink, { anchors = { center_in = true }, fill = true }))
    end
    -- A phone's mobile network, with its generation and roaming mark, where
    -- it has one.
    local function tech_shown() return not vertical and reading().mobile_icon ~= "" and reading().technology ~= "" end
    local mobile_w = function() return SLOT + (tech_shown() and TECH or 0) end
    nodes[#nodes + 1] = ui.Item {
      id = "bar-mobile" .. v, height = ICONS_H,
      width = function() return reading().mobile_icon ~= "" and mobile_w() or 0 end,
      visible = function() return reading().mobile_icon ~= "" end,
      -- Where every other icon sits in its slot: inset as the glyph, centred.
      kit.icon(function() return reading().mobile_icon end, GLYPH, ink,
        { x = (SLOT - GLYPH) / 2, anchors = { vertical_center = true }, fill = true }),
      kit.text { x = SLOT, anchors = { vertical_center = true }, visible = tech_shown,
        font_size = theme.size.small - 2, font_weight = 700,
        text = function() return reading().technology .. (reading().roaming and " R" or "") end },
    }
    nodes[#nodes + 1] = ui.Item {
      id = "bar-network" .. v, width = SLOT, height = ICONS_H,
      visible = function() return reading().network_icon ~= "" end,
      kit.icon(function() return reading().network_icon end, GLYPH, ink, { anchors = { center_in = true }, fill = true }),
    }
    local size = vertical and 14 or BATTERY
    nodes[#nodes + 1] = ui.Item {
      -- The room before it an icon's slot has around its glyph; the percentage
      -- stays close after it.
      id = "bar-battery-slot" .. v, width = 2 * size + 2 * S.xs, height = ICONS_H,
      visible = function() return reading().battery.present end,
      widgets.battery(battery_status.widget(function() return reading().battery end,
        { id = "bar-battery" .. v, x = S.xs, anchors = { vertical_center = true }, size = size })),
    }
    if not vertical then
      nodes[#nodes + 1] = slot("bar-percent", function() return plan().percent and reading().battery.present end,
        false, PERCENT, kit.text { x = S.xxs, anchors = { vertical_center = true },
          font_size = theme.size.small, font_weight = 600,
          text = function() return reading().percentage end })
    end
    -- One segment, one press: all of it opens the quick settings.
    local row = (vertical and ui.Column or ui.Row)(nodes)
    local area = press({
      id = "bar-status" .. v, cursor = "pointer", accessible_name = m.tooltip,
      anchors = vertical and { bottom = true } or { right = true },
      width = function() return vertical and ITEM or (row.layout_width or 160) + S.l end,
      height = function() return vertical and (row.layout_height or 160) + S.l or ITEM end,
      on_clicked = model.open_settings,
      wheel("volume" .. v, model.wheel_volume),
      ui.Item { anchors = { center_in = true },
        width = function() return row.layout_width or 0 end,
        height = function() return row.layout_height or 0 end,
        row },
    }, DESK and 10, model.settings_open)
    dress(area, m, vertical)
    return { node = ui.Item { anchors = { fill = true }, area }, flex = true, hold = true,
      size = function() return fixed(vertical) + #indicators() * SLOT + S.l + percent_room(vertical) end }
  end

  -- ------------------------------------------------------------ tray --
  -- The system tray beside the status: the kit's tray item in the theme's
  -- skin, the program's own picture on it. A press activates it, a right
  -- press opens its menu.
  local TRAY = 28
  local function tray_picture(row)
    local spec = { anchors = { center_in = true }, width = 20, height = 20 }
    if row.pixmap then spec.source = row.pixmap spec.fill_mode = "preserve_aspect_fit" return ui.Image(spec) end
    if row.file ~= "" then spec.source = row.file spec.fill_mode = "preserve_aspect_fit" return ui.Image(spec) end
    if row.icon ~= "" then spec.name, spec.source_width, spec.source_height = row.icon, 40, 40 return ui.Icon(spec) end
    return kit.icon("apps", 20, ink, { anchors = { center_in = true } })
  end
  local function tray_delegate(row, suffix)
    local node, item = require("lib.kit.composites").tray_item {
      id = "bar-tray-item" .. suffix .. "-" .. tostring(row.address), address = row.address, size = TRAY, icon = "",
      title = row.title, child = tray_picture(row), on_activated = function() model.tray.activate(row.address) end }
    node.on_long_pressed = function() item.open_menu() end
    modules.tip(node, function() return row.title end)
    return node
  end
  local function tray(_, vertical, length)
    if not model.tray then return { node = ui.Item {}, size = function() return 0 end } end
    local suffix = vertical and "-v" or ""
    local step = TRAY + S.xs
    local list = ui.Repeater { as = vertical and "column" or "row", gap = S.xs, model = model.tray.bar,
      delegate = function(row) return tray_delegate(row, suffix) end }
    local function overflowing() return model.tray.more:len() > 0 end
    local more
    more = kit.action { id = "bar-tray-more" .. suffix, width = TRAY, height = TRAY, cursor = "pointer",
      accessible_name = "More tray items", visible = overflowing, x = function() return vertical and 0 or model.tray.bar:len() * step end,
      y = function() return vertical and model.tray.bar:len() * step or 0 end,
      on_clicked = function() modules.open_tray(more) end,
      kit.icon(vertical and "chevron_right" or "expand_more", 20, ink, { anchors = { center_in = true } }) }
    local function count() return model.tray.bar:len() + (overflowing() and 1 or 0) end
    -- What it would like: every item, and the arrow where some are tucked away.
    local function natural()
      if not model.tray_on() or model.tray.rows:len() == 0 then return 0 end
      return (model.tray.rows:len() + (overflowing() and 1 or 0)) * step - S.xs
    end
    local function shown() return count() * step - S.xs end
    morf.effect("eva.bar.tray.room" .. suffix, function()
      if not model.on() or model.vertical() ~= vertical then return end
      local given = length and length() or 0
      if given <= 0 or not model.tray_on() then return end
      model.tray.room:set(require("tray_model").room_for(given + S.xs, step, model.tray.rows:len()))
    end)
    local node = ui.Item { id = "bar-tray" .. suffix, visible = function() return natural() > 0 end,
      anchors = { center_in = true },
      width = function() return natural() > 0 and (vertical and TRAY or shown()) or 0.01 end,
      height = function() return natural() > 0 and (vertical and shown() or TRAY) or 0.01 end, list, more }
    return { node = node, size = natural, flex = true, hold = true }
  end

  -- ------------------------------------------------------------ time --
  -- The date and the time; a press opens the dashboard on a desk and the
  -- notifications on a sheet, and another shuts it. A vertical bar stacks them.
  local function clock(m, vertical)
    local v = vertical and "-v" or ""
    local function date_shown() return stamp:get().date ~= "" and not small("clock") end
    local content
    if vertical then
      content = ui.Column {
        anchors = { center_in = true }, gap = 0, align = "center",
        kit.text { text = function() return stamp:get().hour end, font_weight = 700, morph = true },
        kit.text { text = function() return stamp:get().minute end, font_weight = 700, morph = true },
        kit.text { text = function() return stamp:get().second end, font_size = theme.size.small - 3,
          color = kit.ink("lo"), visible = function() return require("config").get("bar.clock.seconds") == true end },
        kit.text { text = function() return stamp:get().meridiem end, font_size = theme.size.small - 3,
          color = kit.ink("lo"), visible = function() return stamp:get().meridiem ~= "" end },
        kit.text { text = function() return stamp:get().day end,
          font_size = theme.size.small - 3, color = kit.ink("lo") },
      }
    else
      content = ui.Row {
        anchors = { center_in = true }, gap = S.s, align = "center",
        kit.text { text = function() return stamp:get().date end, font_size = theme.size.small,
          color = kit.ink("lo"), visible = date_shown },
        kit.text { text = function() return stamp:get().time end, font_weight = 700, morph = true,
          font_size = DESK and theme.size.normal or GLYPH },
      }
    end
    local area = press({
      id = "bar-clock" .. v, cursor = "pointer", accessible_name = DESK and "Dashboard" or "Notifications",
      width = function() return vertical and ITEM + S.xs or (content.layout_width or 0) + 2 * S.s end,
      height = function() return vertical and (content.layout_height or 0) + S.s or ITEM end,
      anchors = { center_in = true },
      on_clicked = model.press_clock,
      wheel("workspace" .. v, model.wheel_workspace),
      content,
    }, 10, function() return DESK and model.dashboard_open() end)
    dress(area, m, vertical)
    return { node = area, across = vertical and ITEM + S.xs or nil,
      size = function()
        if vertical then return (content.layout_height or 0) + S.s end
        return (content.layout_width or 0) + 2 * S.s
      end }
  end

  -- ---------------------------------------------------------- layout --
  local function strip_box()
    local w, h = model.screen()
    local i = model.insets()
    local side = model.side()
    if side == "top" then return 0, 0, w, i.top + theme.BORDER end
    if side == "bottom" then return 0, h - i.bottom - theme.BORDER, w, i.bottom + theme.BORDER end
    if side == "left" then return 0, 0, i.left + theme.LEFT, h end
    return w - i.right - theme.BORDER, 0, i.right + theme.BORDER, h
  end
  -- The whole screen, in the bar's own space.
  function modules.origin()
    local x, y = strip_box()
    local w, h = model.screen()
    return -x, -y, w, h
  end

  local pill = require("themes").view("bar_pill").build(modules)
  local OWN = { logo = logo, windows = windows, status = status, tray = tray, clock = clock,
    live = function() return pill.part() end }

  -- A right press on the bare bar offers the bar's own settings; a side
  -- bar is ground a drag along it can start from, end to end.
  local function grounds(v, zone)
    local ground
    ground = ui.MouseArea { id = "bar-ground" .. v, anchors = { fill = true }, z = -1,
      accepted_buttons = { "left", "right" },
      on_pressed = function(_, _, _, _, button) if button == "right" then modules.open_bar_menu(ground) end end,
      on_long_pressed = function() modules.open_bar_menu(ground) end }
    if v ~= "" then ui.reparent(ui.MouseArea { anchors = { fill = true }, z = -1 }, zone) end
    ui.reparent(ground, zone)
  end

  -- Every module along one axis: a panel whose sections are the zones, a
  -- slot each in its zone's, placed by the flow.
  local function strip(vertical)
    local v = vertical and "-v" or ""
    local AT, ALONG, ACROSS = vertical and "y" or "x", vertical and "height" or "width", vertical and "width" or "height"
    local flow = morf.signal("eva.bar.flow" .. v, { cells = {}, more = {} })
    local built = morf.signal("eva.bar.built" .. v, 0)
    local parts, wanted, by_id, loaders, placed = {}, {}, {}, {}, {}
    local zones = {}
    for _, zone in ipairs(layout.ZONES) do
      zones[zone] = ui.Item { id = "bar-zone-" .. zone .. v, anchors = { fill = true } }
    end
    grounds(v, zones.start)

    local function cell(id) return flow:get().cells[id] end
    local function module_slot(m)
      local kept = 0
      local function at()
        local c = cell(m.id)
        if c then kept = c.at end
        return kept
      end
      local function length()
        local c = cell(m.id)
        return c and c.size or 0
      end
      local part = (OWN[m.kind] or modules.part)(m, vertical, length)
      local function slot_length() return part.flex and math.max(1, length()) or length() end
      parts[m.id] = part
      built:set(built:get() + 1)
      local spec = { id = "bar-slot-" .. m.id .. v, clip = part.clip ~= false,
        anchors = vertical and { horizontal_center = true } or { vertical_center = true },
        [AT] = at, [ALONG] = slot_length, [ACROSS] = part.across or ITEM,
        visible = function() return part.flex or length() > 0.5 end,
        behavior = { [AT] = theme.spring.spatial, [ALONG] = theme.spring.spatial },
        part.node }
      return ui.Item(spec)
    end

    for _, m in ipairs(model.modules) do
      by_id[m.id] = m
      wanted[m.id] = morf.signal("eva.bar.wanted." .. m.id .. v, false)
      loaders[m.id] = ui.Loader { anchors = { fill = true }, keep = true,
        active = function() return wanted[m.id]:get() end,
        source = function() return module_slot(m) end }
      ui.reparent(loaders[m.id], zones.start)
    end

    -- A zone's overflow: the mark, and what folded into it.
    local function more(zone)
      local function info() return flow:get().more[zone] end
      local kept = 0
      local function at()
        local i = info()
        if i then kept = i.at end
        return kept
      end
      local area
      area = kit.action { id = "bar-more-" .. zone .. v, cursor = "pointer", accessible_name = "More",
        anchors = vertical and { horizontal_center = true } or { vertical_center = true },
        [AT] = at, width = vertical and ITEM or ICONS_H, height = vertical and ICONS_H or ITEM,
        visible = function() return info() ~= nil end,
        on_clicked = function()
          local i = info()
          if i then modules.open_more(area, i.ids) end
        end,
        kit.surface { anchors = { center_in = true }, width = S.s, height = S.s, radius = S.xs, color = ink } }
      return area
    end
    ui.reparent(more("start"), zones.start)
    ui.reparent(more("end"), zones["end"])

    local function edge()
      local side = model.side()
      if vertical then return side == "right" and "right" or "left" end
      return side == "bottom" and "bottom" or "top"
    end
    local root = widgets.panel { id = "bar-panel" .. v, look = "bar", placed = true, ground = false,
      exclusive = false, edge = edge, anchors = { left = true, top = true },
      width = function() local _, _, w = strip_box() return w end,
      height = function() local _, _, _, h = strip_box() return h end,
      translate_x = 0, translate_y = 0, behavior = {},
      start = { zones.start }, center = { zones.centre }, ["end"] = { zones["end"] } }
    local function active(m)
      if m.active == nil then return true end
      local ok, on = pcall(m.active)
      return ok and on == true
    end
    morf.effect("eva.bar.wanted" .. v, function()
      if not model.on() or model.vertical() ~= vertical then return end
      for _, zone in ipairs(layout.ZONES) do
        for _, item in ipairs(model.board.shown(zone)) do
          if not wanted[item.id]:get() then wanted[item.id]:set(true) end
          if placed[item.id] ~= zone and loaders[item.id] then
            placed[item.id] = zone
            ui.reparent(loaders[item.id], zones[zone])
          end
        end
      end
    end, { owner = root })
    morf.effect("eva.bar.flow" .. v, function()
      built:get()
      if not model.on() or model.vertical() ~= vertical then return end
      local zones = {}
      for _, zone in ipairs(layout.ZONES) do
        local items = {}
        for _, item in ipairs(model.board.shown(zone)) do
          local m, part = by_id[item.id], parts[item.id]
          items[#items + 1] = { id = item.id, tier = require("status_model").tier_of(m.id, m.tier),
            size = (part and active(m)) and part.size() or 0,
            flex = part and part.flex, hold = part and part.hold, island = part and part.island,
            extra = part and part.extra and part.extra() or nil }
        end
        zones[zone] = items
      end
      local w, h = model.screen()
      local spec = { zones = zones, gap = S.xs, dot = ICONS_H }
      if vertical then
        spec.from, spec.to, spec.middle = PAD, (h or 0) - PAD, (h or 0) / 2
      else
        local l = lanes()
        spec.from, spec.to, spec.middle, spec.gap_from, spec.gap_to = l.left, l.right, (w or 0) / 2, l.gap_from, l.gap_to
      end
      flow:set(layout.flow(spec))
    end, { owner = root })
    pill.follow(vertical, function() return cell("live") end)
    return root
  end

  local along = strip(false)
  local down = strip(true)
  return ui.Item {
    id = "bar",
    visible = function() return model.on() end,
    -- A pull off the bar brings out what hangs from its edge, under the finger.
    on_panned = function(phase, dx, dy, vx, vy, x, y)
      return require("phone_gestures").edge_pan(model.side(), phase, dx, dy, vx, vy, x, y)
    end,
    x = function() local x = strip_box() return x end,
    y = function() local _, y = strip_box() return y end,
    width = function() local _, _, w = strip_box() return w end,
    height = function() local _, _, _, h = strip_box() return h end,
    ui.Item { visible = function() return not model.vertical() end, anchors = { fill = true }, along },
    ui.Item { visible = function() return model.vertical() end, anchors = { fill = true }, down },
    pill.node,
  }
end

return V
