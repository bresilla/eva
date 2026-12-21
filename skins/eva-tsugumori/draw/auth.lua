-- eva's password field under Tsugumori: square, on the low container with
-- a hairline that brightens once something is typed and turns to the alert
-- when refused (a dialog's on the highest, ringed only when refused, with
-- registration brackets), square marks and a submit plate washed in the
-- accent, filled once something is typed.
local morf = require("morf")
local ui = require("morf.ui")
local G = require("skins.eva-material.glyph")(require("skins.eva-tsugumori.tokens"))

return function(S, theme, draw)
  local P = theme.P
  local function get(v) if type(v) == "function" then return v() end return v end
  local function accent(a) return function() return P().accent_fill:alpha(a) end end

  -- A refusal shakes `node` once.
  local function shaken(node, t)
    local last = t.shake
    morf.effect("eva.auth.shake." .. tostring(node), function()
      local now = t.shake
      if now == last then return end
      last = now
      if now == 0 then return end
      morf.animation.play { { node = node, property = "translate_x", duration = 300, keyframes = {
        { at = 0, value = 0 }, { at = .2, value = 8 }, { at = .5, value = -4 }, { at = 1, value = 0 } } } }
    end, { owner = node })
    return node
  end

  -- Four hairline L-brackets on the corners of `node`, `size` long.
  local function brackets(node, size, color)
    for i, at in ipairs { { left = true, top = true }, { right = true, top = true }, { right = true, bottom = true },
      { left = true, bottom = true } } do
      ui.reparent(ui.Path { anchors = at, width = size, height = size, view_box = { 0, 0, size, size },
        d = ("M0 0 H%g V1 H1 V%g H0 Z"):format(size, size), rotation = (i - 1) * 90, fill_color = color }, node)
    end
    return node
  end

  S.AuthForm.dot = function()
    return function()
      return draw.surface { anchors = { fill = true }, size = "none", fill = function() return P().accent_fill end }
    end
  end
  S.AuthForm.field = function(t, spec)
    local h, inset, size = spec.field_height or 40, spec.field_inset or 12, spec.icon_size or 22
    local m = math.floor(h * .125 + .5)
    local dialog = spec.widget == "auth_dialog"
    local function lit() return (t.length or 0) > 0 end
    local box = draw.surface { anchors = { left = true, right = true, top = true }, height = h, size = "none",
      fill = function() return dialog and P().track or P().surface_content end,
      border = { width = function() return (not dialog or t.phase == "failed") and 1 or 0 end, color = function()
        if t.phase == "failed" then return P().bad end
        return P().accent_fill:alpha(lit() and .65 or .18)
      end },
      G.icon(function() return t.phase == "pending" and "hourglass" or get(spec.icon) or "password" end, size,
        function() return P().ink_dim end, { x = math.floor(inset * .35 + .5), fill = spec.icon_fill == true,
          anchors = { vertical_center = true } }),
      draw.surface { anchors = { right = true, right_margin = m, vertical_center = true },
        width = h - 2 * m, height = h - 2 * m, size = "none",
        fill = function()
          if lit() then return P().accent_fill end
          return dialog and P().surface_raised or P().accent_fill:alpha(.07)
        end,
        border = { width = 1, color = accent(dialog and .42 or .10) },
        G.icon("arrow_forward", size, function() return lit() and P().accent_ink or P().ink_dim end,
          { anchors = { center_in = true } }) } }
    if dialog then
      brackets(box, 6, function() return t.phase == "failed" and P().bad or P().accent_fill:alpha(.42) end)
    end
    return shaken(box, t)
  end
end
