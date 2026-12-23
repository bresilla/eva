-- The quick settings' tiles: each a QuickTile (morf's archetype, drawn by the
-- theme's dress), on the board shared with the bar (themes/layouts/board.lua),
-- which places, moves and arranges them.
local theme = require("theme")
local widgets = require("lib.kit.widgets")
local shared = require("themes.layouts.board")
local S = theme.space

local V = {}
local TILE_H = 60
V.badge = shared.badge

--- The card of tiles, `w` wide. `ctx.viewport` is the scroll its titles read
--- in against. Returns `{ node, height }`.
function V.build(model, w, ctx)
  local board = model.tiles

  -- A tile's page opens in its panel, growing out of the tile while it is on
  -- show: each tile with a page says where it stands.
  local function grow(key) return model.reach(key) end

  local function face(t, tile)
    local id, name = t.id, t.name or t.id
    local box, small, armed, editing = tile.box, tile.small, tile.armed, tile.editing
    local function on() return t.on() == true end
    if t.detail and ctx.place then ctx.place(t.detail, box, tile.shown, TILE_H) end
    -- Title and status both reach the chevron's glyph, or stop short of its square.
    local boxed = theme.icon_box and not theme.open_chevron
    local MORE_W = boxed and 30 or S.TARGET
    local TEXT_W = tile.slot - S.xxl - S.l
      - (t.detail and (boxed and 8 + MORE_W + S.xs or S.xxl + S.xs) or S.l + S.xs)
    local node, _, ctl
    node, _, ctl = widgets.quick_tile {
      id = "utilities-toggle-" .. id, accessible_name = name, anchors = { fill = true }, height = TILE_H,
      icon = t.icon, fill = t.fill, glyph = t.glyph, glyph_id = "utilities-glyph-" .. id,
      title = name, title_id = "settings-tile-title-" .. id, scope = "settings.overview", viewport = ctx.viewport,
      title_width = TEXT_W, subtitle_width = t.detail and TEXT_W - S.xs or TEXT_W,
      subtitle = function()
        local s = t.status and t.status()
        if s and s ~= "" then return s end
        return on() and "On" or "Off"
      end,
      small = small, half = tile.half, detail_width = MORE_W + 8,
      active = on, enabled = function() return not armed() end,
      has_detail = function() return t.detail ~= nil and not small() and not editing() end,
      on_toggled = function()
        if editing() then board.add(id) else t.set(not on()) end
        ctl.configure("active", on())
      end,
      on_detail_toggled = function()
        ctl.configure("detail_open", false)
        grow(t.detail)
      end,
      -- A small tile has no chevron: a long press opens what it would. Any
      -- other long press starts arranging the board.
      on_long_pressed = function()
        if editing() then return end
        if t.detail and small() then grow(t.detail) else tile.hold() end
      end,
    }
    -- An armed tile takes no press: the board under it carries it.
    node.enabled = function() return not armed() end
    return node
  end

  return shared.build { board = board, items = model.TOGGLES, width = w, height = TILE_H, face = face,
    prefix = "utilities", card_id = "utilities-toggles", key = "quick",
    note = function(has_spare) return has_spare and "Tap to add" or "Every tile is shown" end }
end

return V
