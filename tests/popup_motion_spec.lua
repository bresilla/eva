-- Popup motion through morf's popups: a menu and a bottom sheet come
-- in from the pose their skin's `popup_motion` gives them shut, rest at
-- their own, and play their exit before they leave the layer.
local test=morf.test
local REST={scale=1,scale_x=1,scale_y=1,translate_x=0,translate_y=0,opacity=1}
local function load(style)
  test.load("../shell/init.lua",{size={520,650},env={EVA_STYLE=style},source=[[
    local ui=require("morf.ui")
    local kit=require("kit")
    morf.surface.width,morf.surface.height=520,650
    local root=ui.Item {width=520,height=650}
    local opener=kit.widgets.push {id="opener",x=20,y=20,width=100,height=30,label="Menu"}
    ui.reparent(opener,root)
    local popups={
      menu=kit.widgets.menu {id="menu",width=200,items={{label="One"},{label="Two"}}},
      sheet=kit.widgets.bottom_sheet {id="sheet",root=root,width=400,height=200,text="Sheet"},
    }
    local KEYS={"scale","scale_x","scale_y","translate_x","translate_y","opacity"}
    local MORF={menu={"popover_menu","bottom",200},sheet={"bottom_sheet","center",400,200}}
    morf.ipc.open=function(name) popups[name].open(name=="menu" and opener or nil) end
    morf.ipc.close=function(name) popups[name].close("closed") end
    morf.ipc.pose=function(name)
      local n,out=popups[name].node,{}
      for _,k in ipairs(KEYS) do out[k]=n[k] end
      return out
    end
    morf.ipc.shut=function(name)
      local m=MORF[name]
      local pose=require("lib.kit.skin").find("popup_motion")(m[1],{placement=m[2],width=m[3],height=m[4]},
        {open=function() return false end,size=function() return 0 end})
      local out={}
      for _,k in ipairs(KEYS) do
        local v=pose[k]
        if type(v)=="function" then v=v() end
        out[k]=v
      end
      return out
    end
  ]]})
  test.advance(500)
end
local function expect(name,want,label)
  local pose=test.ipc("pose",name)
  for key,value in pairs(want) do
    test.near(pose[key],value,1e-3,("%s: %s = %s"):format(label,key,tostring(pose[key])))
  end
end
for _,style in ipairs { "material", "tsugumori", "pixel" } do
  for _,name in ipairs {"menu","sheet"} do
    test.it(style.." "..name.." comes in from its skin's pose and leaves back to it",function()
      load(style)
      local shut=test.ipc("shut",name)
      test.ipc("open",name)
      expect(name,shut,name.." as it opens")
      test.settle(2000)
      expect(name,REST,name.." at rest")
      test.ipc("close",name)
      test.advance(16)
      test.truthy(test.find {id=name,visible=true},"gone before its exit played")
      test.advance(1500)
      test.falsy(test.find {id=name,visible=true},"still in the layer after its linger")
      expect(name,shut,name.." shut")
      test.eq(test.logs("error"),{})
    end)
  end
end
