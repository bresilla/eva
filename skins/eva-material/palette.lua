-- eva's palette: the wallpaper's Material scheme (lib.theme.material)
-- under Adwaita's colour names and morf's roles, over a package's own
-- palette for every other name its drawings read. `over(maker)` grows
-- the scheme from the appearance's seed; `pick` answers a name from any
-- scheme, as the shell's live one (themes.desk.colours).
local morf = require("morf")
local material = require("lib.theme.material")

local M = {}

-- Adwaita's colour names as roles of the scheme.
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
for _, set in pairs(STATUS) do
  for name, hex in pairs(set) do set[name] = morf.color(hex) end
end
local STATUS_ROLES = { good = "success_bg", good_ink = "success_fg", good_text = "success",
  warn = "warning_bg", warn_ink = "warning_fg", warn_text = "warning" }
-- Shades: the lowest container in dark, the dim surface in light.
local SHADE = { shade = true, headerbar_shade = true, sidebar_shade = true, secondary_sidebar_shade = true,
  card_shade = true, popover_shade = true }
local WASH = { button = 0.10, hover = 0.07, active = 0.16, selected = 0.10, checked = 0.24, raised_hover = 0.15 }
local SCRIM = morf.color("#00000052")

local NAMES = { "wash", "ink_faint", "scrim" }
for _, set in ipairs { ADWAITA, ROLES, SHADE, STATUS.dark, STATUS_ROLES } do
  for name in pairs(set) do NAMES[#NAMES + 1] = name end
end

--- The colour `name` takes in `scheme` (Material's role names to colours)
--- in the dark or the light, or nil where the scheme has none.
function M.pick(scheme, dark, name)
  local from = ADWAITA[name] or ROLES[name]
  if from then return scheme[from] end
  if SHADE[name] then return scheme[dark and "surfaceContainerLowest" or "surfaceDim"] end
  if name == "wash" then return WASH end
  if name == "ink_faint" then return scheme.onSurface:alpha(0.5) end
  if name == "scrim" then return SCRIM end
  local set = STATUS[dark and "dark" or "light"]
  return set[STATUS_ROLES[name] or name]
end

--- A palette maker (skins.base.tokens' `grown`) of `maker`'s palette with
--- every name the scheme answers grown from the seed or the accent.
function M.over(maker)
  return function(inputs)
    local p, dark = maker(inputs), inputs.dark == true
    local variant = inputs.variant
    local known = false
    for _, v in ipairs(material.VARIANTS) do known = known or v == variant end
    local scheme = material.scheme(require("lib.kit.oklch").accent(inputs),
      { variant = known and variant or "tonal_spot", mode = dark and "dark" or "light" })
    for _, name in ipairs(NAMES) do p[name] = M.pick(scheme, dark, name) end
    return p
  end
end

local material_palette = M.over(require("skins.material.palette"))
setmetatable(M, { __call = function(_, inputs) return material_palette(inputs) end })

return M
