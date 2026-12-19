-- Shell component facade for bridged Morf skins (Adwaita, Pixel, and any
-- future Morf skin): overrides Material's pill/squircle/capsule chrome with
-- skin-token-accurate cards, panels, tiles, buttons, switches, and sliders.
local ui = require("morf.ui")

return function(theme)
  local M = require("themes.material.components")(theme)
  local cap = theme.CARD_RADIUS or theme.ROUNDING or 12
  local btn = theme.BUTTON_RADIUS or math.min(cap, 6)
  local shape = theme.skin_shape or {}
  local extra = theme.skin_extra or {}
  local blocky = (extra.halo and extra.halo.blocks == true) or theme.ease.standard == "linear"
  local border_a = shape.border_opacity or 0.16
  local dur = theme.duration.small or 150
  local ease = theme.ease.standard or "out_cubic"
  local motion = { duration = blocky and math.min(dur, 80) or dur, easing = ease }

  local TONES = {
    primary = { "primary", "onPrimary" },
    secondary = { "secondary", "onSecondary" },
    tertiary = { "tertiary", "onTertiary" },
    error = { "error", "onError" },
  }

  function M.round(r)
    if type(r) ~= "number" then return r end
    if r <= 0 then return 0 end
    if r >= 900 then return blocky and btn or r end
    if r <= 12 then return math.min(r, btn) * (theme.corners or 1) end
    return math.min(r, cap) * (theme.corners or 1)
  end

  -- Clamp explicit Material radii on cards and add subtle/crisp skin borders.
  local base_card = M.card
  function M.card(props)
    props = props or {}
    local rad
    if type(props.radius) == "number" then
      rad = M.round(props.radius)
      props.radius = rad
    elseif props.radius == nil then
      rad = M.round(cap)
      props.radius = rad
    else
      rad = props.radius
    end
    local node = base_card(props)
    if props.border_width == nil then
      ui.reparent(ui.Rect {
        anchors = { fill = true }, z = 1, radius = rad,
        color = "transparent", border_width = 1,
        border_color = function()
          return theme.color.onSurface:alpha(blocky and math.max(border_a * 1.5, 0.30) or border_a)
        end,
      }, node)
    end
    return node
  end

  local base_panel = M.panel
  function M.panel(spec)
    spec = spec or {}
    spec.radius = M.round(spec.radius or cap)
    return base_panel(spec)
  end

  -- Replace Material's capsule-to-squircle morphing tile with crisp skin cards.
  function M.tile_surface(spec)
    local on = spec.on or function() return false end
    local tone = TONES[spec.tone or "primary"] or TONES.primary
    local function pressed()
      local a = spec.area
      return (a and a.pressed) or (spec.pressed and spec.pressed()) or false
    end
    local rad = blocky and btn or cap
    return ui.Rect {
      id = spec.id, z = spec.z or -1, anchors = spec.anchors or { fill = true },
      radius = rad,
      translate_y = blocky and function() return pressed() and 2 or 0 end or 0,
      color = function()
        local c = theme.color
        local base, ink = c.surfaceContainerHigh, c.onSurface
        if on() then base, ink = c[tone[1]], c[tone[2]] end
        local a = spec.area
        if pressed() then return base:mix(ink, blocky and 0.18 or 0.14) end
        if a and a.hovered then return base:mix(ink, blocky and 0.10 or 0.07) end
        return base
      end,
      border_width = 1,
      border_color = function()
        local c = theme.color
        if blocky and (on() or pressed() or (spec.area and spec.area.hovered)) then return c.primary end
        return c.onSurface:alpha(blocky and 0.32 or border_a)
      end,
      behavior = { color = motion, border_color = motion, translate_y = motion },
    }
  end

  -- Install authentic skin-driven Press, Range, Disclosure, Selection, and Control renderers.
  local skin_set = require("themes.skin_skins")(theme, M)
  M.skins.Control = skin_set.Control
  M.skins.Press = skin_set.Press
  M.skins.Range = skin_set.Range
  M.skins.Disclosure = skin_set.Disclosure
  M.skins.Selection = skin_set.Selection
  for _, name in ipairs { "pill", "push", "suggested", "destructive", "flat", "raised", "outlined",
    "text", "tonal", "elevated", "toggle", "switch", "checkbox", "radio", "icon",
    "slider", "volume", "brightness", "seek_bar", "osd_level", "tabs", "segmented" } do
    M.skins[name] = nil
  end

  return M
end
