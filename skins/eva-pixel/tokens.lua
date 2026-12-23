-- Pixel geometry, type and motion on eva's desktop. No palette values
-- belong here: every colour comes from the wallpaper's roles.
local M = {}

M.font = "Geist, Inter, sans-serif"
M.auth_font = M.font
M.mono = "Geist Mono, monospace"
M.icon_font = "Material Symbols Sharp"
M.emoji_font = "Noto Color Emoji"
M.size = {
  small = 14, smaller = 15, normal = 16, larger = 17.5, large = 20, extra = 30,
}

-- The frame's corners and the drawers' are cut in steps of 4 px, CORNER_STEPS
-- of them; nothing joins the frame by a seam.
M.BORDER, M.LEFT = 10, 10
M.ROUNDING, M.CORNER_STEPS = 12, 3
M.SIDE_W = 430
M.STRIP = 20
M.SEAM = 0
M.PAD = 16
M.GAP = 12
M.key_radius = 4
M.icon_box = true
M.open_chevron = true

-- Every spring lands without passing its end.
M.springs = {
  fast = { stiffness = 900, ratio = 1 },
  spatial = { stiffness = 560, ratio = 1 },
  slow = { stiffness = 320, ratio = 1 },
  effects = { stiffness = 1600, ratio = 1 },
  drawer = { stiffness = 900, ratio = 1 },
  press = { stiffness = 1100, ratio = 1 },
}
M.duration = { small = 140, normal = 240, large = 380, drawer_open = 380, drawer_close = 220 }
M.stagger = { delay = 40, step = 24 }
M.ease = {
  standard = "out_cubic", standard_decel = "out_cubic", standard_accel = "in_cubic",
  emphasized_decel = "out_cubic", emphasized_accel = "in_cubic",
  spatial = "out_cubic", emphasized = "in_out_cubic",
}
return M
