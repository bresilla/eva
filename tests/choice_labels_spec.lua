-- A choice on a Settings page shows its whole label: a label wider than its
-- button is one cut off.
--
--     evaa test tests/choice_labels_spec.lua

local test = morf.test

local function load(style)
  test.stub_run("task", { code = 0, stdout = "[]" })
  test.load("../shell/init.lua", { size = { 1920, 1080 }, env = { EVA_STYLE = style, EVA_DRY_RUN = "1",
    EVA_FAKE_SYSTEM = "1", EVA_FONT_FILE = "", LULE_A = "/nonexistent/lule", HYPRLAND_INSTANCE_SIGNATURE = false },
    source = [[
      require("services").here = function() return true end
      require("init")
    ]] })
  test.advance(1800)
end

-- What each label measures in full, from the unseen copy its control keeps
-- beside it (by the control's content and text), else from any copy.
local function naturals(nodes, by_handle)
  local mine, any = {}, {}
  for _, node in ipairs(nodes) do
    local box = by_handle[node.parent]
    if node.element == "Text" and node.opacity == 0 and box and box.width == 1 and box.height == 1 then
      local key = tostring(box.parent) .. "/" .. node.text
      mine[key] = math.max(mine[key] or 0, node.width)
      any[node.text] = math.max(any[node.text] or 0, node.width)
    end
  end
  return mine, any
end

local function cut()
  local nodes, by_handle, out = test.nodes(), {}, {}
  for _, node in ipairs(nodes) do by_handle[node.handle] = node end
  local mine, any = naturals(nodes, by_handle)
  for _, node in ipairs(nodes) do
    if node.element == "Text" and node.visible then
      local box = by_handle[node.parent]
      local full = (box and mine[tostring(box.parent) .. "/" .. node.text]) or any[node.text]
      if full and node.width < full - 1 then out[#out + 1] = node.text end
    end
  end
  return out
end

local PAGES = { "backups/more", "focus", "focus/mode", "network/proxy", "notifications", "input", "input/remap",
  "windows/rule", "assistant", "lock" }

local DATES = { None = true, NONE = true, Day = true, DAY = true, Short = true, SHORT = true, Long = true, LONG = true,
  ISO = true }

for _, style in ipairs { "material", "tsugumori", "pixel" } do
  test.it(style .. ": the bar's date choices are not cut off", function()
    load(style)
    test.ipc("settings", "bar")
    test.settle(1200)
    local dates = {}
    for _, label in ipairs(cut()) do
      if DATES[label] then dates[#dates + 1] = label end
    end
    test.eq(dates, {})
  end)
  test.it(style .. ": no label of a choice is cut off", function()
    load(style)
    for _, page in ipairs(PAGES) do
      test.ipc("settings", page)
      test.settle(1200)
      test.eq(cut(), {}, page)
    end
  end)
end
