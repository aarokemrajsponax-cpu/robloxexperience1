--!strict
-- What things cost and what pets earn: the same sums on the server, which decides, and on the
-- screens, which show it.

local Config = require(script.Parent.Config)
local Pets = require(script.Parent.Pets)

local E = Config.Economy
local Economy = {}

export type Owned = { uid: number, id: string, level: number, finish: string? }
export type Hatching = { nest: number, rarity: string, opens: number, of: number }

-- Seconds till the last of these is ready.
function Economy.longest(hatching: { Hatching }, now: number): number
	local left = 0
	for _, h in hatching do
		left = math.max(left, h.opens - now)
	end
	return left
end

-- What a pet earns at level 1: a golden one twice as much, a starlit one five times.
local function plain(pet: Owned): number
	local f = if pet.finish then Config.Finishes[pet.finish] else nil
	return Pets.income(pet.id) * (if f then f.worth else 1)
end

-- Money a second.
function Economy.petIncome(pet: Owned): number
	return plain(pet) * (1 + E.petStep * (pet.level - 1))
end

-- The next level, or nil at the top.
function Economy.petPrice(pet: Owned): number?
	return if pet.level >= E.petLevels then nil else math.ceil(plain(pet) * E.petUpgrade * 2 ^ (pet.level - 1))
end

function Economy.petSells(pet: Owned): number
	return math.ceil(Economy.petIncome(pet) * E.petSell)
end

-- The best earners first; the ones that fit are on show, and only they earn.
function Economy.sorted(pets: { Owned }): { Owned }
	local list = table.clone(pets)
	table.sort(list, function(a, b)
		local ia, ib = Economy.petIncome(a), Economy.petIncome(b)
		return if ia ~= ib then ia > ib else a.uid < b.uid
	end)
	return list
end

function Economy.shown(pets: { Owned }, spaces: number): { Owned }
	local list = Economy.sorted(pets)
	return table.move(list, 1, math.min(spaces, #list), 1, {})
end

-- `stars`: how many times they've evolved, each worth a little more for good.
function Economy.income(pets: { Owned }, spaces: number, stars: number?): number
	local total, lift = 0, 0
	for _, pet in Economy.shown(pets, spaces) do
		total += Economy.petIncome(pet)
		-- (A Monarch Butterfly lifts all of them, once.)
		lift = if pet.id == "monarch" then Config.Vespera.lift else lift
	end
	return total * (1 + lift) * Economy.starLift(stars or 0)
end

function Economy.starLift(stars: number): number
	return 1 + Config.Stars.lift * stars
end

-- The next star's price, or nil with all of them; and whether their training is ready for it.
function Economy.starPrice(stars: number): number?
	local S = Config.Stars
	return if stars >= S.most then nil else math.floor(S.price * S.times ^ stars)
end
function Economy.trained(levels: { [string]: number }): (number, number)
	local all, most = 0, 0
	for _, level in levels do
		all += level
		most += Config.TopLevel
	end
	return all, most
end

-- The finish after this one: plain, golden, starlit, and then no more.
function Economy.finer(finish: string?): string?
	local order = if finish then Config.Finishes[finish].order else 0
	for name, f in Config.Finishes do
		if f.order == order + 1 then
			return name
		end
	end
	return nil
end
-- The others that would go into fusing this pet: the least trained of the ones just like it.
function Economy.twins(pets: { Owned }, pet: Owned): { Owned }
	local list: { Owned } = {}
	for _, p in pets do
		if p ~= pet and p.id == pet.id and p.finish == pet.finish then
			table.insert(list, p)
		end
	end
	table.sort(list, function(a, b)
		return if a.level ~= b.level then a.level < b.level else a.uid > b.uid
	end)
	return list
end

function Economy.trainPrice(level: number): number?
	return E.training[level + 1]
end

function Economy.spacePrice(spaces: number): number?
	return E.spacePrices[spaces - E.spaces + 1]
end

function Economy.padMost(income: number): number
	return math.max(E.padLeast, income * E.padMinutes * 60)
end

-- What a round pays: its points, and a little of what their pets earn for each.
function Economy.roundPay(points: number, income: number): number
	return points + math.floor(income * E.pay.pets * points / 100)
end

-- Something worth saving for: the cheapest thing they don't have, or could train.
local KINDS = { speed = "Speed", strength = "Strength", power = "Hitting power", grip = "Grip" }
-- (`menu`: where it's got; for training there's none, and `train` says which machine.)
export type Next = { name: string, price: number, menu: string?, train: string? }
function Economy.next(save: any): Next?
	local best: Next? = nil
	local function try(name: string, price: number, menu: string?, train: string?)
		if not best or price < best.price or (price == best.price and name < best.name) then
			best = { name = name, price = price, menu = menu, train = train }
		end
	end
	for name, a in Config.Abilities do
		if not save.abilities[name] and not a.premium then
			try(a.name, a.price, "Abilities")
		end
	end
	for name, w in Config.Weapons do
		if not save.weapons[name] and not w.premium then
			try("the " .. w.name, w.price, "Weapons")
		end
	end
	local space = Economy.spacePrice(save.spaces)
	if space and #save.pets >= save.spaces then
		try("another pet stand", space, "Pets")
	end
	for kind, level in save.levels do
		local price = Economy.trainPrice(level)
		if price then
			try((KINDS[kind] or kind) .. " level " .. level + 1, price, nil, kind)
		end
	end
	-- (Everything trained to the top: a star is what's next.)
	local all, most = Economy.trained(save.levels)
	local star = Economy.starPrice(save.stars or 0)
	if all >= most and star then
		try("Star " .. (save.stars or 0) + 1, star, "Goals")
	end
	return best
end

-- The pet that walks with its owner: the one they chose, or else their finest earner. -1: nobody.
function Economy.buddy(pets: { Owned }, chosen: number): Owned?
	if chosen < 0 then
		return nil
	end
	for _, pet in pets do
		if pet.uid == chosen then
			return pet
		end
	end
	return Economy.sorted(pets)[1]
end

-- What it costs to ride: nothing for a new player's first, or for someone who can't pay.
function Economy.ride(rides: number, money: number): number
	return if rides < E.freeRides or money < E.ride then 0 else E.ride
end

-- What's inside a cocoon, and how likely: shown wherever one can be opened.
function Economy.odds(rarity: string): { { id: string, chance: number } }
	local out, total = {}, 0
	local list = Pets.byRarity[rarity] or Pets.byRarity.Common
	for _, pet in list do
		total += pet.share
	end
	for _, pet in list do
		table.insert(out, { id = pet.id, chance = pet.share / total })
	end
	return out
end

-- How much more pets earn with `n` friends here: 1.2 times with one.
function Economy.friendBoost(n: number): number
	local f = Config.Friends
	return if n <= 0 then 1 else 1 + math.min(f.most, f.first + f.each * (n - 1))
end

return Economy
