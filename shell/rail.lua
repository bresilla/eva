-- The workspace rail: a panel along the left edge (the bottom one under a
-- finger) holding a workspace indicator, wired to the workspace service and
-- the rail's settings. The theme's `rail` view gives its geometry and its
-- dress draws it (the indicator's look "rail", which gives `M.shape`).
local config=require("config")
local workspace=require("services").workspace
local V=require("themes").view("rail")
-- Nine workspaces per output, retaining Hyprland's decade-based IDs.
local M={COUNT=9,STRIDE=10}
-- How far past the frame a desk's target reaches; a touchpad's notch.
local NEAR,NOTCH_PX=8,15
local model={count=M.COUNT,active=workspace.active,occupied=workspace.occupied,
  enabled=function() return config.get("rail.enabled")~=false end,
  hold=function() return config.get("rail.hold") or 800 end,
  desk_size=function() local _,_,w,h=require("bar").desk() return w,h end,
  -- Under a finger the rail runs along the bottom edge: its y, in the rail's
  -- own space (which starts where the desk does), and where the edge starts.
  bottom=require("responsive").sheets(),
  edge=function() local _,_,_,h=require("bar").desk() return h end,
  start=function() return 0 end,
  base=function(id) return id-((id-1)%M.STRIDE) end,
  go=function(id) workspace.go(id) end,
  turn=function(steps) require("workspace_turn")(steps) end}
function M.geometry()
  local g=V.geometry(model)
  g.count,g.enabled=M.COUNT,model.enabled()
  return g
end
--- The span the rail takes along its edge, from and to, or nil with it off.
function M.span()
  local g=M.geometry()
  if not g.enabled then return nil end
  return g.top-g.gap/2,g.top+M.COUNT*(g.item+g.gap)-g.gap/2
end
--- A tap at `x` along the bottom edge: the workspace under it. False where
--- the rail is not there.
function M.tap(x)
  local g=M.geometry()
  if not (model.bottom and g.enabled) then return false end
  local desk_x=require("bar").desk()
  local slot=math.floor((x-desk_x-g.top+g.gap/2)/(g.item+g.gap))+1
  if slot<1 or slot>M.COUNT then return false end
  model.go(model.base(model.active())+slot-1)
  return true
end
function M.build()
  local theme=require("theme")
  local widgets=require("lib.kit.widgets")
  model.leftbar=require("leftbar")
  local B=model.bottom
  -- On a desk, past the frame; under a finger, the frame's band alone.
  local reach=B and theme.BORDER or theme.LEFT+NEAR
  local function g() return V.geometry(model) end
  local function slot() local G=g() return G.item+G.gap end
  local function id(i) return model.base(model.active())+i-1 end
  -- A finger along the slots scrubs through them: the one under a point.
  local function under(_,y)
    local G=g()
    local _,desk_y=require("bar").desk()
    return math.max(1,math.min(M.COUNT,math.floor((y-desk_y-G.top+G.gap/2)/slot())+1))
  end
  local indicator=widgets.workspace_indicator {
    -- A desk's way in; a phone's is the bottom strip (phone_gestures.lua).
    id=not B and "rail-hit" or nil, look="rail", rail=model, focus_policy="none",
    orientation=B and "horizontal" or "vertical", count=M.COUNT, spacing=0, padding=0,
    item_width=B and slot or reach, item_height=B and reach or slot,
    current=function() return model.active()-model.base(model.active())+1 end,
    occupied=function()
      local out={}
      for i=1,M.COUNT do if model.occupied(id(i)) then out[#out+1]=i end end
      return out
    end,
    names=function(i) return "Workspace "..id(i) end,
    on_activated=function(i) model.go(id(i)) end,
    -- The wheel turns the compositor's workspaces a notch at a time, a
    -- touchpad's pixels in notches.
    wheel=false,
    on_wheel=function(_,_,_,pixels,_,steps) model.turn((steps and steps~=0) and steps or (pixels or 0)/NOTCH_PX) end,
    on_panned=not B and require("workspace_scrub").pan {
      vertical=function() return true end, slot=under, go=function(i) model.go(id(i)) end } or nil,
  }
  local panel={id="rail",accessible_role="navigation",accessible_name="Workspaces",visible=model.enabled,
    edge=B and "bottom" or "left",size=reach,exclusive=false,ground=false,translate_x=0,behavior={},
    anchors=B and {bottom=true} or {left=true},center={indicator}}
  panel[B and "x" or "y"]=function() local G=g() return G.top-G.gap/2 end
  panel[B and "width" or "height"]=function() return M.COUNT*slot() end
  local node=widgets.panel(panel)
  M.shape=model.shape
  -- The left panel opening carries the rail out with it, to the strip on
  -- its far side: between the panel and the desk.
  if not B then
    require("kit").ride("rail",node,model.leftbar.drawer,
      function() return theme.SIDE_W+theme.STRIP/2+theme.LEFT/2 end)
  end
  return node
end
return M
