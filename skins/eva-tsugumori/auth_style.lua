-- Appearance adapter for the shared lock/greeter composition: Tsugumori's
-- decoding heading and its decorative art (auth_art); geometry, controls and
-- authentication stay shared, their look in the dress (draw/parts.lua).
return function(context)
  local ctx = setmetatable({}, {__index=context})
  local C = ctx.C
  ctx.heading = function(props)
    props.color=props.color or function() return C.primary end
    props.reveal_delay,props.decode_lead,props.decode_stagger=300,260,45
    props.effect_scope=ctx.output_name
    return require("skins.eva-tsugumori.heading")({color=C},{text=context.text},props)
  end
  ctx.auth_skin=require("skins.eva-tsugumori.auth_art")(ctx)
  return ctx
end
