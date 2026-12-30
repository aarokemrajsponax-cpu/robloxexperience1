--!strict
-- Something to do next, for somebody who has run out of ideas. What there is that they could do this very
-- minute, best first: what they've never tried comes before what they have, what they like doing before what
-- they don't (Shared/Mind), and nothing's said that they can't do, can't afford, have no reason to, or
-- have already said no to. Each says what it is, in one short line, and where it is: client/Controllers/Sense
-- decides when, and takes them there.
--
-- They're only ever ideas. The shops above all: he'll say that there's one worth a look, and never which
-- thing to get in it. What they do with their money is up to them.

local Config = require(script.Parent.Config)
local Economy = require(script.Parent.Economy)
local First = require(script.Parent.First)
local Goals = require(script.Parent.Goals)
local Mind = require(script.Parent.Mind)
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
	old: { name: string, won: number }?, -- somebody else here who has been at it for ages
	young: string?, -- and somebody who has only just come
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
-- `before`: what he says first, leading up to it. `ask`: it's a question, and no is as good an answer as yes.
export type Idea = { id: string, say: string, before: { string }?, ask: boolean?, mood: string?, act: string?, word: string?, go: Go, new: boolean }

type Found = { say: string, go: Go, mood: string?, act: string?, word: string?, before: { string }?, ask: boolean? }
-- `new`: have they never done it? `from`: not before they've been in this many battles. `like`: which part of the
-- game it belongs to (Shared/Mind).
type Kind = { id: string, from: number, now: boolean?, like: string?, new: (save: any) -> boolean, find: (save: any, c: Now) -> Found? }

-- A different one each time there's been another battle or two.
local function turn(lines: { string }, save: any): string
	return lines[save.rides // 2 % #lines + 1]
end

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

-- Somebody who's won this many has been at it for ages; and with no more than this, they've only just come.
Ideas.OLD, Ideas.YOUNG = 40, 3
local OLD = Ideas.OLD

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
	-- Orin tells them about her, and asks. Whatever they say is fine: no, and he lets it be for a good few battles
	-- (Mind.may), and doesn't say the same thing again when he does come back to it.
	{ id = "boss", from = 4, now = true, like = "boss", new = function(save)
		return save.vespera.wins == 0 and save.vespera.tries == 0
	end, find = function(save, c)
		local day = c.day
		if not day or not day.open or day.beaten or save.money < day.cost or (save.mind and not Mind.may(save.mind, save.rides)) then
			return nil
		end
		local no = if save.mind then save.mind.her.no else 0
		local cost = Short.money(day.cost)
		local before, say = { "There's somebody I haven't told you about. That huge gate? It's Vespera's.", "Nobody here is stronger, and she has a cocoon you can't win anywhere else." }, "It's " .. cost .. " to go in. Would you like to fight her?"
		if save.vespera.wins > 0 then
			before, say = { "Vespera's back on her feet. She'll have another cocoon with her." }, "Do you want to fight her again? It's " .. cost .. " to go in."
		elseif save.vespera.tries > 0 then
			-- (It's true: Config.Vespera.mercy.)
			before, say = { "I've been watching Vespera. Every time you go back, she hits a little softer." }, "Want another go at her? It's " .. cost .. "."
		elseif no == 1 then
			before, say = { "You've come a long way since I told you about Vespera." }, "Her gate's open, and it's " .. cost .. " to go in. Would you fight her now?"
		elseif no >= 2 then
			before, say = { "The lights are on behind Vespera's gate tonight." }, "I'll only ask this once more. Do you want to fight her?"
		end
		return { before = before, say = say, ask = true, mood = "Curious", act = "Point", go = { walk = "gate" } }
	end },
	-- (And something to save up for, once they've more than half of it.)
	{ id = "bossSoon", from = 4, new = function(save)
		return save.vespera.wins == 0 and save.vespera.tries == 0
	end, find = function(save, c)
		local day = c.day
		-- (Unless they've been to look at it, and he's told them about her.)
		if day and day.open and not day.beaten and save.vespera.wins == 0 and save.vespera.tries == 0 and not save.orin.gate and not (save.mind and save.mind.her.at > 0) and save.money < day.cost and save.money >= day.cost * 0.4 then
			return { say = "Curious about the huge gate? There's a boss in there. It's " .. Short.money(day.cost) .. " to go in.", mood = "Curious", act = "Point", go = { walk = "gate" } }
		end
		return nil
	end },
	{ id = "trick", from = 1, now = true, like = "abilities", new = function(save)
		return next(save.abilities) == nil
	end, find = function(save, _)
		local best = buy(Config.Abilities, save.abilities, save.money, 0)
		if best then
			local lines = if next(save.abilities) == nil
				then { "There are some interesting abilities worth exploring. Up to you!", "Ever looked at the abilities? One of those can save a cocoon." }
				else { "There are abilities you haven't tried yet, if you're curious.", "Fancy a change of tricks? Have a look through the abilities sometime." }
			return { say = turn(lines, save), mood = "Curious", act = "Think", go = { menu = "Abilities" } }
		end
		return nil
	end },
	{ id = "weapon", from = 1, now = true, like = "weapons", new = function(save)
		return count(save.weapons) <= 1
	end, find = function(save, _)
		local held = Config.Weapons[save.weapon]
		if held and held.premium then
			return nil
		end
		local best = buy(Config.Weapons, save.weapons, save.money, if held then held.price else 0)
		if best then
			local lines = if count(save.weapons) <= 1
				then { "Check out the Weapons Shop when you're ready. There's more than bats!", "They all swing differently, the weapons. Have a look round sometime." }
				else { "There are a few in the Weapons Shop you haven't had in your hands yet.", "Still happy with what you're swinging? The Weapons Shop's always open." }
			return { say = turn(lines, save), mood = "Curious", act = "Think", go = { menu = "Weapons" } }
		end
		return nil
	end },
	{ id = "star", from = 1, now = true, new = function(save)
		return (save.stars or 0) == 0
	end, find = function(save, _)
		local all, most = Economy.trained(save.levels, save.stars or 0)
		local price = Economy.starPrice(save.stars or 0)
		if all >= most and price and price <= save.money then
			return { say = "You've trained enough to evolve! All your pets would earn more, for good.", act = "Cheer", go = { menu = "Goals", tab = "Stars" } }
		end
		return nil
	end },
	{ id = "fuse", from = 1, now = true, like = "pets", new = function(save)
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
	{ id = "trade", from = 1, now = true, like = "pets", new = function(save)
		return not (save.counts and save.counts.Trade)
	end, find = function(save, _)
		return if Economy.spares(save) then { say = "Five spare pets? Swap them for one better cocoon!", act = "Point", go = { menu = "Pets", tab = "Trade" } } else nil
	end },
	{ id = "stand", from = 1, like = "pets", new = function()
		return false
	end, find = function(save, _)
		local price = Economy.spacePrice(save.spaces)
		if price and price <= save.money and #save.pets > save.spaces then
			return { say = "One of your pets has nowhere to stand. There's room for more, if you want it.", mood = "Curious", act = "Think", go = { menu = "Pets" } }
		end
		return nil
	end },
	{ id = "train", from = 1, like = "train", new = function(save)
		local all = 0
		for _, level in save.levels do
			all += level
		end
		return all <= 1
	end, find = function(save, _)
		local kind, price = Economy.easiest(save.levels)
		if kind and price and price <= save.money then
			return { say = "Feel like a workout? You've got enough for one. " .. TRAINS[kind], act = "Point", go = { walk = kind } }
		end
		return nil
	end },
	{ id = "level", from = 1, like = "pets", new = function(save)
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
			return { say = "Pets can level up, you know. Your " .. pet.name .. " would earn more. Take a look sometime.", act = "Point", go = { menu = "Pets", pick = "#" .. best.uid } }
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
	{ id = "goals", from = 2, like = "goals", new = seen("goals"), find = function(save, c)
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
	{ id = "cuddle", from = 3, like = "phone", new = seen("cuddle"), find = function(save, _)
		local best = Economy.sorted(save.pets)[1]
		local pet = if best then Pets.byId[best.id] else nil
		return if pet then { say = "Your " .. pet.name .. " wants a cuddle! It's on your phone.", mood = "Wink", act = "Point", go = { phone = "Cuddle" } } else nil
	end },
	-- (Whoever's new does best with somebody to watch, and whoever's old here likes to be watched. Only if they're
	-- both about, and only an idea.)
	{ id = "mentor", from = 3, new = seen("mentor"), find = function(save, c)
		local old = c.old
		if not old or save.won >= OLD / 3 then
			return nil
		end
		return { say = old.name .. "'s won " .. old.won .. " cocoons. Go up with them and see how they do it!", mood = "Wink", act = "Point", word = "Play", go = { play = true } }
	end },
	{ id = "young", from = OLD, new = seen("young"), find = function(save, c)
		return if c.young and save.won >= OLD then { say = c.young .. " is new round here. Want to go up together and show them how it's done?", mood = "Wink", act = "Nod", word = "Play", go = { play = true } } else nil
	end },
	{ id = "phone", from = 3, like = "phone", new = seen("phone"), find = function()
		return { say = "Waiting for something? There are games on your phone, with your own pet in!", mood = "Wink", act = "Point", go = { phone = "Pet Flaps" } }
	end },
	{ id = "style", from = 3, like = "style", new = function(save)
		return next(save.styles) == nil
	end, find = function(save, _)
		local best = if next(save.styles) == nil then trails(save.money) else nil
		return if best then { say = "Some people leave a trail behind them when they run. It's all under Style.", mood = "Wink", act = "Point", go = { menu = "Style" } } else nil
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
	{ id = "again", from = 1, like = "battle", new = function()
		return false
	end, find = function(_, c)
		local s = c.starts
		return { say = if s and s > 3 and s < 60 then "A battle starts in " .. math.floor(s) .. " seconds! Want to win another cocoon?" else "Want another cocoon? Let's go and win one!", act = "Cheer", word = "Play", go = { play = true } }
	end },
}

-- The best there is for them now. `told`: what he's said already this visit. nil: nothing new to say.
local function idea(kind: Kind, found: Found, new: boolean): Idea
	return { id = kind.id, say = found.say, before = found.before, ask = found.ask, mood = found.mood or "Happy", act = found.act, word = found.word, go = found.go, new = new }
end
local LIKED = 6
-- (Turned down, more than once: he's got the message.)
local function sick(save: any, id: string): boolean
	return save.mind ~= nil and Mind.sick(save.mind, id)
end
function Ideas.best(save: any, c: Now, told: { [string]: boolean }): Idea?
	if First.fresh(save) then
		return nil -- (they know what's next: there's only the one thing)
	end
	local best: Idea?, most = nil, -math.huge
	for k, kind in LIST do
		if not told[kind.id] and save.rides >= kind.from and not sick(save, kind.id) then
			local new = kind.new(save)
			-- (In the order they're in up there, but for what they like most, which comes up to a few places sooner.)
			local score = (if new then 100 else 0) - k + (if kind.like and save.mind then Mind.liking(save.mind, kind.like) * LIKED else 0)
			if score > most then
				local found = kind.find(save, c)
				if found then
					best, most = idea(kind, found, new), score
				end
			end
		end
	end
	return best
end

local BY: { [string]: Kind } = {}
Ideas.IDS = {} :: { [string]: boolean }
for _, kind in LIST do
	BY[kind.id] = kind
	Ideas.IDS[kind.id] = true
end

-- The shops with something in them that they could have and haven't: what the line at the top of the screen may
-- mention for a moment when they get home (Controllers/Home), and no more than mention. It never says what to
-- get, and nothing in there is pointed at.
export type Shelf = { id: string, menu: string, line: string }
local SHELVES: { Shelf } = {
	{ id = "trick", menu = "Abilities", line = "There are some interesting abilities worth exploring." },
	{ id = "weapon", menu = "Weapons", line = "Check out the Weapons Shop when you're ready." },
	{ id = "stand", menu = "Pets", line = "Take a look at your pets whenever you get a chance." },
}
function Ideas.shelves(save: any, c: Now): { Shelf }
	local out = {}
	for _, s in SHELVES do
		if not sick(save, s.id) and BY[s.id].find(save, c) then
			table.insert(out, s)
		end
	end
	return out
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
		if kind.now and not told[kind.id] and save.rides >= kind.from and not sick(save, kind.id) and kind.new(save) then
			local found = kind.find(save, c)
			if found then
				return idea(kind, found, true)
			end
		end
	end
	return nil
end

-- What their own screen notes down, the first time they try it.
Ideas.NOTES = { "goals", "phone", "cuddle", "friend", "book", "mentor", "young" }
Ideas.LIST = LIST

return Ideas
