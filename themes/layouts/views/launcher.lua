-- The launcher's view: a panel floating in the middle of the screen, built
-- on morf's launcher (its field, its rows, its highlight, its keys), which
-- the dress draws.
--
-- A caption names what is being searched and counts what was found; the
-- search sits under it and stays there; the results stack below, and the
-- panel grows and shrinks with them. Over the grid, chips sit under the
-- field and an alphabet down its side; the wallpapers are a carousel in the
-- list's place, and quick look a pane beside it or over it. What the
-- prefixes do is a legend outside the panel, beside it. Searching, choosing
-- and running belong to the controller.
local morf = require("morf")
local ui = require("morf.ui")
local unicase = require("lib.util.unicase")
local theme = require("theme")
local kit = require("kit")
local gesture = require("lib.kit.gesture")
local C = theme.color
local S = theme.space
local V = {}

-- The prefixes the legend lists, most useful first.
local CHIPS = {
  { "=", "Calc" }, { "/", "Files" }, { "?", "Web" }, { "@", "Win" }, { "!", "Sys" }, { ":", "Emoji" },
  { ";", "Clip" }, { ">", "More" },
}

function V.build(M)
  local responsive = require("responsive")
  local grid_view = require("themes").view("launcher_grid")
  local preview_view = require("themes").view("launcher_preview")
  local WIDTH, WIDE = responsive.fit(620, 8), 1180
  local PAD = 12
  local SEARCH = 50
  local HEAD = 30
  local INSTRUMENT = theme.appearance.id == "tsugumori"
  local ROW, ROW_GAP = 48, 2
  local HEADER = 28
  local HERO = 92
  local EMPTY = 96
  local CAROUSEL = 196
  local SLOT, SLOT_ON = 224, 280
  local INNER = WIDTH - 2 * PAD
  local PANE, PANE_H = 340, 372
  -- The grid: as wide as the desk lets it, up to this.
  local GRID_MAX = 960
  local ALPHABET = theme.space.xl
  local GRID_ROOM = responsive.fit(GRID_MAX, 8) - 2 * PAD - ALPHABET
  local COLUMNS, CELL = require("tile_grid").icons(GRID_ROOM)
  local TILES = COLUMNS * CELL
  local GRID_W_FIT = TILES + 2 * PAD + ALPHABET
  M.columns:set(COLUMNS)

  local function wide() return M.mode:get() == "wallpapers" end
  local function gridded() return M.mode:get() == "grid" end
  local function wide_width()
    local _, _, desk_w = require("bar").desk()
    return math.max(WIDTH, math.min(WIDE, (desk_w or WIDE) - 80))
  end
  local function pane_room() return responsive.desk_width() >= WIDTH + PANE + 80 end
  local function previewing() return M.previewed() ~= nil end
  local function pane_beside() return previewing() and pane_room() end
  local function pane_over() return previewing() and not pane_room() end
  local function width()
    if wide() then return wide_width() end
    if gridded() then return GRID_W_FIT end
    return pane_beside() and WIDTH + PANE or WIDTH
  end
  local function chips_height() return gridded() and grid_view.CHIPS_H or 0 end

  -- How tall the rows are together, as the launcher lays them out.
  local rows_height = morf.signal("eva.launcher.rows_height", 0)
  local function list_height()
    if M.count:get() <= 0 then return EMPTY end
    return rows_height:get()
  end

  local SHEET_TOP = theme.space.xl
  local function top_margin()
    if responsive.sheets() then return SHEET_TOP end
    local _, _, _, h = require("bar").desk()
    return math.floor(h * 0.16)
  end
  -- As much of the list as the output has room for; the rest scrolls.
  local function open_height()
    local _, _, _, desk_h = require("bar").desk()
    desk_h = desk_h or 1080
    local tall = gridded() or responsive.sheets()
    local room = (tall and (desk_h - 2 * top_margin()) or math.floor(desk_h * 0.66)) - HEAD - SEARCH - 3 * PAD - chips_height()
    if gridded() then return math.max(ROW, room) end
    if pane_over() then return math.max(ROW, room) end
    if pane_beside() then return math.max(ROW, math.min(room, math.max(PANE_H, list_height()))) end
    return math.max(ROW, math.min(list_height(), room))
  end
  -- Shut, it keeps the height it had, so it leaves whole; before it has
  -- opened, the height it would open at.
  local shut_height
  local function view_height()
    if not M.opened:get() then return shut_height or open_height() end
    shut_height = open_height()
    return shut_height
  end
  local function body_height() return wide() and CAROUSEL or view_height() end
  local TOP = PAD + HEAD + SEARCH + PAD
  local function body_top() return TOP + chips_height() end
  local function height() return body_top() + body_height() + PAD end

  -- The search field once there is one, the launcher's state and handle,
  -- and the focus asked for till then.
  local field, t, ctl
  local focused = false

  -- The panel itself, built when the launcher first opens or, before that,
  -- while the shell is idle.
  local function build()
    local carrier = grid_view.carrier(M, TILES)
    carrier.target.x, carrier.target.y = PAD, body_top

    -- -------------------------------------------------------------- carousel --

    local MAX_SLOTS = 64
    -- The slots are a window on the wallpapers that follows the chosen one,
    -- so a folder of more than MAX_SLOTS still reaches its last picture.
    local function offset()
      local count = M.wall_count:get()
      return math.max(0, math.min(M.selected:get() - MAX_SLOTS // 2, count - MAX_SLOTS))
    end
    local function carousel()
      local slots = {}
      local motion = { duration = theme.duration.normal, easing = theme.ease.emphasized_decel }
      for i = 1, MAX_SLOTS do
        local function index() return offset() + i end
        local function wall() return index() <= M.wall_count:get() and M.walls[index()] or nil end
        local function on() return M.selected:get() == index() end
        -- Only pictures near the chosen one are loaded.
        local function near() return math.abs(M.selected:get() - index()) <= 4 end
        slots[i] = kit.action {
          id = "launcher-wallpaper-" .. i,
          height = CAROUSEL, cursor = "pointer",
          width = function() return on() and SLOT_ON or SLOT end,
          visible = function() return wall() ~= nil end,
          behavior = { width = motion },
          on_clicked = function()
            if on() then
              local w = wall()
              if w then M.activate(w) end
            else
              M.selected:set(index())
            end
          end,
          ui.Column {
            anchors = { horizontal_center = true }, gap = 8, align = "center",
            y = function() return on() and 8 or 26 end,
            behavior = { y = motion },
            kit.surface {
              radius = kit.round(14), clip = true,
              width = function() return on() and SLOT_ON - 16 or SLOT - 24 end,
              height = function() return on() and 152 or 122 end,
              behavior = { width = motion, height = motion },
              color = function() return C.surfaceContainerHigh end,
              ui.Image {
                anchors = { fill = true }, fill_mode = "preserve_aspect_crop",
                source = function()
                  local w = wall()
                  return (w and near()) and w.path or ""
                end,
              },
            },
            kit.text {
              text = function() local w = wall() return w and w.name or "" end,
              font_size = function() return on() and theme.size.normal or theme.size.small end,
              font_weight = 500, width = function() return on() and SLOT_ON - 16 or SLOT - 24 end,
              horizontal_alignment = "center", elide = "right",
              color = function() return on() and C.onSurface or C.onSurfaceVariant end,
            },
          },
        }
      end
      local strip = ui.Row {
        gap = 0,
        translate_x = function()
          local sel = math.max(1, M.selected:get() - offset())
          return (wide_width() - 2 * PAD) / 2 - ((sel - 1) * SLOT + SLOT_ON / 2)
        end,
        behavior = { translate_x = motion },
        table.unpack(slots),
      }
      return ui.Item {
        id = "launcher-wallpapers",
        x = PAD, y = TOP, width = function() return wide_width() - 2 * PAD end, height = CAROUSEL, clip = true,
        visible = wide,
        strip,
        kit.text {
          anchors = { center_in = true },
          text = function() return wide() and ("No wallpapers in " .. M.wallpaper_folder()) or "" end,
          font_size = theme.size.larger, color = function() return C.onSurfaceVariant end,
          visible = function() return M.wall_count:get() == 0 end,
        },
      }
    end

    -- ----------------------------------------------------------------- header --

    local function caption(id, caption_width)
      return kit.caption {
        id = id,
        x = 4, y = 8, width = caption_width,
        text = function() return INSTRUMENT and unicase.upper((M.mode_name()) .. " //") or (M.mode_name()) end,
        note = function()
          local n = 0
          for _, entry in ipairs(M.results:get()) do
            if entry.cells then n = n + #entry.cells
            elseif entry.kind ~= "header" then n = n + 1 end
          end
          if wide() then n = M.wall_count:get() end
          return INSTRUMENT and ("%02d MATCHES"):format(n) or (n == 1 and "1 result" or n .. " results")
        end,
      }
    end
    local header_row = caption("launcher-caption", INNER - 8)
    header_row.visible = function() return not gridded() end
    local grid_caption = caption("launcher-grid-caption", GRID_W_FIT - 2 * PAD - 8)
    grid_caption.visible = gridded

    local chips = grid_view.chips(M, TILES)
    chips.visible = gridded

    -- ---------------------------------------------------------------- results --

    -- A flick coasts on, slowing, until a finger comes down.
    local coasting
    local function stop_coasting()
      if coasting then coasting:cancel() coasting = nil end
    end
    local function coast(speed)
      stop_coasting()
      local FRAME = 16
      coasting = morf.time.timer(FRAME, function()
        speed = speed * 0.94
        ctl.scroll_to(t.scroll_y - speed * FRAME / 1000)
        if math.abs(speed) < 40 then stop_coasting() end
      end, true)
    end

    local function list_shown() return not wide() and not pane_over() end
    local pan_from, pan_pages, pages = 0, false, nil
    local launcher
    launcher, field, t, ctl = require("lib.kit.widgets").launcher {
      id = "launcher", look = "eva", model = M, anchors = { fill = true }, focus_policy = "none",
      results = function() return M.results:get() end,
      current = function() return wide() and 0 or M.selected:get() end,
      on_current_changed = M.select, wrap = false, page = 5,
      query = M.query:get(), on_query_changed = M.typed,
      step = M.step, on_key = M.key, on_key_released = M.release,
      padding = PAD, spacing = PAD, field_height = SEARCH, field_inset = 56, field_inset_end = 48,
      caption_height = HEAD - PAD, caption = ui.Item { header_row, grid_caption },
      filters_height = function() return gridded() and grid_view.CHIPS_H - PAD or 0 end, filters = chips,
      row_height = ROW, row_spacing = ROW_GAP, row_heights = { header = HEADER, hero = HERO, tiles = grid_view.CELL_H },
      skip_kinds = { "header" }, list_height = view_height,
      placeholder = "Search everything…",
      input = {
        id = "launcher-search", tab_navigation = false, font_family = theme.font, font_size = theme.size.larger,
        color = function() return C.onSurface end,
        placeholder_color = function() return C.onSurfaceVariant end,
        caret_color = function() return C.primary end,
        selection_color = function() return C.primary:alpha(0.35) end,
      },
      list = {
        id = "launcher-results", visible = list_shown,
        on_panned = function(phase, dx, dy, vx, vy, x, y)
          if phase == "begin" then
            if carrier.held() then return false end
            -- Sideways the grid turns to the next category, if there is one;
            -- past the last, or down from the top, the launcher shuts.
            if math.abs(dy) < math.abs(dx) then
              pan_pages = gridded() and pages.on_panned(phase, dx, dy, vx, vy, x, y) ~= false
              return pan_pages
            end
            if dy > 0 and t.scroll_y <= 0 then return false end
            stop_coasting()
            pan_from = t.scroll_y
            return true
          elseif pan_pages then
            pages.on_panned(phase, dx, dy, vx, vy, x, y)
            if phase ~= "update" then pan_pages = false end
          elseif phase == "update" then
            -- Past the end the list runs on elastically.
            local room = math.max(0, t.content_height - t.list_height)
            ctl.scroll_to(gesture.between(pan_from - dy, 0, room, S.xxl * 3), true)
          else
            ctl.scroll_to(t.scroll_y)
            coast(vy or 0)
          end
        end,
      },
      -- What the dress draws the rows with.
      grid = { columns = COLUMNS, cell = CELL, tiles = TILES, inner = INNER, carrier = carrier },
      list_shown = list_shown, viewport = function() return ctl.view end,
    }
    require("themes.kit.text_touch").attach(field)
    ui.reparent(ui.MouseArea { anchors = { fill = true }, z = -1,
      on_wheel = function(_, _, _, pixel_y)
        stop_coasting()
        ctl.scroll_to(t.scroll_y + (pixel_y or 0))
      end }, ctl.view)
    morf.effect("eva.launcher.rows_height", function() rows_height:set(t.content_height) end, { owner = launcher })

    -- Each opening brings the rows in sight in again, top first, once the
    -- drawer has revealed them (`theme.motion.rows`); shutting lands them.
    local revealed = require("presentation").active("launcher.revealed")
    local was_revealed, entering = false, {}
    morf.effect("eva.launcher.rows.reveal", function()
      local now = revealed()
      if now == was_revealed then return end
      was_revealed = now
      for _, handle in ipairs(entering) do handle:finish() end
      entering = {}
      if not now or wide() or not theme.motion.rows then return end
      local bottom, nodes = view_height(), {}
      for _, row in ipairs(ctl.rows()) do
        if row.face and row.y + row.height > 0 and row.y < bottom then nodes[#nodes + 1] = row.face end
      end
      entering = theme.motion.rows(nodes)
    end, { owner = launcher })

    local function neighbour(way)
      local chips = M.chips()
      for i, chip in ipairs(chips) do
        if chip.key == M.category:get() then
          local next_chip = chips[i + (way == "left" and 1 or -1)]
          return next_chip and next_chip.key
        end
      end
    end
    pages = require("themes.kit.swipe").new(ctl.view, { routed = true, axes = { x = true },
      ways = function() return { left = neighbour("left") ~= nil, right = neighbour("right") ~= nil } end,
      on_dismiss = function(way)
        M.choose_category(neighbour(way))
        pages.arrive(way)
      end,
    })

    -- The row and column of the grid at a point of the surface: the tile's
    -- entry index and its place in the row.
    local function grid_cell(x, y)
      local inside = y - (ctl.view.layout_y or 0)
      local column = math.floor((x - (ctl.view.layout_x or 0)) / CELL) + 1
      for _, row in ipairs(ctl.rows()) do
        if inside >= row.y and inside < row.y + row.height then
          local entry = M.results:get()[row.index]
          local tile = entry and entry.cells and entry.cells[column]
          if tile then return row.index, column, tile end
          return nil
        end
      end
    end
    function carrier.under(x, y)
      local _, _, tile = grid_cell(x, y)
      return tile and tile.key
    end
    function carrier.hover(x, y)
      local at, column = grid_cell(x, y)
      if at then
        M.selected:set(at)
        M.cell:set(column)
      end
    end

    --- Goes to the first app of the grid whose name starts at `letter` or later.
    local function jump_to(letter)
      for i, entry in ipairs(M.results:get()) do
        for j, tile in ipairs(entry.cells or {}) do
          if tile.kind == "app" and unicase.upper(unicase.fold(unicase.first(tile.name))) >= letter then
            M.selected:set(i)
            M.cell:set(j)
            return
          end
        end
      end
    end
    local alphabet = grid_view.alphabet(M, view_height, jump_to)
    alphabet.x = PAD + TILES
    alphabet.y = body_top
    alphabet.visible = function() return gridded() and M.folder:get() == "" and M.category:get() == "" end

    -- Quick look: beside the list where there is room, over it where not,
    -- coming and going as the theme brings a dialog in place.
    local function pane_width() return pane_room() and PANE - PAD or INNER end
    local pane = preview_view.build(M, pane_width, view_height)
    pane.x = function() return pane_room() and WIDTH or PAD end
    pane.y = TOP
    theme.motion.appear(pane, previewing, { id = "launcher-preview" })

    -- ----------------------------------------------------------------- legend --

    -- What the prefixes do, beside the panel: a strip of its own, read, not
    -- pressed (a press out there shuts the panel), and only after a wait.
    local prefixes = {}
    for i, spec in ipairs(CHIPS) do
      prefixes[i] = ui.Row {
        gap = 8, align = "center", height = 22,
        kit.text { text = spec[1], font_size = theme.size.small, font_weight = 700, width = 10,
          horizontal_alignment = "center", color = function() return C.primary end },
        kit.text { text = INSTRUMENT and unicase.upper(spec[2]) or spec[2], font_size = theme.size.smaller,
          color = kit.ink("lo") },
      }
    end
    local LEGEND_W = 96
    -- Shown only to someone who opened the launcher and then waited: five
    -- seconds untouched brings it; a key typed first keeps it away until the
    -- next opening.
    local LEGEND_DELAY = 5000
    local legend_due = morf.signal("eva.launcher.legend", false)
    local legend_timer, typed = nil, false
    local function stop_legend_timer()
      if legend_timer then legend_timer:cancel() legend_timer = nil end
    end
    morf.effect("eva.launcher.legend.open", function()
      local open = M.opened:get()
      stop_legend_timer()
      typed = false
      legend_due:set(false)
      if open then
        legend_timer = morf.time.timer(LEGEND_DELAY, function()
          legend_timer = nil
          if not typed and M.query:get() == "" then legend_due:set(true) end
        end, false)
      end
    end)
    morf.effect("eva.launcher.legend.typed", function()
      if M.query:get() ~= "" and M.opened:get() then
        typed = true
        stop_legend_timer()
        legend_due:set(false)
      end
    end)
    local legend = ui.Item {
      id = "launcher-legend",
      x = function() return width() + 10 end, y = 0, width = LEGEND_W, height = #CHIPS * 22 + 20,
      opacity = function()
        -- And only where there is room beside the panel for it.
        local room = (require("responsive").desk_width() - width()) / 2 >= LEGEND_W + 16
        return (room and legend_due:get() and M.opened:get() and not wide() and not gridded()
          and M.acting:get() == "") and 1 or 0
      end,
      behavior = { opacity = { duration = theme.duration.normal } },
      require("lib.kit.draw").surface {
        anchors = { fill = true }, radius = INSTRUMENT and 0 or 14,
        fill = function() return C.surface:alpha(0.92) end,
        border = { width = 1, color = kit.stroke("quiet") },
      },
      kit.decor("corners", { length = 7 }) or ui.Item {},
      ui.Column {
        anchors = { left = true, left_margin = 12, top = true, top_margin = 8 }, gap = 0,
        table.unpack(prefixes),
      },
    }

    -- The wallpapers' strip is built the first time the launcher shows them.
    local walls = morf.signal("eva.launcher.walls.built", wide())
    morf.effect("eva.launcher.walls.build", function()
      if wide() and not walls:get() then walls:set(true) end
    end)
    local content = ui.Item {
      anchors = { fill = true },
      -- Pulled down, or back toward the side it came from, it follows the
      -- finger and shuts.
      on_panned = function(phase, ...)
        if phase == "begin" and carrier.held() then return false end
        return M.swipe.on_panned(phase, ...)
      end,
      launcher,
      alphabet,
      pane,
      carrier.node,
      ui.Loader {
        anchors = { fill = true }, keep = true,
        active = function() return walls:get() end,
        source = function() return ui.Item { anchors = { fill = true }, carousel() } end,
      },
      legend,
      preview_view.large(M, width, height),
    }
    field.cursor_position = #field.text
    field.focus = focused
    return content
  end

  return {
    content = build, width = width, height = height, pane_room = pane_room,
    set_query = function(text, select_it)
      if field then
        field.text = text
        field.cursor_position = #text
        if select_it then field:select_all() end
      end
    end,
    focus = function(on)
      focused = on
      if field then field.focus = on end
    end,
    --- Walks the list `delta` rows, past its headings.
    walk = function(delta)
      if not ctl then return end
      for _ = 1, math.abs(delta) do ctl.send("walk", delta > 0 and 1 or -1) end
    end,
    props = responsive.sheets() and {
      anchors = { top = true, horizontal_center = true, top_margin = top_margin() },
      behavior = { width = theme.spring.spatial, height = theme.spring.spatial },
    } or {
      -- On a desk it keeps clear of the side panels (shell/panel_room.lua),
      -- asked again as it opens, and opens and shuts where it stands.
      anchors = { top = true, top_margin = top_margin() },
      x = function()
        M.opened:get()
        return (require("panel_room").span(width()))
      end,
      behavior = { x = theme.spring.spatial, width = theme.spring.spatial, height = theme.spring.spatial },
    },
  }
end
return V
