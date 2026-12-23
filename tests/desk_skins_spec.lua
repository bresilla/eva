-- The desktop under every skin: eva's own themes (by their names and their
-- packages'), morf's packages and a package from outside both (the probe,
-- tests/fixtures/skins) draw each surface, the lock and the greeter with
-- nothing to warn of.
--
--     evaa test --no-dbus tests/desk_skins_spec.lua
local test = morf.test

local SKINS = { "material", "tsugumori", "pixel", "eva-material", "eva-tsugumori", "eva-pixel", "base", "adwaita",
  "probe" }
-- The theme and the package each skin is drawn by.
local function drawn_by(skin)
  local id = skin:match("^eva%-(.+)$") or skin
  if id == "material" or id == "tsugumori" or id == "pixel" then return id, "eva-" .. id end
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

test.it("stands apart from its ground, and reads its status colours, in light", function()
  for _, skin in ipairs { "material", "tsugumori", "pixel", "adwaita", "base" } do
    local e = env(skin)
    e.EVA_THEME_MODE = "light"
    test.load("../shell/init.lua", { env = e, size = { 40, 40 }, source = [[
      local C, kit = require("theme").color, require("kit")
      local function channel(v) return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
      local function light(c) return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b) end
      local function contrast(a, b)
        a, b = light(a) + 0.05, light(b) + 0.05
        return math.max(a, b) / math.min(a, b)
      end
      morf.ipc.least = function()
        local least = math.huge
        for _, kind in ipairs { "ok", "warn", "info", "alert" } do
          least = math.min(least, contrast(kit.signal(kind)(), C.surfaceContainer))
        end
        return least
      end
      morf.ipc.card = function() return light(C.surfaceContainer) - light(C.surface) end
      morf.ipc.chosen = function() return contrast(C.secondaryContainer, C.surface) end
      return require("morf.ui").Item { width = 10, height = 10 }
    ]] })
    test.advance(450)
    test.truthy(test.ipc("least") >= 3, skin .. ": a status colour is too pale: " .. test.ipc("least"))
    if skin == "adwaita" then
      test.truthy(test.ipc("card") > 0.05, "a card is no lighter than the window")
      test.truthy(test.ipc("chosen") > 1.1, "a chosen row is lost on the window")
    end
    quiet(skin)
  end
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

test.it("shows an app by its own picture and a toast by eva's own parts", function()
  local data, picture = morf.env("XDG_DATA_HOME"), morf.env("XDG_CACHE_HOME") .. "/pictured.svg"
  morf.fs.write(picture, "<svg xmlns='http://www.w3.org/2000/svg' width='16' height='16'><rect width='16' height='16'/></svg>",
    { parents = true })
  local entry = data .. "/applications/pictured.desktop"
  morf.fs.write(entry, "[Desktop Entry]\nType=Application\nName=Pictured\nExec=true\nIcon=" .. picture .. "\n",
    { parents = true })
  for _, skin in ipairs { "base", "adwaita", "pixel" } do
    test.load("../shell/init.lua", { size = { 1920, 1080 }, env = env(skin), source = [[
      require("init")
      morf.ipc.sheer = function()
        local C, out = require("theme").color, {}
        for _, role in ipairs { "surface", "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest",
          "onSurface", "onSurfaceVariant", "outlineVariant" } do
          if (C[role].a or 1) < 1 then out[#out + 1] = role end
        end
        return table.concat(out, " ")
      end
    ]] })
    test.settle(1000)
    test.ipc("launcher", "open")
    test.settle(900)
    test.type("Pictured")
    test.settle(500)
    local name
    for _, n in ipairs(test.find_all { text = "Pictured", visible = true }) do
      if n.element == "Text" then name = n end
    end
    test.truthy(name, skin .. ": the app is not listed")
    test.truthy(test.find(function(n)
      return n.element == "Image" and n.visible and n.x < name.x and n.y < name.y + 40 and n.y + n.height > name.y
    end), skin .. ": no picture")
    test.falsy(test.find { text = picture }, skin .. ": its path is written out")
    test.ipc("close")
    test.settle(500)
    test.ipc("notify", "Build finished", "All passed", "normal", "Cargo")
    test.settle(900)
    test.truthy(test.find { text = "Build finished", visible = true }, skin .. ": no toast")
    test.falsy(test.find(function(n) return n.element == "Text" and n.visible and n.text == "close" and n.y < 200 end),
      skin .. ": the package's own close button lies over the toast")
    test.ipc("notifications", "open")
    test.settle(900)
    local headings = test.find_all { text = "Notifications", visible = true }
    test.eq(#headings, 1, skin .. ": the history says its name beside its tab's")
    test.eq(test.ipc("sheer"), "", skin .. ": see-through roles")
    quiet(skin)
  end
  morf.fs.remove(entry)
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
      test.advance(10000)
      test.truthy(test.settle(1000) < 100, "something still moves at rest")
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
