--!strict
-- The Cocoon Storm: ten minutes at the start of every hour, on every server at once, when each round
-- has more to go for. Worked out from the clock alone, so there's nothing to save, start or send.

local Config = require(script.Parent.Config)
local S = Config.Storm

local Storm = {}

-- When the one that's on ends; nil: none is.
function Storm.ends(now: number): number?
	local since = now % S.every
	return if since < S.lasts then now - since + S.lasts else nil
end

-- When the next one starts.
function Storm.next(now: number): number
	return now - now % S.every + S.every
end

return Storm
