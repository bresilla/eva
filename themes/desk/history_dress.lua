-- The notification history's slots under eva's themes (morf's
-- NotificationList): each group a card in the theme's corners, the head the
-- history gives it (`spec.head(s)`) over its rows and the way to its next
-- page; a section's caption with its actions, a folded one a card with its
-- row, a `plain` one a label; the undo row, the empty block and the way to
-- more. `look.chrome` rings a card with a hairline and its corner marks.
local morf = require("morf")
local ui = require("morf.ui")

return function(draw, look)
  look = look or {}
  local function none() return ui.Item {} end
  local function gap(h) return ui.Item { width = 1, height = h } end
  local function parts()
    return require("theme"), require("kit"), require("themes.layouts.page"), require("themes.layouts.parts")
  end

  -- A card's ground, under what it holds.
  local function ground()
    local theme, kit, P, L = parts()
    local C = theme.color
    local node = ui.Item { anchors = { fill = true }, z = -1,
      draw.surface { anchors = { fill = true }, radius = kit.round(P.RADIUS),
        fill = function() return C.surfaceContainer end,
        border = look.chrome and { width = 1, color = function() return C.primary:alpha(.3) end } or nil } }
    if look.chrome then ui.reparent(L.decor_box("corners", { length = 12 }), node) end
    return node
  end
  -- A card `w` wide round `column`, its padding inside.
  local function card(id, w, column)
    local _, _, P = parts()
    column.x, column.y = P.PAD, P.PAD
    return ui.Item { id = id, width = w, height = function() return (column.layout_height or 0) + 2 * P.PAD end,
      ground(), column }
  end

  local function section(_, spec)
    return function(first, s)
      local _, _, P, L = parts()
      local w = spec.width
      local function now() return s.current() or first end
      local function actions(height, width)
        local row = ui.Row { gap = 8, align = "center" }
        for _, action in ipairs(first.actions or {}) do
          ui.reparent(P.button { id = action.id or (s.id .. "-" .. action.name), label = action.label,
            icon = action.icon, width = width, height = height, on_clicked = function() s.act(action.name) end }, row)
        end
        return row
      end
      local function note() return now().note or "" end
      -- Folded, a card with its row; open, its caption (or label) with the actions at its end.
      local function folded()
        return ui.Column {
          card(nil, w, ui.Column { P.row { id = (first.id or s.id) .. "-row", width = P.inner(w), icon = first.icon,
            title = s.title, subtitle = note, trailing = actions(nil) } }),
          gap(P.GAP) }
      end
      local function plain()
        local kit, xs = require("kit"), require("theme").space.xs
        local tools = actions(30, 150)
        tools.anchors = { right = true, vertical_center = true }
        return ui.Column {
          ui.Item { width = w, height = 30,
            kit.label { x = xs, anchors = { vertical_center = true }, width = w - 170, elide = "right",
              text = s.title },
            tools },
          gap(xs) }
      end
      local function open()
        if first.plain then return plain() end
        local tools = actions(30)
        tools.anchors = { right = true, vertical_center = true }
        return ui.Column {
          ui.Item { width = w, height = math.max(L.CAPTION_H, first.actions and 30 or 0),
            L.caption { anchors = { left = true, vertical_center = true }, width = w - 130 * #(first.actions or {}),
              text = s.title, note = first.note ~= nil and note or nil },
            tools },
          gap(P.GAP / 2) }
      end
      local heading = ui.Column { id = first.id or s.id, width = w, visible = function() return not now().quiet end }
      local form, was
      morf.effect("eva.history.heading." .. tostring(s.id), function()
        local shut = s.collapsed()
        if shut == was then return end
        was = shut
        require("lib.kit.props").untracked(function()
          if form then ui.destroy(form, true) end
          form = shut and folded() or open()
          ui.reparent(form, heading)
        end)
      end, { owner = heading })
      return heading
    end
  end

  local function group(_, spec)
    return function(_, s)
      local _, _, P, L = parts()
      local w = spec.width
      local inner = P.inner(w)
      local id = (spec.id or "center") .. "-group-" .. tostring(s.key)
      local column = ui.Column { gap = P.ROW_GAP }
      local head = spec.head and spec.head(s)
      if head then
        ui.reparent(head, column)
        ui.reparent(L.rule { width = inner }, column)
      end
      ui.reparent(s.rows, column)
      ui.reparent(ui.Item { width = inner, height = 30, visible = function() return s.hidden() > 0 end,
        P.button { id = id .. "-more", label = "Show more", width = inner, height = 30, on_clicked = s.more } }, column)
      local frame = card(id, w, column)
      -- Two fingers spreading on it open it, closing shut it.
      ui.reparent(ui.MouseArea { anchors = { fill = true }, z = -1, on_pinched = function(scale, phase)
        if phase ~= "end" or scale == 1 or (scale > 1) == s.expanded() then return end
        local haptics = package.loaded.haptics
        if haptics then haptics.fire("commit") end
        s.toggle(scale > 1)
      end }, frame)
      return ui.Column { frame, gap(P.GAP) }
    end
  end

  local function undo(_, spec)
    return function(s)
      local _, _, P = parts()
      return ui.Column {
        card(s.id, spec.width, ui.Column { P.row { id = s.id .. "-row", width = P.inner(spec.width), icon = "undo",
          title = s.label,
          subtitle = function()
            local n = s.count()
            return ("%d notification%s"):format(n, n == 1 and "" or "s")
          end,
          trailing = P.button { id = s.id .. "-button", label = "Undo", on_clicked = s.restore } } }),
        gap(P.GAP) }
    end
  end

  local function more(_, spec)
    return function(s)
      local _, _, P = parts()
      return ui.Column { id = s.id,
        P.button { id = s.id .. "-button", label = "Show more", icon = "expand_more", width = spec.width,
          on_clicked = s.more },
        gap(P.GAP) }
    end
  end

  -- Nothing kept: the empty block, as tall as the centre keeps for it.
  local function empty(t, spec)
    local _, kit, P, L = parts()
    local w = spec.width
    local id = (spec.id or "center") .. "-empty"
    local text_w = P.inner(w) - 2 * P.PAD
    local function none_kept() return t.count == 0 end
    return ui.Item { id = id, width = w, height = (spec.empty_height or 64) - P.GAP, visible = none_kept,
      ground(),
      ui.Column { anchors = { horizontal_center = true, vertical_center = true }, width = text_w, gap = 8,
        align = "center",
        kit.emblem { size = 42, kind = "ok" },
        kit.heading { scope = spec.heading_scope, visible = none_kept, id = id .. "-label", level = "caption",
          ink = kit.ink("hi"), text = L.term("history.empty", "You're all caught up"),
          horizontal_alignment = "center", width = text_w },
        kit.text { text = "No notifications", font_size = L.SIZE.body, color = kit.ink("lo"),
          horizontal_alignment = "center", width = text_w } } }
  end

  return { background = none, header = none, empty = empty, section = section, group = group, undo = undo,
    more = more, content = function() return ui.Item { anchors = { fill = true } } end }
end
