-- eva's launcher (the Launcher archetype drawn with `look = "eva"`): the
-- query in a pill with the mode's badge at its head and a rail along its
-- foot, a tonal box riding the current row, and each kind of row as eva
-- draws it -- headings, answers in large type, rows of tiles and plain
-- rows. `spec.model` is the launcher's controller and `spec.grid` the
-- grid's measures. Other launchers keep the drawing that came before.
-- `look` (from another dress) gives `instrument` (rows numbered, a
-- hairline frame and square ends), `round(r)`, the field's corners, and
-- `chosen(C)`, the current row's box (the primary, thinned).
local morf = require("morf")
local ui = require("morf.ui")

-- The badge of what is not a mode: the shape it morphs to, and the glyph on
-- it. A mode brings its own.
local BADGES = {
  Search = { "circle", "search" }, Apps = { "cookie9", "apps" }, Commands = { "soft_burst", "bolt" },
  Actions = { "soft_burst", "bolt" },
}
local THUMBNAIL_LIMIT = 4 * 1024 * 1024
local MATERIAL = { instrument = false, round = function(r) return require("kit").round(r) end }

return function(S, _, draw, look)
  look = look or MATERIAL
  S.Launcher = S.Launcher or {}
  local before = S.Launcher
  local function slot(name, own)
    local prior = before[name]
    return function(t, spec, ...)
      if spec and spec.look == "eva" then return own(t, spec, ...) end
      if prior then return prior(t, spec, ...) end
    end
  end
  local function gridded(M) return M.mode:get() == "grid" end
  -- The list's box: where the highlight and the empty note sit.
  local function list_box(t, spec, props)
    local M, grid = spec.model, spec.grid
    props.x, props.y = spec.padding or 12, function() return t.list_y end
    props.width = function() return gridded(M) and grid.tiles or grid.inner end
    props.height = function() return t.list_height end
    props.visible = spec.list_shown
    return ui.Item(props)
  end

  S.Launcher.background = slot("background", function()
    local kit = require("kit")
    return ui.Item { anchors = { fill = true },
      look.instrument and draw.surface { anchors = { fill = true }, fill = "transparent",
        border = { width = 1, color = kit.stroke("quiet") } } or ui.Item {},
      kit.decor("corners", { length = 14, inset = 4 }) or ui.Item {} }
  end)

  S.Launcher.field = slot("field", function(t, spec)
    local theme, kit = require("theme"), require("kit")
    local C, M = theme.color, spec.model
    local pad, h = spec.padding or 12, spec.field_height or 44
    local function badge_of()
      local name, material, shape = M.mode_name()
      if shape or not BADGES[name] then return { shape or "soft_burst", material or "search" } end
      return BADGES[name]
    end
    -- The clear button grows in with the first letter typed and out with the last.
    local function has_query() return M.query:get() ~= "" end
    local rail = look.instrument and 0 or h / 2
    -- GNOME's entry: a whole pill with a bare symbol and no line under it.
    local bare = kit.gnome == true
    return ui.Item { id = "launcher-field",
      anchors = { left = true, right = true, left_margin = pad, right_margin = pad }, y = function() return t.field_y end,
      height = h,
      draw.surface { anchors = { fill = true }, radius = bare and h / 2 or look.round(h / 2), fill = function() return C.surfaceContainerHigh end },
      draw.flat { anchors = { left = true, right = true, bottom = true, left_margin = rail, right_margin = rail },
        height = 2, color = function() return C.primary end, visible = not bare,
        opacity = function() return has_query() and 1 or 0 end,
        behavior = { opacity = { duration = theme.duration.small } } },
      kit.decor("corners", { length = 8 }) or ui.Item {},
      ui.Item { id = "launcher-badge",
        anchors = { left = true, left_margin = 8, vertical_center = true }, width = 36, height = 36,
        kit.shape { anchors = { fill = true }, shape = function() return badge_of()[1] end, visible = not bare,
          color = function() return C.primaryContainer end },
        kit.icon(function() return badge_of()[2] end, 20,
          function() return bare and C.onSurfaceVariant or C.onPrimaryContainer end,
          { anchors = { center_in = true } }) },
      -- Over the grid the on-screen keyboard waits for a press on the field.
      kit.action { id = "launcher-summon-keyboard", accessible_name = "Search", z = 1,
        anchors = { fill = true }, visible = function() return gridded(M) end, on_clicked = M.summon },
      kit.action { id = "launcher-clear", z = 2,
        width = 32, height = 32, cursor = "pointer",
        anchors = { right = true, right_margin = 8, vertical_center = true },
        enabled = has_query,
        opacity = function() return has_query() and 1 or 0 end,
        scale = function() return has_query() and 1 or 0.6 end,
        behavior = { opacity = { duration = theme.duration.small, easing = theme.ease.standard },
          scale = theme.spring.fast },
        on_clicked = M.clear,
        kit.icon("close", 18, function() return C.onSurfaceVariant end, { anchors = { center_in = true } }) },
    }
  end)

  -- One box in a distance field riding an item that springs from row to
  -- row, so it stretches towards the next row and settles there.
  S.Launcher.highlight = slot("highlight", function(t, spec)
    local theme, kit = require("theme"), require("kit")
    local M, grid = spec.model, spec.grid
    local highlight = ui.Item {
      id = "launcher-highlight",
      x = function() return gridded(M) and (M.cell:get() - 1) * grid.cell or 0 end,
      width = function() return gridded(M) and grid.cell or grid.inner end,
      y = function() return t.current_y - t.list_y end,
      height = function() return t.current_height end,
      behavior = { x = theme.spring.spatial, y = theme.spring.spatial, height = theme.spring.spatial },
      visible = function()
        local sel = M.results:get()[M.selected:get()]
        return M.count:get() > 0 and sel ~= nil and sel.kind ~= "hero"
      end,
    }
    return list_box(t, spec, { id = "launcher-highlight-box", clip = true,
      kit.selection { id = "launcher-selection", track = highlight, radius = kit.round(14),
        color = function()
          return look.chosen and look.chosen(theme.color) or theme.color.primary:alpha(0.14)
        end,
        ended = function()
          local row = M.count:get() > 0 and M.chosen()
          if not row then return false end
          return (row.tag or "") ~= "" or (M.acting:get() == "" and M.has_actions(row))
        end },
      highlight })
  end)

  -- It rises into place as the last result goes, and fades as one comes.
  S.Launcher.empty = slot("empty", function(t, spec)
    local theme, kit = require("theme"), require("kit")
    local C = theme.color
    local function none() return t.count == 0 end
    return list_box(t, spec, { id = "launcher-empty",
      opacity = function() return none() and 1 or 0 end,
      behavior = { opacity = { duration = theme.duration.small, easing = theme.ease.standard } },
      ui.Column {
        anchors = { center_in = true }, gap = 4, align = "center",
        translate_y = function() return none() and 0 or 6 end,
        behavior = { translate_y = { duration = theme.duration.normal, easing = theme.ease.emphasized_decel } },
        kit.icon("search_off", 30, function() return C.onSurfaceVariant end),
        kit.text { text = "Nothing matches", font_size = theme.size.normal, font_weight = 500,
          color = function() return C.onSurface end } } })
  end)

  S.Launcher.result = slot("result", function(_, spec)
    local theme, kit = require("theme"), require("kit")
    local C, M, grid = theme.color, spec.model, spec.grid
    local INNER, NUMBER = grid.inner, look.instrument and 26 or 0
    local ROW, HEADER, HERO = spec.row_height, spec.row_heights.header, spec.row_heights.hero
    local serial = 0

    local function centred(node) return kit.centred(32, 32, node) end
    -- A picture too big to decode for a row's corner.
    local function small_picture(path)
      local ok, stat = pcall(morf.fs.stat, path)
      return ok and type(stat) == "table" and (stat.size or math.huge) < THUMBNAIL_LIMIT
    end
    local function row_icon(row)
      if row.glyph then return centred(kit.text { text = row.glyph, font_size = 24 }) end
      local paint = row.swatch or (row.kind == "scheme" and row.color)
      if paint then
        local ok, color = pcall(morf.color, paint)
        return centred(kit.shape { width = 26, height = 26, shape = "cookie9", color = ok and color or paint })
      end
      if row.kind == "scheme" then return centred(kit.icon("wallpaper", 26, function() return C.onSurfaceVariant end)) end
      if row.kind == "calc" then return centred(kit.icon("function", 28, function() return C.onSurface end)) end
      if row.image and small_picture(row.image) then
        return ui.Image { width = 32, height = 32, source = row.image, source_width = 64, fill_mode = "preserve_aspect_crop" }
      end
      if row.image then return centred(kit.icon("image", 26, function() return C.onSurfaceVariant end)) end
      if row.kind == "action" or row.kind == "variant" or row.material then
        return centred(kit.icon(row.material or row.icon, 26, function() return C.onSurfaceVariant end))
      end
      local hit = M.icon(row.icon)
      if hit and hit.name then
        return ui.Icon { width = 32, height = 32, name = hit.name, source_width = 64, source_height = 64 }
      elseif hit and hit.path then
        return ui.Image { width = 32, height = 32, source = hit.path, fill_mode = "preserve_aspect_fit" }
      end
      return centred(kit.icon("apps", 26, function() return C.onSurfaceVariant end))
    end
    local function looks(row)
      return table.concat({ tostring(row.glyph), tostring(row.swatch), tostring(row.kind), tostring(row.color),
        tostring(row.image), tostring(row.material), tostring(row.icon) }, "|")
    end

    local function header(entry, s)
      return ui.Item { id = "launcher-header-" .. entry.key, width = INNER, height = HEADER,
        enter = s.new and { opacity = 0, duration = theme.duration.small } or nil,
        kit.heading {
          id = "launcher-section-" .. entry.key, scope = "launcher", level = "section", viewport = spec.viewport,
          anchors = { left = true, left_margin = 12, bottom = true, bottom_margin = 4 }, width = INNER - 24,
          elide = "right", text = entry.name, font_size = theme.size.smaller, font_weight = 600,
          color = kit.ink("lo"), ink = kit.ink("accent") } }
    end

    --- The question and its answer, the answer in large type: what an
    --- arithmetic, a conversion or `>calc` comes back with.
    local function hero(entry, s)
      local function row() return M.row_of(s.entry()) or s.entry() end
      local function said()
        local r = row()
        if r.kind == "calc" and not r.failed and r.result then
          return tostring(r.result), (tostring(r.name):gsub("%s*=%s*[^=]*$", ""))
        end
        return tostring(r.name or ""), tostring(r.question or (r.kind ~= "calc" and r.description) or "")
      end
      local function answer() return (said()) end
      local function question() return select(2, said()) end
      return kit.action { id = "launcher-row-" .. entry.key, width = INNER, height = HERO, cursor = "pointer",
        enter = s.new and { opacity = 0, scale = 0.97, duration = theme.duration.small, easing = theme.ease.standard_decel } or nil,
        on_clicked = function() M.activate(row()) end,
        kit.card { anchors = { fill = true, top_margin = 4, bottom_margin = 4 }, radius = kit.round(16),
          color = function() return C.surfaceContainerHigh end,
          ui.Column { anchors = { left = true, left_margin = 16, vertical_center = true }, gap = 2,
            kit.text { text = question, font_size = theme.size.small, width = INNER - 160, elide = "middle",
              color = function() return C.onSurfaceVariant end, visible = function() return question() ~= "" end },
            ui.Row { gap = 8, align = "center",
              kit.text { text = "=", font_size = 28, visible = function() return question() ~= "" end,
                color = function() return C.primary end },
              kit.text { id = "launcher-answer", text = answer, width = INNER - 190, elide = "middle",
                font_size = function() return row().failed and theme.size.larger or 30 end, font_weight = 700,
                color = function() return row().failed and C.onSurfaceVariant or C.onSurface end } } } } }
    end

    local function tiles(entry, s)
      local node, update = require("themes").view("launcher_grid").row(M, entry, grid.columns,
        { index_of = function() return s.at() end, cell = grid.cell, carrier = grid.carrier })
      local drawn = entry
      serial = serial + 1
      morf.effect("eva.launcher.tiles." .. serial, function()
        local now = s.entry()
        if now ~= drawn then drawn = now update(now) end
      end, { owner = node })
      return node
    end

    -- The chosen row's own hint: the key that lists its actions, while it has some.
    local function hints(selected, has_actions)
      return ui.Row {
        anchors = { right = true, right_margin = 12, vertical_center = true }, gap = 8, align = "center",
        opacity = function() return (selected() and has_actions()) and 1 or 0 end,
        behavior = { opacity = { duration = theme.duration.small } },
        kit.text { text = "Actions", font_size = theme.size.smaller, color = kit.ink("lo") },
        kit.keycap { text = function() return M.actions_key() end, height = 20 } }
    end
    -- The small word at a row's end, saying what kind of thing it is.
    local function tag(now, selected, has_actions)
      return kit.text {
        anchors = { right = true, right_margin = 12, vertical_center = true },
        text = function() return tostring(now().tag or "") end, font_size = theme.size.smaller,
        color = kit.ink("lo"), visible = function() return (now().tag or "") ~= "" and not (selected() and has_actions()) end }
    end

    local function plain(entry, s)
      local function now() return M.row_of(s.entry()) or s.entry() end
      local selected = s.current
      local function has_actions() return M.has_actions(now()) and M.acting:get() == "" end
      -- What is left for the words once the row's end has what it shows.
      local function text_width()
        local hint = M.actions_key() == "Tab" and 120 or 144
        local trailing = (selected() and has_actions()) and hint or ((now().tag or "") ~= "" and 76 or 0)
        return INNER - 70 - NUMBER - trailing
      end
      local icon, shown = row_icon(now()), looks(now())
      local icon_box = ui.Item { width = 32, height = 32, icon }
      serial = serial + 1
      morf.effect("eva.launcher.icon." .. serial, function()
        local row = now()
        if looks(row) == shown then return end
        shown = looks(row)
        ui.destroy(icon, true)
        icon = row_icon(row)
        ui.reparent(icon, icon_box)
      end, { owner = icon_box })
      return kit.action {
        id = "launcher-row-" .. entry.key, enter = s.new and kit.enter(s.index) or nil,
        width = INNER, height = ROW, cursor = "pointer",
        on_entered = function() M.selected:set(s.at()) end,
        on_clicked = function() M.activate(now()) end,
        on_long_pressed = function() M.act_on(s.entry().key) end,
        ui.MouseArea { anchors = { fill = true }, accepted_buttons = "right",
          on_clicked = function() M.act_on(s.entry().key) end },
        ui.Row {
          anchors = { left = true, left_margin = 8, vertical_center = true }, gap = 12, align = "center",
          kit.text {
            width = NUMBER - 12, horizontal_alignment = "right", font_size = theme.size.smaller, font_weight = 600,
            visible = look.instrument,
            text = function()
              local n, entries = 0, M.results:get()
              for j = 1, s.at() do if entries[j] and entries[j].kind ~= "header" then n = n + 1 end end
              return ("%02d"):format(n)
            end,
            color = function() return selected() and C.primary or C.onSurfaceVariant end,
          },
          icon_box,
          ui.Column { gap = 1,
            kit.text { id = "launcher-name", text = function() return tostring(now().name or "") end,
              spans = function() return s.entry().spans end,
              font_size = theme.size.normal, font_weight = 500, elide = "right", width = text_width,
              color = function() return C.onSurface end },
            kit.text { text = function() return tostring(now().description or "") end, font_size = theme.size.smaller,
              visible = function() return (now().description or "") ~= "" end, elide = "right", width = text_width,
              color = function() return C.onSurfaceVariant end } } },
        kit.icon("check", 20, function() return C.primary end, {
          anchors = { right = true, right_margin = 16, vertical_center = true },
          visible = function() return now().current and true or false end }),
        tag(now, selected, has_actions),
        hints(selected, has_actions),
      }
    end

    return function(_, entry, s)
      if entry.kind == "header" then return header(entry, s) end
      if entry.kind == "hero" then return hero(entry, s) end
      if entry.kind == "tiles" then return tiles(entry, s) end
      return plain(entry, s)
    end
  end)
end
