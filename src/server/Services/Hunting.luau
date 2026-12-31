--!strict
-- Who has found what, in the shows with something to find (Shared/Hunts): worked out from where everybody is,
-- on the island, in the arena or in Vespera's Domain. Each find is anybody's, once. The first golden one in a
-- show, and a full basket, are each a cocoon. (Services/Shows calls it; nobody's screen is asked for anything.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Hunts = require(ReplicatedStorage.Shared.Hunts)
local Room = require(ReplicatedStorage.Shared.Room)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Shared = require(ReplicatedStorage.Shared.Shows)
local Bases = require(script.Parent.Bases)

local S = Config.Shows
local Hunting = {}

-- (By UserId: leaving and coming back in the middle of a show isn't a new basket.)
type Basket = { found: { [string]: boolean }, count: number, gold: boolean }
local baskets: { [number]: Basket } = {}

function Hunting.clear()
	table.clear(baskets)
end

-- Which of Shows.PLACES they're in, and where their feet are.
local function whereabouts(player: Player): (string?, Vector3?)
	local place = player:GetAttribute("Place")
	return if place == "arena" then Room.map elseif place == "home" or place == "domain" then place :: string else nil, Bases.feet(player)
end

-- What a full basket is worth in this one.
function Hunting.prize(id: string): string
	local season = S.List[id].season
	return if season then Seasons.byId[season].cocoon else S.basket.gives
end

local function found(player: Player, id: string, act: Shared.Act, a: number, n: number, gold: boolean)
	local about = S.Hunts[act.hunt :: string]
	local b: Basket = baskets[player.UserId] or { found = {}, count = 0, gold = false }
	baskets[player.UserId] = b
	b.found[a .. ":" .. n] = true
	b.count += 1
	local money = math.max(S.foundLeast, math.floor(Bases.earns(player) * about.pay)) * (if gold then S.golden.pays else 1)
	Bases.pay(player, money)
	local e: { [string]: any } = { hunt = act.hunt, act = a, n = n, gold = gold, amount = money, count = b.count }
	if gold and not b.gold then
		b.gold = true
		e.cocoon = S.golden.gives
		Bases.give(player, S.golden.gives, true)
	end
	if b.count == S.basket.many then
		e.full = Hunting.prize(id)
		Bases.give(player, e.full, true)
	end
	Bases.show(player, "found", e)
end

-- `t`: how far into it we are.
function Hunting.step(id: string, seed: number, t: number)
	local on: number? = nil
	for a, act in (Shared.plan(id, seed) :: Shared.Plan).acts do
		on = if act.hunt and t >= act.from and t < act.to then a else on
	end
	if not on then
		return
	end
	for _, player in Bases.players() do
		local place, at = whereabouts(player)
		local plan = if place and not Shared.hushed(place) then Shared.plan(id, seed, place) else nil
		if plan and at then
			local act = plan.acts[on]
			local mine = baskets[player.UserId]
			for n, find in act.finds do
				if t >= find.at and t < find.to and not (mine and mine.found[on .. ":" .. n]) and Hunts.near(act.hunt :: string, find, t, at) then
					found(player, id, act, on, n, find.gold)
				end
			end
		end
	end
end

return Hunting
