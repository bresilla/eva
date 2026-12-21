-- eva's own drawings in Material (lib.kit.skin), for what no drawing of
-- the skin package fits: a layout's own area (the keyboard's ring alone),
-- the dashboard's tabs, and in widgets/ a segment and a calendar's day
-- grid.
-- The package draws every other control.
local morf = require("morf")
local ui = require("morf.ui")
local draw = require("lib.kit.draw")

return function(theme, M)
  local S = {}

  local function C() return theme.color end

  local function get(v) if type(v) == "function" then return v() end return v end

  -- The keyboard's ring: a 2 px secondary outline inside the edge, made the
  -- first time the control is reached (lib.kit.skin: a slot given as a
  -- function) -- most never are.
  local function ring(t, radius)
    return function()
      return draw.surface { anchors = { fill = true, margins = 1 }, z = 50, radius = radius, fill = "transparent",
        focus = function() return t.visual_focus == true end, focus_width = 2,
        focus_color = function() return C().secondary end }
    end
  end

  -- A layout's own area (a press, or a disclosure's header) draws itself:
  -- only the keyboard's ring here.
  function S.Press(t)
    return { indicator = ring(t, function() return math.min(16, t.height / 2) end) }
  end
  S.Disclosure = S.Press

  --- Material tabs: icon over label in each slot, a hover wash, and the
  --- primary indicator riding an SDF hairline under the row, springing
  --- from tab to tab. `spec`: `items` (`{ name, icon | icon_build }`),
  --- `width`, `height` (64), `pad` (11), `growing` (the row follows an
  --- easing drawer and its tabs share it).
  function S.tabs(t, spec)
    -- The row's own name and width: the caller's, not the control's.
    local id, row_width = spec.tab_id or spec.id, spec.width_of or spec.width
    local list = type(spec.items) == "function" and spec.items() or spec.items
    local PAD, H = spec.pad or 11, spec.height or 64
    local growing = spec.growing == true
    local function width() return get(row_width) or 0 end
    local function slot() return (width() - 2 * PAD) / math.max(1, #list) end
    local labels = {}
    local function span(i)
      local l = labels[i]
      local w = (l and l.layout_width or (growing and 80 or 60)) + 4
      local x = (i - 1) * slot() + (slot() - w) / 2
      if not growing then x = x + PAD end
      return x, x + w
    end
    local indicator = ui.Item { id = id and id .. "-tab-indicator", y = H - 4, height = 3,
      stretch = theme.stretch.tab }
    local moving = morf.signal("eva." .. tostring(id) .. ".indicator.moving", false)
    local name = "eva." .. tostring(id) .. ".indicator"
    -- Where it belongs: placed at once until it first travels, then on a
    -- spring that carries its speed through a change of mind.
    local aim_x, aim_width = morf.signal(name .. ".x", 0), morf.signal(name .. ".width", 0)
    local travelled = morf.signal(name .. ".travelled", false)
    ui.claims(indicator, { motion = theme.spring.spatial,
      placed = { when = function() return not travelled:get() end, motion = { duration = 0 },
        set = { x = aim_x, width = aim_width } },
      moved = { set = { x = aim_x, width = aim_width } } })
    -- Set going once every label is there to be measured.
    local function follow()
      local still
      local shown = t.current
      morf.effect(name, function()
        local now = t.current
        if now < 1 then return end
        local l1, r1 = span(now)
        if now ~= shown then
          shown = now
          travelled:set(true)
          moving:set(true)
          if still then still:cancel() end
          still = morf.time.timer(theme.bounce.spatial.duration, function() still = nil moving:set(false) end, false)
        end
        aim_x:set(l1)
        aim_width:set(r1 - l1)
      end, { owner = indicator })
    end
    local line = { shape = "box", operation = "union", y = 7, height = 1,
      fill_color = function() return C().outlineVariant end }
    local field = { id = id and id .. "-tab-field", y = H - 8, height = 8,
      blend = function() return theme.motion.liquid_cards ~= false and moving:get() and 4 or 0 end,
      behavior = { blend = { duration = 200 } } }
    if growing then
      field.anchors = { left = true, right = true }
      line.anchors = { left = true, right = true }
    else
      field.x, field.width = 0, width
      line.x, line.width = PAD, function() return width() - 2 * PAD end
    end
    field[1] = ui.SdfShape(line)
    field[2] = ui.SdfShape { id = id and id .. "-tab-indicator-shape", shape = "box",
      operation = "smooth_union", top_left_radius = 1.5, top_right_radius = 1.5, track = indicator,
      fill_color = function() return C().primary end }
    return {
      indicator = indicator,
      background = ui.Sdf(field),
      container = function()
        if growing then
          return ui.Flex { anchors = { fill = true, bottom_margin = 4 }, direction = "row", padding = 0 }
        end
        return ui.Item { anchors = { fill = true } }
      end,
      place = function(i)
        if growing then return { width = 10, height = H - 4, layout = { grow = 1 } } end
        return { y = 4, height = H - 8, width = slot, x = function() return PAD + (i - 1) * slot() end }
      end,
      item = function(i, entry, s)
        local name = spec.item_id and spec.item_id(i, entry) or ("tab-" .. i)
        -- `icons_only` (a phone's row): no label, the icon centred.
        labels[i] = M.text { text = spec.icons_only and "" or entry.name,
          font_size = growing and theme.size.normal + 1 or theme.size.small,
          color = function() return s.current() and C().primary or C().onSurface end,
          behavior = { color = { duration = theme.duration.small } } }
        if i == #list then follow() end
        return ui.Item { anchors = { fill = true },
          draw.surface { anchors = { fill = true, top_margin = growing and 6 or 2, bottom_margin = growing and 1 or 2 },
            radius = 10,
            fill = function() return s.hovered() and C().onSurface:alpha(0.06) or C().onSurface:alpha(0) end,
            fill_motion = { duration = theme.duration.small },
            focus = function() return t.visual_focus and s.current() end, focus_width = 2,
            focus_color = function() return C().secondary end },
          ui.Column { anchors = { horizontal_center = true },
            y = spec.icons_only and math.floor((H - 8 - 28) / 2) or growing and 8 or 6, gap = growing and 4 or 3,
            align = "center",
            -- Every icon in the same box, so the labels share one baseline
            -- whatever an icon_build draws.
            M.centred(26, 28, entry.icon_build and entry.icon_build(s.current, name .. "-icon")
              or M.icon(entry.icon, 22, function() return s.current() and C().primary or C().onSurface end,
                { id = name .. "-icon", fill = s.current })),
            labels[i] },
        }
      end,
    }
  end

  -- Each archetype's widgets may have looks of their own, in
  -- widgets/<archetype>.lua: a function of (S, theme, M) that adds
  -- S.<widget>. The kit asks a widget's skin before its archetype's, slot
  -- by slot, so a widget's look fills what it draws and the archetype's
  -- skin the rest.
  for _, name in ipairs { "press", "selection" } do
    local ok, looks = pcall(require, "skins.eva-material.widgets." .. name)
    if ok then
      if type(looks) == "function" then looks(S, theme, M) end
    -- (Only its own absence is quiet: an error inside it, or in what it
    -- requires, is raised.)
    elseif not tostring(looks):find("`skins.eva-material.widgets." .. name .. "` is not available", 1, true) then
      error(looks, 0)
    end
  end

  require("themes.kit.widgets").fade(S,0.45)

  return S
end
