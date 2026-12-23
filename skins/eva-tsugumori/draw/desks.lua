-- eva's overview desks in Tsugumori: Material's, square, ringed in a line of the accent.
return function(S, theme, draw)
  require("skins.eva-material.draw.desks")(S, theme, draw, {
    ring = function(C) return require("skins.eva-tsugumori.strokes")(C, "focus") end,
    round = function(r) return (require("theme").corners or 1) > 1 and r or 0 end,
  })
end
