-- The window switcher (shell/window_switcher.lua) on the WindowSwitcher
-- archetype: the model's windows where its layout stands them, on a plate in
-- the middle of the screen that comes and goes as the theme brings a dialog
-- in place. The dress draws the plate, the choice and the cards.
local morf = require("morf")
local ui = require("morf.ui")
local theme = require("theme")
local V = {}

local NONE = { x = 0, y = 0, width = 0, height = 0 }

function V.build(model)
  local plate = model.plate
  local function slot(i)
    local row = model.rows:get(i)
    return row and model.slots:get()[row.address] or NONE
  end
  local function windows()
    local out = {}
    for i = 1, model.rows:len() do
      local row = model.rows:get(i)
      out[i] = { title = row.title, app = row.class, address = row.address, class = row.class,
        initial_class = row.initial_class, count = row.count }
    end
    return out
  end
  local function shown() return model.shown:get() end
  local opening = false
  local node, _, ctl = require("lib.kit.widgets").window_switcher { id = "switcher",
    accessible_name = "Window switcher", windows = windows, padding = 0, title_height = 0,
    x = function() return plate:get().x end, y = function() return plate:get().y end,
    width = function() return plate:get().width end, height = function() return plate:get().height end,
    visible = false, current = function() return model.index:get() end, hold = model.holding,
    place = function(i)
      return function() return slot(i).x end, function() return slot(i).y end,
        function() return slot(i).width end, function() return slot(i).height end
    end,
    on_current_changed = function(i) if not opening and i ~= model.index:get() then model.walk(i) end end,
    on_activated = function() if model.opened:get() then model.commit() end end,
    on_canceled = function() model.cancel() end,
    on_key_pressed = model.key,
    on_wheel = function(_, _, _, _, _, step) if shown() then model.wheel(step) end end,
  }
  local drawn = theme.motion.appear(node, shown, { id = "window-switcher" })
  node.visible = function() return model.opened:get() or drawn() end

  -- Until it shows, the pointer chooses nothing.
  local shield = ui.MouseArea { z = 1, visible = function() return model.opened:get() and not shown() end,
    x = function() return plate:get().x end, y = function() return plate:get().y end,
    width = function() return plate:get().width end, height = function() return plate:get().height end }
  local root = ui.Item { id = "window-switcher-root", anchors = { fill = true },
    visible = function() return model.opened:get() or drawn() end, node, shield,
    ui.MouseArea { anchors = { fill = true }, z = -1, visible = shown, on_clicked = function() model.cancel() end } }

  local was = false
  morf.effect("eva.switcher.open", function()
    local open = model.opened:get()
    if open == was then return end
    was = open
    if open then
      opening = true
      ctl.configure("count", model.rows:len())
      ctl.open(1)
      ctl.configure("current", model.index:get())
      opening = false
    else
      ctl.cancel()
      node.focus = false
    end
  end, { owner = root })

  return { node = root }
end

return V
