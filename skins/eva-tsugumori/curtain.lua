-- A solid accent cover, never a fade over the controls. The cover retracts
-- to the right after the panel arrives. Only numeric scene properties move.
local ui = require("morf.ui")
local draw = require("lib.kit.draw")
local fx = require("skins.tsugumori.fx")
-- Fictional unit call signs: each drawer has its own stable identity.
local units = {
  dashboard = {"ツクヨミ", "TSUKUYOMI", "001"},
  sidebar = {"ライデン", "RAIDEN", "002"},
  leftbar = {"シラヌイ", "SHIRANUI", "003"},
  bottom = {"カゲロウ", "KAGEROU", "004"},
  capture = {"ハヤブサ", "HAYABUSA", "005"},
  launcher = {"ハガネ", "HAGANE", "006"},
  session = {"アマテラス", "AMATERASU", "007"},
  keyboard = {"コダマ", "KODAMA", "008"},
  polkit = {"コンゴウ", "KONGOU", "009"},
  keyring = {"ヤタガラス", "YATAGARASU", "010"},
  authsteps = {"ムラサメ", "MURASAME", "011"},
}
return function(theme, host, id)
  local C = theme.color
  local unit = units[id:gsub("^drawer%-", "")] or {"ツクモ", "TSUKUMO", "000"}
  local function ink() return C.onPrimary end
  local function text(value, props)
    props.text, props.color = value, ink
    props.font_family = props.font_family or theme.font
    return ui.Text(props)
  end
  local cover = draw.flat {
    id = id .. "-curtain", z = 100, clip = true,
    x = 0, y = 0,
    width = host.width,
    -- The panel's whole box, the size it grows to included, from its first frame.
    height = function() return math.max(1, host.layout_height or 0, host.height_target or 0) end,
    visible = false,
    color = function() return C.primary end,
    -- Ignore presses on covered controls, including during interrupted exits.
    require("themes.kit.widgets").shield { anchors = { fill = true } },
    ui.Column { anchors = { center_in = true }, align = "center", gap = 8,
      text(unit[1], {id=id.."-unit-name",font_size=32,font_weight=500,letter_spacing=3,
        font_family="M+1 Nerd Font, Noto Sans CJK JP, Noto Sans JP, sans-serif"}),
      text(unit[2], {id=id.."-unit-callsign",font_size=10,letter_spacing=2,opacity=.72}),
    },
    text("TS / "..unit[3], { x = 22, anchors = { bottom = true, bottom_margin = 20 }, font_size = 11 }),
    text("SYSTEM\nREGISTER", { anchors = { right = true, right_margin = 20, top = true, top_margin = 20 }, font_size = 11 }),
  }
  -- Registration brackets 8 px inside each corner.
  ui.reparent(fx.brackets { leg = 10, weight = 2, ink = ink, gap = -8 }.node, cover)
  ui.reparent(cover, host)
  return cover, unit
end
