-- eva's own drawings in Tsugumori (lib.kit.skin), for what no drawing of
-- the skin package fits: the feedback a press or the pointer gives a target
-- (`M.feedback`, and a layout's own area's), the dashboard's tabs, and in
-- widgets/ a segment and a calendar's day grid. The package draws every
-- other control.
local morf = require("morf")
local ui = require("morf.ui")
local unicase = require("lib.util.unicase")
local stroke = require("skins.eva-tsugumori.strokes")
local fx = require("skins.tsugumori.fx")

return function(theme, M, hud)
  local S = {}

  local C = theme.color

  local function get(v) if type(v) == "function" then return v() end return v end

  local quick = { duration = 140, easing = "out_cubic" }

  -- Decoration made the first time the pointer, a press or the keyboard
  -- reaches the control (lib.kit.skin: a slot given as a function): a shell
  -- holds hundreds of controls, most never touched.
  local function lazy(_, build) return build end

  -- The feedback a press or the pointer gives a target: a faint wash, one
  -- glint that crosses it on entry or press, the two registration marks
  -- on its diagonal parting outward while hovered, and the keyboard's
  -- brackets. Built the first time the control is reached (a lazy slot);
  -- the target's input box never moves. `id` names the pieces
  -- (`<id>-wash`, `<id>-glint`, `<id>-mark-1`).
  local _, pieces, keyed = require("skins.eva-tsugumori.interaction")(theme)

  local function feedback(t, id, plain)
    return lazy(t, function()
      id = id or "tsugumori-control"
      local holder = ui.Item { anchors = { fill = true }, z = 40 }
      local react = pieces(holder, id, function() return t.width, t.height end, nil, plain)
      local focus = { length = plain and 6 or 10, weight = 2, color = function() return C.primary end }
      local function focused() return t.visual_focus end
      if plain then
        focus.visible = focused
        ui.reparent(hud().corners(focus), holder)
      else
        ui.reparent(hud().reticle(focus, focused), holder)
      end
      morf.effect(id .. ".feedback", function() react(t.hovered, t.down) end, { owner = holder })
      return holder
    end)
  end

  S.feedback = feedback


  -- A layout's own area draws itself: the press feedback here (an
  -- on-screen keyboard's key keeps its plain feedback), a disclosure's
  -- header the same as its indicator.
  function S.Press(t, spec, node)
    return { badge = feedback(t, spec.id, spec.plain_feedback or keyed(node and node.id)) }
  end
  function S.Disclosure(t, spec) return { indicator = feedback(t, spec.id) } end

  --- Numbered instrument tabs: each a framed slot whose chosen state fills
  --- with the accent from the left, a rolling caption, registration marks
  --- on the chosen one's diagonal, and a square rail under the row whose
  --- accent segment slides to it. `spec`: `items`, `width`, `height` (64),
  --- `pad` (11), `growing`.
  function S.tabs(t, spec)
    -- The row's own name and width: the caller's, not the control's.
    local id, row_width = spec.tab_id or spec.id, spec.width_of or spec.width
    local list = type(spec.items) == "function" and spec.items() or spec.items
    local growing = spec.growing == true
    local pad, height, gap = spec.pad or 11, spec.height or 64, 8
    local MENU = theme.typography.menu
    local grown = growing and morf.signal("eva." .. tostring(id) .. ".tabs.span", 0) or nil
    local function span()
      if growing then return grown:get() end
      return math.max(0, (get(row_width) or 0) - 2 * pad)
    end
    local function slot() return math.max(1, (span() - gap * (#list - 1)) / math.max(1, #list)) end
    local function left(i) return (i - 1) * (slot() + gap) end
    local rail = M.draw.flat { id = id and id .. "-tab-rail", y = height - 7, height = 1,
      color = function() return stroke(C, "quiet") end }
    local indicator = M.draw.flat { id = id and id .. "-tab-indicator", y = height - 8, height = 2,
      color = function() return C.primary end, width = slot,
      x = function() return (growing and 0 or pad) + left(math.max(1, t.current)) end,
      behavior = { x = theme.spring.spatial } }
    if growing then rail.anchors = { left = true, right = true } else rail.x, rail.width = pad, span end
    return {
      background = rail,
      indicator = indicator,
      container = function()
        if not growing then return ui.Item { anchors = { fill = true } } end
        local row = ui.Flex { anchors = { left = true, right = true }, y = 8, height = 40, direction = "row",
          gap = gap, padding = 0 }
        -- A growing row reads its own laid-out width as the drawer eases it.
        morf.effect("eva." .. tostring(id) .. ".tabs.span", function()
          local w = row.layout_width or 0
          if math.abs(w - grown:get()) > .25 then grown:set(w) end
        end, { owner = row })
        return row
      end,
      place = function(i)
        if growing then return { width = 10, height = 40, layout = { grow = 1 } } end
        return { x = function() return pad + left(i) end, y = 8, width = slot, height = 40 }
      end,
      item = function(i, entry, s)
        local name = spec.item_id and spec.item_id(i, entry) or ("tab-" .. i)
        local selected = s.current
        local function ink() return selected() and C.onPrimary or C.onSurface end
        local caption = unicase.caps(entry.name)
        local has_icon = (entry.icon_build or entry.icon) and true or false
        local function width() return slot() end
        local measure = M.menu_label { text = caption, font_size = MENU, height = 18, opacity = 0 }
        local function natural() return math.max(1, measure.layout_width or utf8.len(caption) * MENU * .62) end
        local function room() return math.max(0, width() - (has_icon and 66 or 42)) end
        local function size() return math.max(9, math.min(MENU, math.floor(MENU * (room() - 4) / natural() * 2) / 2)) end
        local function text_w() return math.min(room(), natural() * size() / MENU + 2) end
        local strip = ui.Column { gap = 0, y = -36,
          M.menu_label { text = "/ / / / / /", height = 18, color = ink },
          M.menu_label { text = "+ | + | + |", height = 18, color = ink },
          M.menu_label { text = caption, font_size = size, height = 18, width = text_w, elide = "right",
            vertical_alignment = "center", color = ink },
        }
        -- The chosen tab's accent run, a box its layer of the field follows.
        local run = ui.Item { x = 0, y = 0, height = 38,
          width = function() return selected() and math.max(0, width() - 2) or 0 end,
          behavior = { width = { duration = 220, easing = { x1 = 0.76, y1 = 0, x2 = 0.24, y2 = 1 } } } }
        local look = ui.Item { anchors = { fill = true },
          measure,
          M.draw.surface { anchors = { fill = true }, size = "none", fill = function() return C.surfaceContainer end,
            border = { width = 1, color = function()
              return selected() and stroke(C, "focus") or s.hovered() and stroke(C, "hover") or stroke(C, "quiet")
            end },
            behavior = { stroke_color = { duration = 180 } } },
          ui.Item { anchors = { fill = true, margins = 1 }, clip = true, run,
            M.draw.surface { anchors = { fill = true }, size = "none", track = run,
              fill = function() return C.primary end } },
          -- `icons_only` (a phone's row): the icon alone, centred.
          M.section_label { text = ("%02d"):format(i), x = 9, y = 14, color = ink, visible = not spec.icons_only },
          M.draw.flat { x = 27, y = 10, width = 1, height = 20, color = function() return ink():alpha(0.35) end,
            visible = not spec.icons_only },
          ui.Item { id = name .. "-label", x = 34, y = 12, height = 18, clip = true,
            width = text_w, visible = function() return not spec.icons_only and text_w() > 0 end, strip },
          hud().reticle({ length = 6, weight = 2, color = function() return C.primary end },
            function() return t.visual_focus and selected() end),
        }
        -- Registration marks on the chosen tab's diagonal (morf's tsugumori brackets).
        for k, at in ipairs { 1, 4 } do
          local d = k == 1 and -3 or 3
          ui.reparent(ui.Item { anchors = { fill = true }, z = 2,
            translate_x = function() return selected() and d or 0 end,
            translate_y = function() return selected() and d or 0 end,
            opacity = function() return selected() and 1 or 0 end,
            behavior = { translate_x = { duration = 340, easing = "out_cubic" },
              translate_y = { duration = 340, easing = "out_cubic" }, opacity = { duration = 220 } },
            fx.brackets { leg = 7, weight = 1.5, ink = function() return C.primary end, at = { at } }.node }, look)
        end
        if has_icon then
          local icon_id = name .. "-icon"
          local icon = entry.icon_build and entry.icon_build(selected, icon_id, ink)
            or M.icon(entry.icon, 18, ink, { id = icon_id, fill = selected })
          icon.anchors = spec.icons_only and { center_in = true }
            or { right = true, right_margin = 9, vertical_center = true }
          ui.reparent(icon, look)
        end
        local was, running = false, nil
        morf.effect(tostring(id) .. ".tab-roll." .. i, function()
          local now = s.hovered()
          if now == was then return end
          was = now
          if running then running:stop() running = nil end
          if now then
            running = morf.animation.play { { node = strip, property = "y", from = 0, to = -36,
              duration = 300, easing = "out_cubic" } }
          else strip.y = -36 end
        end, { owner = look })
        return look
      end,
    }
  end

  -- Each archetype's widgets may have looks of their own, in
  -- widgets/<archetype>.lua: a function of (S, theme, M, hud) that adds
  -- S.<widget>. The kit asks a widget's skin before its archetype's, slot
  -- by slot, so a widget's look fills what it draws and the archetype's
  -- skin the rest.
  for _, name in ipairs { "press", "selection" } do
    local ok, looks = pcall(require, "skins.eva-tsugumori.widgets." .. name)
    if ok then
      if type(looks) == "function" then looks(S, theme, M, hud) end
    -- (Only its own absence is quiet: an error inside it, or in what it
    -- requires, is raised.)
    elseif not tostring(looks):find("`skins.eva-tsugumori.widgets." .. name .. "` is not available", 1, true) then
      error(looks, 0)
    end
  end

  M.feedback, S.feedback = S.feedback, nil

  require("themes.kit.widgets").fade(S,0.45)

  return S
end
