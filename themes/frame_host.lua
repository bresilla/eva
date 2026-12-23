-- Shared scene composition: the screen's frame (the skin's, a Panel's
-- `frame`), the bar, the desk and what stands over them; each theme's view
-- gives the frame's insets, its opening's rounding and what more it joins.
-- Input policies arrive as controller-built planes; the frame takes the
-- pointer only on its ground.
local ui=require("morf.ui")
local reveal=require("themes.reveal")

-- Past the `edge()` of the screen by `reach` and faded, then in place.
local function away(edge,reach)
  local function axis() return (edge()=="left" or edge()=="right") and "translate_x" or "translate_y" end
  return function() return {[axis()]=(edge()=="left" or edge()=="top") and -reach or reach,opacity=0} end,
    function() return {[axis()]=0,opacity=1} end
end

-- The part `node`, kept past the `edge()` of the screen by `reach` until it
-- arrives.
local function arriving(id,node,order,edge,reach)
  local hidden,rest=away(edge,reach)
  return reveal.part(ui.Item,{id=id,anchors={fill=true},node},order,hidden,rest)
end

-- The frame round the desk less the bands, joining the drawers, the rail,
-- `own.shapes`, the levels and the island; its opening `own.rounding`
-- round (`own.corner`, a corner's kind, in `own.corner_steps`) and first to arrive, the skin's marks with the rail.
local function frame(model,own,rail_edge)
  local theme=require("theme")
  local switcher=require("themes.switcher")
  local transition=require("themes.session").transition
  local hidden,rest=reveal.opening(model.desk,theme.LEFT,theme.BORDER,2*theme.ROUNDING)
  local shapes={}
  for _,drawer in ipairs(model.drawers) do shapes[#shapes+1]=drawer.shape end
  shapes[#shapes+1]=model.rail.shape
  for _,shape in ipairs(own.shapes or {}) do shapes[#shapes+1]=shape end
  shapes[#shapes+1]=model.levels.shape
  if model.island then shapes[#shapes+1]=model.island.shape end
  local opening={corner=own.corner or "round",corner_steps=own.corner_steps,radius=own.rounding,
    x=function() local x=model.desk() return x+theme.LEFT end,
    y=function() local _,y=model.desk() return y+theme.BORDER end,
    width=function() local _,_,w=model.desk() return w-theme.LEFT-theme.BORDER end,
    height=function() local _,_,_,h=model.desk() return h-2*theme.BORDER end}
  return require("lib.kit.widgets").panel {id="screen-frame",anchors={fill=true},exclusive=false,
    accessible_hidden=true,frame={id="frame",opening=opening,shapes=shapes,on_drawn=function(field,cut,marks)
      field.blend=theme.SEAM
      switcher.morph(field,"blend",theme.SEAM,transition and transition.seam)
      switcher.morph(cut,"radius",own.rounding,transition and transition.frame_rounding)
      reveal.adopt(cut,0,hidden,rest)
      if marks then
        local gone,back=away(rail_edge,theme.LEFT)
        reveal.adopt(marks,1,gone,back)
        switcher.fade(marks)
      end
    end}}
end

return function(model,insets,own)
  local theme=require("theme")
  local panels={id="opening",anchors={fill=true,left_margin=insets.left,top_margin=insets.top,
    right_margin=insets.right,bottom_margin=insets.bottom},clip=true}
  for _,node in ipairs(model.overlays) do panels[#panels+1]=node end
  local docked={id="keyboard-dock",anchors={fill=true,bottom_margin=theme.BORDER},clip=true}
  for _,drawer in ipairs(model.drawers) do
    local host=drawer.docked and docked or panels
    host[#host+1]=drawer.panel
  end
  local function rail_edge() return require("responsive").portrait() and "bottom" or "left" end
  local framed=frame(model,own or {},rail_edge)
  local desk={id="desk",x=function() local x=model.desk() return x end,
    y=function() local _,y=model.desk() return y end,
    width=function() local _,_,w=model.desk() return w end,
    height=function() local _,_,_,h=model.desk() return h end,
    arriving("arrival-levels",model.levels.node,1,function() return "right" end,theme.BORDER)}
  if model.island then desk[#desk+1]=model.island.node end
  desk[#desk+1]=ui.Item(panels)
  for _,trigger in ipairs(model.triggers) do desk[#desk+1]=trigger end
  -- The rail over the panels: it answers where the left panel carries it.
  desk[#desk+1]=arriving("arrival-rail",model.rail.node,1,rail_edge,theme.LEFT)
  local switcher=require("themes.switcher")
  for _,drawer in ipairs(model.drawers) do switcher.attach(drawer) end
  for _,node in ipairs {model.bar,model.rail.node,model.levels.node} do switcher.fade(node) end
  local bar=arriving("arrival-bar",model.bar,2,model.bar_edge or function() return "top" end,model.bar_reach or theme.BORDER)
  -- Over the frame, the bar and the panels, under the keyboard's dock.
  local above={id="above",anchors={fill=true}}
  for _,node in ipairs(model.above or {}) do above[#above+1]=node end
  return ui.Item {anchors={fill=true},framed,bar,ui.Item(desk),ui.Item(above),ui.Item(docked),switcher.blocker()}
end
