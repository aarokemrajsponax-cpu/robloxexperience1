--!strict
-- Something to do next, for somebody who has run out of ideas. What there is that they could do this very
-- minute, best first: what they've never tried comes before what they have, and nothing's said that they
-- can't do, can't afford, or have no reason to. Each says what it is and why anybody would want it, in one
-- short line, and where it is: client/Controllers/Sense decides when, and takes them there.

local Config = require(script.Parent.Config)
local Economy = require(script.Parent.Economy)
local First = require(script.Parent.First)
local Goals = require(script.Parent.Goals)
local Pets = require(script.Parent.Pets)
local Road = require(script.Parent.Road)
local Short = require(script.Parent.Short)

local Ideas = {}

-- What's going on, besides what's in their save.
export type Now = {
	now: number, -- the server's clock
	me: number, -- their UserId
	income: number, -- what their pets earn a second
	pad: number, -- waiting on the pad
	day: { open: boolean, opens: number, cost: number, beaten: boolean }?, -- Vespera's (nil: she isn't on)
	storm: boolean, -- there are great cocoons in every round just now
	starts: number?, -- seconds until the next battle; nil: there's nobody going up
	friends: number, -- of theirs, here
	invite: boolean, -- they can ask one
}
-- Where it is: a menu (on which page, with what picked out, and what to point at in it), somewhere on the
-- island, a game on the phone, or up in the elevator.
export type Go = {
	menu: string?, tab: string?, pick: string?, at: string?, inside: string?,
	walk: string?, -- "gate", "pad", "nest", or a training machine by its kind
	phone: string?,
	play: boolean?,
	invite: boolean?,
}
export type Idea = { id: string, say: string, mood: string?, act: string?, word: string?, go: Go, new: boolean }

type Found = { say: string, go: Go, mood: string?, act: string?, word: string? }
-- `new`: have they never done it? `from`: not before they've been in this many battles.
type Kind = { id: string, from: number, now: boolean?, new: (save: any) -> boolean, find: (save: any, c: Now) -> Found? }

local TRAINS: { [string]: string } = { speed = "You'll run faster.", strength = "You'll carry faster.", power = "You'll hit harder.", grip = "Cocoons will be harder to knock out of your hands." }

-- (These are only ever seen by their own screen, which notes them down: Ideas.NOTES.)
local function seen(name: string): (any) -> boolean
	return function(save)
		return save.orin[name] ~= true
	end
end
local function count(list: { [string]: any }): number
	local n = 0
	for _ in list do
		n += 1
	end
	return n
end
-- The dearest of these they can pay for and haven't got, if it's any better than what they're using.
local function buy(list: { [string]: any }, owned: { [string]: any }, money: number, over: number): string?
	local best, price = nil :: string?, over
	for name, x in list do
		if not x.premium and not owned[name] and x.price <= money and x.price > price then
			best, price = name, x.price
		end
	end
	return best
end
local function trails(money: number): string?
	local best, price = nil :: string?, math.huge
	for name, x in Config.Styles do
		if x.kind == "trail" and x.price and x.price > 0 and not x.premium and x.price <= money and x.price < price then
			best, price = name, x.price
		end
	end
	return best
end

local LIST: { Kind } = {
	{ id = "nest", from = 4, new = function()
		return true
	end, find = function(save, c)
		for _, h in save.hatching do
			if h.opens <= c.now then
				return { say = "Your " .. h.rarity .. " cocoon's ready! Let's see who's in there!", act = "Cheer", go = { walk = "nest" } }
			end
		end
		return nil
	end },
	-- The boss. She's behind the biggest gate on the island, and somebody can play for an hour without asking why.
	{ id = "boss", from = 4, now = true, new = function(save)
		return save.vespera.wins == 0 and save.vespera.tries == 0
	end, find = function(save, c)
		local day = c.day
		if not day or not day.open or day.beaten or save.money < day.cost then
			return nil
		end
		if save.vespera.wins > 0 then
			return { say = "Vespera's back! Beat her again and take another cocoon.", mood = "Worried", act = "Urgent", go = { walk = "gate" } }
		elseif save.vespera.tries > 0 then
			-- (It's true: Config.Vespera.mercy.)
			return { say = "Vespera's still in there. She hits softer every time you go back!", mood = "Worried", act = "Point", go = { walk = "gate" } }
		end
		return { say = "Behind that huge gate there's a BOSS. Beat her and take HER cocoon!", mood = "Worried", act = "Urgent", go = { walk = "gate" } }
	end },
	-- (And something to save up for, once they've more than half of it.)
	{ id = "bossSoon", from = 4, new = function(save)
		return save.vespera.wins == 0 and save.vespera.tries == 0
	end, find = function(save, c)
		local day = c.day
		-- (Unless they've been to look at it, and he's told them about her.)
		if day and day.open and not day.beaten and save.vespera.wins == 0 and save.vespera.tries == 0 and not save.orin.gate and save.money < day.cost and save.money >= day.cost * 0.4 then
			return { say = "Seen the huge gate? With " .. Short.money(day.cost) .. " you can fight the BOSS in there!", mood = "Curious", act = "Point", go = { walk = "gate" } }
		end
		return nil
	end },
	{ id = "trick", from = 1, now = true, new = function(save)
		return next(save.abilities) == nil
	end, find = function(save, _)
		local best = buy(Config.Abilities, save.abilities, save.money, 0)
		if best then
			local a = Config.Abilities[best]
			return { say = (if next(save.abilities) == nil then "You can get your first power! " else "You can get a new power! ") .. a.name .. ": " .. string.lower(string.sub(a.line, 1, 1)) .. string.sub(string.match(a.line, "^.-[%.!]") or a.line, 2), act = "Cheer", go = { menu = "Abilities", pick = best, at = "Stage/Get", inside = "This one! Then use it in a battle." } }
		end
		return nil
	end },
	{ id = "weapon", from = 1, now = true, new = function(save)
		return count(save.weapons) <= 1
	end, find = function(save, _)
		local held = Config.Weapons[save.weapon]
		if held and held.premium then
			return nil
		end
		local best = buy(Config.Weapons, save.weapons, save.money, if held then held.price else 0)
		if best then
			return { say = "You can get the " .. Config.Weapons[best].name .. " now! It hits harder than yours.", act = "Cheer", go = { menu = "Weapons", pick = best, at = "Stage/Get", inside = "This one! What do you think?" } }
		end
		return nil
	end },
	{ id = "star", from = 1, now = true, new = function(save)
		return (save.stars or 0) == 0
	end, find = function(save, _)
		local all, most = Economy.trained(save.levels, save.stars or 0)
		local price = Economy.starPrice(save.stars or 0)
		if all >= most and price and price <= save.money then
			return { say = "You're ready to EVOLVE! All your pets will earn more, for good.", act = "Cheer", go = { menu = "Goals", tab = "Stars" } }
		end
		return nil
	end },
	{ id = "fuse", from = 1, now = true, new = function(save)
		for _, p in save.pets do
			if p.finish then
				return false
			end
		end
		return true
	end, find = function(save, _)
		if #save.pets <= save.spaces then
			return nil -- (three that earn would earn less as one)
		end
		for _, p in save.pets do
			if Economy.finer(p.finish) and #Economy.twins(save.pets, p) >= Config.Fuse - 1 then
				return { say = "Three pets the same? Fuse them into one " .. (if p.finish == "Gold" then "STARLIT" else "GOLDEN") .. " one!", act = "Cheer", go = { menu = "Pets" } }
			end
		end
		return nil
	end },
	{ id = "trade", from = 1, now = true, new = function(save)
		return not (save.counts and save.counts.Trade)
	end, find = function(save, _)
		return if Economy.spares(save) then { say = "Five spare pets? Swap them for one better cocoon!", act = "Point", go = { menu = "Pets", tab = "Trade" } } else nil
	end },
	{ id = "stand", from = 1, new = function()
		return false
	end, find = function(save, _)
		local price = Economy.spacePrice(save.spaces)
		if price and price <= save.money and #save.pets > save.spaces then
			return { say = "One of your pets has nowhere to stand. Get it a spot, and it earns too!", mood = "Curious", act = "Think", go = { menu = "Pets", inside = "One more spot, right here!", at = "Space" } }
		end
		return nil
	end },
	{ id = "train", from = 1, new = function(save)
		local all = 0
		for _, level in save.levels do
			all += level
		end
		return all <= 1
	end, find = function(save, _)
		local kind, price = Economy.easiest(save.levels)
		if kind and price and price <= save.money then
			return { say = "You've got the money to train! " .. TRAINS[kind], act = "Point", go = { walk = kind } }
		end
		return nil
	end },
	{ id = "level", from = 1, new = function(save)
		for _, p in save.pets do
			if p.level > 1 then
				return false
			end
		end
		return true
	end, find = function(save, _)
		local best = Economy.sorted(save.pets)[1]
		local price = if best then Economy.petPrice(best) else nil
		local pet = if best then Pets.byId[best.id] else nil
		if best and price and pet and price <= save.money then
			return { say = "Level up your " .. pet.name .. " and it'll earn you more!", act = "Point", go = { menu = "Pets", pick = "#" .. best.uid, at = "Picked/Upgrade", inside = "Right here! It's worth it." } }
		end
		return nil
	end },
	{ id = "pad", from = 1, new = function()
		return false
	end, find = function(_, c)
		-- (Worth the walk.)
		if c.pad >= 100 and c.pad >= c.income * 45 then
			return { say = "Your pets made you " .. Short.money(math.floor(c.pad)) .. "! It's waiting on the pad.", act = "Point", go = { walk = "pad" } }
		end
		return nil
	end },
	{ id = "storm", from = 1, new = function()
		return false
	end, find = function(_, c)
		return if c.storm then { say = "It's a Cocoon Storm! There are two GREAT cocoons in every battle!", act = "Urgent", word = "Play", go = { play = true } } else nil
	end },
	{ id = "goals", from = 2, new = seen("goals"), find = function(save, c)
		local left, list = 0, Goals.list(save.goals, c.me, c.now)
		for _, g in list do
			left += if g.did < g.most then 1 else 0
		end
		if left == 0 then
			return nil
		elseif save.orin.goals ~= true then
			return { say = "Three little jobs a day, and you get a free cocoon. Want to see?", act = "Point", go = { menu = "Goals", at = "Gift", inside = "Do all three and that's yours!" } }
		end
		return if left == 1 then { say = "Just ONE job left for today's free cocoon!", act = "Cheer", go = { menu = "Goals" } } else nil
	end },
	{ id = "road", from = 1, new = function()
		return false
	end, find = function(save, c)
		local steps = Road.steps(save.walk, c.now)
		local stop = Road.next(steps)
		if stop and stop.cocoon and stop.at - steps <= 2 then
			local n = stop.at - steps
			return { say = (if n == 1 then "One more battle" else n .. " more battles") .. " and you get " .. Short.one(stop.cocoon) .. " cocoon!", act = "Cheer", word = "Play", go = { play = true } }
		end
		return nil
	end },
	{ id = "cuddle", from = 3, new = seen("cuddle"), find = function(save, _)
		local best = Economy.sorted(save.pets)[1]
		local pet = if best then Pets.byId[best.id] else nil
		return if pet then { say = "Your " .. pet.name .. " wants a cuddle! It's on your phone.", mood = "Wink", act = "Point", go = { phone = "Cuddle" } } else nil
	end },
	{ id = "phone", from = 3, new = seen("phone"), find = function()
		return { say = "Waiting for something? There are games on your phone, with your own pet in!", mood = "Wink", act = "Point", go = { phone = "Pet Flaps" } }
	end },
	{ id = "style", from = 3, new = function(save)
		return next(save.styles) == nil
	end, find = function(save, _)
		local best = if next(save.styles) == nil then trails(save.money) else nil
		return if best then { say = "Want to leave a trail behind you when you run? You can get one!", mood = "Wink", act = "Point", go = { menu = "Style", pick = best } } else nil
	end },
	{ id = "friend", from = 4, new = seen("friend"), find = function(_, c)
		if c.friends > 0 or not c.invite then
			return nil
		end
		return { say = "Bring a friend! All your pets earn " .. math.floor((Economy.friendBoost(1) - 1) * 100 + 0.5) .. "% more while they're here.", act = "Cheer", word = "Invite", go = { invite = true } }
	end },
	{ id = "book", from = 4, new = seen("book"), find = function(save, _)
		local n, all = 0, 0
		for _, rarity in Economy.RARITIES do
			local have, of = Economy.set(save.found, rarity)
			n += have
			all += of
		end
		return if n < all then { say = "You've found " .. n .. " of " .. all .. " pets. Want to see who's missing?", mood = "Curious", act = "Think", go = { menu = "Pets", tab = "Book" } } else nil
	end },
	-- (There's always this.)
	{ id = "again", from = 1, new = function()
		return false
	end, find = function(_, c)
		local s = c.starts
		return { say = if s and s > 3 and s < 60 then "A battle starts in " .. math.floor(s) .. " seconds! Want to win another cocoon?" else "Want another cocoon? Let's go and win one!", act = "Cheer", word = "Play", go = { play = true } }
	end },
}

-- The best there is for them now. `told`: what he's said already this visit. nil: nothing new to say.
local function idea(kind: Kind, found: Found, new: boolean): Idea
	return { id = kind.id, say = found.say, mood = found.mood or "Happy", act = found.act, word = found.word, go = found.go, new = new }
end
function Ideas.best(save: any, c: Now, told: { [string]: boolean }): Idea?
	if First.fresh(save) then
		return nil -- (they know what's next: there's only the one thing)
	end
	local second: Idea? = nil
	for _, kind in LIST do
		if not told[kind.id] and save.rides >= kind.from then
			local new = kind.new(save)
			if new or not second then
				local found = kind.find(save, c)
				if found and new then
					return idea(kind, found, true)
				elseif found then
					second = idea(kind, found, false)
				end
			end
		end
	end
	return second
end

local BY: { [string]: Kind } = {}
for _, kind in LIST do
	BY[kind.id] = kind
end

-- What there's the money for just now that's new to them: what the line at the top of the screen says to get
-- before anything else. The first power there is and the first weapon that's better than the one they came
-- with; and after those whichever's finest. (One more level of training is always cheaper, and never as much
-- fun: it's for when there's none of this.)
local FIRSTS = { { id = "trick", line = "Get your first power!" }, { id = "weapon", line = "Get a better weapon!" } }
function Ideas.get(save: any, c: Now): (string?, Go?)
	local line: string?, go: Go?, most = nil, nil, 0
	for _, f in FIRSTS do
		local kind = BY[f.id]
		local found = kind.find(save, c)
		if found and kind.new(save) then
			return f.line, found.go
		elseif found then
			local pick = found.go.pick :: string
			local thing: any = if f.id == "weapon" then Config.Weapons[pick] else Config.Abilities[pick]
			if thing.price > most then
				line, go, most = "Get " .. (if f.id == "weapon" then "the " else "") .. thing.name .. "!", found.go, thing.price
			end
		end
	end
	local stand = BY.stand.find(save, c)
	if stand and (Economy.spacePrice(save.spaces) or 0) > most then
		line, go = "Get another pet stand!", stand.go
	end
	return line, go
end

-- Something they've never done and now could, worth saying there and then instead of once they're bored
-- (`now`). Not while there's a cocoon to open: that's what they came home for.
function Ideas.chance(save: any, c: Now, told: { [string]: boolean }): Idea?
	if First.fresh(save) then
		return nil
	end
	for _, h in save.hatching do
		if h.opens <= c.now then
			return nil
		end
	end
	for _, kind in LIST do
		if kind.now and not told[kind.id] and save.rides >= kind.from and kind.new(save) then
			local found = kind.find(save, c)
			if found then
				return idea(kind, found, true)
			end
		end
	end
	return nil
end

-- What their own screen notes down, the first time they try it.
Ideas.NOTES = { "goals", "phone", "cuddle", "friend", "book" }
Ideas.LIST = LIST

return Ideas
