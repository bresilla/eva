-- Universal bridge exposing any Morf skin package (`skins/<id>/skin.lua`)
-- as an Evaa visual theme without per-theme boilerplate.
local morf = require("morf")

local M = {}

local function skin_pkg()
  return require("lib.kit.skin_package")
end

local function is_exposed(id)
  if type(id) ~= "string" or id == "" then return false end
  if id == "base" or id:sub(1, 4) == "eva_" then return false end
  return true
end

-- Lists every valid Morf skin package discoverable across module roots.
function M.discover()
  local ok, entries = pcall(skin_pkg().list)
  if not ok or type(entries) ~= "table" then return {} end
  local out = {}
  for _, entry in ipairs(entries) do
    if is_exposed(entry.id) and not entry.problem then
      out[#out + 1] = {
        id = entry.id,
        name = entry.name or entry.id,
        about = entry.about or "",
        source = "morf",
      }
    end
  end
  return out
end

local function build_tokens(tok)
  local shape = tok.shape or {}
  local radius = tok.radius or {}
  local size = tok.size or { small = 13, smaller = 14, normal = 15, larger = 17, large = 20, extra = 28 }
  local ease_in = tok.ease or {}
  local std = ease_in.standard or "out_cubic"
  local linear = std == "linear"
  local dur = type(tok.duration) == "function" and tok.duration(false) or {}
  local small = dur.small or 150
  local normal = dur.normal or 220
  local large = dur.large or 320
  local win_r = shape.window_radius or radius.window or 12
  local card_r = shape.card_radius or radius.large or math.min(win_r, 12)
  local btn_r = shape.button_radius or radius.small or math.min(card_r, 6)
  local border = win_r <= 4 and 4 or 6
  local spring_k = linear and 1800 or 900
  local drawer_k = linear and 1400 or 520

  return {
    font = tok.font or "Adwaita Sans, Cantarell, Inter, sans-serif",
    auth_font = tok.font or "Adwaita Sans, Roboto, sans-serif",
    icon_font = tok.icon_font or "Material Symbols Rounded",
    emoji_font = "Noto Color Emoji",
    mono = tok.mono or "Adwaita Mono, IBM Plex Mono, monospace",
    size = {
      small = size.small or 13,
      smaller = size.smaller or 14,
      normal = size.normal or 15,
      larger = size.larger or 17,
      large = size.large or 20,
      extra = size.extra or 28,
    },
    BORDER = border,
    LEFT = border,
    ROUNDING = win_r,
    CARD_RADIUS = card_r,
    BUTTON_RADIUS = btn_r,
    SIDE_W = 430,
    STRIP = 20,
    SEAM = 0,
    PAD = tok.PAD or 12,
    GAP = tok.GAP or 12,
    ease = {
      standard = std,
      standard_decel = ease_in.decelerate or std,
      standard_accel = ease_in.accelerate or std,
      emphasized_decel = ease_in.decelerate or std,
      emphasized_accel = ease_in.accelerate or std,
      spatial = std,
      emphasized = std,
    },
    springs = {
      fast = { stiffness = spring_k, ratio = 1 },
      spatial = { stiffness = drawer_k, ratio = 1 },
      slow = { stiffness = math.floor(drawer_k * 0.7), ratio = 1 },
      effects = { stiffness = 1600, ratio = 1 },
      drawer = { stiffness = drawer_k, ratio = 1 },
      press = { stiffness = 1400, ratio = 1 },
    },
    stretch = {
      drawer = false,
      thumb = false,
      blob = false,
      selection = false,
      tab = false,
    },
    stagger = { delay = 0, step = 0 },
    blend = { rail = 0 },
    give = { scale = 1, corner = 1, handle = 1 },
    duration = {
      small = small,
      normal = normal,
      large = large,
      drawer_open = normal,
      drawer_close = small,
    },
    skin_extra = tok.extra or {},
    skin_shape = shape,
    skin_radius = radius,
  }
end

-- Synthesizes an Evaa visual theme manifest from Morf skin package `id`.
function M.manifest(id)
  if not is_exposed(id) then return nil, "not an exposed skin: " .. tostring(id) end
  local loaded, why = skin_pkg().load(id)
  if not loaded then return nil, why or ("unknown skin: " .. tostring(id)) end
  return {
    api = 1,
    id = id,
    name = loaded.name or id,
    morf = ">=0.6.6",
    morf_skin = id,
    inherits = "material",
    tokens = build_tokens(loaded.tokens or {}),
    motion = "themes.skin_motion",
    components = "themes.skin_components",
    lock = "themes.layouts.lock",
    greet = "themes.layouts.greet",
    views = {
      frame = "themes.skin_frame",
      rail = "themes.skin_rail",
    },
  }
end

return M
