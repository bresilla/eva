-- Lock and greet share one form. The controller owns secrets and submission;
-- this module only arranges the account, entry and status above the keyboard.
local morf=require("morf")
local base_ui=require("morf.ui")
local M={}

-- The form follows the controller: waiting while `busy`, refused when it
-- shakes, asking again after a wait that ends without a refusal.
local function follow(form,ctx)
  local untracked=require("lib.kit.props").untracked
  local name,was=ctx.prefix..".form."..form.ctl.id,false
  morf.effect(name..".busy",function()
    local busy=ctx.busy:get()
    if busy==was then return end
    was=busy
    untracked(function()
      if busy then form.submit(math.max(1,ctx.typed:get()))
      elseif form.t.phase=="pending" then form.ask() end
    end)
  end,{owner=form.node})
  morf.effect(name..".shake",function()
    if ctx.shake:get()~=1 then return end
    untracked(function()
      if form.t.phase~="pending" then form.submit(1) end
      form.result(false,"")
    end)
  end,{owner=form.node})
end

--- The password's field: morf's lock form, its length the controller's
--- `typed` (the secret is the controller's), a press over it that brings
--- the keyboard and one on its submit plate.
function M.password(ctx)
  local ui,s=ctx.ui or base_ui,ctx.s
  local W,H=ctx.width,ctx.height
  -- A package's field has no lock at its head.
  local inset=require("themes").current.own and s(52) or s(20)
  local dot=math.min(s(require("themes").current.password_mark or 10),math.max(1,math.floor((W-s(120))/ctx.max_dots*.65)))
  local node,form=require("lib.kit.widgets").lock_form {
    id=ctx.prefix.."-form",width=W,height=H,field_height=H,padding=0,field_inset=inset,field_radius=s(16),
    dots=ctx.max_dots,dot_size=dot,dot_gap=math.max(1,math.floor(dot*.45)),
    placeholder=ctx.placeholder or "Password",icon=ctx.icon_name or "lock",font_size=s(16),icon_size=s(22),icon_fill=true,
    length=function() return ctx.typed:get() end}
  follow(form,ctx)
  return ui.Item {id=ctx.prefix.."-field",width=W,height=H,node,
    ui.MouseArea {id=ctx.prefix.."-keyboard-focus",anchors={fill=true},on_clicked=ctx.focus},
    ui.MouseArea {id=ctx.prefix.."-submit",cursor="pointer",anchors={right=true,vertical_center=true},
      width=H,height=H,on_clicked=ctx.submit},
  }
end

function M.sheet(ctx)
  local ui,s,C=ctx.ui or base_ui,ctx.s,ctx.C
  local W,PAD=ctx.width,s(24)
  local centred=ctx.skin.centred
  local inner,AV=W-2*PAD,s(ctx.skin.avatar_size or 52)
  local head=centred and AV+s(40) or AV
  local function spacer(h) return ui.Item {width=1,height=h} end
  -- The person: beside their picture, or (`centred`) under it.
  if centred then ctx.avatar.x=(inner-AV)/2 end
  local header=centred and ui.Item {id=ctx.prefix.."-identity",width=inner,height=head,
    ctx.avatar,
    (ctx.heading or ctx.text) {id=ctx.prefix.."-name",y=AV+s(10),width=inner,height=s(30),elide="right",
      horizontal_alignment="center",text=ctx.name,font_size=s(22),font_weight=800,active=ctx.active},
  } or ui.Item {id=ctx.prefix.."-identity",width=inner,height=AV,
    ctx.avatar,
    ctx.text {x=AV+s(16),y=0,width=math.max(1,inner-AV-s(16)),height=s(20),
      text=ctx.prefix=="lock" and "Unlock" or "Sign in",font_size=s(13),color=C.onSurfaceVariant},
    (ctx.heading or ctx.text) {id=ctx.prefix.."-name",x=AV+s(16),y=s(22),
      width=math.max(1,inner-AV-s(16)),height=s(28),elide="right",
      text=ctx.name,font_size=s(20),font_weight=600,active=ctx.active},
  }
  local entry_top=PAD+head+s(20)
  local function entry_height()
    if type(ctx.entry_height)=="function" then return ctx.entry_height() end
    return ctx.entry_height
  end
  local function method_height() return ctx.method and ctx.method.visible() and s(52) or 0 end
  local function entry_bottom() return entry_top+entry_height()+s(8)+s(24) end
  local function content_height()
    return entry_bottom()+(ctx.session and s(52) or 0)+method_height()+PAD+ctx.keyboard.inline_height()
  end
  local bottom=ctx.border+s(12)+(ctx.footer or 0)
  local function height()
    return math.min(content_height(),math.max(1,ctx.keyboard.content_height()-ctx.top-bottom))
  end
  local nodes={x=PAD,y=PAD,width=inner,align="center",gap=0,
    header,spacer(s(20)),ctx.entry,spacer(s(8)),ctx.message,
  }
  if ctx.session then nodes[#nodes+1]=spacer(s(12)) nodes[#nodes+1]=ctx.session end
  if ctx.method then
    nodes[#nodes+1]=ui.Item {width=inner,height=method_height,visible=ctx.method.visible,
      ui.Item {anchors={horizontal_center=true,bottom=true},width=ctx.method.width,height=s(40),ctx.method.node}}
  end
  nodes[#nodes+1]=spacer(PAD)
  if ctx.keyboard.embedded then
    nodes[#nodes+1]=ui.Item {width=inner,height=ctx.keyboard.inline_height,
      visible=ctx.keyboard.active,ctx.keyboard.node}
  end
  local scroll,viewport=require("lib.kit.archetypes.scroll").make("scroll_view",{
    id=ctx.prefix.."-sheet-scroll",width=W,height=height,clip=true,ui.Column(nodes)})
  morf.effect(ctx.prefix..".sheet-scroll."..ctx.output,function()
    if not ctx.active() then viewport.content_y=0 return end
    -- Keep the input and its error visible when the available height is small.
    viewport.content_y=math.min(entry_top,math.max(0,entry_bottom()-height()+s(12)))
  end,{owner=viewport})
  local sheet=ui.Item {id=ctx.prefix.."-sheet",width=W,height=height,
    x=math.floor((ctx.screen_width-W)/2),
    y=function() return ctx.keyboard.content_height()-bottom-height() end,
    visible=ctx.visible,opacity=function() return ctx.active() and 1 or 0 end,
    -- The keyboard changes the usable viewport immediately. No spring or
    -- delayed translation may carry a control through the dock while resizing.
    behavior={opacity={duration=160}},
    require("lib.kit.widgets").box {id=ctx.prefix.."-card",variant="card auth",anchors={fill=true},radius=s(24),
      color=function() return ctx.skin.sheet_color and ctx.skin.sheet_color() or C.surfaceContainer end},
    scroll,
    ctx.keyboard.surface {id=ctx.prefix.."-sheet-handle",x=0,y=0,width=W,height=s(18),z=10},
  }
  if ctx.skin.sheet then ctx.skin.sheet(sheet,{role=ctx.prefix,width=W,scale=s,active=ctx.active}) end
  return {node=sheet,height=height}
end
return M
