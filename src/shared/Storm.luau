--!strict
-- The Cocoon Storm: ten minutes at the start of every hour, on every server at once, when each round
-- has more to go for. Worked out from the clock alone, so there's nothing to save, start or send. One
-- somebody has called for a server (Services/Party) is on there as well, until its own time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)
local S = Config.Storm

local Storm = {}

-- When the one that's on ends; nil: none is.
function Storm.ends(now: number): number?
	local since = now % S.every
	local ends = if since < S.lasts then now - since + S.lasts else nil
	local party = ReplicatedStorage:FindFirstChild("Party")
	local called = party and party:GetAttribute("StormTo")
	if type(called) == "number" and called > now then
		return math.max(called, ends or 0)
	end
	return ends
end

-- When the next one starts.
function Storm.next(now: number): number
	return now - now % S.every + S.every
end

return Storm
