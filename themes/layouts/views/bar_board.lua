-- The Bar page's board: the bar's modules by zone, on the board the quick
-- settings' tiles use (themes/layouts/board.lua). Arranging a tile here moves its
-- module on the bar behind the page.
local theme = require("theme")
local shared = require("themes.layouts.board")
local S = theme.space

local V = {}
local TILE_H = 52
local TITLES = { start = "Start", centre = "Centre", ["end"] = "End" }

--- The card of modules, `w` wide. Returns `{ node, height }`.
function V.build(model, w)
  local board = model.board

  local function face(m, tile)
    local id, name = m.id, m.name or m.id
    -- A module's tile, never lit: a press adds a spare one back.
    local area, _, ctl
    area, _, ctl = require("lib.kit.widgets").quick_tile {
      id = "bar-board-toggle-" .. id, accessible_name = name, anchors = { fill = true }, height = TILE_H,
      icon = m.icon, icon_size = 20, icon_x = S.m, small = tile.small, half = tile.half,
      title = name, heading = false, lines = 2, label_x = S.xl + S.m, title_width = tile.slot - S.xxl - S.xl - S.m,
      active = false, enabled = function() return not tile.armed() end,
      on_toggled = function()
        ctl.configure("active", false)
        if tile.editing() then board.add(id) end
      end,
      on_long_pressed = tile.hold,
    }
    area.enabled = function() return not tile.armed() end
    return area
  end

  return shared.build { board = board, items = model.items, width = w, height = TILE_H, face = face,
    prefix = "bar-board", card_id = "bar-board", key = "bar.board", titles = TITLES, lift = true,
    note = function(has_spare) return has_spare and "Tap to add, then drag along the bar" or "Every module is on the bar" end }
end

return V
