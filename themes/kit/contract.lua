-- The kit contract (morf's lib.kit.contract) on eva's look, for either
-- theme: `kit.tokens` read off the theme, and a skin for each display
-- widget the theme draws none of, made by morf's default display skins in
-- the theme's palette, corners, type and motion.
--
--     require("themes.kit.contract")(kit, theme)
local morf = require("morf")
local config = require("config")
local contract = require("lib.kit.contract")

-- Adwaita's colour names as roles of the wallpaper's Material scheme, and
-- the default look's own few (`dim_fg`, `track`, `knob`, `focus`, `info`).
local ROLE = {
  window_bg = "surface", window_fg = "onSurface", view_bg = "surfaceContainerLow", view_fg = "onSurface",
  headerbar_bg = "surfaceContainer", headerbar_fg = "onSurface", headerbar_border = "outlineVariant",
  headerbar_backdrop = "surface",
  sidebar_bg = "surfaceContainerLow", sidebar_fg = "onSurface", sidebar_backdrop = "surface",
  sidebar_border = "outlineVariant",
  secondary_sidebar_bg = "surfaceContainer", secondary_sidebar_fg = "onSurface",
  secondary_sidebar_backdrop = "surfaceContainerLow", secondary_sidebar_border = "outlineVariant",
  card_bg = "surfaceContainerHigh", card_fg = "onSurface", dialog_bg = "surfaceContainerHigh", dialog_fg = "onSurface",
  popover_bg = "surfaceContainer", popover_fg = "onSurface",
  thumbnail_bg = "surfaceContainerHighest", thumbnail_fg = "onSurface",
  accent_bg = "primary", accent_fg = "onPrimary", accent = "primary",
  destructive_bg = "error", destructive_fg = "onError", destructive = "error",
  error_bg = "error", error_fg = "onError", error = "error",
  border = "outlineVariant", scrollbar_outline = "surface",
  dim_fg = "onSurfaceVariant", track = "surfaceContainerHighest", knob = "onSurface", focus = "primary",
  info_bg = "tertiary", info = "tertiary", extra_bg = "secondary", extra = "secondary",
}
-- Success and warning in Adwaita's tones, by the scheme's mode.
local STATUS = {
  dark = { success_bg = "#26a269", success_fg = "#ffffff", success = "#8ff0a4",
    warning_bg = "#cd9309", warning_fg = "#000000cc", warning = "#f8e45c" },
  light = { success_bg = "#2ec27e", success_fg = "#ffffff", success = "#1b8553",
    warning_bg = "#e5a50a", warning_fg = "#000000cc", warning = "#9c6e03" },
}
-- Shades: the lowest container in dark, the dim surface in light.
local SHADE = { shade = true, headerbar_shade = true, sidebar_shade = true, secondary_sidebar_shade = true,
  card_shade = true, popover_shade = true }
local WASH = { button = 0.10, hover = 0.07, active = 0.16, selected = 0.10, checked = 0.24, raised_hover = 0.15 }

--- The palette as the default skins read it: one table whose every field
--- is the theme's live colour, so a binding follows a new wallpaper.
local function palette(theme)
  local status = {}
  for mode, set in pairs(STATUS) do
    status[mode] = {}
    for name, hex in pairs(set) do status[mode][name] = morf.color(hex) end
  end
  local function dark()
    local c = theme.color.surface
    return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b < 0.5
  end
  local function faint(c, share) return c:alpha((c.a or 1) * share) end
  local EXTRA = {
    surface = function() return theme.color.surface end,
    surface_content = function() return theme.color.surfaceContainerLow end,
    surface_side = function() return theme.color.surfaceContainer end,
    surface_raised = function() return theme.color.surfaceContainerHigh end,
    surface_float = function() return theme.color.surfaceContainer end,
    surface_top = function() return theme.color.surfaceContainerHigh end,
    surface_inverse = function() return theme.color.inverseSurface end,
    highest = function() return theme.color.surfaceContainerHighest end,
    field = function() return theme.color.surfaceContainerLow end,
    hover = function() return theme.color.primary:alpha(0.08) end,
    ink = function() return theme.color.onSurface end,
    ink_dim = function() return theme.color.onSurfaceVariant end,
    ink_faint = function() return faint(theme.color.onSurface, 0.5) end,
    ink_inverse = function() return theme.color.inverseOnSurface end,
    line = function()
      local c = theme.color
      return c.primary:mix(c.onSurface, 0.35):alpha(dark() and 0.22 or 0.18)
    end,
    line_strong = function()
      local c = theme.color
      return c.primary:mix(c.onSurface, 0.25):alpha(dark() and 0.36 or 0.30)
    end,
    accent_fill = function() return theme.color.primary end,
    accent_ink = function() return theme.color.onPrimary end,
    accent_text = function() return theme.color.primary end,
    accent_soft = function() return theme.color.primary:alpha(0.18) end,
    accent_soft_ink = function() return theme.color.primary end,
    good = function(st) return st.success_bg end,
    good_ink = function(st) return st.success_fg end,
    good_text = function(st) return st.success end,
    warn = function(st) return st.warning_bg end,
    warn_ink = function(st) return st.warning_fg end,
    warn_text = function(st) return st.warning end,
    bad = function() return theme.color.error end,
    bad_ink = function() return theme.color.onError end,
    bad_text = function() return theme.color.error end,
    info_ink = function() return theme.color.onTertiary end,
    info_text = function() return theme.color.tertiary end,
    scrim = function() return morf.color("#00000052") end,
    toast_bg = function() return theme.color.inverseSurface end,
    toast_fg = function() return theme.color.inverseOnSurface end,
    tooltip_bg = function() return theme.color.inverseSurface end,
    tooltip_border = function() return theme.color.outlineVariant end,
    active_toggle_bg = function() return theme.color.surfaceContainerHighest end,
    active_toggle_fg = function() return theme.color.onSurface end,
    overview_bg = function() return theme.color.surfaceContainerLow end,
    overview_fg = function() return theme.color.onSurface end,
  }
  local P = setmetatable({}, { __index = function(_, name)
    if ROLE[name] then return theme.color[ROLE[name]] end
    if SHADE[name] then return theme.color[dark() and "surfaceContainerLowest" or "surfaceDim"] end
    if name == "dark" then return dark() end
    if name == "strong" then return config.get("appearance.high_contrast") == true end
    if name == "wash" then return WASH end
    local st = status[dark() and "dark" or "light"]
    if st[name] ~= nil then return st[name] end
    if EXTRA[name] then return EXTRA[name](st) end
    return nil
  end })
  return function() return P end
end

local function face(size, weight, family, features)
  return { size = size, weight = weight, family = family, features = features }
end

return function(kit, theme)
  local reduced = require("themes.motion_style").reduced()
  local round = kit.round or function(r) return r end
  local P = palette(theme)
  local size, font, mono = theme.size, theme.font, theme.mono or theme.font
  local type_ = {
    title_1 = face(size.extra, 800, font), title_2 = face(size.large, 800, font),
    title_3 = face(size.large, 700, font), title_4 = face(size.larger, 700, font),
    heading = face(size.normal, 700, font), body = face(size.normal, 400, font),
    caption_heading = face(size.small, 700, font), caption = face(size.small, 400, font),
    monospace = face(size.normal, 400, mono), numeric = face(size.normal, 400, font, { "tnum" }),
  }
  local radius = { small = round(8), medium = round(12), large = round(16), window = theme.ROUNDING }
  local shape = { window_radius = radius.window, dialog_radius = radius.window, card_radius = radius.large,
    button_radius = radius.small, popover_radius = radius.medium,
    border_opacity = 0.15, dim_opacity = 0.55, focus_ring_width = 2 }
  local d, ease = theme.duration, theme.ease
  local function timed(ms) return reduced and 0 or ms end
  local function sprung(s) return reduced and { duration = 0 } or s end
  local duration = { small = timed(d.small), normal = timed(d.normal), large = timed(d.large), page = timed(d.normal) }
  local motion = { spring = sprung(theme.spring.spatial), spring_snappy = sprung(theme.spring.fast),
    spring_gentle = sprung(theme.spring.slow), duration_short = duration.small,
    duration_normal = duration.normal, duration_long = duration.large,
    easing = type(ease.standard) == "string" and ease.standard or "out_cubic" }

  local colors = {}
  for _, name in ipairs(contract.tokens.colors) do colors[name] = function() return P()[name] end end
  kit.tokens = { colors = colors, type = type_, shape = shape, motion = motion }

  -- morf's default display skins, drawn with the look above.
  local look = { P = P, reduced = reduced, size = size, font = font, mono = mono, icon_font = theme.icon_font,
    radius = radius, PAD = theme.PAD, GAP = theme.GAP, type = type_, shape = shape, control_height = 34,
    ease = { standard = ease.standard, decelerate = ease.standard_decel, accelerate = ease.standard_accel },
    duration = duration, motion = motion }
  local S, draw = {}, {}
  require("lib.kit.skins.default.text")(S, look, draw)
  -- The person's font file under the theme's face.
  local text = draw.text
  function draw.text(props)
    local file = theme.font_file or ""
    if file ~= "" and props.font_source == nil and (props.font_family == nil or props.font_family == font) then
      props.font_source = file
    end
    return text(props)
  end
  for _, file in ipairs { "containers", "display" } do require("lib.kit.skins.default." .. file)(S, look, draw) end
  -- The look as kit.theme, where morf's controls read the palette.
  kit.theme = kit.theme or look
  kit.skins = kit.skins or {}
  for _, entry in ipairs(contract.display) do
    if type(kit.skins[entry.name]) ~= "function" then kit.skins[entry.name] = S[entry.name] end
  end
  return kit
end
