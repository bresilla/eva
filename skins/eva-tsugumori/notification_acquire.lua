-- A notification card's acquire cue: its registration marks, drawn on the
-- card by the dress, played by the notify verb as it arrives.
local cues = setmetatable({}, { __mode = "k" })

local M = {}

--- Draws the cue's marks on `host`, named from `id`.
function M.mark(host, id)
  cues[host] = require("skins.eva-tsugumori.registration")(require("theme"))(host, id)
end

--- Plays `host`'s cue `delay` ms from now, or with no delay puts it away.
function M.play(host, delay)
  local cue = cues[host]
  if cue then cue(delay and "arrival" or nil, delay) end
end

return M
