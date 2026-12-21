-- Morf draws snapshots while a bottom-edge drag is held. The compositor
-- receives a normal workspace command only after a completed swipe.
local morf=require("morf")
local ui=require("morf.ui")
local services=require("services")
local hypr=require("lib.compositor.hyprland")
local gesture=require("lib.kit.gesture")
local draw=require("lib.kit.draw")
local M={}
function M.new(root)
  local state=morf.state {active=false,offset=0,from=1,target=1}
  local pages,shots={},{}
  local generation=0
  local animation
  local drag_origin=0
  -- Along the bottom the pages lie side by side ("x"); along a side, where
  -- the rail stands upright, one above the other ("y").
  local axis="x"
  local by_window=false
  local wallpaper=require("workspace_wallpaper").new()
  -- Keep the real shell frame, rail and its decorations above the preview.
  local viewport=ui.Item {id="phone-workspace-preview",z=-1,clip=true,
    x=function() return select(1,require("bar").desk()) end,
    y=function() return select(2,require("bar").desk()) end,
    width=function() return select(3,require("bar").desk()) end,
    height=function() return select(4,require("bar").desk()) end,
    visible=function() return state.active end,
    on_destroyed=function() wallpaper.close() end}
  ui.reparent(viewport,root)
  local track=ui.Item {id="phone-workspace-track",anchors={fill=true}}
  ui.reparent(track,viewport)
  local style=morf.state {border=0,rounding=0,active="#ffffff",inactive="#808080"}
  local function refresh_style()
    if not hypr.options then return end
    hypr.options({"general:border_size","decoration:rounding","general:col.active_border",
      "general:col.inactive_border"},function(options)
      if not options then return end
      style.border=math.max(0,tonumber((options["general:border_size"] or {}).int) or 0)
      style.rounding=math.max(0,tonumber((options["decoration:rounding"] or {}).int) or 0)
      for _,kind in ipairs {"active","inactive"} do
        local gradient=(options["general:col."..kind.."_border"] or {}).gradient or ""
        local argb=gradient:match("^%s*(%x%x%x%x%x%x%x%x)")
        if argb then style[kind]="#"..argb:sub(3)..argb:sub(1,2) end
      end
    end)
  end
  refresh_style()
  local function width() return math.max(1,(select(3,require("bar").desk()))) end
  -- How far a page is along the axis the pages lie on.
  local function span()
    local _,_,w,h=require("bar").desk()
    return math.max(1,axis=="y" and h or w)
  end
  local capture=require("window_shots")
  local release=capture.release
  local function clear()
    generation=generation+1
    if animation then animation:stop() animation=nil end
    state.active=false
    for _,node in ipairs(pages) do ui.destroy(node) end
    for source in pairs(shots) do release(source) end
    pages,shots={},{}
  end
  local function neighbor(id,delta)
    local other={}
    local model=hypr.state.workspaces
    for i=1,model:len() do
      local row=model:get(i)
      if row.monitor~="" and row.monitor~=services.output() then other[row.id]=true end
    end
    local target=id+delta
    while target>0 and other[target] do target=target+delta end
    return math.floor(math.max(1,target))
  end
  local function page(id,position,queue)
    local C=require("theme").color
    local w,h=width(),select(4,require("bar").desk())
    local dx,dy=select(1,require("bar").desk()),select(2,require("bar").desk())
    local screen=(morf.screens or {})[1]
    local sw,sh=screen and screen.width or w,screen and screen.height or h
    local node=ui.Item {id="phone-workspace-page-"..position,width=w,height=h,clip=true,
      x=axis=="x" and position*w or 0,y=axis=="y" and position*h or 0,
      ui.Rect {anchors={fill=true},z=-2,color=function() return C.surface end},
      -- The real wallpaper covers the entire output, including the area
      -- behind the bar. Preserve that crop and origin inside this viewport.
      ui.Image {id="phone-workspace-wallpaper-"..position,x=-dx,y=-dy,width=sw,height=sh,
        z=-1,fill_mode="preserve_aspect_crop",
        source=wallpaper.source},
    }
    ui.reparent(node,track) pages[#pages+1]=node
    local mx,my,ratio=0,0,1
    local monitors=hypr.state.monitors
    for i=1,monitors:len() do
      local row=monitors:get(i)
      if row.name==services.output() then
        mx,my=row.x,row.y
        -- Fullscreen surfaces request width=0 (automatic). The screen
        -- reports the actual size, including Morf's current density.
        ratio=((screen and screen.width) or row.width/row.scale)/math.max(1,row.width/row.scale)
      end
    end
    local clients=hypr.state.clients
    local count=0
    for i=1,clients:len() do
      local c=clients:get(i)
      local here=by_window and c.address==id or (not by_window and c.workspace==id)
      if here and c.mapped~=false and not c.hidden and count<12
        and (position==0 or id~=state.from) then
        count=count+1
        local source=morf.signal("phone.workspace.shot."..generation.."."..position.."."..i,"")
        local decorated=not c.fullscreen or c.fullscreen==0
        local function border() return decorated and style.border*ratio or 0 end
        local function rounding() return decorated and style.rounding*ratio or 0 end
        local cw,ch=math.max(1,c.width*ratio),math.max(1,c.height*ratio)
        local card=ui.Item {id="phone-workspace-window-"..position.."-"..i,z=1,
          width=cw,height=ch,x=(c.x-mx)*ratio-dx,y=(c.y-my)*ratio-dy,
          draw.surface {id="phone-workspace-border-"..position.."-"..i,
            x=function() return -border() end,y=function() return -border() end,
            width=function() return cw+2*border() end,height=function() return ch+2*border() end,
            radius=function() return rounding()+border() end,
            fill=function() return c.active and style.active or style.inactive end},
          draw.clip({anchors={fill=true},
            draw.flat {anchors={fill=true},color=function() return C.surfaceContainer end},
            ui.Text {anchors={center_in=true},width=math.max(1,cw-24),
              text=c.title~="" and c.title or c.class,elide="right",horizontal_alignment="center",
              font_family=require("theme").font,color=function() return C.onSurface end},
            ui.Image {anchors={fill=true},fill_mode="stretch",source=function() return source:get() end},
          },"small",rounding),
        }
        ui.reparent(card,node)
        local identifier=capture.toplevel(c)
        if identifier then
          queue[#queue+1]={identifier=identifier,deliver=function(picture)
            shots[picture]=true source:set(picture)
          end}
        end
      end
    end
  end
  local next_id,previous_id
  local g={state=state}
  -- What the pages hold: a workspace each, or with `apps` one window each,
  -- most recently used on the way back.
  local function current()
    if not by_window then return services.workspace.active() end
    return (hypr.state.active_window or {}).address or ""
  end
  local function neighbours(from)
    if not by_window then return neighbor(from,-1),neighbor(from,1) end
    local list=require("windows_model").recent()
    local at=1
    for i,c in ipairs(list) do if c.address==from then at=i end end
    return (list[at%#list+1] or {}).address or from,(list[(at-2)%#list+1] or {}).address or from
  end
  function g.begin(direction,apps)
    direction=direction=="y" and "y" or "x"
    wallpaper.sync()
    -- Catch the displayed pose, retaining the snapshots while settling.
    if state.active and by_window==(apps==true) and state.from==current() and direction==axis then
      if animation then animation:stop() animation=nil end
      drag_origin=track["translate_"..axis] or 0
      return true
    end
    clear()
    axis=direction
    by_window=apps==true
    drag_origin=0 track.translate_x=0 track.translate_y=0
    refresh_style()
    state.from=current()
    state.target=state.from state.offset=0
    previous_id,next_id=neighbours(state.from)
    local queue={}
    page(state.from,0,queue) page(previous_id,-1,queue) page(next_id,1,queue)
    state.active=true
    local token=generation
    capture.take(queue,function() return token==generation end)
    return true
  end
  function g.update(delta)
    if not state.active then return end
    local size=span()
    local position=drag_origin+delta
    state.offset=math.max(-size,math.min(size,position))
    state.target=position<0 and next_id or previous_id
    if state.target==state.from then state.offset=state.offset*.2 end
    track["translate_"..axis]=state.offset
  end
  function g.finish(canceled,velocity,allowed)
    if not state.active then return end
    local commit=not canceled and math.abs(state.offset)>=span()*.35 and state.target~=state.from
    if not canceled and gesture.fling(state.offset,velocity) then
      -- Reversing a pull returns to the current workspace, without sending
      -- it in the direction of the earlier part of the gesture.
      commit=state.offset*(velocity or 0)>0 and state.target~=state.from
    end
    local target=state.target
    if commit then require("haptics").fire("commit") end
    local final=commit and (state.offset<0 and -span() or span()) or 0
    local property="translate_"..axis
    local landed=function()
      -- Native broker leases can retire while the preview is settling.
      -- Check at the last point before issuing the workspace command.
      if allowed and not allowed() then clear() return end
      if commit and by_window then
        require("windows_model").focus(target)
        clear()
      elseif commit and hypr.available() then
        -- Keep the destination preview until the compositor has accepted
        -- the switch. Clearing before the asynchronous command completes
        -- exposes the previous workspace for a frame.
        local token=generation
        hypr.dispatch("workspace",tostring(math.floor(target)),function()
          if token==generation then clear() end
        end)
      else
        if commit then services.workspace.go(math.floor(target)) end
        clear()
      end
    end
    animation=gesture.pose(track,{[property]=final},
      gesture.release(track[property] or 0,final,canceled and 0 or velocity,landed),
      require("lib.kit.motion").spring {stiffness=900,damping_ratio=1})
  end
  function g.cancel() clear() end
  return g
end
return M
