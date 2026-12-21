-- eva's password field under Material: the field on the highest container,
-- red-ringed and shaken when refused, its icon (`spec.icon`, an hourglass
-- while it waits; `spec.icon_size` its size and the arrow's, filled when
-- `spec.icon_fill`) before the marks and the submit plate at its end, lit
-- once something is typed; the ground, the message and the waiting are the
-- host's.
local morf = require("morf")
local ui = require("morf.ui")
local G = require("skins.eva-material.glyph")(require("skins.eva-material.tokens"))

return function(S, theme, draw)
  local P = theme.P
  local function get(v) if type(v) == "function" then return v() end return v end
  local function none() return ui.Item { anchors = { fill = true } } end

  -- A refusal shakes `node` once.
  local function shaken(node, t)
    local last = t.shake
    morf.effect("eva.auth.shake." .. tostring(node), function()
      local now = t.shake
      if now == last then return end
      last = now
      if now == 0 then return end
      morf.animation.play { { node = node, property = "translate_x", duration = 360, keyframes = {
        { at = 0, value = 0 }, { at = .15, value = 8 }, { at = .4, value = -5 }, { at = .65, value = 2 },
        { at = 1, value = 0 } } } }
    end, { owner = node })
    return node
  end

  S.AuthForm.background = none
  S.AuthForm.spinner = none
  S.AuthForm.error = none
  S.AuthForm.fingerprint = none
  S.AuthForm.field = function(t, spec)
    local h, inset, size = spec.field_height or 40, spec.field_inset or 12, spec.icon_size or 22
    local m = math.floor(h * .125 + .5)
    local round = spec.field_radius
    local function lit() return (t.length or 0) > 0 end
    return shaken(draw.surface { anchors = { left = true, right = true, top = true }, height = h,
      size = round and "small" or "full", radius = round,
      fill = function() return P().track end,
      border = { width = function() return t.phase == "failed" and 2 or 0 end, color = function() return P().bad end },
      G.icon(function() return t.phase == "pending" and "hourglass" or get(spec.icon) or "password" end, size,
        function() return P().ink_dim end, { x = math.floor(inset * .35 + .5), fill = spec.icon_fill == true,
          anchors = { vertical_center = true } }),
      draw.surface { anchors = { right = true, right_margin = m, vertical_center = true },
        width = h - 2 * m, height = h - 2 * m, size = round and "small" or "full", radius = round and round - 4,
        fill = function() return lit() and P().accent_fill or P().surface_raised end,
        G.icon("arrow_forward", size, function() return lit() and P().accent_ink or P().ink_dim end,
          { anchors = { center_in = true } }) } }, t)
  end
end
