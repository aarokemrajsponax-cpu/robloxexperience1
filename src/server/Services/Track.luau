--!strict
-- What the owner can see on Roblox's own Analytics pages (Creator Hub): how far new players get before they
-- leave, how often rounds are won against each sort of computer player, how fights with Vespera go, and what
-- money is spent on. Only counts, sent to Roblox and nobody else, and only from the published game: Studio
-- can't send any.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Products = require(ReplicatedStorage.Shared.Products)
local Bases = require(script.Parent.Bases)
local Data = require(script.Parent.Data)
local Shop = require(script.Parent.Shop)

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

local function send(what: string, player: Player, ...: any)
	if RunService:IsStudio() or Data.trying(player) then
		return
	end
	local args: { any } = { player, ... }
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

-- The shops, a visit at a time: which of them were looked in, whether a price was pressed, and whether it
-- was paid. (A price pressed somewhere else, like Hatch Now beside a nest, counts on its own.)
local SHOPS: { [string]: boolean } = { Shop = true, Weapons = true, Abilities = true, Style = true }
Track.VISIT = 180 -- seconds after looking in that a press still belongs to it
type Visit = { name: string, id: string, at: number, step: number }
local visits: { [Player]: Visit } = {}

local function reach(player: Player, v: Visit, step: number, name: string, item: string?)
	-- (Once each: a second press in the same visit isn't a second visitor.)
	if step > v.step then
		v.step = step
		send("LogFunnelStepEvent", player, v.name, v.id, step, name, if item then { CustomField01 = "Item - " .. item } else nil)
	end
end
local number = 0
local function visit(player: Player, name: string): Visit
	number += 1
	local v = { name = name, id = os.time() .. "-" .. number, at = os.clock(), step = 0 }
	visits[player] = v
	return v
end
Bases.more.looked = function(player: Player, about: unknown)
	if type(about) == "string" and SHOPS[about] then
		reach(player, visit(player, "Shop - " .. about), 1, "Looked in")
	end
end
Shop.onPressed = function(player: Player, item: Products.Item)
	local last = visits[player]
	local here = last ~= nil and os.clock() - last.at <= Track.VISIT and last.step < 3
	local v = if last and here then last else visit(player, "Shop - Elsewhere")
	reach(player, v, 1, "Looked in")
	reach(player, v, 2, "Pressed a price", item.id)
end
Shop.onBought = function(player: Player, item: Products.Item)
	local v = visits[player]
	if v and v.step == 2 then
		reach(player, v, 3, "Bought it", item.id)
	end
end
Players.PlayerRemoving:Connect(function(player: Player)
	visits[player] = nil
end)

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
