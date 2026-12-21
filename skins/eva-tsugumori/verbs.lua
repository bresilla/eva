-- eva's verbs over Tsugumori's (lib.kit.motion): a notification arriving
-- is a target lock, four brackets closing onto the card, a scan crossing it
-- and its header band flashing, `o.release.delay` ms late; one that lands
-- at once, or is put back, stops it. A switch on eva's rail slides its
-- selector.
return {
  notify = function(_, target, o)
    local release = (o.progress or 0) >= 1 and o.release
    local delay = release and not release.land and (release.delay or 0) or nil
    require("skins.eva-tsugumori.notification_acquire").play(target, delay)
  end,
  workspace = function(base, mark, o)
    local rail = require("skins.eva-tsugumori.views.rail").of(mark)
    if not rail then return base(mark, o) end
    rail.switch(o)
  end,
}
