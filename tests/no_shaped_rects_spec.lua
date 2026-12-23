-- No plate of eva is a shaped rectangle: a ui.Rect with corners, a border
-- or a shadow is a field (lib.kit.draw: draw.surface, draw.region,
-- draw.clip), cut, edged and lifted as the skin in use says; what stays a
-- rectangle is a flat fill. As morf's own library keeps it
-- (library/tests/kit_no_shaped_rects_spec.lua there).
local test = morf.test

-- Every shaped rectangle built while the configuration runs, by where it
-- was made, the property that shapes it and its id.
local HOST = [[
  local ui = require("morf.ui")
  local made = setmetatable({}, { __mode = "k" })
  local function shaping(props)
    if type(props) ~= "table" then return nil end
    for key, value in pairs(props) do
      if type(key) == "string" and value ~= nil
        and (key:match("radius$") or key == "border_width" or key:match("^shadow")) then return key end
    end
  end
  -- The file and line `level` calls up, as an error raised there names them.
  local function at(level)
    local _, message = pcall(function() error("@", level) end)
    return tostring(message):match("^(.-:%d+): @$")
  end
  local host = (at(4) or ""):match("^(.-):%d+$")
  -- The first place up the stack outside this host and morf's kit.
  local function caller()
    for level = 5, 18 do
      local place = at(level)
      local file = place and place:match("^(.-):%d+$")
      if file and file ~= host and not file:find("lib/kit/", 1, true) then
        return (place:gsub("^.*/eva[^/]*/", ""))
      end
    end
    return "?"
  end
  local make = ui.Rect
  ui.Rect = function(props)
    local key = shaping(props)
    local node = make(props)
    if key then made[node] = ("%s %s%s"):format(caller(), key, props.id and (" #" .. props.id) or "") end
    return node
  end
  require("init")
  morf.ipc.shaped = function()
    local out, seen = {}, {}
    for _, line in pairs(made) do
      if not seen[line] then seen[line] = true out[#out + 1] = line end
    end
    table.sort(out)
    return out
  end
]]

-- The keys at the top of the table opening at `at` in `text`.
local function keys_at(text, at)
  local keys, depth, i = {}, 0, at
  while i <= #text do
    local c, two = text:sub(i, i), text:sub(i, i + 1)
    if c == '"' or c == "'" then
      i = i + 1
      while i <= #text and text:sub(i, i) ~= c do
        if text:sub(i, i) == "\\" then i = i + 1 end
        i = i + 1
      end
    elseif two == "--" then
      i = text:find("\n", i, true) or #text
    elseif two == "[[" then
      i = select(2, text:find("]]", i, true)) or #text
    elseif c == "{" or c == "(" or c == "[" then
      depth = depth + 1
    elseif c == "}" or c == ")" or c == "]" then
      depth = depth - 1
      if depth == 0 then break end
    elseif depth == 1 and c:match("[%a_]") and not text:sub(i - 1, i - 1):match("[%w_.]") then
      local word, sign = text:match("^([%a_][%w_]*)%s*(=?=?)", i)
      if sign == "=" then keys[#keys + 1] = word end
      i = i + #word - 1
    end
    i = i + 1
  end
  return keys
end

local function shaping(key)
  return key:match("radius$") or key == "border_width" or key:match("^shadow")
end

-- Where `text` (named `name`) builds a ui.Rect with corners, a border or a
-- shadow.
local function shaped(text, name, out)
  for start, open, after in text:gmatch("()ui%.Rect%s*([{(])()") do
    local line_start = text:sub(1, start):match(".*\n()") or 1
    local at = after - 1
    if open == "(" then
      local var = text:match("^%(%s*([%a_][%w_]*)%s*%)", at)
      local brace = text:match("^%(%s*(){", at)
      if var then
        local _, e = text:find("local%s+" .. var .. "%s*=%s*{")
        at = e
      else
        at = brace
      end
    end
    if at and not text:sub(line_start, start - 1):find("--", 1, true) then
      for _, key in ipairs(keys_at(text, at)) do
        if shaping(key) then
          local _, lines = text:sub(1, start):gsub("\n", "")
          out[#out + 1] = ("%s:%d"):format(name, lines + 1)
          break
        end
      end
    end
  end
  return out
end

test.it("finds a rectangle with corners, a border or a shadow", function()
  test.eq(table.concat(shaped(table.concat({
    'ui.Rect { radius = 2, color = "red" }',
    "ui.Rect { width = 4, ui.Text { radius = 3 } }",
    "local p = { top_left_radius = 1 }",
    "ui.Rect(p)",
    "ui.Rect({ shadow_blur = 4 })",
    "ui.Rect { height = 1, border_color = \"red\" }",
    "-- ui.Rect { radius = 9 }",
    "draw.surface { size = \"small\", radius = 4 }",
  }, "\n"), "t", {}), ", "), "t:1, t:4, t:5")
end)

-- Every file once: a folder linked into another is read where it lives.
test.it("builds no shaped rectangle anywhere in its source", function()
  local out, files, read = {}, 0, {}
  for _, dir in ipairs { "themes", "skins", "models", "helpers", "lib", "shell", "lock", "greet", "apps" } do
    for _, pattern in ipairs { "/*.lua", "/*/*.lua", "/*/*/*.lua", "/*/*/*/*.lua" } do
      for _, path in ipairs(morf.fs.glob(dir .. pattern)) do
        local text = morf.fs.read(path) or ""
        if not read[text] then
          read[text], files = true, files + 1
          shaped(text, path, out)
        end
      end
    end
  end
  test.truthy(files > 300, "the scan read no files")
  test.eq(table.concat(out, ", "), "")
end)

local function check(part, style, size, args)
  test.load("../" .. part .. "/init.lua", { source = HOST, size = size, args = args,
    env = { EVA_STYLE = style, EVA_DRY_RUN = "1", EVA_WALLPAPER = "", GREETD_SOCK = false } })
  test.advance(1200)
  local found = test.ipc("shaped")
  test.truthy(#test.nodes() > 50, "the " .. part .. " drew nothing to walk")
  test.eq(#found, 0, ("%s in %s draws shaped rectangles: %s"):format(part, style, table.concat(found, ", ")))
end

for _, style in ipairs { "material", "tsugumori", "pixel" } do
  test.describe(style, function()
    test.it("the shell draws no plate as a shaped rectangle", function()
      check("shell", style, { 1920, 1080 })
    end)
    test.it("the phone shell draws no plate as a shaped rectangle", function()
      check("shell", style, { 868, 1932 })
    end)
    test.it("the lock draws no plate as a shaped rectangle", function()
      check("lock", style, { 1920, 1080 }, { "window", "preview" })
    end)
    test.it("the phone lock draws no plate as a shaped rectangle", function()
      check("lock", style, { 868, 1932 }, { "window", "preview" })
    end)
    test.it("the greeter draws no plate as a shaped rectangle", function()
      check("greet", style, { 1920, 1080 }, { "preview" })
    end)
  end)
end
