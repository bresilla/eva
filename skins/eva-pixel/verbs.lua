-- eva's verbs over Pixel's (lib.kit.motion): a notification comes together
-- from the screen's edge `o.release.delay` ms late, its leading pixels in the
-- accent; a switch on eva's rail sends its mark along it.
local fx = require("skins.pixel.fx")

local fronts = setmetatable({}, { __mode = "k" })

return {
  notify = function(_, target, o)
    local release = (o.progress or 0) >= 1 and o.release
    local node = require("skins.base.motion.pose").node(target)
    if not node then return end
    local front = fronts[node]
    if not release or release.land then
      if front then front.stop() end
      return
    end
    front = front or fx.dissolve(node, { turn = fx.WAY.left, cell = 4, ink = require("skins.eva-pixel.ink").accent })
    fronts[node] = front
    front.play(true, nil, release.delay)
  end,
  workspace = function(base, mark, o)
    local rail = require("skins.eva-pixel.views.rail").of(mark)
    if not rail then return base(mark, o) end
    rail.switch(o)
  end,
}
