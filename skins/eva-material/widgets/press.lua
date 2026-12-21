-- Material's segment: a segmented button's member, the one Press widget
-- of eva's that the skin package does not draw. The behaviour is the
-- archetype's.
local morf = require("morf")
local ui = require("morf.ui")

return function(S, theme, M)
  local function C() return theme.color end

  local function get(v) if type(v) == "function" then return v() end return v end

  local function fade() return { duration = theme.duration.small, easing = theme.ease.standard } end

  -- The shape spring: quick, overshooting a little as a press lets go.
  local function bounce() return theme.spring.press end

  local function none() return nil end

  local SLOTS = { "background", "content", "indicator", "icon", "label", "badge" }

  local function full(slots)
    for _, name in ipairs(SLOTS) do if slots[name] == nil then slots[name] = none end end
    return slots
  end

  local function H(t) return (t.height and t.height > 0) and t.height or 40 end

  -- The keyboard's ring: a 2 px secondary outline inside the edge.
  local function ring(t, radius)
    return function()
      return ui.Rect { anchors = { fill = true, margins = 1 }, z = 50, color = "transparent", radius = radius,
        border_width = 2, border_color = function() return C().secondary end,
        visible = function() return t.visual_focus end }
    end
  end

  -- The state layer: the content colour over the container at 8 % under
  -- the pointer and 10 % pressed (M3's hover and pressed opacities).
  local function layer(t, container, ink)
    return function()
      local c, over = get(container), get(ink)
      if c == nil then return over:alpha(t.down and 0.10 or (t.hovered and 0.08 or 0)) end
      if t.down then return c:mix(over, 0.10) end
      if t.hovered then return c:mix(over, 0.08) end
      return c
    end
  end

  --- The content of a button: a leading icon, the label (Label Large), a
  --- trailing icon; centred.
  local function content(t, spec, ink, o)
    o = o or {}
    local lead=o.lead
    if lead==nil then lead=spec.icon end
    local label = o.label ~= nil and o.label or spec.label
    local gap, glyph = o.gap or 8, o.glyph or 18
    local has_label = label and label ~= ""
    local measure=M.text {text=label or "",font_size=o.size or theme.size.normal,
      font_weight=o.weight or 500,opacity=0}
    local before,after={},{}
    if o.pre then before[#before+1]=o.pre end
    if lead then before[#before+1]=M.icon(lead,glyph,o.lead_ink or ink,{fill=o.lead_fill}) end
    if o.trail then after[#after+1]=M.icon(o.trail,o.trail_size or 18,o.trail_ink or ink) end
    if o.post then after[#after+1]=o.post end
    local side=not has_label and 0 or nil
    return require("lib.kit.archetypes.press").caption {width=spec.width,height=function() return H(t) end,
      gap=gap,left=side,right=side,measure=measure,before=before,after=after,
      label_visible=function() local s=get(label) return s~=nil and s~="" end,
      label=has_label and function(w)
        return M.text {text=label,width=w,elide="right",font_size=o.size or theme.size.normal,
          font_weight=o.weight or 500,color=ink}
      end or nil}
  end

  --- A segmented button's segment (`position`): an outline shared with
  --- its neighbours, round at the row's ends; chosen, the secondary
  --- container with a tick that slides in before the label. A layout's own
  --- segment (no label, no icon) gets only the ring.
  function S.segment(t, spec)
    if not spec.label and not spec.icon then
      return { indicator = ring(t, function() return math.min(16, H(t) / 2) end) }
    end
    local pos = spec.position
    local l = (pos == nil or pos == "first") and function() return H(t) / 2 end or 0
    local r = (pos == nil or pos == "last") and function() return H(t) / 2 end or 0
    local function ink() return t.checked and C().onSecondaryContainer or C().onSurface end
    return full {
      background = ui.Rect { anchors = { fill = true, left_margin = (pos == "middle" or pos == "last") and -1 or 0 },
        top_left_radius = l, bottom_left_radius = l, top_right_radius = r, bottom_right_radius = r,
        color = layer(t, function() return t.checked and C().secondaryContainer or C().surface end, ink),
        border_width = 1, border_color = function() return C().outline end,
        behavior = { color = fade() } },
      content=content(t,spec,ink,{lead=false,gap=0,size=theme.size.small,
        pre=ui.Item { height = 18, width = function() return t.checked and 24 or 0.001 end, clip = true,
          opacity = function() return t.checked and 1 or 0 end,
          behavior = { width = bounce(), opacity = fade() },
          M.icon("check", 18, ink) }}),
      indicator = ring(t, function() return H(t) / 2 end),
    }
  end
end
