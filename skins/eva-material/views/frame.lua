-- Material's frame: the skin's (the surface tone round a rounded opening,
-- circular seams, an inward shadow), its opening at the theme's rounding.
local theme=require("theme")
local V={}
function V.insets(bar)
  bar=bar or {left=0,top=0,right=0,bottom=0}
  return {left=theme.LEFT+bar.left,top=theme.BORDER+bar.top,
    right=theme.BORDER+bar.right,bottom=theme.BORDER+bar.bottom}
end
function V.build(model)
  return require("themes.frame_host")(model,V.insets(),{rounding=theme.ROUNDING})
end
return V
