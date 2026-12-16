-- Each theme's kit against morf's kit contract (lib.kit.check): every
-- token, a skin for every archetype and display widget. The colour tokens
-- and the display widgets are the wallpaper scheme's, and follow a new one.
--
--     morf test --no-dbus tests/kit_contract_spec.lua
local test = morf.test

local HOST = [[
  local ui = require("morf.ui")
  local kit = require("kit")
  local theme = require("theme")
  local contract = require("lib.kit.contract")
  local w = require("lib.kit.widgets")
  local label = (w.label { id = "k-label", text = "Label", y = 10 })
  morf.ipc.k_problems = function() return table.concat(require("lib.kit.check").kit(kit), "; ") end
  morf.ipc.k_missing = function()
    local bad = {}
    for _, name in ipairs(contract.tokens.colors) do
      local ok, c = pcall(kit.tokens.colors[name])
      if not ok or c == nil or c.hex == nil then bad[#bad + 1] = name end
    end
    return table.concat(bad, " ")
  end
  morf.ipc.k_hex = function(name) return kit.tokens.colors[name]():hex():sub(1, 7) end
  morf.ipc.k_role = function(role) return theme.color[role]:hex():sub(1, 7) end
  morf.ipc.k_ink = function() return label.color:hex():sub(1, 7) end
  morf.ipc.k_scheme = function(source, mode) require("palette").follow(source, nil, mode) end
  ui.Item { width = 300, height = 200, label,
    (w.separator { id = "k-separator", y = 50, width = 200 }),
    (w.progress_bar { id = "k-progress", y = 70, width = 200, fraction = 0.5 }),
    (w.avatar { id = "k-avatar", y = 90, size = 40, text = "Eva Desk", show_initials = true }) }
]]

for _, style in ipairs { "material", "tsugumori" } do
  test.describe(style, function()
    local function load()
      test.load("../shell/init.lua", { source = HOST, size = { 300, 200 },
        env = { EVA_STYLE = style, EVA_DRY_RUN = "1", EVA_WALLPAPER = "", EVA_FONT_FILE = "" } })
      test.settle(50)
    end

    test.it("holds to the kit contract", function()
      load()
      test.eq(test.ipc("k_problems"), "")
      test.eq(test.ipc("k_missing"), "", "colour tokens with no colour")
    end)

    test.it("draws its display widgets in the scheme's colours", function()
      load()
      for _, id in ipairs { "k-label", "k-separator", "k-progress", "k-avatar" } do
        test.truthy(test.find(id), id .. " was not drawn")
      end
      test.eq(test.ipc("k_ink"), test.ipc("k_role", "onSurface"), "the label is not in the scheme's ink")
      test.eq(test.ipc("k_hex", "accent_bg"), test.ipc("k_role", "primary"))
    end)

    test.it("follows a new scheme, light status colours with a light one", function()
      load()
      local before = test.ipc("k_hex", "accent_bg")
      test.ipc("k_scheme", "#2e7d32", "light") test.advance(600) test.settle(50)
      test.truthy(test.ipc("k_hex", "accent_bg") ~= before, "the accent stayed")
      test.eq(test.ipc("k_hex", "accent_bg"), test.ipc("k_role", "primary"))
      test.eq(test.ipc("k_hex", "window_bg"), test.ipc("k_role", "surface"))
      test.eq(test.ipc("k_ink"), test.ipc("k_role", "onSurface"))
      test.eq(test.ipc("k_hex", "success"), "#1b8553")
      test.eq(test.ipc("k_hex", "shade"), test.ipc("k_role", "surfaceDim"))
      test.eq(test.ipc("k_missing"), "")
    end)
  end)
end
