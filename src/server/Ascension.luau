--!strict
-- (Build 130) Ascension and the Brainrot Index, on the server (the rules: shared/Ascension).
--
-- A guest's level lives in `data.ascension.level` (0 to MAX). Ascending is asked for by name only:
-- the price is the server's, the Gilt is checked and taken here, and the level rises by one. What
-- it multiplies is wired by Main: the Gilt from play (server/Gilt's `ascension` hook) and the
-- squad's rate (server/Brainrots' `multiplier` hook, with the Index's share).
--
-- On the guest: "Ascension" (their level), "AscendNext" (the next price, or nil at the top) and
-- "IndexBonus" (the squad's extra share from the Index), for their screen and nameplate.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.Ascension)
local BrainrotList = require(ReplicatedStorage.Shared.Brainrots)
local Analytics = require(script.Parent.Analytics)
local Curios = require(script.Parent.Curios)
local Gilt = require(script.Parent.Gilt)
local Profiles = require(script.Parent.Profiles)

local Ascension = {}

-- Set by Main: the squad's jar brought up to now before its rate changes.
Ascension.settle = function(_data: Profiles.Data) end
-- Set by Main: a guest rose a level (their nameplate redrawn, the house told).
Ascension.ascended = function(_player: Player, _level: number) end

type Record = { level: number }

local function record(data: Profiles.Data): Record
	local d = data :: any
	if type(d.ascension) ~= "table" then
		d.ascension = { level = 0 }
	end
	local r = d.ascension
	local n = tonumber(r.level) or 0
	r.level = math.clamp(math.floor(n), 0, Rules.MAX)
	return r :: Record
end

function Ascension.level(data: Profiles.Data): number
	return record(data).level
end

-- What everything earned from play is multiplied by.
function Ascension.mult(data: Profiles.Data): number
	return Rules.mult(Ascension.level(data))
end

-- How many different brainrots the guest holds.
function Ascension.found(data: Profiles.Data): number
	local n = 0
	for _, id in BrainrotList.all() do
		if Curios.count(data, id) > 0 then
			n += 1
		end
	end
	return n
end

-- What the squad's rate is multiplied by: the level's multiplier and the Index's share together.
function Ascension.squadMult(data: Profiles.Data): number
	return Ascension.mult(data) * (1 + Rules.indexBonus(Ascension.found(data)))
end

function Ascension.publish(player: Player, data: Profiles.Data?)
	local d = data or Profiles.get(player)
	if not d then
		return
	end
	local level = Ascension.level(d)
	player:SetAttribute("Ascension", level)
	player:SetAttribute("AscendNext", Rules.price(level + 1))
	player:SetAttribute("IndexBonus", Rules.indexBonus(Ascension.found(d)))
end

-- What the guest's screen shows.
function Ascension.state(_player: Player, data: Profiles.Data): { [string]: any }
	local level = Ascension.level(data)
	local found = Ascension.found(data)
	local nextStep = Rules.nextIndex(found)
	return {
		ok = true,
		level = level,
		max = Rules.MAX,
		mult = Rules.mult(level),
		nextMult = if level < Rules.MAX then Rules.mult(level + 1) else nil,
		price = Rules.price(level + 1),
		gilt = (data :: any).gilt,
		found = found,
		all = #BrainrotList.all(),
		indexBonus = Rules.indexBonus(found),
		nextIndex = if nextStep then { at = nextStep.at, bonus = nextStep.bonus } else nil,
	}
end

-- Rises one level, if the guest has the Gilt. The price is the server's.
function Ascension.ascend(player: Player, data: Profiles.Data): { [string]: any }
	local r = record(data)
	local price = Rules.price(r.level + 1)
	if not price then
		return { ok = false, why = "You've reached the top: Ascension " .. Rules.numeral(Rules.MAX) .. "." }
	end
	local d = data :: any
	local gilt = tonumber(d.gilt) or 0
	if gilt < price then
		return { ok = false, why = string.format("Ascending takes %s Gilt: %s more to go.", Gilt.format(price), Gilt.format(price - gilt)), short = price - gilt, price = price }
	end
	pcall(Ascension.settle, data)
	d.gilt = gilt - price
	Analytics.sink(player, "Gilt", price, d.gilt, "Ascension " .. (r.level + 1))
	r.level += 1
	Ascension.publish(player, data)
	Gilt.changed(player)
	pcall(Gilt.publish, player, data)
	pcall(Ascension.ascended, player, r.level)
	Analytics.custom(player, "Ascended", r.level, {})
	return { ok = true, level = r.level, mult = Rules.mult(r.level), price = price, nextPrice = Rules.price(r.level + 1) }
end

-- Keeps the figures on every guest fresh (an attribute only goes out when it changes): a new
-- brainrot found moves the Index.
function Ascension.start()
	local Players = game:GetService("Players")
	task.spawn(function()
		while true do
			for _, p in Players:GetPlayers() do
				pcall(Ascension.publish, p, nil)
			end
			task.wait(5)
		end
	end)
end

function Ascension.ask(player: Player, request: { [string]: any }): { [string]: any }
	local data = Profiles.get(player)
	if not data then
		return { ok = false, why = "One moment: the house is still opening your ledger." }
	end
	if request.op == "ascend" then
		return Ascension.ascend(player, data)
	end
	return Ascension.state(player, data)
end

return Ascension
