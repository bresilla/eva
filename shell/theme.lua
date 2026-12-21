-- Compatibility facade: palette roles and visual design are independent.
local morf = require("morf")
local config = require("config")
local appearance = require("themes")
local M = require("palette")
M.appearance = appearance.current
for key, value in pairs(M.appearance.tokens) do M[key] = value end
M.font_file = morf.env("EVA_FONT_FILE") or config.get("appearance.font_file")
if M.font_file ~= "" and not morf.fs.exists(M.font_file) then M.font_file = "" end
if appearance.font and appearance.font ~= "" then
  M.font, M.mono, M.font_file = appearance.font, appearance.font, ""
end
M.space = require("themes.spacing")
-- The density's steps and the corner scale, as every layout reads them.
do
  local corners = math.max(0, tonumber(config.get("appearance.corners")) or 1)
  M.corners = corners
  M.ROUNDING, M.SEAM = M.ROUNDING * corners, M.SEAM * corners
  M.PAD, M.GAP = M.space.l, M.space.m
end
-- Large text: every size the theme names, before anything is built with it.
do
  local scale = tonumber(config.get("appearance.text_scale")) or 1
  if scale ~= 1 and M.size then
    local sized = {}
    for name, value in pairs(M.size) do sized[name] = math.floor(value * scale * 2 + 0.5) / 2 end
    M.size = sized
  end
end
-- Reduced motion lands every motion at once (lib.kit.motion runs the
-- engine's clock so), and bodies keep their shape.
local motion = require("lib.kit.motion")
if motion.style().reduced then
  for name in pairs(M.stretch or {}) do M.stretch[name] = false end
end
-- Each named spring three ways, bent by the motion style: `theme.spring.spatial`
-- for a behavior, `theme.bounce.spatial` as a `duration` and `easing`, and
-- `theme.settle.spatial` as the `drawer` verb a lib.kit.gesture axis
-- settles on (the axis bends it itself).
do
  M.spring, M.bounce, M.settle = {}, {}, {}
  for name, raw in pairs(M.springs or {}) do
    local spring = motion.spring { stiffness = raw.stiffness, damping_ratio = raw.ratio }
    local unbent = { kind = "spring", stiffness = raw.stiffness, damping_ratio = raw.ratio }
    M.settle[name] = { drawer = function() return unbent end }
    M.spring[name], M.bounce[name] = spring, { duration = 1 }
    if spring.kind == "spring" then
      local path = { spring = { mass = spring.mass, stiffness = spring.stiffness, damping = spring.damping,
        damping_ratio = spring.damping_ratio } }
      M.bounce[name] = { duration = math.ceil(morf.easing.curve(path):duration()), easing = path }
    end
  end
  local deform = tonumber(config.get("appearance.deform")) or 1
  for _, stretch in pairs(M.stretch or {}) do
    if stretch then stretch.scale = stretch.scale * deform end
  end
end
M.motion = require(M.appearance.motion)(M)
return M
