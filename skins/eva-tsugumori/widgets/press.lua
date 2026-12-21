-- Tsugumori's segment: a segmented button's member, the one Press widget
-- of eva's that the skin package does not draw, with the theme's feedback.
-- The behaviour is the archetype's.
local morf = require("morf")
local unicase = require("lib.util.unicase")
local ui = require("morf.ui")
local draw = require("lib.kit.draw")
local stroke = require("skins.eva-tsugumori.strokes")

return function(S, theme, M, hud)
  local C = theme.color

  local function get(v) if type(v) == "function" then return v() end return v end

  local quick = { duration = 140, easing = "out_cubic" }

  local FS = theme.size.small

  local function none() return nil end

  local SLOTS = { "background", "content", "indicator", "icon", "label", "badge" }

  local function full(slots)
    for _, name in ipairs(SLOTS) do if slots[name] == nil then slots[name] = none end end
    return slots
  end

  local function H(t) return (t.height and t.height > 0) and t.height or 32 end

  -- The press feedback: skins.lua's, shared by every press.
  local shared = S.feedback

  local function feedback(t, id) return shared(t, id) end

  --- A caption in caps that rolls up through a strip of marks when the
  --- pointer arrives (the theme's button label). `text` a string or fn.
  local function caption(t, text, ink, size, available)
    size = size or FS
    local function words() return unicase.upper(tostring(get(text) or "")) end
    local measure=not available and M.menu_label {text=words,font_size=size,height=18,opacity=0} or nil
    local function width() return available and available() or math.max(1,(measure.layout_width or 0)+2) end
    local strip = ui.Column { y = -36, gap = 0,
      M.menu_label { text = "/ / / / / / / /",width=width,elide="right",font_size = size, height = 18, color = ink },
      M.menu_label { text = "+ | + | + | + |",width=width,elide="right",font_size = size, height = 18, color = ink },
      M.menu_label { text = words,width=width,elide="right",font_size = size, height = 18, color = ink } }
    local node = ui.Item { width = width, height = 18, clip = true, strip,
      measure and ui.Item {width=1,height=1,clip=true,measure} or nil }
    local was, running = false, nil
    morf.effect("tsugumori.press.caption." .. tostring(strip), function()
      local now = t.hovered
      if was == now then return end
      was = now
      if running then running:stop() running = nil end
      if now then
        running = morf.animation.play { { node = strip, property = "y", from = 0, to = -36, duration = 340,
          easing = "out_cubic" } }
      else strip.y = -36 end
    end, { owner = strip })
    return node
  end

  --- An icon and a rolling caption in a row, centred (or from `start`).
  local function legend(t, spec, ink, o)
    o = o or {}
    local glyph=o.icon
    if glyph==nil then glyph=spec.icon end
    local text = o.label ~= nil and o.label or spec.label
    local before,after={},{}
    if o.pre then before[#before+1]=o.pre end
    if glyph then before[#before+1]=M.icon(glyph,o.glyph or 17,o.icon_ink or ink) end
    if o.post then after[#after+1]=o.post end
    local measure=M.menu_label {text=function() return unicase.upper(tostring(get(text) or "")) end,
      font_size=o.size or FS,height=18,opacity=0}
    local bare=not (text and text~="")
    return require("lib.kit.archetypes.press").caption {width=spec.width,height=function() return H(t) end,
      gap=o.gap or 8,left=o.start or (bare and 0 or nil),right=o.end_space or (bare and 0 or nil),
      align=o.start and "start" or nil,
      before=before,after=after,measure=measure,
      label_visible=function() local s=get(text) return s~=nil and s~="" end,
      label=text and text~="" and function(w) return caption(t,text,ink,o.size,w) end or nil}
  end

  --- A segment of a linked row (`position`): square cells sharing their
  --- frames; the chosen one a lit block. A layout's own segment (no
  --- label, no icon) gets only the feedback.
  function S.segment(t, spec)
    if not spec.label and not spec.icon then return { badge = feedback(t, spec.id) } end
    local pos = spec.position
    local function ink() return t.checked and C.onPrimary or C.onSurface end
    return full {
      background = ui.Item { anchors = { fill = true, left_margin = (pos == "middle" or pos == "last") and -1 or 0 },
        draw.surface { anchors = { fill = true }, size = "none",
          fill = function() return t.checked and C.primary or C.surfaceContainerHigh end, fill_motion = quick,
          border = { width = 1, color = function() return t.checked and C.primary or stroke(C, "idle") end } } },
      content = legend(t, spec, ink),
      badge = feedback(t, spec.id),
    }
  end
end
