-- The appearance eva shares with every morf process (morf's
-- lib.kit.appearance): eva's keys over morf's fields, read from morf where a
-- file states them and from eva's own file until then, written to both.
local morf = require("morf")

local M = {}

local function same(v) return v end
local DENSITY_IN, DENSITY_OUT = { spacious = "roomy" }, { roomy = "spacious" }

--- eva's key: morf's field, and its value each way.
M.FIELDS = {
  theme = { field = "skin" },
  mode = { field = "scheme" },
  font = { field = "font" },
  motion = { field = "motion" },
  reduce_motion = { field = "reduce_motion", out = function(v) return v == true end },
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
    end
    return ok, why
  end
  function handle.reset(key) return handle.set(key, own.defaults[key]) end
  return handle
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
