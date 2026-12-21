-- morf's drop-down (lib.kit.composites) at work in each eva theme, its list
-- on a popup surface: it opens and chooses by the pointer and by the
-- keys, hands what was chosen to its callback, closes on Escape and gives
-- focus back to what opened it.
--
--     morf test --no-dbus tests/composites_inputs_spec.lua

local test = morf.test

local SOURCE = [[
  local ui = require("morf.ui")
  local kit = require("kit")
  local composites = require("lib.kit.composites")
  morf.surface.height = 900
  local log = {}
  local function note(s) log[#log + 1] = s end
  local handles, nodes = {}, {}

  nodes.combo, handles.combo = composites.drop_down { id = "combo", x = 20, y = 20, width = 220,
    items = { "Small", "Medium", "Large" }, selected = 1,
    on_selected_changed = function(i, item) note("combo:" .. i .. ":" .. item) end }
  local root = ui.Item { width = 1500, height = 900 }
  for _, node in pairs(nodes) do ui.reparent(node, root) end

  morf.ipc.log = function() local s = table.concat(log, ","); log = {}; return s end
  morf.ipc.open = function(name) return handles[name].is_open() end
  morf.ipc.focus = function(name) morf.focus.set(nodes[name], true) end
]]

local function load(style)
  test.load("../shell/init.lua", { size = { 1500, 900 }, env = { EVA_STYLE = style }, source = SOURCE })
  test.settle(400)
end

local function focused()
  for _, node in ipairs(test.nodes()) do if node.focused then return node.id end end
end

-- How far down the screen a node is: its surface's place and its own.
local function screen_y(node)
  for _, s in ipairs(test.surfaces()) do if s.label == node.surface then return (s.y or 0) + node.y end end
  return node.y
end

for _, style in ipairs { "material", "tsugumori" } do
  test.it(style .. ": a drop-down opens and picks by the pointer and by the keys", function()
    load(style)
    test.click("combo") test.settle(60)
    test.truthy(test.ipc("open", "combo"), "a press did not open it")
    local field, item = test.get("combo"), test.get("combo-item-1")
    test.truthy(screen_y(item) >= screen_y(field) + field.height, "the list is not under its field")
    -- The list's popup surface keeps the keyboard while it plays its close.
    test.click("combo-item-3") test.settle(600)
    test.eq(test.ipc("log"), "combo:3:Large")
    test.falsy(test.ipc("open", "combo"))
    test.truthy(test.find { text = "Large", visible = true })
    -- The keys: Space opens on the current item, Up moves, Return picks.
    test.ipc("focus", "combo") test.settle(30)
    test.key("space") test.settle(60)
    test.truthy(test.ipc("open", "combo"))
    test.eq(focused(), "combo-list")
    test.key("Up") test.key("Return") test.settle(600)
    test.eq(test.ipc("log"), "combo:2:Medium")
    test.falsy(test.ipc("open", "combo"))
    test.eq(focused(), "combo")
    -- Alt+Down opens; Escape closes and leaves the current item.
    test.key("Down", "alt") test.settle(60)
    test.truthy(test.ipc("open", "combo"))
    test.key("Down") test.key("Escape") test.settle(600)
    test.falsy(test.ipc("open", "combo"))
    test.eq(test.ipc("log"), "")
    test.eq(focused(), "combo")
    test.eq(#test.logs("error"), 0)
  end)


end
