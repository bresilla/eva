-- eva's lock and greeter parts, for the widgets given the style class
-- `auth`: a round icon button (`circular`: lit while `spec.lit()` or
-- `suggested`, on the highest container when `raised`, its icon in the
-- alert's colour when `destructive`, filled from the middle while held), a
-- chip (`pill`: an icon and its `label`, `<id>-label`, `spec.label_width`
-- wide), a row (neither: an icon and its label from the start, lit while
-- `spec.lit()`), a plate (a box: `spec.color`, `spec.radius`) and a face
-- (an avatar on the primary container: `spec.shape`, turning while
-- `spec.turning()`, its initial `spec.letter_size`). A press pours
-- through the skin's press verb.
local ui = require("morf.ui")
local shapes = require("lib.theme.shapes")
local unicase = require("lib.util.unicase")
local has = require("lib.kit.archetypes.press").has

local MATERIAL = { tokens = "skins.eva-material.tokens" }

return function(S, theme, draw, look)
  look = look or MATERIAL
  local G = require("skins.eva-material.glyph")(require(look.tokens))
  local P = theme.P
  local function get(v) if type(v) == "function" then return v() end return v end
  local function role(name, near) return function() local p = P() return p[name] or p[near] end end
  local square = look.square == true
  -- A look with a size class of its own cuts every part as the skin does.
  local function cut(r) if look.size then return nil end return square and 0 or r end

  -- The ground of a press: its fill, a hairline where the look has one,
  -- and the skin's press poured over it.
  local function ground(t, props, radius, fill, edge)
    props.anchors = props.anchors or { fill = true }
    props.size, props.radius, props.fill = look.size or square and "none" or "full", cut(radius), fill
    props.fill_motion = { duration = 160 }
    if edge then props.border = { width = 1, color = edge } end
    local node = draw.surface(props)
    ui.reparent(draw.motion.press(t, function() return look.radius or cut(radius) end,
      function() return P().ink:alpha(.12) end, fill), node)
    return node
  end
  -- The skin's feedback over a press, where the look takes it.
  local function badge(t)
    if not look.feedback then return nil end
    return draw.motion.feedback(t, {})
  end

  -- A round button: its icon, a disc that fills while it is held.
  local function round(t, spec)
    local size = get(spec.width) or 44
    local raised, suggested = has(spec, "raised"), has(spec, "suggested")
    local function lit() return suggested or (spec.lit ~= nil and spec.lit() == true) end
    local fill = function()
      if lit() then return P().accent_fill end
      if raised then return P().track end
      if look.wash then return P().accent_fill:alpha(look.wash) end
      return t.hovered and P().track or P().surface_raised
    end
    local edge = look.edge and not (raised or suggested) and function() return P().accent_fill:alpha(look.edge) end
      or nil
    local hold = draw.surface { anchors = { center_in = true }, size = look.size or square and "none" or "full", radius = cut(size / 2),
      fill = function() return P().accent_fill end, visible = (spec.hold or 0) > 0,
      width = function() return t.holding and size or 0 end, height = function() return t.holding and size or 0 end,
      behavior = { width = { duration = spec.hold or 0 }, height = { duration = spec.hold or 0 } } }
    local base = ground(t, {}, size / 2, fill, edge)
    ui.reparent(hold, base)
    return {
      background = base,
      content = ui.Item { anchors = { fill = true },
        G.icon(spec.icon, math.floor(size * .5), function()
          if lit() or t.holding then return P().accent_ink end
          return has(spec, "destructive") and P().bad or P().ink
        end, { anchors = { center_in = true } }) },
      badge = badge(t),
    }
  end

  -- A chip: an icon and its label, on the secondary container.
  local function chip(t, spec)
    local h = get(spec.height) or 40
    local function n(v) return math.floor(h * v / 40 + .5) end
    local ink = role("onSecondaryContainer", "accent_soft_ink")
    local fill = look.chip_wash and function() return P().accent_fill:alpha(look.chip_wash) end or role("secondaryContainer", "accent_soft")
    local edge = look.chip_edge and function() return P().accent_fill:alpha(look.chip_edge) end or nil
    return {
      background = ground(t, {}, h / 2, fill, edge),
      content = ui.Item { anchors = { fill = true },
        ui.Row { anchors = { center_in = true }, gap = n(6), align = "center",
          G.icon(spec.icon, n(18), ink),
          G.text { id = spec.id and spec.id .. "-label", width = spec.label_width,
            elide = spec.label_width and "right" or nil, font_size = n(14), font_weight = 500, color = ink,
            text = spec.label } } },
      badge = badge(t),
    }
  end

  -- A row: an icon and its label from the start, lit while chosen.
  local function row(t, spec)
    local h = get(spec.height) or 44
    local function n(v) return math.floor(h * v / 44 + .5) end
    local function lit() return spec.lit ~= nil and spec.lit() == true end
    local function ink() return lit() and P().accent_ink or P().ink end
    local fill = function()
      if lit() then return P().accent_fill end
      if look.wash then return P().accent_fill:alpha(look.wash) end
      return P().surface_raised
    end
    local edge = look.edge and function() return P().accent_fill:alpha(look.edge) end or nil
    return {
      background = ground(t, {}, spec.radius or n(12), fill, edge),
      content = ui.Item { anchors = { fill = true },
        ui.Row { x = n(12), anchors = { vertical_center = true }, gap = n(10), align = "center",
          G.icon(spec.icon, n(20), ink), G.text { text = spec.label, font_size = n(15), color = ink } } },
      badge = badge(t),
    }
  end

  local press = S.Press
  function S.Press(t, spec, node)
    if spec.widget ~= "button" or not has(spec, "auth") then return press(t, spec, node) end
    if has(spec, "circular") then return round(t, spec) end
    if has(spec, "pill") then return chip(t, spec) end
    return row(t, spec)
  end

  -- A plate: a box on `spec.color`, its corners `spec.radius`.
  local box = S.box
  function S.box(spec)
    if not has(spec, "auth") then return box(spec) end
    local props = {}
    for k, v in pairs(spec) do
      if k ~= "variant" and k ~= "widget" and k ~= "color" and k ~= "radius" then props[k] = v end
    end
    props.size, props.radius, props.fill = look.plate or square and "none" or "small", cut(spec.radius or 0), spec.color
    return draw.surface(props)
  end

  -- A face: the account's picture, else its initial, on its shape.
  local avatar = S.avatar
  function S.avatar(spec, ...)
    if not has(spec, "auth") then return avatar(spec, ...) end
    local size = get(spec.size) or 52
    local path = shapes.path(get(spec.shape) or "circle", { segments = false })
    local image = get(spec.custom_image)
    if image == "" then image = nil end
    return ui.Item { id = spec.id, width = size, height = size,
      ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = path,
        fill_color = function() return P().accent_soft end,
        loop = function()
          if not (spec.turning and spec.turning()) then return nil end
          return { rotation = { to = 360, duration = 2400, hold = true } }
        end },
      image and ui.Image { anchors = { fill = true }, fill_mode = "preserve_aspect_crop", source = image,
        mask = ui.Path { anchors = { fill = true }, view_box = { 0, 0, 100, 100 }, d = path, fill_color = "#ffffff" } }
      or G.text { anchors = { center_in = true }, font_weight = 600,
        font_size = spec.letter_size or math.floor(size * .42),
        color = function() return P().accent_soft_ink end,
        text = function()
          if get(spec.show_initials) == false then return "" end
          return unicase.upper(unicase.first(tostring(get(spec.text) or "")))
        end } }
  end
end
