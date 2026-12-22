-- The desktop under every skin: eva's own themes (by their names and their
-- packages'), morf's packages and a package from outside both (the probe,
-- tests/fixtures/skins) draw each surface, the lock and the greeter with
-- nothing to warn of.
--
--     evaa test --no-dbus tests/desk_skins_spec.lua
local test = morf.test

local SKINS = { "material", "tsugumori", "eva-material", "eva-tsugumori", "base", "adwaita", "pixel", "probe" }
-- The theme and the package each skin is drawn by.
local function drawn_by(skin)
  local id = skin:match("^eva%-(.+)$") or skin
  if id == "material" or id == "tsugumori" then return id, "eva-" .. id end
  return id, id
end
local PROBE = morf.paths.shell("fixtures/skins/probe")

local function install_probe()
  local site = morf.env("XDG_DATA_HOME") .. "/morf/site/skins/probe"
  morf.fs.mkdir(site, { parents = true })
  for _, name in ipairs { "skin.lua", "palette.lua", "tokens.lua", "motion.lua", "draw.lua", "desk.lua" } do
    morf.fs.write(site .. "/" .. name, morf.fs.read(PROBE .. "/" .. name))
  end
end

local function env(skin)
  return { EVA_STYLE = skin, EVA_DRY_RUN = "1", EVA_WALLPAPER = "", EVA_FONT_FILE = "",
    EVA_APPEARANCE = morf.env("XDG_CACHE_HOME") .. "/desk-skins-" .. skin .. ".json",
    MORF_APPEARANCE = morf.env("XDG_CACHE_HOME") .. "/desk-skins-morf-" .. skin .. ".json",
    EVA_SETTINGS = morf.env("XDG_CACHE_HOME") .. "/desk-skins-settings-" .. skin .. ".json" }
end

local function quiet(skin)
  local said = {}
  for _, level in ipairs { "warn", "error" } do
    for _, entry in ipairs(test.logs(level)) do
      said[#said + 1] = type(entry) == "table" and tostring(entry.message) or tostring(entry)
    end
  end
  test.eq(#said, 0, skin .. ": " .. table.concat(said, "\n"))
end

local SURFACES = {
  { "dashboard", "open" }, { "sidebar", "open" }, { "launcher", "open" }, { "session", "open" },
  { "utilities", "open" }, { "osd", "volume" },
}

test.it("gives the lock the package's colours", function()
  local e = env("adwaita")
  e.EVA_THEME_MODE = "dark"
  test.load("../lock/init.lua", { env = e, size = { 40, 40 }, source = [[
    local C = require("themes.auth_palette")("lock")
    morf.ipc.ground = function() return C.surface:hex(), C.primary:hex() end
    return require("morf.ui").Item { width = 10, height = 10 }
  ]] })
  test.advance(450)
  local ground, accent = test.ipc("ground")
  test.eq(ground, "#222226")
  test.eq(accent, "#3584e4")
end)

install_probe()
test.it("takes a part of the desktop a package draws", function()
  for _, skin in ipairs { "probe", "base" } do
    test.load("../shell/init.lua", { env = env(skin), source = [[
      local heading = require("kit").heading { id = "probe-heading", text = "Weather", level = "section",
        scope = "dashboard" }
      return require("morf.ui").Item { width = 200, height = 40, heading }
    ]] })
    test.settle(30)
    test.eq(test.get("probe-heading").text, skin == "probe" and "| WEATHER" or "Weather")
    quiet(skin)
  end
end)

for _, skin in ipairs(SKINS) do
  test.describe(skin, function()
    test.it("draws every surface", function()
      for _, program in ipairs { "systemctl", "loginctl" } do test.stub_run(program, { code = 0 }) end
      test.load("../shell/init.lua", { size = { 1920, 1080 }, env = env(skin), source = [[
        require("init")
        morf.ipc.drawn = function() return require("themes").current.id, require("themes").current.skin end
      ]] })
      test.settle(1500)
      local theme, package = test.ipc("drawn")
      local want_theme, want_package = drawn_by(skin)
      test.eq(theme, want_theme)
      test.eq(package, want_package)
      for _, surface in ipairs(SURFACES) do
        test.ipc(surface[1], surface[2])
        test.settle(900)
        test.ipc("close")
        test.settle(500)
      end
      quiet(skin)
    end)

    test.it("locks and takes a password", function()
      test.load("../lock/init.lua", { env = env(skin), args = { "window", "preview" }, size = { 1920, 1080 } })
      test.advance(50)
      test.type("wrong") test.advance(450)
      test.eq(test.ipc("stage"), "sheet")
      quiet(skin)
    end)

    test.it("greets and takes a password", function()
      test.load("../greet/init.lua", { env = env(skin), args = { "preview" }, size = { 1920, 1080 } })
      test.advance(50)
      test.key("Return") test.advance(600)
      test.eq(test.ipc("stage"), "sheet")
      quiet(skin)
    end)
  end)
end
