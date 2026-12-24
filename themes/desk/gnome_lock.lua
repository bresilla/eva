-- The shared lock as GNOME's: a heavy clock, and a card with the
-- person's large avatar over their name and the entry.
return function(ctx)
  local look = { clock_weight = 800, centred = true, avatar_size = 96 }
  return require("themes.layouts.lock")(setmetatable({ auth_skin = look }, { __index = ctx }))
end
