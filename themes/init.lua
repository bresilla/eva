-- Theme packages own appearance, never wallpaper colors or application state.
local morf = require("morf")
local settings = require("lib.shell.settings")
local root = morf.env("XDG_CONFIG_HOME") or (morf.fs.home() .. "/.config")
-- make apply supplies a readable default beside each installed config. The
-- greeter has no personal settings; a user's explicit preference still wins.
local defaults = { theme = "material", font = "", mode = "auto",
  -- How things move, for the lock, the greeter and the tools as for the shell.
  motion = "balanced", speed = 1, reduce_motion = false,
  -- How tight the spacing is and how round the corners, in every theme.
  density = "normal", corners = 1 }
do
  local ok, value = pcall(function()
    return morf.json.decode(morf.fs.read(morf.paths.shell("appearance-default.json")))
  end)
  if ok and type(value) == "table" then
    if type(value.theme) == "string" then defaults.theme = value.theme end
    if type(value.font) == "string" then defaults.font = value.font end
  end
end
-- A greeter has no home of the user's to read: what they chose reaches it in
-- the public file the scale already shares. A person's own file still wins.
do
  local shared = morf.env("EVA_SCALE_FILE")
  local ok, value = pcall(function() return morf.json.decode(morf.fs.read(shared)) end)
  if shared and ok and type(value) == "table" then
    if value.density == "roomy" then value.density = "spacious" end
    for _, key in ipairs { "mode", "motion", "reduce_motion", "density" } do
      if type(value[key]) == type(defaults[key]) then defaults[key] = value[key] end
    end
  end
end
local own = settings.open {
  path = morf.env("EVA_APPEARANCE") or (root .. "/eva/appearance.json"),
  name = "eva.appearance", defaults = defaults,
}
local M = {}
-- The engine a theme needs: `morf` in its manifest, written as a shell's
-- morf.lua writes it. An engine from before morf.satisfies cannot be asked.
local function needs(package)
  if type(package.morf) ~= "string" or not morf.satisfies or morf.satisfies(package.morf) then return nil end
  return ("%s needs morf %s; this is morf %s"):format(package.name or package.id, package.morf, tostring(morf.version))
end
-- eva's own themes are its skin packages (skins/eva-<id>), by either name.
function M.load(name)
  assert(type(name) == "string" and name:match("^[a-z][a-z0-9_%-]*$"), "Invalid visual theme name")
  local id = name:match("^eva%-(.+)$") or name
  local module = "skins.eva-" .. id .. ".manifest"
  local own, package = pcall(require, module)
  -- No theme of eva's own: a morf skin package draws the desktop (themes.desk).
  if not own then
    if not tostring(package):find("`" .. module .. "` is not available", 1, true) then error(package, 0) end
    local why
    package, why = require("themes.desk").manifest(name)
    if not package then error("No visual theme " .. name .. ": " .. tostring(why), 0) end
  end
  assert(package.api == 1 and (package.id == name or package.skin == name), "Incompatible visual theme: " .. name)
  assert(type(package.tokens) == "table" and type(package.components) == "string", "Incomplete visual theme: " .. name)
  local refused = needs(package)
  if refused then error(refused, 0) end
  return package
end
--- Why theme `name` cannot be shown here, or nil when it can.
function M.problem(name)
  local ok, problem = pcall(M.load, name)
  return not ok and tostring(problem) or nil
end
-- The keys every morf process shares go through morf's appearance; the
-- person's own file moves across once (not a greeter's, not a fixture's).
local shared = require("themes.appearance")
local function known(name) return type(name) == "string" and M.problem(name) == nil end
local state = morf.env("XDG_STATE_HOME") or (morf.fs.home() .. "/.local/state")
local personal = own.path == root .. "/eva/appearance.json" or own.path == state .. "/eva/appearance/appearance.json"
if personal and not morf.env("MORF_APPEARANCE") then shared.migrate(own, known) end
-- A fixture's file (a spec's, a preview's) keeps to itself unless morf's is named too.
shared.on = personal or morf.env("MORF_APPEARANCE") ~= nil
local preferences = shared.on and shared.wrap(own, known) or own
M.preferences = preferences
shared.follow(own)
local session = require("themes.session")
M.font = session.font
if M.font == nil then M.font = preferences.get("font") end
local requested = session.target or morf.env("EVA_STYLE") or preferences.get("theme")
-- Futuristic was folded into Tsugumori: a saved choice of it lands there.
if requested == "futuristic" then requested = "tsugumori" end
-- A theme that cannot be shown gives way to Material; the shell says why.
M.refused = M.problem(requested)
if M.refused then
  morf.log("warn", "eva: " .. M.refused .. "; using Material")
  requested = "material"
end
M.current = M.load(requested)
--- The kit of a process with no shell theme (the lock, the greeter): the
--- theme's skin package, under eva's own themes in the scheme `colors`
--- (`morf.theme` roles, as the shell's `theme.color`; `strong()`, full
--- strength text), installed as `kit`.
function M.kit(colors, strong)
  local packages = require("lib.kit.skin_package")
  local options = { use = false }
  if M.current.own then
    local loaded = packages.load(M.current.skin)
    options.P = require("themes.desk.colours")({ color = colors }, loaded and loaded.tokens, strong)
    options.after = { require("themes.desk.extend")({ color = colors }, {}) }
  end
  local made = packages.make(M.current.skin, options)
  local skin = require("lib.kit.skin")
  skin.define(M.current.id, { skins = made.skins, motion = made.package.motion })
  skin.use(M.current.id)
  package.loaded.kit = made
  return made
end

--- Every theme that can be chosen, `{ id, name }`: eva's own, then each
--- morf skin package of another id (not eva's own) that this engine can draw.
function M.list()
  local out, seen = {}, {}
  for _, id in ipairs { "material", "tsugumori" } do
    if not M.problem(id) then
      local theme = M.load(id)
      out[#out + 1], seen[id], seen[theme.skin] = { id = id, name = theme.name or id }, true, true
    end
  end
  local ok, list = pcall(function() return require("lib.kit.skin_package").list() end)
  for _, entry in ipairs(ok and list or {}) do
    if not seen[entry.id] and not entry.problem then
      out[#out + 1], seen[entry.id] = { id = entry.id, name = entry.name or entry.id }, true
    end
  end
  return out
end
-- A theme may reuse another theme's individual views while replacing others,
-- and draws `themes/layouts/views` for the rest; a name with neither is an error.
function M.view(name)
  local drawn = M.current.drawn and M.current.drawn["desk_" .. name]
  if drawn ~= nil then return drawn end
  local selected, seen = M.current, {}
  while selected do
    assert(not seen[selected.id], "Visual theme inheritance cycle")
    seen[selected.id] = true
    local module = (selected.views or {})[name]
    if module then return require(module) end
    selected = selected.inherits and M.load(selected.inherits) or nil
  end
  -- Every theme draws the shared layouts where it has no view of its own.
  local ok, view = pcall(require, "themes.layouts.views." .. name)
  if ok then return view end
  if not tostring(view):find("`themes.layouts.views." .. name .. "` is not available", 1, true) then error(view, 0) end
  error("Visual theme " .. M.current.id .. " has no view: " .. name)
end
return M
