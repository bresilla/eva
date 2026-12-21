-- The wallpaper's scheme as a skin package's palette (skins.base.kit's
-- `P`): Adwaita's colour names and morf's roles in the scheme's live
-- colours, so a binding follows a new wallpaper; the package's own palette
-- for any other name its drawings read.
local morf = require("morf")

-- Adwaita's colour names as roles of the wallpaper's Material scheme.
local ADWAITA = {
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
  tooltip_bg = "inverseSurface", tooltip_fg = "inverseOnSurface", tooltip_border = "outlineVariant",
  accent_bg = "primary", accent_fg = "onPrimary", accent = "primary",
  destructive_bg = "error", destructive_fg = "onError", destructive = "error",
  error_bg = "error", error_fg = "onError", error = "error",
  border = "outlineVariant", scrollbar_outline = "surface",
  dim_fg = "onSurfaceVariant", track = "surfaceContainerHighest", knob = "onSurface", focus = "primary",
  info_bg = "tertiary", info_fg = "onTertiary", info = "tertiary", extra_bg = "secondary", extra = "secondary",
  tertiary = "tertiary",
}
-- morf's roles (lib.kit.contract) as roles of the scheme.
local ROLES = {
  surface = "surface", surface_content = "surfaceContainerLow", surface_side = "surfaceContainerLow",
  surface_raised = "surfaceContainerHigh", surface_float = "surfaceContainer", surface_top = "surfaceContainerHigh",
  surface_inverse = "inverseSurface", ink = "onSurface", ink_dim = "onSurfaceVariant",
  ink_inverse = "inverseOnSurface", line = "outlineVariant", line_strong = "outline",
  accent_fill = "primary", accent_ink = "onPrimary", accent_text = "primary",
  accent_soft = "primaryContainer", accent_soft_ink = "onPrimaryContainer",
  bad = "error", bad_ink = "onError", bad_text = "error", info = "tertiary", info_ink = "onTertiary",
  info_text = "tertiary",
}
-- Success and warning in Adwaita's tones, by the scheme's mode; the light
-- inks darker, at 4.5:1 or more on every light surface container.
local STATUS = {
  dark = { success_bg = "#26a269", success_fg = "#ffffff", success = "#8ff0a4",
    warning_bg = "#cd9309", warning_fg = "#000000cc", warning = "#f8e45c" },
  light = { success_bg = "#2ec27e", success_fg = "#ffffff", success = "#007242",
    warning_bg = "#e5a50a", warning_fg = "#000000cc", warning = "#875a00" },
}
local STATUS_ROLES = { good = "success_bg", good_ink = "success_fg", good_text = "success",
  warn = "warning_bg", warn_ink = "warning_fg", warn_text = "warning" }
-- Shades: the lowest container in dark, the dim surface in light.
local SHADE = { shade = true, headerbar_shade = true, sidebar_shade = true, secondary_sidebar_shade = true,
  card_shade = true, popover_shade = true }
local WASH = { button = 0.10, hover = 0.07, active = 0.16, selected = 0.10, checked = 0.24, raised_hover = 0.15 }

--- The palette of `theme`'s scheme, for package `tokens` (its own palette
--- answers the names the scheme has none of); `strong()` is whether text
--- stands at full strength.
return function(theme, tokens, strong)
  local status = {}
  for mode, set in pairs(STATUS) do
    status[mode] = {}
    for name, hex in pairs(set) do status[mode][name] = morf.color(hex) end
  end
  local scrim = morf.color("#00000052")
  local function dark()
    local c = theme.color.surface
    return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b < 0.5
  end
  local own
  local function fallback(name)
    if not tokens then return nil end
    own = own or require("skins.base.kit").palettes(tokens)
    local ok, p = pcall(own, dark() and "dark" or "light")
    return ok and p[name] or nil
  end
  local P = setmetatable({}, { __index = function(_, name)
    local from = ADWAITA[name] or ROLES[name]
    if from then return theme.color[from] end
    if SHADE[name] then return theme.color[dark() and "surfaceContainerLowest" or "surfaceDim"] end
    if name == "dark" then return dark() end
    if name == "strong" then return strong ~= nil and strong() == true end
    if name == "wash" then return WASH end
    if name == "ink_faint" then return theme.color.onSurface:alpha(0.5) end
    if name == "scrim" then return scrim end
    local set = status[dark() and "dark" or "light"]
    if STATUS_ROLES[name] then return set[STATUS_ROLES[name]] end
    if set[name] then return set[name] end
    return fallback(name)
  end })
  return function() return P end
end
