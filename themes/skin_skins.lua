-- Skin-driven archetype renderers (Press, Range, Disclosure, Control) for
-- bridged Morf skins (Adwaita, Pixel, and any future Morf skin package).
local morf = require("morf")
local ui = require("morf.ui")

return function(theme, M)
  local S = {}
  local function C() return theme.color end
  local function get(v) if type(v) == "function" then return v() end return v end
  local function clamp01(v) return math.max(0, math.min(1, v)) end

  local extra = theme.skin_extra or {}
  local halo = extra.halo or {}
  local scale_cfg = extra.scale or {}
  local shape = theme.skin_shape or {}
  local linear = theme.ease.standard == "linear"
  local blocky = halo.blocks == true or linear
  local btn_r = theme.BUTTON_RADIUS or 6
  local card_r = theme.CARD_RADIUS or theme.ROUNDING or 12
  local border_a = shape.border_opacity or 0.16
  local dur = theme.duration.small or 150
  local ease = theme.ease.standard or "out_cubic"
  local motion = { duration = blocky and math.min(dur, 80) or dur, easing = ease }

  local function border_color(hot)
    return function()
      local c = C()
      if blocky then
        return hot and c.primary or c.onSurface:alpha(math.max(border_a * 1.6, 0.32))
      end
      return c.onSurface:alpha(border_a)
    end
  end

  local function ring(t, radius)
    return function()
      return ui.Rect {
        anchors = { fill = true, margins = 1 }, z = 50, color = "transparent",
        radius = radius, border_width = 2,
        border_color = function() return C().primary:alpha(0.75) end,
        visible = function() return t.visual_focus end,
      }
    end
  end

  function S.Control(t)
    return {
      background = ui.Rect {
        anchors = { fill = true }, radius = btn_r,
        color = function()
          local base = C().surfaceContainer
          if t.down then return base:mix(C().onSurface, 0.12) end
          if t.hovered then return base:mix(C().onSurface, 0.07) end
          return base
        end,
        border_width = 1,
        border_color = function() return t.visual_focus and C().primary or border_color(false)() end,
        behavior = { color = motion },
      },
    }
  end

  -- Buttons: Adwaita 6px subtle hairline buttons; Pixel crisp bordered 2px press-step buttons.
  local function button(t, spec)
    local color = spec.color or function() return C().surfaceContainerHigh end
    local ink = spec.ink or function() return C().onSurface end
    local h = function() return t.height > 0 and t.height or 34 end
    local rad = math.min(btn_r, 8)
    local plate = ui.Rect {
      id = spec.id and spec.id .. "-plate", anchors = { fill = true },
      radius = rad,
      translate_y = blocky and function() return t.down and 2 or 0 end or 0,
      color = function()
        local c = color()
        if t.down then return c:mix(ink(), blocky and 0.18 or 0.14) end
        if t.hovered then return c:mix(ink(), blocky and 0.10 or 0.07) end
        return c
      end,
      border_width = 1,
      border_color = function()
        if blocky and (t.hovered or t.down) then return C().primary end
        return C().onSurface:alpha(blocky and 0.34 or border_a)
      end,
      behavior = { color = motion, border_color = motion, translate_y = motion },
    }
    return {
      background = plate,
      content = require("lib.kit.archetypes.press").caption {
        width = spec.width, height = h, gap = 6,
        left = not spec.label and 0 or nil, right = not spec.label and 0 or nil,
        before = spec.icon and { M.icon(spec.icon, 16, ink) } or {},
        measure = M.text { text = spec.label or "", font_size = theme.size.normal, font_weight = blocky and 500 or 600, opacity = 0 },
        label_visible = function() local s = get(spec.label) return s ~= nil and s ~= false and s ~= "" end,
        label = function(w)
          return M.text {
            id = spec.id and spec.id .. "-label", text = spec.label or "", width = w, elide = "right",
            font_size = theme.size.normal, font_weight = blocky and 500 or 600, color = ink,
          }
        end,
      },
      indicator = ring(t, rad),
    }
  end

  -- Switch: Adwaita slim 46x24 white-knob pill; Pixel 44x22 square block trough.
  local function switch(t, spec)
    local TW, TH = blocky and 44 or 46, blocky and 22 or 24
    local KW, KH = blocky and 14 or 20, blocky and 14 or 20
    local TR = blocky and 3 or TH / 2
    local KR = blocky and 2 or KH / 2
    local INSET = math.floor((TH - KH) / 2)
    local OX = math.floor((52 - TW) / 2)
    local OY = math.floor((32 - TH) / 2)
    local function kx()
      local on = t.checked ~= (t.mirrored == true)
      return OX + (on and (TW - KW - INSET) or INSET)
    end
    return {
      background = ui.Rect {
        x = OX, y = OY, width = TW, height = TH, radius = TR,
        color = function()
          if t.checked then return C().primary end
          return C().onSurface:alpha(blocky and 0.14 or 0.22)
        end,
        border_width = blocky and 2 or 1,
        border_color = function()
          if t.checked then return C().primary end
          return C().onSurface:alpha(blocky and 0.42 or border_a)
        end,
        behavior = { color = motion, border_color = motion },
      },
      indicator = ui.Rect {
        id = spec and spec.id and spec.id .. "-thumb",
        x = kx, y = OY + INSET, width = KW, height = KH, radius = KR,
        color = function()
          if blocky then return t.checked and C().onPrimary or C().onSurface end
          return morf.color("#ffffff")
        end,
        border_width = blocky and 0 or 1,
        border_color = function() return morf.color("#00000024") end,
        behavior = { x = motion, color = motion },
      },
      badge = ring(t, TR),
    }
  end

  local function icon_btn(t, spec)
    local W, H = spec.width or 34, spec.height or 30
    local rad = math.min(btn_r, 6)
    local function on() return spec.on and spec.on() == true end
    local function ink() return on() and C().onErrorContainer or C().onSurfaceVariant end
    return {
      background = ui.Rect {
        width = W, height = H, radius = rad,
        translate_y = blocky and function() return t.down and 2 or 0 end or 0,
        color = function()
          if not on() then return ink():alpha(t.down and 0.14 or t.hovered and 0.08 or 0) end
          local base = C().errorContainer
          if t.down then return base:mix(ink(), 0.14) end
          return t.hovered and base:mix(ink(), 0.08) or base
        end,
        border_width = blocky and 1 or 0,
        border_color = function()
          if not blocky then return "transparent" end
          return (t.hovered or t.down or on()) and C().primary or C().onSurface:alpha(0.28)
        end,
        behavior = { color = motion, translate_y = motion },
      },
      icon = M.icon(function() return on() and spec.icon_on or spec.icon_off end, spec.size or 18, ink,
        { anchors = { center_in = true }, fill = on }),
      indicator = ring(t, rad),
    }
  end

  local function checkbox(t)
    local rad = blocky and 2 or math.min(btn_r, 6)
    return {
      background = ui.Rect {
        anchors = { fill = true, margins = 2 }, radius = rad,
        color = function() return (t.checked or t.partial) and C().primary or "transparent" end,
        border_width = 2,
        border_color = function()
          return (t.checked or t.partial) and C().primary or C().onSurface:alpha(blocky and 0.48 or 0.30)
        end,
        behavior = { color = motion, border_color = motion },
      },
      indicator = M.icon(function() return t.partial and "remove" or "check" end, 14,
        function() return C().onPrimary end, {
          anchors = { center_in = true },
          opacity = function() return (t.checked or t.partial) and 1 or 0 end,
          behavior = { opacity = motion },
        }),
      badge = ring(t, rad),
    }
  end

  local function radio(t)
    local rad = blocky and 2 or 10
    local dot_r = blocky and 1 or 4
    return {
      background = ui.Rect {
        anchors = { fill = true, margins = 2 }, radius = rad, color = "transparent",
        border_width = 2,
        border_color = function() return t.checked and C().primary or C().onSurface:alpha(blocky and 0.48 or 0.30) end,
        behavior = { border_color = motion },
      },
      indicator = ui.Rect {
        anchors = { center_in = true }, width = 8, height = 8, radius = dot_r,
        color = function() return C().primary end,
        opacity = function() return t.checked and 1 or 0 end,
        behavior = { opacity = motion },
      },
      badge = ring(t, rad),
    }
  end

  local function menu_item(t, spec)
    local left = spec.icon and 38 or 12
    local right = spec.widget == "menu_item" and 12 or 36
    local rad = math.min(btn_r, 6)
    return {
      background = ui.Rect {
        anchors = { fill = true }, radius = rad,
        color = function()
          if t.down then return C().onSurface:alpha(0.14) end
          return (t.hovered or t.visual_focus) and C().onSurface:alpha(0.07) or C().onSurface:alpha(0)
        end,
        behavior = { color = motion },
      },
      icon = spec.icon and M.icon(spec.icon, 16, function() return C().onSurfaceVariant end,
        { x = 12, anchors = { vertical_center = true } }) or nil,
      label = M.text {
        x = left, anchors = { vertical_center = true }, text = spec.label,
        width = function() return math.max(1e-3, t.width - left - right) end, elide = "right",
        font_size = theme.size.normal, color = function() return C().onSurface end,
      },
      indicator = (spec.widget ~= "menu_item") and M.icon(function()
        if spec.widget == "radio_menu_item" then return t.checked and "radio_button_checked" or "radio_button_unchecked" end
        return "check"
      end, 16, function() return C().primary end, {
        anchors = { right = true, right_margin = 12, vertical_center = true },
        opacity = function() return (spec.widget == "radio_menu_item" or t.checked) and 1 or 0 end,
        behavior = { opacity = motion },
      }) or nil,
    }
  end

  function S.Press(t, spec)
    local widget = spec.widget
    if widget == "menu_item" or widget == "check_menu_item" or widget == "radio_menu_item" then
      return menu_item(t, spec)
    end
    if widget == "area" or widget == "segment" then
      return { indicator = ring(t, btn_r) }
    end
    if widget == "switch" then return switch(t, spec) end
    if widget == "icon" then return icon_btn(t, spec) end
    if widget == "checkbox" then return checkbox(t) end
    if widget == "radio" then return radio(t) end
    return button(t, spec)
  end

  function S.Disclosure(t, spec)
    if spec.widget == "area" then return { indicator = ring(t, btn_r) } end
    local H = spec.header_height or 40
    return {
      background = ui.Rect {
        width = function() return t.width end, height = H, radius = btn_r,
        color = function()
          if t.down then return C().onSurface:alpha(0.12) end
          return t.hovered and C().onSurface:alpha(0.06) or C().onSurface:alpha(0)
        end,
        behavior = { color = motion },
      },
      header = M.text {
        x = 12, y = (H - theme.size.normal * 1.4) / 2, text = spec.title or "",
        font_size = theme.size.normal, color = function() return t.expanded and C().primary or C().onSurface end,
        behavior = { color = motion },
      },
      indicator = ui.Item {
        x = function() return t.width - 32 end, y = (H - 20) / 2, width = 20, height = 20,
        rotation = function() return t.expanded and 180 or 0 end,
        behavior = { rotation = motion },
        M.icon("expand_more", 20, function() return C().onSurfaceVariant end),
      },
    }
  end

  -- Slider: Adwaita 4px track + 20px round white knob; Pixel 6px square track + 4x22 vertical block thumb.
  local function slider(t, spec)
    local H = get(spec.height) or (spec.bar_height or 36)
    local TRACK_H = scale_cfg.track or 4
    local TRACK_R = scale_cfg.radius ~= nil and scale_cfg.radius or (TRACK_H / 2)
    local THUMB_W = type(scale_cfg.thumb) == "table" and scale_cfg.thumb[1] or (blocky and 6 or 20)
    local THUMB_H = type(scale_cfg.thumb) == "table" and scale_cfg.thumb[2] or (blocky and 22 or 20)
    local THUMB_R = blocky and 1 or (THUMB_H / 2)
    local ICON_W = spec.icon and 28 or 0
    local READ_W = spec.label ~= false and (spec.reading and 64 or 44) or 0
    local function W() return math.max(1, get(spec.width) or t.width) end
    local function rail_x() return ICON_W + math.floor(THUMB_W / 2) end
    local function rail_w() return math.max(12, W() - ICON_W - READ_W - THUMB_W - (READ_W > 0 and 8 or 0)) end
    local TRACK_Y = math.floor((H - TRACK_H) / 2)
    local THUMB_Y = math.floor((H - THUMB_H) / 2)
    local function filled_w() return rail_w() * clamp01(t.visual_position) end
    local function hx() return rail_x() + filled_w() - math.floor(THUMB_W / 2) end

    local slots = {
      track = ui.Item {
        id = spec.id and spec.id .. "-track",
        x = rail_x, y = 0, width = rail_w, height = H,
      },
      background = ui.Rect {
        x = rail_x, y = TRACK_Y, width = rail_w, height = TRACK_H, radius = TRACK_R,
        color = function() return C().onSurface:alpha(blocky and 0.18 or 0.20) end,
        border_width = blocky and 1 or 0,
        border_color = function() return blocky and C().onSurface:alpha(0.35) or "transparent" end,
      },
      fill = ui.Rect {
        id = spec.id and spec.id .. "-level",
        x = rail_x, y = TRACK_Y, width = filled_w, height = TRACK_H, radius = TRACK_R,
        color = function() return C().primary end,
      },
      handle = ui.Rect {
        id = spec.id and spec.id .. "-handle",
        x = hx, y = THUMB_Y, width = THUMB_W, height = THUMB_H, radius = THUMB_R,
        color = function() return blocky and C().primary or morf.color("#ffffff") end,
        border_width = blocky and 0 or 1,
        border_color = function() return C().onSurface:alpha(t.hovered and 0.35 or 0.22) end,
        shadow_color = blocky and "#00000000" or "#00000038",
        shadow_blur = blocky and 0 or 4,
        shadow_offset_y = blocky and 0 or 1,
      },
      second_handle = ring(t, btn_r),
    }
    if spec.icon then
      slots.ticks = M.icon(spec.icon, 18, function() return C().onSurfaceVariant end, {
        id = spec.id and spec.id .. "-icon",
        x = 0, y = math.floor((H - 18) / 2), width = 20, height = 20,
      })
    end
    if spec.label ~= false then
      slots.value_label = M.text {
        id = spec.id and spec.id .. "-value",
        x = function() return W() - READ_W end, y = math.floor((H - 18) / 2),
        width = READ_W, height = 18, horizontal_alignment = "right",
        text = function()
          if spec.reading then return spec.reading(clamp01(t.position)) end
          return ("%d%%"):format(math.floor(clamp01(t.position) * 100 + 0.5))
        end,
        font_size = theme.size.small,
        color = function() return C().onSurfaceVariant end,
      }
    end
    local targets = {
      { node = slots.fill, values = { width = filled_w } },
      { node = slots.handle, values = { x = hx } },
    }
    require("themes.kit_common").follow_range(t, slots.handle, targets, motion)
    return slots
  end

  function S.Range(t, spec)
    return slider(t, spec)
  end

  -- Clean skin-styled tabs and selections (replaces Material SDF underline).
  local function tabs(t, spec)
    local list = type(spec.items) == "function" and spec.items() or (spec.items or {})
    local growing = spec.growing == true
    local PAD = spec.pad or 8
    local H = spec.height or 56
    local rad = math.min(btn_r, 6)
    local function width()
      local w = get(spec.width_of) or t.width
      return w > 0 and w or 360
    end
    local function slot() return math.max(1, (width() - 2 * PAD) / math.max(1, #list)) end
    local function ix()
      local c = math.max(1, t.current)
      return (growing and 0 or PAD) + (c - 1) * slot() + 3
    end
    local function iw() return math.max(8, slot() - 6) end
    local plate = ui.Rect {
      id = spec.tab_id and spec.tab_id .. "-tab-indicator",
      x = ix, y = 4, width = iw, height = H - 8, radius = rad,
      color = function()
        return blocky and C().primary:alpha(0.22) or C().surfaceContainerHighest
      end,
      border_width = 1,
      border_color = function()
        return blocky and C().primary or C().onSurface:alpha(border_a)
      end,
      behavior = { x = motion, width = motion, color = motion },
    }
    return {
      indicator = plate,
      background = ui.Rect {
        anchors = { fill = true }, radius = rad + 2,
        color = function() return C().surfaceContainerLow end,
        border_width = 1,
        border_color = function() return C().onSurface:alpha(blocky and 0.30 or border_a) end,
      },
      container = function()
        if growing then
          return ui.Flex { anchors = { fill = true }, direction = "row", padding = 0 }
        end
        return ui.Item { anchors = { fill = true } }
      end,
      place = function(i)
        if growing then return { width = 10, height = H, layout = { grow = 1 } } end
        return { y = 0, height = H, width = slot, x = function() return PAD + (i - 1) * slot() end }
      end,
      item = function(i, entry, s)
        local name = spec.item_id and spec.item_id(i, entry) or ("tab-" .. i)
        return ui.Item {
          anchors = { fill = true },
          ui.Rect {
            anchors = { fill = true, margins = 4 }, radius = rad,
            color = function() return s.hovered() and not s.current() and C().onSurface:alpha(0.06) or "transparent" end,
            behavior = { color = motion },
          },
          ui.Column {
            anchors = { center_in = true }, gap = 2, align = "center",
            M.centred(22, 22, entry.icon_build and entry.icon_build(s.current, name .. "-icon")
              or M.icon(entry.icon, 18, function() return s.current() and C().primary or C().onSurfaceVariant end,
                { id = name .. "-icon", fill = s.current })),
            not spec.icons_only and M.text {
              text = entry.name or "", font_size = theme.size.small,
              font_weight = 500,
              color = function() return s.current() and C().onSurface or C().onSurfaceVariant end,
            } or ui.Item { width = 0, height = 0 },
          },
        }
      end,
    }
  end

  local function entries(t)
    local rad = math.min(btn_r, 6)
    return {
      indicator = ui.Rect {
        radius = rad,
        color = function() return blocky and C().primary:alpha(0.22) or C().surfaceContainerHighest end,
        border_width = 1,
        border_color = function() return blocky and C().primary or C().onSurface:alpha(border_a) end,
        x = function() return t.current_x end, y = function() return t.current_y end,
        width = function() return t.current_width end, height = function() return t.current_height end,
        visible = function() return t.current > 0 end,
        behavior = { x = motion, y = motion, width = motion, height = motion },
      },
      item = function(_, value, s)
        local label = type(value) == "table" and (value.label or value.name) or tostring(value)
        return ui.Item {
          anchors = { fill = true },
          ui.Rect {
            anchors = { fill = true }, radius = rad,
            color = function() return s.hovered() and C().onSurface:alpha(0.06) or "transparent" end,
            behavior = { color = motion },
          },
          M.text {
            anchors = { center_in = true }, text = label, font_size = theme.size.small,
            color = function() return s.current() and C().onSurface or C().onSurfaceVariant end,
          },
        }
      end,
    }
  end

  function S.Selection(t, spec)
    if spec.widget == "tabs" then return tabs(t, spec) end
    return entries(t, spec)
  end

  S.card_radius = card_r
  return S
end
