--!strict
-- What the owner can see on Roblox's own Analytics pages (Creator Hub): how far new players get before they
-- leave, and how often rounds are won against each sort of computer player. Only counts, sent to Roblox and
-- nobody else, and only from the published game: Studio can't send any.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Bases = require(script.Parent.Bases)
local Data = require(script.Parent.Data)

local Track = {}

-- The first visit, in the order it goes. Each only counts once the one before it has.
Track.STEPS = {
	{ "In the game", function(_: Data.Save): boolean
		return true
	end },
	{ "Opened the first cocoon", function(s: Data.Save): boolean
		return s.opened >= 1
	end },
	{ "Rode up to a round", function(s: Data.Save): boolean
		return s.rides >= 1
	end },
	{ "Won a cocoon", function(s: Data.Save): boolean
		return s.won >= 1
	end },
	{ "Opened one they won", function(s: Data.Save): boolean
		return s.opened >= 2
	end },
	{ "Five rounds", function(s: Data.Save): boolean
		return s.rides >= 5
	end },
	{ "Fifteen rounds", function(s: Data.Save): boolean
		return s.rides >= 15
	end },
} :: { { any } }

local function send(what: string, ...: any)
	if RunService:IsStudio() then
		return
	end
	local args = { ... }
	-- (Counting is never worth stopping anything for.)
	pcall(function()
		(AnalyticsService :: any)[what](AnalyticsService, table.unpack(args))
	end)
end

-- One round, for somebody who was in all of it. `rivals`: the name of a step of Config.Skill.rungs, or nil.
function Track.round(player: Player, won: number, rivals: string?)
	send("LogCustomEvent", player, "RoundWon", math.min(1, won), { CustomField01 = "Rivals - " .. (rivals or "People only") })
end

local wait_ = 0
function Track.step(dt: number)
	wait_ -= dt
	if wait_ > 0 then
		return
	end
	wait_ = 2
	for _, player in Players:GetPlayers() do
		local save = Bases.saveOf(player)
		while save and save.reached < #Track.STEPS and Track.STEPS[save.reached + 1][2](save) do
			save.reached += 1
			send("LogOnboardingFunnelStepEvent", player, save.reached, Track.STEPS[save.reached][1])
		end
	end
end

return Track
