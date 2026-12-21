-- eva's window switcher in Tsugumori: Material's, square, its ring faint.
return function(S, theme, draw)
  require("skins.eva-material.draw.switcher")(S, theme, draw, {
    ring = function(C) return require("skins.eva-tsugumori.strokes")(C, "idle") end,
    round = function(r) return (require("theme").corners or 1) > 1 and r or 0 end,
  })
end
