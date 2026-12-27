--!strict
-- What the owner can see on Roblox's own Analytics pages (Creator Hub): how far new players get before they
-- leave, how often rounds are won against each sort of computer player, how fights with Vespera go, and what
-- money is spent on. Only counts, sent to Roblox and nobody else, and only from the published game: Studio
-- can't send any.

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
	{ "Got their cocoon back", function(s: Data.Save): boolean
		return s.orin.snatched == true or s.opened >= 1
	end },
	{ "Opened the first cocoon", function(s: Data.Save): boolean
		return s.opened >= 1
	end },
	{ "Picked up their money", function(s: Data.Save): boolean
		return s.step == 0 or s.step >= 3 or s.rides >= 1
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

-- One go at Vespera: beaten or not, and how far they got.
function Track.vespera(player: Player, won: boolean, phase: number)
	send("LogCustomEvent", player, "VesperaBeaten", if won then 1 else 0, { CustomField01 = "Phase - " .. phase })
end

-- What money goes on: the price, what sort of thing, and which one.
Bases.onSpent = function(player: Player, price: number, on: string, what: string, left: number)
	if price > 0 then
		send("LogEconomyEvent", player, Enum.AnalyticsEconomyFlowType.Sink, "Money", price, left, on, what)
	end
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
