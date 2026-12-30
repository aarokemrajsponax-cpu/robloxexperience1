-- Somebody new: what's said to them in a battle, when it stops being said, what turns up when, and how the
-- computer players ease off them less and less.
local Load = require("./load")
local check = Load.check
local Config = Load.module("src/shared/Config")
local First = Load.module("src/shared/First")
local Coach = Load.module("src/shared/Coach")
local Ideas = Load.module("src/shared/Ideas")
local F, learning = Config.First, Config.Economy.learning
local function see(over)
	local v = { phase = "Fight", left = 60, touch = false, swing = "Swing", holding = false, free = true, reach = false, taken = true, near = false, close = nil, hunted = 0, shove = false, boost = false, trick = nil }
	for k, x in over do
		v[k] = if x == "none" then nil else x
	end
	return v
end
local out = {}
for _, c in {
	{ "go", { phase = "Look" } }, { "ready", { phase = "Look", reach = true } }, { "go", {} }, { "grab", { reach = true } }, { "hold", { holding = true } },
	{ "boost", { holding = true, boost = true, hunted = 0.6 } }, { "shove", { holding = true, shove = true, close = 5, boost = true, hunted = 1 } },
	{ "trick", { holding = true, trick = { name = "Dash", slot = 1 }, boost = true, hunted = 1 } }, { "chase", { free = false } }, { "hit", { free = false, near = true } },
	{ "back", { thief = "Bot Kevin" } }, { "hit", { thief = "Bot Kevin", near = true, reach = true } },
} do
	for _, touch in { false, true } do
		local v = see(c[2])
		v.touch = touch
		local step = Coach.next(v)
		if not step or step.id ~= c[1] or #step.text > 34 or (touch and (string.find(step.text, "Press") or string.find(step.text, "Click"))) then
			table.insert(out, c[1] .. ": " .. (if step then step.id .. ", " .. step.text else "nothing"))
		end
	end
end
check("in a battle somebody new is told the one thing that matters just then, in a few words", #out == 0, table.concat(out, " | "))
check("...and nothing at all when there's nothing to do", Coach.next(see({ free = false, taken = false })) == nil and Coach.next(see({ phase = "Break" })) == nil)
check("the first battle: every step straight away, till they've done it twice", Coach.patience(2, "grab", 0, 0) == 0 and Coach.patience(2, "grab", 2, 0) > 1)
check("after that, only when they're getting nowhere", Coach.patience(1, "go", 0, 0) >= 1 and Coach.patience(0, "grab", 0, 0) == nil and Coach.patience(0, "go", 0, 0) >= 10)
check("...and whoever's been robbed goes for that one before any other, from the first moment", Coach.patience(2, "back", 9, 9) == 0 and Coach.patience(1, "back", 0, 0) == 0 and Coach.patience(0, "back", 0, 0) == nil)
check("...and nobody's nagged: three times is enough", Coach.patience(1, "go", 0, 3) == nil and Coach.patience(2, "trick", 0, 3) == nil and Coach.patience(2, "grab", 0, 3) ~= nil)
-- What there is to press at home.
local most, before, ok = 0, 0, true
for rides = 0, 6 do
	local n = 0
	for name in F.shows do
		n += if First.shows({ step = 0, rides = rides }, name) then 1 else 0
	end
	ok = ok and n >= before and (rides > 0 or n == 0)
	most = math.max(most, n - before)
	before = n
end
local all = 0
for _ in F.shows do
	all += 1
end
check("things to press turn up a few at a time, never more than four, till they're all there", ok and most <= 4 and before == all, most .. " at once, " .. before .. " of " .. all)
-- How easy they have it: a little room at first, less every battle, and none in the end.
local was, smooth = First.ease({ step = 0, rides = 1 }), true
local first = was
for rides = 2, #F.ease + 2 do
	local now = First.ease({ step = 0, rides = rides })
	smooth = smooth and now <= was and was - now <= 0.25
	was = now
end
check("the computer players go for a new player from the first battle, and harder every time", first > 0 and first <= 0.5 and smooth and was == 0, first)
check("the guide is two battles long, and then nobody's led anywhere", learning == 2 and First.led({ step = 0, rides = 1 }) and not First.led({ step = 0, rides = 2 }))
do
	local Skill = Load.module("src/shared/Skill")
	local function at(rides, level, pets)
		return { rides = rides, levels = { speed = level, strength = level, power = level, grip = level }, found = table.create(pets, 1), skill = 0 }
	end
	local new, one, two, three = at(1, 0, 0), at(30, 0, 0), at(30, 20, 0), at(30, 20, 15)
	check("it gets harder the more they battle, train and collect: each of them counts", Skill.far(new) == 0 and Skill.far(one) > 0.1 and Skill.far(two) > Skill.far(one) + 0.1 and Skill.far(three) > Skill.far(two) + 0.1 and Skill.far(at(1e5, 100, 37)) < 1)
	check("...the rivals are never less than they've come to be due for", Skill.of(new) == 0 and Skill.of(three) > 0.2 and Skill.of({ rides = 30, levels = {}, found = {}, skill = 0.9 }) == 0.9)
	check("...and the same good round makes them better sooner, for somebody who's come far", Skill.after(0.5, 0.65, 1, false, 0.8) > 0.5 and Skill.after(0.5, 0.65, 1, false, 0) < 0.5)
end
-- What they've never done, and now could.
local function save(over)
	local v = {
		step = 0, rides = 3, won = 1, opened = 2, money = 0, earned = 0, pad = 0, pets = { { uid = 1, id = "pup", level = 1 } }, hatching = {}, queue = {}, spaces = 4, buddy = 1,
		levels = { speed = 0, strength = 0, power = 1, grip = 0 }, weapons = { Bat = true }, weapon = "Bat", abilities = {}, slots = { "", "", "", "" }, stars = 0, found = {}, shine = { Gold = {}, Starlit = {} }, orin = {},
		goals = { day = 0, did = {}, paid = {}, gift = false }, presents = { day = 0, got = 0 }, styles = {}, trail = "", vespera = { paid = 0, dust = 0, wins = 0, best = 0, day = 0, extra = 0, tries = 0 }, phone = { flaps = 0, dunks = 0, cuddles = 0 },
	}
	for k, x in over do
		v[k] = x
	end
	return v
end
local now = { now = 1000, me = 1, income = 5, pad = 0, day = nil, storm = false, starts = nil, friends = 0, invite = false }
local line, to = Ideas.get(save({ money = 1e6 }), now)
check("as soon as there's the money, what's next is their first power", line == "Get your first power!" and to ~= nil and to.menu == "Abilities", tostring(line))
line = Ideas.get(save({ money = 1e6, abilities = { Dash = true }, slots = { "Dash", "", "", "" } }), now)
check("...then a better weapon", line == "Get a better weapon!", tostring(line))
line = Ideas.get(save({ money = 49000, abilities = { Dash = true }, weapons = { Bat = true, Slap = true }, weapon = "Slap" }), now)
check("...and then the finest thing there's the money for", line == "Get the Flying Trout!", tostring(line))
line = Ideas.get(save({ money = 20000, abilities = { Dash = true }, weapons = { Bat = true, Slap = true }, weapon = "Slap" }), now)
check("...of either kind", line == "Get Sky Hop!", tostring(line))
line = Ideas.get(save({ money = 700, abilities = { Dash = true }, weapons = { Bat = true, Slap = true }, weapon = "Slap", spaces = 6, pets = table.create(8, { uid = 1, id = "pup", level = 1 }) }), now)
check("...or somewhere for a pet that has nowhere to stand", line == "Get another pet stand!", tostring(line))
line = Ideas.get(save({ money = 250, abilities = { Dash = true }, weapons = { Bat = true, Slap = true }, weapon = "Slap" }), now)
check("...and with the money for none of them, nothing", line == nil and Ideas.get(save({}), now) == nil, tostring(line))
local chance = Ideas.chance(save({ money = 1e6 }), now, {})
check("Orin says so too, once", chance ~= nil and chance.id == "trick" and Ideas.chance(save({ money = 1e6 }), now, { trick = true, weapon = true, boss = true, star = true, fuse = true, trade = true }) == nil, if chance then chance.id else "nothing")
check("...but not while there's a cocoon to open, and not to somebody who's still on the first five things", Ideas.chance(save({ money = 1e6, hatching = { { nest = 1, rarity = "Rare", opens = 0, of = 30 } } }), now, {}) == nil and Ideas.chance(save({ money = 1e6, step = 2, rides = 0 }), now, {}) == nil)
Load.done()
