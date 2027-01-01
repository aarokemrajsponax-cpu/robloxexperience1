--!strict
-- What things cost and what pets earn: the same sums on the server, which decides, and on the
-- screens, which show it.

local Config = require(script.Parent.Config)
local Mastery = require(script.Parent.Mastery)
local Mind = require(script.Parent.Mind)
local Pets = require(script.Parent.Pets)

local E = Config.Economy
local Economy = {}

export type Owned = { uid: number, id: string, level: number, finish: string?, mutation: string?, size: string?, no: number? } -- (`size`: how big it came out, Config.Sizes; `no`: its number in the world, Pets.numbered)
export type Hatching = { nest: number, rarity: string, opens: number, of: number }

-- Seconds till the last of these is ready.
function Economy.longest(hatching: { Hatching }, now: number): number
	local left = 0
	for _, h in hatching do
		left = math.max(left, h.opens - now)
	end
	return left
end

-- What a pet earns at level 1: a golden one twice as much, a starlit one five times, and more again for a
-- mutation, and for its size. (`finish` can say all three: Pets.coat.)
local function plain(pet: Owned): number
	local finish, coat, big = Pets.split(pet.finish)
	local f = if finish then Config.Finishes[finish] else nil
	local mutation = pet.mutation or coat
	local m = if mutation then Config.Mutations[mutation] else nil
	local size = pet.size or big
	local s = if size then Config.Sizes[size] else nil
	return Pets.income(pet.id) * (if f then f.worth else 1) * (if m then m.worth else 1) * (if s then s.worth else 1)
end
-- Would it take this mutation? Only one that's better than what it has.
function Economy.takes(pet: Owned, mutation: string): boolean
	local has = if pet.mutation then Config.Mutations[pet.mutation] else nil
	local new = Config.Mutations[mutation]
	return new ~= nil and (has == nil or new.order > has.order)
end

-- The bigger of two sizes. (nil: the usual.)
function Economy.bigger(a: string?, b: string?): string?
	local x, y = if a then Config.Sizes[a] else nil, if b then Config.Sizes[b] else nil
	return if x and y then (if x.order >= y.order then a else b) elseif x then a elseif y then b else nil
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

-- `more`: times everything they've done for good (Economy.lift).
function Economy.income(pets: { Owned }, spaces: number, more: number?): number
	local total, lift = 0, 0
	for _, pet in Economy.shown(pets, spaces) do
		total += Economy.petIncome(pet)
		-- (A Monarch Butterfly lifts all of them, once.)
		lift = if pet.id == "monarch" then Config.Vespera.lift else lift
	end
	return total * (1 + lift) * (more or 1)
end
-- Everything that makes every pet earn more, for good: training, stars, the pages of the book, and mastery.
function Economy.lift(save: any): number
	return Economy.starLift(save.stars or 0) * Economy.trainLift(save.levels) * Economy.setLift(save.found, save.shine) * Mastery.lift(save.mastery)
end
-- What their pets earn in so many seconds with nobody there: a share of it, and only for so long. (The server
-- pays it by this, and the words on the way out say it by this: UI/Goodbye.)
function Economy.asleep(save: any, seconds: number): number
	return Economy.income(save.pets, save.spaces, Economy.lift(save)) * math.clamp(seconds, 0, E.awayHours * 3600) * E.awayShare
end

-- The kinds of cocoon that are always about, commonest first; how many of a kind's pets have been
-- found, out of how many; and what having found them all is worth, all the kinds together.
Economy.RARITIES = {} :: { string }
for name, r in Config.Rarities do
	if not r.season and not r.event then
		Economy.RARITIES[r.order] = name
	end
end
-- (`found`: or the ones they've had golden, or starlit.)
function Economy.set(found: { [string]: any }, rarity: string): (number, number)
	local have, all = 0, 0
	for _, p in Pets.list do
		if p.rarity == rarity then
			all += 1
			have += if found[p.id] then 1 else 0
		end
	end
	return have, all
end
function Economy.setLift(found: { [string]: number }?, shine: { [string]: { [string]: boolean } }?): number
	local lift = 1
	for _, page in { found or {}, if shine then shine.Gold else {}, if shine then shine.Starlit else {} } :: { any } do
		for _, rarity in Economy.RARITIES do
			local have, all = Economy.set(page, rarity)
			if have == all then
				lift += E.setLift
			end
		end
	end
	return lift
end
function Economy.trainLift(levels: { [string]: number }): number
	local all = 0
	for _, level in levels do
		all += level
	end
	return 1 + E.trainLift * all
end

function Economy.starLift(stars: number): number
	return 1 + Config.Stars.lift * stars
end

-- The next star's price, or nil with all of them; and how much of the training for it is done: levels, out
-- of how many. (Anything over what it asks for, of one kind, doesn't count for another.)
function Economy.starPrice(stars: number): number?
	local S = Config.Stars
	return if stars >= S.most then nil else math.floor(S.price * S.times ^ stars)
end
function Economy.starLevel(stars: number): number
	return math.min(Config.TopLevel, Config.Stars.every * (stars + 1))
end
function Economy.trained(levels: { [string]: number }, stars: number): (number, number)
	local all, most, each = 0, 0, Economy.starLevel(stars)
	for _, level in levels do
		all += math.min(level, each)
		most += each
	end
	return all, most
end

-- The kind of cocoon after this one, or nil: there's nothing over the finest, and a season's or Vespera's
-- own isn't on the ladder.
function Economy.nextKind(rarity: string): string?
	local k = table.find(Economy.RARITIES, rarity)
	return if k then Economy.RARITIES[k + 1] else nil
end
-- The pets of a kind that could be traded up, the ones that would be missed least first: spare ones of a
-- pet they've another of, then whichever earns least. Never a golden or a starlit one, or a Massive one or bigger,
-- never the one that walks with them, and never the last pet they have.
function Economy.tradable(pets: { Owned }, buddy: number, rarity: string): { Owned }
	local list: { Owned } = {}
	if not Economy.nextKind(rarity) then
		return list
	end
	local with = Economy.buddy(pets, buddy)
	local spare: { [number]: boolean } = {}
	local had: { [string]: boolean } = {}
	for _, pet in Economy.sorted(pets) do
		if had[pet.id] then
			spare[pet.uid] = true
		end
		had[pet.id] = true
		if Pets.byId[pet.id].rarity == rarity and not pet.finish and not pet.mutation and not (pet.size and Config.Sizes[pet.size].stays) and pet ~= with then
			table.insert(list, pet)
		end
	end
	table.sort(list, function(a, b)
		if spare[a.uid] ~= spare[b.uid] then
			return spare[a.uid] == true
		end
		local ia, ib = Economy.petIncome(a), Economy.petIncome(b)
		return if ia ~= ib then ia < ib else a.uid > b.uid
	end)
	return list
end

-- Whether they've five to trade that aren't on show, earning.
function Economy.spares(save: any): boolean
	if #save.pets < save.spaces + Config.Trade then
		return false
	end
	for _, rarity in Economy.RARITIES do
		if #Economy.tradable(save.pets, save.buddy or 0, rarity) >= Config.Trade then
			return true
		end
	end
	return false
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
-- The others that would go into fusing this pet: the smallest of the ones just like it, and then the least trained.
-- (What comes of it is as big as the biggest of the three.)
function Economy.twins(pets: { Owned }, pet: Owned): { Owned }
	local list: { Owned } = {}
	for _, p in pets do
		if p ~= pet and p.id == pet.id and p.finish == pet.finish then
			table.insert(list, p)
		end
	end
	local function big(p: Owned): number
		return if p.size then Config.Sizes[p.size].order else 0
	end
	table.sort(list, function(a, b)
		if big(a) ~= big(b) then
			return big(a) < big(b)
		end
		return if a.level ~= b.level then a.level < b.level else a.uid > b.uid
	end)
	return list
end

-- The next level's price, to two figures: 37, 140, 330... and nearly two billion for the hundredth.
function Economy.trainPrice(level: number): number?
	if level >= Config.TopLevel then
		return nil
	end
	local n, t = level + 1, E.training
	local price = t.first * n ^ t.power * t.times ^ n
	local unit = 10 ^ math.max(0, math.floor(math.log10(price)) - 1)
	return math.floor(price / unit + 0.5) * unit
end
-- The machine whose next level costs least: where someone new is sent for their first.
function Economy.easiest(levels: { [string]: number }): (string?, number?)
	local kind, least = nil :: string?, nil :: number?
	for _, name in { "speed", "strength", "power", "grip" } do
		local price = Economy.trainPrice(levels[name] or 0)
		if price and (not least or price < least) then
			kind, least = name, price
		end
	end
	return kind, least
end
-- What cocoon reaching this level brings: one at every tenth.
function Economy.milestone(level: number): string?
	return if level > 0 and level % 10 == 0 then E.milestones[level // 10] else nil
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

-- Something worth saving for: the cheapest thing they don't have, or could train. (And between two that cost
-- much the same, the sort they like: Shared/Mind. What it costs is what it costs.)
local LIKED: { [string]: string } = { Abilities = "abilities", Weapons = "weapons", Pets = "pets" }
local KINDS = { speed = "Speed", strength = "Strength", power = "Hitting power", grip = "Grip" }
-- (`menu`: where it's got; for training there's none, and `train` says which machine.)
export type Next = { name: string, price: number, menu: string?, train: string? }
function Economy.next(save: any): Next?
	local best: Next?, least = nil, math.huge
	local mind = save.mind
	local way = if mind then Mind.way(mind) else nil
	local function try(name: string, price: number, menu: string?, train: string?)
		local like = 0
		if mind then
			like = Mind.liking(mind, if menu then LIKED[menu] or "" else "train")
			-- (Somebody who goes after people, or somebody who holds on to what they've got.)
			if way == "hunter" and (menu == "Weapons" or train == "power") or way == "keeper" and (train == "grip" or train == "speed") then
				like = math.min(1, like + 0.4)
			end
		end
		local score = price / (1 + Config.Mind.saves * like)
		if not best or score < least or (score == least and name < best.name) then
			best, least = { name = name, price = price, menu = menu, train = train }, score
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
	-- (Trained enough for a star: that's what's next.)
	local all, most = Economy.trained(save.levels, save.stars or 0)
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
