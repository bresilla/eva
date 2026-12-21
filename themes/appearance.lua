-- The appearance eva shares with every morf process (morf's
-- lib.kit.appearance): eva's keys over morf's fields, read from morf where a
-- file states them and from eva's own file until then, written to both.
local morf = require("morf")

local M = {}

--- Whether this process shares its appearance with morf's (themes/init.lua).
M.on = true

local function same(v) return v end
local DENSITY_IN, DENSITY_OUT = { spacious = "roomy" }, { roomy = "spacious" }

--- eva's key: morf's field, and its value each way.
M.FIELDS = {
  theme = { field = "skin" },
  mode = { field = "scheme" },
  font = { field = "font" },
  motion = { field = "motion" },
  speed = { field = "speed" },
  reduce_motion = { field = "reduce_motion", into = function(v) return v == true or "auto" end,
    out = function(v) return v == true end },
  density = { field = "density", into = function(v) return DENSITY_IN[v] or v end,
    out = function(v) return DENSITY_OUT[v] or v end },
  corners = { field = "corners" },
}

--- morf's appearance, or nil on an engine without one.
function M.shared()
  local ok, appearance = pcall(require, "lib.kit.appearance")
  if ok and type(appearance) == "table" and appearance.stated then return appearance end
end

local function save(appearance, fields)
  local ok, problem = pcall(appearance.save, fields)
  if not ok then morf.log("warn", "eva: the shared appearance: " .. tostring(problem)) end
end

--- `own` (eva's settings) with the shared keys over morf's appearance;
--- `known(id)` says whether eva draws a theme of that id.
function M.wrap(own, known)
  local appearance = M.shared()
  if not appearance then return own end
  local handle = setmetatable({}, { __index = own })
  function handle.get(key)
    local map = M.FIELDS[key]
    if not map then return own.get(key) end
    local value = appearance.get(map.field)
    if not appearance.stated(map.field) then return own.get(key) end
    value = (map.out or same)(value)
    if key == "theme" and not known(value) then return own.get(key) end
    return value
  end
  function handle.set(key, value)
    local ok, why = own.set(key, value)
    local map = M.FIELDS[key]
    if ok and map and (key ~= "theme" or known(value)) then
      save(appearance, { [map.field] = (map.into or same)(value) })
      M.follow()
    end
    return ok, why
  end
  function handle.reset(key) return handle.set(key, own.defaults[key]) end
  return handle
end

--- Puts a scheme's source colour and variant in morf's file, so every morf
--- process grows its palette from the colour eva shows. Reads the file, not
--- the appearance, so the effect calling it follows nothing new.
function M.seed(color, variant)
  local appearance = M.on and M.shared()
  if not appearance or color == nil then return end
  local ok, hex = pcall(function() return morf.color(color):hex() end)
  if not ok then return end
  variant = variant ~= "" and variant or "tonal_spot"
  local path = appearance.files().user
  local held = {}
  if morf.fs.exists(path) then
    local fine, value = pcall(function() return morf.json.decode(morf.fs.read(path)) end)
    if fine and type(value) == "table" then held = value end
  end
  if held.seed == hex and (held.palette_variant or "tonal_spot") == variant then return end
  save(appearance, { seed = hex, palette_variant = variant })
end

--- Keeps `values` (eva's keys) in the file the scale shares, under eva's
--- names and morf's, for a greeter reading it as either.
function M.share(values)
  local out = {}
  for key, value in pairs(values) do
    out[key] = value
    local map = M.FIELDS[key]
    if map then out[map.field] = (map.into or same)(value) end
  end
  return require("themes.ui_scale").share(out)
end

-- How things move, in morf's appearance: lib.kit.motion applies it to
-- every motion of the process.
local MOTION = { "motion", "speed", "reduce_motion" }

--- Puts how things move as `own` (eva's settings, kept for later calls)
--- has it in this process's appearance: each field no morf file states,
--- and every field where the file is not shared.
function M.follow(own)
  M.own = own or M.own
  local appearance = M.shared()
  if not appearance or not M.own then return end
  local fields = {}
  for _, key in ipairs(MOTION) do
    local map = M.FIELDS[key]
    appearance.clear(map.field)
    local value = M.own.get(key)
    if value ~= nil and (not M.on or not appearance.stated(map.field)) then
      fields[map.field] = (map.into or same)(value)
    end
  end
  if next(fields) then appearance.override(fields) end
end

-- The shell's settings and their names in the shared file.
local LINKED = { ["appearance.motion"] = "motion", ["appearance.reduce_motion"] = "reduce_motion",
  ["appearance.speed"] = "speed", ["appearance.density"] = "density", ["appearance.corners"] = "corners" }

--- Links the shell's settings (`config`) to the shared file, bringing a
--- value set before it existed across once.
function M.link(config)
  local preferences = require("themes").preferences
  local get, set, reset = config.get, config.set, config.reset
  for key, name in pairs(LINKED) do
    local old, default = get(key), config.defaults.appearance[name]
    if old ~= default and preferences.get(name) == default then preferences.set(name, old) end
  end
  config.get = function(key)
    local name = LINKED[key]
    if name then return preferences.get(name) end
    return get(key)
  end
  config.set = function(key, value)
    local name = LINKED[key]
    if not name then return set(key, value) end
    local ok, why = preferences.set(name, value)
    if ok then
      preferences.flush()
      M.share { [name] = value }
      M.follow()
    end
    return ok, why
  end
  config.reset = function(key)
    if LINKED[key] then return config.set(key, config.defaults.appearance[LINKED[key]]) end
    return reset(key)
  end
  M.follow()
  return config
end

--- Brings each choice eva's own file holds across to morf's once, where no
--- morf file states that field yet.
function M.migrate(own, known)
  local appearance = M.shared()
  if not appearance then return end
  local fields = {}
  for key, map in pairs(M.FIELDS) do
    local value = own.get(key)
    if value ~= own.defaults[key] and not appearance.stated(map.field) and (key ~= "theme" or known(value)) then
      fields[map.field] = (map.into or same)(value)
    end
  end
  if next(fields) then save(appearance, fields) end
end

return M
