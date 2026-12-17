-- The appearance eva shares with every morf process (themes/appearance.lua):
-- its keys written to morf's file, read from it where it states them, the
-- person's own file brought across once, and the greeter reading the
-- public file as morf's.
--
--     morf test --no-dbus tests/shared_appearance_spec.lua
local test = morf.test

local serial = 0
local function fresh(name)
  serial = serial + 1
  local dir = morf.env("XDG_CACHE_HOME") .. "/shared-appearance-" .. name .. "-" .. serial
  morf.fs.mkdir(dir, { parents = true })
  return dir
end
local function write(path, values) morf.fs.write(path, morf.json.encode(values), { parents = true }) end
local function read(path) return morf.json.decode(morf.fs.read(path)) end

local PROBE = [[
  local themes = require("themes")
  morf.ipc.get = function(key) return themes.preferences.get(key) end
  morf.ipc.theme = function() return themes.current.id end
  morf.ipc.mode = function(value) require("themes.color_mode").set(value) return true end
  morf.ipc.set = function(key, value) return require("config").set(key, value) end
  morf.ipc.list = function()
    local ids = {}
    for _, entry in ipairs(themes.list()) do ids[#ids + 1] = entry.id end
    return table.concat(ids, " ")
  end
  return require("morf.ui").Item { width = 10, height = 10 }
]]

local function load(role, env)
  env.EVA_SETTINGS = env.EVA_SETTINGS or "/nonexistent/eva.json"
  test.load("../" .. role .. "/init.lua", { source = PROBE, env = env })
end

test.it("writes eva's shared keys into morf's file", function()
  local dir = fresh("write")
  local own, shared = dir .. "/eva.json", dir .. "/morf.json"
  write(own, {})
  load("shell", { EVA_APPEARANCE = own, MORF_APPEARANCE = shared, EVA_SCALE_FILE = dir .. "/scale.json" })
  test.ipc("mode", "light")
  test.ipc("set", "appearance.density", "spacious")
  test.ipc("set", "appearance.motion", "calm")
  local saved = read(shared)
  test.eq(saved.scheme, "light")
  test.eq(saved.density, "roomy")
  test.eq(saved.motion, "calm")
  local public = read(dir .. "/scale.json")
  test.eq(public.scheme, "light")
  test.eq(public.mode, "light")
end)

test.it("reads morf's file where it states a field", function()
  local dir = fresh("read")
  write(dir .. "/eva.json", { mode = "dark", theme = "material" })
  write(dir .. "/morf.json", { scheme = "light", skin = "tsugumori", density = "roomy" })
  load("shell", { EVA_APPEARANCE = dir .. "/eva.json", MORF_APPEARANCE = dir .. "/morf.json" })
  test.eq(test.ipc("get", "mode"), "light")
  test.eq(test.ipc("get", "theme"), "tsugumori")
  test.eq(test.ipc("theme"), "tsugumori")
  test.eq(test.ipc("get", "density"), "spacious")
end)

test.it("keeps eva's own where morf's names a skin nothing draws", function()
  local dir = fresh("unknown")
  write(dir .. "/eva.json", { theme = "tsugumori" })
  write(dir .. "/morf.json", { skin = "nowhere" })
  load("shell", { EVA_APPEARANCE = dir .. "/eva.json", MORF_APPEARANCE = dir .. "/morf.json" })
  test.eq(test.ipc("get", "theme"), "tsugumori")
end)

test.it("brings the person's own file across once", function()
  local dir = fresh("migrate")
  write(dir .. "/config/eva/appearance.json", { theme = "tsugumori", mode = "light", density = "spacious" })
  load("shell", { XDG_CONFIG_HOME = dir .. "/config", XDG_STATE_HOME = dir .. "/state" })
  local moved = read(dir .. "/config/morf/appearance.json")
  test.eq(moved.skin, "tsugumori")
  test.eq(moved.scheme, "light")
  test.eq(moved.density, "roomy")
  write(dir .. "/config/eva/appearance.json", { theme = "material" })
  load("shell", { XDG_CONFIG_HOME = dir .. "/config", XDG_STATE_HOME = dir .. "/state" })
  test.eq(read(dir .. "/config/morf/appearance.json").skin, "tsugumori")
  test.eq(test.ipc("theme"), "tsugumori")
end)

test.it("leaves a fixture's file where it is", function()
  local dir = fresh("fixture")
  write(dir .. "/eva.json", { theme = "tsugumori" })
  load("shell", { EVA_APPEARANCE = dir .. "/eva.json", XDG_CONFIG_HOME = dir .. "/config" })
  test.eq(morf.fs.exists(dir .. "/config/morf/appearance.json"), false)
end)

test.it("hands the scheme's source colour to morf as the seed", function()
  local dir = fresh("seed")
  write(dir .. "/eva.json", {})
  test.load("../shell/init.lua", { env = { EVA_APPEARANCE = dir .. "/eva.json", MORF_APPEARANCE = dir .. "/morf.json",
    EVA_SETTINGS = "/nonexistent/eva.json" }, source = [[
      morf.ipc.follow = function(source) require("palette").follow(source, nil, "dark") return true end
      return require("morf.ui").Item { width = 10, height = 10 }
    ]] })
  test.ipc("follow", "#3366cc")
  local saved = read(dir .. "/morf.json")
  test.eq(saved.seed, "#3366cc")
  test.eq(saved.palette_variant, "tonal_spot")
end)

test.it("lists eva's themes, then each package of another id", function()
  local dir = fresh("list")
  load("shell", { EVA_APPEARANCE = dir .. "/eva.json", MORF_APPEARANCE = dir .. "/morf.json" })
  local ids = test.ipc("list")
  test.eq(ids:sub(1, 19), "material tsugumori ")
  for _, id in ipairs { "base", "adwaita", "pixel" } do test.truthy(ids:find(" " .. id, 1, true), id) end
  local _, twice = ids:gsub("material", "")
  test.eq(twice, 1)
end)

test.it("switches to a skin chosen in morf's file", function()
  local dir = fresh("follow")
  local shared = dir .. "/morf.json"
  write(shared, { skin = "material" })
  test.load("../shell/init.lua", { size = { 1920, 1080 }, env = { EVA_DRY_RUN = "1", HYPRLAND_INSTANCE_SIGNATURE = false,
    EVA_APPEARANCE = dir .. "/eva.json", MORF_APPEARANCE = shared, EVA_SETTINGS = "/nonexistent/eva.json" }, source = [[
      require("services").here = function() return true end
      require("init")
      morf.reload = function() end
      morf.broadcast = function() return false end
      morf.ipc.target = function() return require("themes").current.id, require("themes.session").snapshot().target or "" end
    ]] })
  test.advance(400)
  test.eq(test.ipc("target"), "material")
  write(shared, { skin = "pixel" })
  test.wait(function() return select(2, test.ipc("target")) == "pixel" end, 3000, "the shell did not switch to pixel")
end)

test.it("gives the greeter the person's skin through the public file", function()
  local dir = fresh("greet")
  write(dir .. "/scale.json", { zoom = 0, skin = "tsugumori", scheme = "light", mode = "light" })
  load("greet", { EVA_SCALE_FILE = dir .. "/scale.json", MORF_APPEARANCE = dir .. "/scale.json",
    EVA_APPEARANCE = dir .. "/none.json" })
  test.eq(test.ipc("theme"), "tsugumori")
  test.eq(test.ipc("get", "mode"), "light")
end)
