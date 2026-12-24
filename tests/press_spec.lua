-- How a press feels, sampled a frame at a time: Material pours the pressed
-- tone out of where the finger went down and drains it once let go;
-- Tsugumori washes and scans a press and pours nothing. In both a
-- switch's knob pours across its trough and a slider's grip swells.
local test = morf.test
local FRAME = 16

local HOST = [[
  local ui = require("morf.ui")
  local widgets = require("kit").widgets
  local value = morf.signal("press.value", .5)
  morf.surface.width, morf.surface.height = 720, 360
  ui.Item { width = 720, height = 360,
    widgets.push { id = "button", x = 20, y = 20, width = 180, height = 48, label = "Apply" },
    widgets.pill { id = "pill", x = 220, y = 20, width = 180, height = 40, label = "Pill" },
    widgets.tile { id = "tile", x = 20, y = 90, width = 220, height = 72, label = "Wi-Fi", icon = "wifi" },
    widgets.chip_assist { id = "chip", x = 260, y = 90, width = 120, height = 32, label = "Chip" },
    widgets.row_activation { id = "row", x = 20, y = 180, width = 300, height = 56, label = "Row" },
    widgets.switch { id = "switch", x = 420, y = 20 },
    widgets.slider { id = "slider", x = 420, y = 90, width = 260, height = 52, bar_height = 44,
      value = function() return value:get() end, on_moved = function(v) value:set(v) end },
  }
]]

local function load(style)
  test.load("../shell/init.lua", { source = HOST, size = { 720, 360 }, env = {
    EVA_STYLE = style, EVA_DRY_RUN = "1", EVA_WALLPAPER = "",
    EVA_APPEARANCE = morf.env("XDG_CACHE_HOME") .. "/press-appearance.json",
    EVA_SETTINGS = morf.env("XDG_CACHE_HOME") .. "/press-settings.json",
  } })
  test.advance(300)
end

-- The nodes drawn inside the node `id`, in tree order.
local function under(id)
  local nodes, by, out = test.nodes(), {}, {}
  for _, node in ipairs(nodes) do by[node.handle] = node end
  local root = test.get(id)
  for _, node in ipairs(nodes) do
    local parent = by[node.parent]
    while parent and parent.handle ~= root.handle do parent = by[parent.parent] end
    if parent then out[#out + 1] = node end
  end
  return out
end

-- A control's pour: the field a press pours into and the blob it pours
-- from, the field's first shape, a round one (as wide as it is tall).
local function pour(id)
  local nodes, field, disc = under(id .. "-background"), nil, nil
  for _, node in ipairs(nodes) do
    if node.element == "Sdf" then
      for _, shape in ipairs(nodes) do
        if shape.parent == node.handle and shape.element == "SdfShape" then
          if math.abs(shape.width - shape.height) < 0.01 then field, disc = node, shape end
          break
        end
      end
    end
  end
  return field, disc
end

local function aim(id)
  local box = test.get(id)
  return box, box.x + box.width * 0.25, box.y + box.height / 2
end

test.describe("material presses", function()
  for _, id in ipairs { "button", "pill", "tile", "chip", "row" } do
    test.it(id .. " pours the pressed tone out of the finger and drains it on release", function()
      load("material")
      local box, x, y = aim(id)
      test.move(x, y)
      test.press(x, y)
      test.advance(FRAME)
      local _, disc = pour(id)
      test.truthy(disc, "the press poured nothing")
      test.near(disc.x + disc.width / 2, x, 1, "the pour did not start under the finger")
      local widths = {}
      for i = 1, 12 do
        test.advance(FRAME)
        widths[i] = select(2, pour(id)).width
      end
      test.truthy(widths[12] > widths[1], "the pour did not spread")
      test.truthy(widths[12] >= box.width, "the pour did not cover the control")
      test.release(x, y)
      test.advance(FRAME * 3)
      local field = pour(id)
      test.truthy(field.opacity > 0 and field.opacity < 1, "the pour did not drain")
      test.advance(300)
      test.falsy(pour(id).visible, "the pour stayed")
      test.eq(#test.logs("error"), 0)
    end)
  end
end)

test.describe("tsugumori presses", function()
  for _, id in ipairs { "button", "tile", "chip", "row" } do
    test.it(id .. " answers a press with a wash and a scan, no strip at its edge", function()
      load("tsugumori")
      local box, x, y = aim(id)
      local function strip()
        for _, node in ipairs(under(id .. "-background")) do
          if node.element == "Rect" and node.width <= 4 and math.abs(node.height - box.height) < 0.01 and node.visible then
            return node
          end
        end
      end
      local function part(name)
        for _, node in ipairs(under(id)) do
          if type(node.id) == "string" and node.id:sub(-#name) == name then return node end
        end
      end
      test.move(x, y)
      test.advance(FRAME)
      test.falsy(strip(), "a hover drew a strip")
      test.press(x, y)
      test.advance(FRAME * 4)
      test.truthy(part("-wash").opacity > 0, "the press washed nothing")
      test.truthy(part("-scan").opacity > 0, "the press sent no scan")
      test.falsy(strip(), "the press drew a strip")
      test.falsy(pour(id), "tsugumori poured")
      test.release(x, y)
      test.advance(400)
      test.falsy(strip(), "a strip stayed")
      test.eq(#test.logs("error"), 0)
    end)
  end
end)

for _, style in ipairs { "material", "tsugumori" } do
  test.describe(style .. " moving parts", function()
    local thins = style == "tsugumori"
    test.it(thins and "the switch's knob thins as it pours across its trough"
      or "the switch's knob squashes as it crosses its trough and lands round", function()
      load(style)
      -- The knob: the skin's indicator, else the block in its trough.
      local function knob()
        local indicator = test.find("switch-indicator")
        if indicator then return indicator end
        for _, node in ipairs(under("switch-background")) do
          if node.element == "Item" then return node end
        end
      end
      local rest = knob()
      test.near(rest.width, rest.height, 0.01, "the knob is not round at rest")
      test.click("switch")
      local bent = 0
      for _ = 1, 15 do
        test.advance(FRAME)
        local moving = knob()
        bent = math.max(bent, math.abs(moving.width - moving.height))
      end
      if thins then test.truthy(bent > 4, "the knob did not thin as it travelled")
      else test.truthy(bent > 0.5, "the knob crossed without a squash") end
      test.advance(240)
      local done = knob()
      test.near(done.width, done.height, 0.05, "the knob did not settle back round")
      test.truthy(done.width >= rest.width - 0.05, "the knob shrank once on")
      test.truthy(done.x > rest.x + 15, "the knob did not cross")
    end)

    test.it("the slider's grip swells while held and settles back", function()
      load(style)
      local rest = test.get("slider-handle")
      local track = test.get("slider-track")
      local x, y = track.x + track.width / 2, track.y + track.height / 2
      test.press(x, y)
      test.advance(FRAME)
      local early = test.get("slider-handle").height
      test.advance(200)
      local held = test.get("slider-handle").height
      test.truthy(held > rest.height * 1.05, "the grip did not swell")
      test.truthy(early < held, "the grip jumped")
      test.release(x, y)
      test.advance(300)
      test.near(test.get("slider-handle").height, rest.height, 0.05)
    end)
  end)
end
