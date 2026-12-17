-- eva's desktop vocabulary (lib.kit.skin.vocabulary): the widget names its
-- layouts build that morf's contract does not, its Material colour names
-- over morf's roles, and what a skin package draws for each: morf's widget
-- of the same kind where there is one, else Material's drawing.
local M = {}

--- Each Material colour name eva reads, as the morf role it stands for.
M.ROLES = {
  surface = "surface", background = "surface", surfaceDim = "surface_side", surfaceBright = "surface_raised",
  surfaceContainerLowest = "surface_content", surfaceContainerLow = "surface_raised",
  surfaceContainer = "surface_side", surfaceContainerHigh = "surface_top", surfaceContainerHighest = "track",
  surfaceVariant = "track", onSurface = "ink", onBackground = "ink", onSurfaceVariant = "ink_dim",
  outline = "line_strong", outlineVariant = "line", inverseSurface = "surface_inverse",
  inverseOnSurface = "ink_inverse", inversePrimary = "accent_soft", surfaceTint = "accent_fill",
  primary = "accent_fill", onPrimary = "accent_ink", primaryContainer = "accent_soft",
  onPrimaryContainer = "accent_soft_ink", secondary = "focus", onSecondary = "accent_ink",
  secondaryContainer = "accent_soft", onSecondaryContainer = "accent_soft_ink",
  error = "bad", onError = "bad_ink", shadow = "shade", scrim = "scrim",
}

local CIRCLE = "flat circular"
--- morf's widget each of eva's is drawn as, and the variant it adds.
M.ALIAS = {
  push = { "button" }, suggested = { "button", "suggested" }, destructive = { "button", "destructive" },
  flat = { "button", "flat" }, text = { "button", "flat" }, raised = { "button" }, outlined = { "button" },
  tonal = { "button" }, elevated = { "button" }, pill = { "button", "pill" }, circular = { "button", "circular" },
  icon = { "button", CIRCLE }, close = { "button", CIRCLE }, help = { "button", CIRCLE },
  back = { "button", CIRCLE }, forward = { "button", CIRCLE }, copy = { "button", "flat" },
  loading = { "button" }, repeat_button = { "button" }, hold_button = { "button" }, keycap = { "button" },
  fab = { "button", "suggested circular" }, extended_fab = { "button", "suggested pill" },
  speed_dial_item = { "button", "circular" }, tile = { "button" }, card_action = { "button", "flat" },
  row_activation = { "button", "flat" }, link = { "link_button" }, toggle = { "toggle_button" },
  toggle_group_member = { "toggle_button" }, disclosure_button = { "toggle_button", "flat" },
  chip_assist = { "button", "pill" }, chip_filter = { "toggle_button", "pill" }, chip_input = { "button", "pill" },
  chip_suggestion = { "button", "pill" }, tag = { "button", "pill" }, rating_star = { "toggle_button", "flat" },
  checkbox = { "check_button" }, radio = { "check_button" },
  check_menu_item = { "menu_item" }, radio_menu_item = { "menu_item" },
  slider = { "scale" }, vertical_slider = { "scale" }, discrete_slider = { "scale" }, log_slider = { "scale" },
  fader = { "scale" }, seek_bar = { "scale" }, volume = { "scale" }, brightness = { "scale" }, zoom = { "scale" },
  scrubber = { "scale" }, level_control = { "scale" }, scroll_bar = { "scrollbar" },
  segmented = { "toggle_group" }, carousel_dots = { "carousel_indicator_dots" },
  menu = { "popover_menu" }, context_menu = { "popover_menu" }, menu_bar_menu = { "popover_menu" },
  submenu = { "popover_menu" }, rich_tooltip = { "popover" }, hover_card = { "popover" },
  dropdown_list = { "popover" }, autocomplete_list = { "popover" }, message_dialog = { "alert_dialog" },
  password = { "password_entry" }, search = { "search_entry" }, text_area = { "text_view" },
  url = { "entry" }, email = { "entry" }, numeric_entry = { "entry" }, otp = { "entry" }, tag_input = { "entry" },
  mentions = { "entry" }, filter_field = { "entry" }, code_input = { "entry" }, inline_rename = { "editable_label" },
  scroll_view = { "scrolled_window" }, scroll_area = { "scrolled_window" },
  list = { "list_view" }, virtual_list = { "list_view" }, file_list = { "list_view" }, boxed_list = { "list_box" },
  data_table = { "column_view" }, tree_table = { "column_view" },
  accordion = { "expander" }, collapsible_header = { "expander" }, collapsible_section = { "expander" },
  details = { "expander" }, show_more = { "expander" }, collapsible_card = { "expander" }, fold_out = { "expander" },
  tree_node = { "tree_expander" }, split_pane = { "paned" }, tab_pages = { "tab_view" },
}

--- The desktop's own parts a package may draw, as `desk_<part>` among its
--- drawings, called as the kit calls Material's: `heading(props, extras)`
--- (a ui.Text's props; `extras` eva's own: level, active, scope, ..., and
--- `ink`, the colour a filled ground asks for, which a heading should take),
--- `subtitle`, `section_label`, `menu_label` and `card` (a ui.Text's or a
--- ui.Rect's props), `gauge(spec)`, `meter(spec)`, `decor(name, spec)`, and
--- the views `frame` and `rail` (what `themes.view` returns for them).
M.PARTS = { "heading", "subtitle", "section_label", "menu_label", "card", "gauge", "meter", "decor", "frame", "rail" }

local EXTRAS = { "active", "reveal_delay", "scope", "level", "ink", "decode_lead", "decode_stagger", "viewport",
  "still", "morph" }

--- Part `name` as the package draws it (`own`), in the kit's place.
function M.part(name, own)
  if name ~= "heading" then return own end
  return function(props)
    local extras = {}
    for _, key in ipairs(EXTRAS) do extras[key], props[key] = props[key], nil end
    if not extras.still then
      props.accessible_role, props.accessible = "heading", { level = extras.level == "section" and 2 or 1 }
    end
    return own(props, extras)
  end
end

-- What a layout draws itself: Material's keyboard ring alone, as Material has it.
local OWN = { area = true, segment = true, shield = true }
local HOLDS_OWN = { "Press", "Disclosure", "Plane", "Control" }

local function archetypes()
  local out = {}
  for group, names in pairs(require("themes.kit.widgets").NAMES) do
    for _, name in ipairs(names) do out[name] = group end
  end
  return out
end

local function variant_of(spec, added)
  return function()
    local v = spec.variant
    if type(v) == "function" then v = v() end
    if type(v) == "table" then v = table.concat(v, " ") end
    return (v and v ~= "") and (added .. " " .. v) or added
  end
end

local function slots(draw, t, spec, node, send)
  if type(draw) == "function" then return draw(t, spec, node, send) end
  local out = {}
  for slot, fill in pairs(draw or {}) do out[slot] = fill(t, spec, node, send) end
  return out
end

local function alias(S, archetype, target, added)
  return function(t, spec, node, send)
    local as = setmetatable({ widget = target }, { __index = spec })
    if added then as.variant = variant_of(spec, added) end
    return slots(S[target] or S[archetype], t, as, node, send)
  end
end

--- Registers the vocabulary, its defaults drawn by `material` (Material's
--- skins in eva's live colours, by name, else its archetype's, which knows
--- the name): every desktop name morf has no drawing of its own for.
--- Whether `name` is one of eva's own widgets (themes.kit.widgets NAMES).
local desktop
function M.desktop(name)
  desktop = desktop or archetypes()
  return desktop[name] ~= nil
end

function M.register(material)
  local group, core = archetypes(), {}
  local skin = require("lib.kit.skin")
  for _, vocabulary in ipairs(skin.vocabularies()) do
    if vocabulary.name ~= "desktop" then
      for _, name in ipairs(vocabulary.widgets) do core[name] = true end
    end
  end
  local widgets = {}
  for name in pairs(group) do
    if not core[name] then widgets[#widgets + 1] = name end
  end
  for _, part in ipairs(M.PARTS) do widgets[#widgets + 1] = "desk_" .. part end
  table.sort(widgets)
  skin.vocabulary("desktop", { widgets = widgets, names = M.ROLES, draw = { function(S)
    for _, name in ipairs(widgets) do
      local a = M.ALIAS[name]
      if group[name] == nil then a = false end
      if a then S[name] = alias(S, group[name], a[1], a[2])
      elseif group[name] then S[name] = material[name] or material[group[name]] end
    end
  end } })
  return widgets
end

--- Over a package's finished drawings: an area, a segment or a shield a
--- layout draws itself gets Material's ring alone, and no disabled fade.
function M.glue(material)
  return function(S)
    for _, archetype in ipairs(HOLDS_OWN) do
      local package = S[archetype]
      if material[archetype] ~= nil then
        S[archetype] = function(t, spec, node, send)
          if OWN[spec.widget] then return slots(material[archetype], t, spec, node, send) end
          return slots(package, t, spec, node, send)
        end
      end
    end
  end
end

return M
