-- Pixel's desktop motion (skins/eva-pixel/motion.lua): a drawer stands in
-- its place at once and dissolves in and out there, still follows a finger,
-- lands whole when stopped, and its corners follow the corner setting.
--
--     evaa test --no-dbus tests/pixel_motion_spec.lua
local test = morf.test

local HOST = [[
  require("init")
  local panel = require("dashboard").drawer.panel
  morf.ipc.panel = function()
    return { y = panel.translate_y, visible = panel.visible, masked = type(panel.mask) == "userdata", open = require("dashboard").drawer.open:get() }
  end
  morf.ipc.round = function(r) return require("kit").round(r) end
]]
local serial = 0
local function load(appearance)
  serial = serial + 1
  local path = morf.env("XDG_CACHE_HOME") .. "/pixel-motion-" .. serial .. ".json"
  morf.fs.write(path, morf.json.encode(appearance or {}))
  test.load("../shell/init.lua", { source = HOST, size = { 1600, 1000 }, env = { EVA_STYLE = "pixel", EVA_DRY_RUN = "1",
    EVA_APPEARANCE = path, EVA_SETTINGS = morf.env("XDG_CACHE_HOME") .. "/pixel-motion-settings-" .. serial .. ".json" } })
  test.settle(1200)
end

test.it("dissolves a drawer in where it stands, and out again", function()
  load()
  test.ipc("dashboard", "open")
  test.advance(120)
  local coming = test.ipc("panel")
  test.eq({ coming.visible, coming.masked }, { true, true })
  test.near(coming.y, 0, 0.5, "it slid in")
  test.settle(1200)
  local there = test.ipc("panel")
  test.eq({ there.visible, there.masked, there.open }, { true, false, true })
  test.ipc("dashboard", "close")
  test.advance(100)
  local going = test.ipc("panel")
  test.eq({ going.visible, going.masked }, { true, true })
  test.near(going.y, 0, 0.5, "it slid out")
  test.settle(1200)
  test.eq(test.ipc("panel").visible, false)
  test.eq(#test.logs("error"), 0)
  test.eq(#test.logs("warn"), 0)
end)

test.it("stands at once under Reduce motion", function()
  load { reduce_motion = true }
  test.ipc("dashboard", "open")
  test.advance(80)
  local s = test.ipc("panel")
  test.eq({ s.visible, s.masked }, { true, false })
end)

test.it("cuts its corners by the corner setting", function()
  for setting, want in pairs { [0] = 0, [1] = 6, [2] = 12 } do
    load { corners = setting }
    test.eq(test.ipc("round", 16), want, "at " .. setting)
  end
end)
