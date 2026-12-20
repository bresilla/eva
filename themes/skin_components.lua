-- Shell component facade for bridged Morf skins (Adwaita, Pixel, and any
-- future Morf skin): delegates icons, cards, quick tiles, state ink, buttons,
-- switches, sliders, and tabs directly to Morf's active skin kit (`mkit`).
local ui = require("morf.ui")

local function get(v)
  if type(v) == "function" then return v() end
  return v
end

local function same_color(a, b)
  if not a or not b then return false end
  return math.abs(a.r - b.r) < 0.02 and math.abs(a.g - b.g) < 0.02 and math.abs(a.b - b.b) < 0.02
end

return function(theme)
  local M = require("themes.material.components")(theme)
  local cap = theme.CARD_RADIUS or theme.ROUNDING or 12
  local btn = theme.BUTTON_RADIUS or math.min(cap, 6)
  local extra = theme.skin_extra or {}
  local blocky = (extra.halo and extra.halo.blocks == true) or theme.ease.standard == "linear"
  local mkit = nil
  local collecting = false

  function M._bind_morf(kit)
    mkit = kit
  end

  function M.round(r)
    if type(r) ~= "number" then return r end
    if r <= 0 then return 0 end
    if r >= 900 then return blocky and btn or r end
    if r <= 12 then return math.min(r, btn) * (theme.corners or 1) end
    return math.min(r, cap) * (theme.corners or 1)
  end

  -- Delegate icons to Morf's active skin (Pixel renders 12x12 pixel sprites).
  local base_icon = M.icon
  function M.icon(name, size, color, props)
    if mkit and mkit.skins and mkit.skins.shell_icon then
      return mkit.skins.shell_icon(name, size, color, props)
    end
    return base_icon(name, size, color, props)
  end

  -- Delegate active-tile ink to Morf's active skin so hairline-framed skins
  -- (Pixel, Tsugumori) keep high-contrast accent ink on dark grounds.
  local base_state_ink = M.state_ink
  function M.state_ink(spec)
    if mkit and mkit.skins and mkit.skins.shell_state_ink then
      return mkit.skins.shell_state_ink(spec)
    end
    return base_state_ink(spec)
  end

  local base_collect = M.collect
  function M.collect(list)
    collecting = list ~= nil
    return base_collect(list)
  end

  -- Delegate cards to Morf's active skin (`shell_card`), preserving dashboard
  -- SDF collection when active.
  local base_card = M.card
  function M.card(props)
    props = props or {}
    if type(props.radius) == "number" then
      props.radius = M.round(props.radius)
    elseif props.radius == nil then
      props.radius = M.round(cap)
    end
    if not (mkit and mkit.skins and mkit.skins.shell_card) then
      return base_card(props)
    end
    if collecting then
      local node = base_card(props)
      ui.reparent(mkit.skins.shell_card { color = "transparent" }, node)
      return node
    end
    local item_props = {}
    for k, v in pairs(props) do
      if k ~= "color" and k ~= "radius" and k ~= "border_width" and k ~= "border_color" then
        item_props[k] = v
      end
    end
    local node = ui.Item(item_props)
    ui.reparent(mkit.skins.shell_card { color = props.color }, node)
    return node
  end

  local base_panel = M.panel
  function M.panel(spec)
    spec = spec or {}
    spec.radius = M.round(spec.radius or cap)
    return base_panel(spec)
  end

  -- Section captions: clean bold AdwPreferencesGroup headings for Adwaita
  -- (no round Material bullet) and crisp 4x4 square pixel markers for Pixel.
  function M.caption(spec)
    local w = spec.width
    if blocky then
      return ui.Item {
        id = spec.id, x = spec.x, y = spec.y, width = w, height = 16,
        ui.Rect { x = 0, y = 6, width = 4, height = 4, radius = 0, color = spec.color or M.signal("accent") },
        M.text {
          x = 10, y = 0, height = 16, text = spec.text,
          font_size = theme.size.small, font_weight = 700,
          color = M.ink("hi"), width = w - 136, elide = "right",
        },
        spec.note and M.text {
          anchors = { right = true }, y = 0, height = 16, text = spec.note,
          font_size = theme.size.small, color = M.ink("lo"),
          width = math.max(120, w - 80), elide = "right", horizontal_alignment = "right",
        } or nil,
      }
    end
    return ui.Item {
      id = spec.id, x = spec.x, y = spec.y, width = w, height = 18,
      M.text {
        x = 2, y = 0, height = 18, text = spec.text,
        font_size = theme.size.smaller or 13, font_weight = 700,
        color = M.ink("hi"), width = w - 132, elide = "right",
      },
      spec.note and M.text {
        anchors = { right = true }, y = 0, height = 18, text = spec.note,
        font_size = theme.size.small, color = M.ink("lo"),
        width = math.max(120, w - 80), elide = "right", horizontal_alignment = "right",
      } or nil,
    }
  end

  -- Delegate quick-settings tiles directly to Morf's `shell_tile`.
  local base_tile = M.tile_surface
  function M.tile_surface(spec)
    if mkit and mkit.skins and mkit.skins.shell_tile then
      return mkit.skins.shell_tile(spec)
    end
    return base_tile(spec)
  end

  local function focus_ring(t, radius)
    if mkit and mkit.draw and mkit.draw.ring then
      return mkit.draw.ring(t, radius)
    end
    return function()
      return ui.Rect {
        anchors = { fill = true }, z = 50, color = "transparent",
        radius = radius or btn, border_width = 2,
        border_color = function() return theme.color.primary end,
        visible = function() return t.visual_focus end,
      }
    end
  end

  local function classify_button(spec)
    local out = {}
    for k, v in pairs(spec) do out[k] = v end
    if out.tone == nil and out.suggested == nil and out.variant == nil and out.color ~= nil then
      local ok, c = pcall(get, out.color)
      if ok and c then
        if same_color(c, theme.color.primary) then
          out.suggested = true
        elseif same_color(c, theme.color.error) then
          out.tone = "destructive"
        elseif not same_color(c, theme.color.surfaceContainerHighest)
          and not same_color(c, theme.color.surfaceContainerHigh) then
          out.custom_color = true
        end
      end
    end
    return out
  end

  local function icon_toggle(t, spec)
    local on = spec.on or function() return t.checked == true end
    local rad = blocky and (mkit and mkit.theme.radius.small or btn) or math.min(btn, 9)
    return {
      background = ui.Rect {
        anchors = { fill = true }, radius = rad,
        color = function()
          local c = theme.color
          if on() then return c.error:alpha(t.down and 0.24 or 0.16) end
          if t.down then return c.onSurface:alpha(0.16) end
          return t.hovered and c.onSurface:alpha(0.08) or c.onSurface:alpha(0)
        end,
        border_width = blocky and 1 or 0,
        border_color = function()
          local c = theme.color
          if not blocky then return "transparent" end
          return on() and c.error or ((t.hovered or t.down) and c.primary or c.onSurface:alpha(0.18))
        end,
      },
      content = M.icon(
        function() return on() and (spec.icon_on or spec.icon) or (spec.icon_off or spec.icon) end,
        spec.size or (blocky and 16 or 18),
        function() return on() and theme.color.error or theme.color.onSurface end,
        { anchors = { center_in = true } }
      ),
      badge = focus_ring(t, rad),
    }
  end

  local base_press = M.skins.Press
  local base_range = M.skins.Range
  local base_selection = M.skins.Selection
  local base_disclosure = M.skins.Disclosure

  M.skins.Control = {
    tooltip = function(text)
      return ui.Rect {
        radius = M.round(6),
        color = function() return theme.color.inverseSurface end,
        border_width = 1,
        border_color = function() return theme.color.onSurface:alpha(0.16) end,
        M.text {
          anchors = { fill = true, left_margin = 8, right_margin = 8, top_margin = 4, bottom_margin = 4 },
          text = text, font_size = theme.size.small,
          color = function() return theme.color.inverseOnSurface end,
        },
      }
    end,
    ring = function(t, r) return focus_ring(t, M.round(r or btn)) end,
  }

  M.skins.Press = function(t, spec)
    local w = spec.widget
    if w == "area" or w == "segment" then
      return { indicator = focus_ring(t, M.round(btn)) }
    end
    if w == "icon" then return icon_toggle(t, spec) end
    if not (mkit and mkit.skins) then return base_press(t, spec) end
    if w == "switch" then return mkit.skins.shell_switch(t, spec) end
    if w == "checkbox" then
      return mkit.skins.Press(t, { widget = "check_button", label = spec.label })
    end
    if w == "radio" then
      return mkit.skins.Press(t, { widget = "check_button", group = spec.group or "radio", label = spec.label })
    end
    if w == "menu_item" or w == "check_menu_item" or w == "radio_menu_item" then
      return mkit.skins.Press(t, spec)
    end
    return mkit.skins.shell_button(t, classify_button(spec))
  end

  M.skins.Range = function(t, spec)
    if not (mkit and mkit.skins and mkit.skins.shell_slider) then
      return base_range(t, spec)
    end
    if spec.widget == "seek_bar" then
      return mkit.skins.shell_slider(t, {
        id = spec.id, width = spec.width, height = spec.height or 26, label = false,
      })
    end
    return mkit.skins.shell_slider(t, spec)
  end

  M.skins.Selection = function(t, spec)
    if spec.widget == "tabs" and mkit and mkit.skins and mkit.skins.shell_tabs then
      return mkit.skins.shell_tabs(t, spec)
    end
    return base_selection(t, spec)
  end

  M.skins.Disclosure = function(t, spec)
    if spec.widget == "area" then
      return { indicator = focus_ring(t, M.round(btn)) }
    end
    if mkit and mkit.skins and mkit.skins.Disclosure then
      return mkit.skins.Disclosure(t, spec)
    end
    return base_disclosure(t, spec)
  end

  for _, name in ipairs { "pill", "push", "suggested", "destructive", "flat", "raised", "outlined",
    "text", "tonal", "elevated", "toggle", "switch", "checkbox", "radio", "icon",
    "slider", "volume", "brightness", "seek_bar", "osd_level", "tabs", "segmented" } do
    M.skins[name] = nil
  end

  return M
end
