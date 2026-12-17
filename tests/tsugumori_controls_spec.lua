local test=morf.test
local function load()
 test.load("../shell/init.lua",{size={800,600},env={EVA_STYLE="tsugumori"},source=[[
  local ui=require("morf.ui")
  local kit=require("kit")
  morf.surface.height=600
  local value=morf.signal("level",0.5)
  local calls=0
  local panel=require("tabbed").new {id="sample",width=600,height=function() return 400 end,tabs={
   {key="one",name="First",build=function() return ui.Item {width=500,height=200,
     kit.pill {id="control",label="Action",width=150,on_clicked=function() calls=calls+1 end},
     ui.Item {y=70,kit.slider {id="level",width=200,value=function() return value:get() end,set=function(v) value:set(v) end}},
   } end},
   {key="two",name="Second",build=function() return kit.text {text="Second page"} end},
   {key="three",name="Third",build=function() return kit.text {text="Third page"} end},
  }}
  ui.Item {width=800,height=600,panel.content}
  panel.shown(true)
  morf.ipc.select=panel.select
  morf.ipc.calls=function() return calls end
 ]]})
 test.advance(100)
end
-- The mean colour of a node as drawn, or nil without a GPU.
local function tone(id)
  local frame, why = test.frame()
  if not frame then test.note("no GPU: " .. tostring(why)) return nil end
  local box = test.get(id)
  return frame.region { box.x + 2, box.y + 2, box.width - 4, box.height - 4 }.mean
end
test.it("Tsugumori buttons and sliders share reversible hover feedback",function()
 load()
 local before=test.get("control")
 local rest=tone("control")
 test.move("control") test.advance(200)
 local hot=tone("control")
 if rest then test.truthy(hot~=rest,"a hovered button looks the same") end
 test.near(test.get("control").x,before.x,0.01)
 test.near(test.get("control").width,before.width,0.01)
 test.click("control")
 test.eq(test.ipc("calls"),1)
 test.leave() test.advance(400)
 if rest then test.eq(tone("control"),rest,"the hover outlived the pointer") end
 test.move("level") test.advance(200)
 test.truthy(test.get("level").contains_pointer)
 test.leave() test.advance(400)
 test.eq(#test.logs("warn"),0)
end)
test.it("rapid tab changes reveal only the latest page and release the cover",function()
 load()
 test.ipc("select","two") test.advance(90)
 test.truthy(test.get("sample-page-curtain").visible)
 test.eq(test.get("sample-page-register").text,"02 / SECOND")
 test.truthy(test.get("sample-page-one").visible)
 test.advance(90) test.advance(25)
 test.truthy(test.get("sample-page-flash").opacity>0)
 if morf.env("EVA_THEME_SNAPSHOTS")=="1" then test.snapshot("tsugumori-page-flash.png") end
 test.ipc("select","three") test.advance(700)
 test.truthy(test.get("sample-page-three").visible)
 test.falsy(test.get("sample-page-two").visible)
 test.falsy(test.get("sample-page-curtain").visible)
 test.falsy(test.get("sample-page-register").visible)
 test.click("sample-tab-one") test.advance(700)
 test.truthy(test.get("sample-page-one").visible)
 test.click("control") test.eq(test.ipc("calls"),1)
 test.eq(#test.logs("error"),0)
 test.eq(#test.logs("warn"),0)
end)
