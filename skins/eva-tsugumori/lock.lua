-- Keep the shared authentication composition; decorate it without relocating content.
return function(ctx)
  return require("themes.layouts.lock")(require("skins.eva-tsugumori.auth_style")(ctx))
end
