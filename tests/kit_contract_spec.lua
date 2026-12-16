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
  local avatar = (w.avatar { id = "k-avatar", y = 90, size = 40, text = "Eva Desk", show_initials = true })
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
  morf.ipc.k_avatar = function()
    local stops = avatar.gradient.stops
    return (stops and stops[1] and stops[1].color or avatar.color):hex():sub(1, 7)
  end
  morf.ipc.k_radius = function() return avatar.radius end
  morf.ipc.k_round = function(r) return kit.round and kit.round(r) or r end
  morf.ipc.k_scheme = function(source, mode) require("palette").follow(source, nil, mode) end
  ui.Item { width = 300, height = 200, label,
    (w.separator { id = "k-separator", y = 50, width = 200 }),
    (w.progress_bar { id = "k-progress", y = 70, width = 200, fraction = 0.5 }),
    avatar }
]]

-- WCAG's contrast ratio between two `#rrggbb` colours.
local function luminance(hex)
  local function channel(at)
    local c = tonumber(hex:sub(at, at + 1), 16) / 255
    return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
  end
  return 0.2126 * channel(2) + 0.7152 * channel(4) + 0.0722 * channel(6)
end
local function contrast(a, b)
  local x, y = luminance(a), luminance(b)
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05)
end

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
      test.eq(test.ipc("k_hex", "success"), "#007242")
      test.eq(test.ipc("k_hex", "shade"), test.ipc("k_role", "surfaceDim"))
      test.eq(test.ipc("k_missing"), "")
    end)

    test.it("reads success and warning text at 4.5:1 on the window and view grounds", function()
      load()
      for _, scheme in ipairs { { "#2e7d32", "light" }, { "#6750a4", "light" }, { "#2e7d32", "dark" } } do
        test.ipc("k_scheme", scheme[1], scheme[2]) test.advance(600) test.settle(50)
        local grounds = { test.ipc("k_role", "surface"), test.ipc("k_role", "surfaceContainerLow"),
          test.ipc("k_hex", "view_bg") }
        for _, ink in ipairs { "success", "warning" } do
          for _, ground in ipairs(grounds) do
            local ratio = contrast(test.ipc("k_hex", ink), ground)
            test.truthy(ratio >= 4.5, ("%s on %s in %s: %.2f:1"):format(ink, ground, scheme[2], ratio))
          end
        end
      end
    end)

    test.it("draws an avatar on a container role of the scheme, in the theme's corners", function()
      load()
      local function on_container()
        local fill = test.ipc("k_avatar")
        for _, role in ipairs { "primaryContainer", "secondaryContainer", "tertiaryContainer" } do
          if fill == test.ipc("k_role", role) then return true end
        end
        return false
      end
      test.truthy(on_container(), "the avatar is not on a container role: " .. test.ipc("k_avatar"))
      test.ipc("k_scheme", "#6750a4", "light") test.advance(600) test.settle(50)
      test.truthy(on_container(), "the avatar stayed on the old scheme: " .. test.ipc("k_avatar"))
      test.eq(test.ipc("k_radius"), test.ipc("k_round", 20), "the avatar's corners are not the theme's")
    end)
  end)
end
