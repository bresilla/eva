-- eva's launcher in Tsugumori: Material's, an instrument -- its rows
-- numbered, its panel framed by a hairline, its rail square, its field
-- square unless the corners are open.
return function(S, theme, draw)
  require("skins.eva-material.draw.launcher")(S, theme, draw, { instrument = true,
    round = function(r) return (require("theme").corners or 1) > 1 and require("kit").round(r) or 0 end })
end
