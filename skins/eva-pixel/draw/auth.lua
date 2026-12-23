-- eva's password field under Pixel: a lined plate cut in steps, its line in
-- the accent once something is typed and in the alert's when refused, as
-- cells run along its foot; square marks, and a submit plate the accent
-- floods.
local morf = require("morf")
local ui = require("morf.ui")
local fx = require("skins.pixel.fx")
local G = require("skins.eva-material.glyph")(require("skins.eva-pixel.tokens"))

return function(S, theme, draw)
  local P, get = theme.P, draw.get
  local function none() return ui.Item { anchors = { fill = true } } end

  -- A refusal shakes node once, in whole steps.
  local function shaken(node, t)
    local last = t.shake
    morf.effect("eva.auth.shake." .. tostring(node), function()
      local now = t.shake
      if now == last then return end
      last = now
      if now == 0 then return end
      morf.animation.play { { node = node, property = "translate_x", duration = 300, keyframes = {
        { at = 0, value = 0 }, { at = .2, value = 9 }, { at = .5, value = -6 }, { at = .75, value = 3 }, { at = 1, value = 0 } } } }
    end, { owner = node })
    return node
  end

  S.AuthForm.background, S.AuthForm.spinner, S.AuthForm.error, S.AuthForm.fingerprint = none, none, none, none
  S.AuthForm.dot = function()
    return function() return draw.surface { anchors = { fill = true }, size = "none", fill = function() return P().ink end } end
  end
  S.AuthForm.field = function(t, spec)
    local h, inset, size = spec.field_height or 40, spec.field_inset or 12, spec.icon_size or 22
    local m = math.floor(h * .125 + .5)
    local function lit() return (t.length or 0) > 0 end
    local function failed() return t.phase == "failed" end
    local function tone() return failed() and P().bad or P().accent_fill end
    local box = draw.surface { anchors = { left = true, right = true, top = true }, height = h, size = "medium",
      fill = function() return P().surface_content end,
      border = { width = 1, color = function() return (lit() or failed()) and tone() or P().line end },
      G.icon(function() return t.phase == "pending" and "hourglass" or get(spec.icon) or "password" end, size,
        function() return P().ink_dim end, { x = math.floor(inset * .35 + .5), fill = spec.icon_fill == true,
          anchors = { vertical_center = true } }),
      draw.surface { anchors = { right = true, right_margin = m, vertical_center = true },
        width = h - 2 * m, height = h - 2 * m, size = "medium", fill = function() return P().surface_raised end,
        draw.pixel_lit({ anchors = { fill = true } }, "medium", lit),
        G.icon("arrow_forward", size, function() return lit() and P().accent_ink or P().ink_dim end,
          { anchors = { center_in = true }, behavior = { color = { duration = fx.ms("duration_normal") } } }) } }
    ui.reparent(fx.field { height = 3, anchors = { left = true, right = true, bottom = true, left_margin = 6, right_margin = 6 },
      fill_color = tone,
      fx.wipe { cell = 3, turn = fx.WAY.right, fuzz = 60, anchors = { fill = true },
        at = function() return (lit() or failed()) and (box.layout_width or 0) + 80 or 0 end,
        behavior = { at = { duration = fx.ms("duration_long"), easing = fx.OUT } } } }, box)
    return shaken(box, t)
  end
end
