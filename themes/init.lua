-- Theme packages own appearance, never wallpaper colors or application state.
local morf = require("morf")
local settings = require("lib.shell.settings")
local root = morf.env("XDG_CONFIG_HOME") or (morf.fs.home() .. "/.config")
-- make apply supplies a readable default beside each installed config. The
-- greeter has no personal settings; a user's explicit preference still wins.
local defaults = { theme = "material", font = "", mode = "auto",
  -- How things move, for the lock, the greeter and the tools as for the shell.
  motion = "balanced", reduce_motion = false,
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
    for _, key in ipairs { "mode", "motion", "reduce_motion", "density" } do
      if type(value[key]) == type(defaults[key]) then defaults[key] = value[key] end
    end
  end
end
local preferences = settings.open {
  path = morf.env("EVA_APPEARANCE") or (root .. "/eva/appearance.json"),
  name = "eva.appearance", defaults = defaults,
}
local M = { preferences = preferences }
-- The engine a theme needs: `morf` in its manifest, written as a shell's
-- morf.lua writes it. An engine from before morf.satisfies cannot be asked.
local function needs(package)
  if type(package.morf) ~= "string" or not morf.satisfies or morf.satisfies(package.morf) then return nil end
  return ("%s needs morf %s; this is morf %s"):format(package.name or package.id, package.morf, tostring(morf.version))
end
local bridge = require("themes.skin_bridge")

local function native_manifest(name)
  local ok, pkg = pcall(require, "themes." .. name .. ".manifest")
  if ok and type(pkg) == "table" then return pkg end
  return nil, pkg
end

function M.load(name)
  assert(type(name) == "string" and name:match("^[a-z][a-z0-9_]*$"), "Invalid visual theme name")
  local package, err = native_manifest(name)
  if not package then
    local bridged, berr = bridge.manifest(name)
    if bridged then
      package = bridged
    else
      error(tostring(err or berr), 0)
    end
  end
  assert(package.api == 1 and package.id == name, "Incompatible visual theme: " .. name)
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
--- Whether theme `name` can be loaded (Evaa native theme or Morf skin).
function M.has(name)
  return M.problem(name) == nil
end
local cached_list
--- Every available theme: Morf's discovered skins plus Evaa's native themes.
function M.list()
  if cached_list then return cached_list end
  local by_id, out = {}, {}
  local function add(id, name, source)
    if not id or by_id[id] then return end
    by_id[id] = true
    out[#out + 1] = { id = id, name = name or id, source = source }
  end
  for _, root in ipairs(morf.module_roots()) do
    local paths = morf.fs.glob(root .. "/themes/*/manifest.lua") or {}
    table.sort(paths)
    for _, path in ipairs(paths) do
      local id = path:match("/themes/([^/]+)/manifest%.lua$")
      local pkg = id and native_manifest(id) or nil
      if pkg and not needs(pkg) then add(id, pkg.name or id, "evaa") end
    end
  end
  for _, entry in ipairs(bridge.discover()) do
    add(entry.id, entry.name, "morf")
  end
  table.sort(out, function(a, b) return a.id < b.id end)
  cached_list = out
  return out
end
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
-- A theme may reuse another theme's individual views while replacing others.
-- This is explicit inheritance, not an implicit fallback for misspelled files.
function M.view(name)
  local selected, seen = M.current, {}
  while selected do
    assert(not seen[selected.id], "Visual theme inheritance cycle")
    seen[selected.id] = true
    local module = (selected.views or {})[name]
    if module then return require(module) end
    selected = selected.inherits and M.load(selected.inherits) or nil
  end
  error("Visual theme " .. M.current.id .. " has no view: " .. name)
end
return M
