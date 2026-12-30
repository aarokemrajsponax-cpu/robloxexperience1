-- What somebody's movements say about them (Controllers/Body), and what comes of it (Controllers/Sense, Shared/Ideas
-- and Shared/Coach): ten made-up people, each let loose for a minute or two, twenty times a second. They're made up:
-- this shows what the game would take them for, how soon and what it'd do about it, and not what anybody would feel.
-- lune run tests/body.luau
local Load = require("./load")
local check = Load.check
local Vector3, Enum = Load.Vector3, Load.roblox.Enum
-- (Orin, without his screen: what he's asked to say is written down, and they make of it what they like.)
local said, answer = {}, nil
local Orin = { waved = function() end, answered = function() end }
local up, upFor = nil, 0
function Orin.suggesting()
	return up ~= nil
end
function Orin.quiet()
	return up == nil
end
function Orin.suggest(lines, go)
	up, upFor = { lines = lines, go = go }, 0
	table.insert(said, { at = Load.clock, lines = lines, go = go, id = Load.cache["src/client/Controllers/Sense.luau"].peek().last })
end
Load.cache["src/client/Controllers/Orin.luau"] = Orin
Load.services.UserInputService = { InputBegan = Load.signal(), InputEnded = Load.signal() }
local Input = Load.services.UserInputService

local Body = Load.module("src/client/Controllers/Body")
local Book = Load.module("src/shared/OrinBook")
local Coach = Load.module("src/shared/Coach")
local Config = Load.module("src/shared/Config")
local Ideas = Load.module("src/shared/Ideas")
local Mind = Load.module("src/shared/Mind")
local Plot = Load.module("src/shared/Plot")
local Sense = Load.module("src/client/Controllers/Sense")
Body.start()

local FRAME = Plot.frame(3)
local HOME = FRAME * Plot.Arrive
local BUYS = { weapon = true, trick = true, style = true, star = true, stand = true, level = true }

---------------------------------------------------------------------------------------------------
-- Somebody, for a while
---------------------------------------------------------------------------------------------------
-- What there is to do with them, for the people below.
local function somebody(over)
	local save = {
		step = 0, rides = 6, won = 2, opened = 4, money = 60, spaces = 6, stars = 0, buddy = 0, weapon = "Bat", walk = { day = 0, steps = 0 },
		levels = { speed = 1, strength = 0, power = 0, grip = 0 }, weapons = { Bat = true }, abilities = {}, styles = {}, found = {}, counts = {},
		pets = { { uid = 1, id = "pup", level = 2 }, { uid = 2, id = "bunny", level = 1 } }, hatching = {}, queue = {},
		goals = nil, orin = { done = true, goals = true }, vespera = { wins = 0, tries = 0 }, settings = { tips = true }, mind = Mind.new(),
	}
	for k, v in over or {} do
		save[k] = v
	end
	return { save = save, at = HOME, yaw = 0, jump = false, menu = nil, battle = nil, been = {} }
end
local function go(me, to, speed)
	local gap = Vector3.new(to.X - me.at.X, 0, to.Z - me.at.Z)
	if gap.Magnitude < 0.5 then
		return true
	end
	me.at += gap.Unit * math.min(gap.Magnitude, (speed or 16) * 0.05)
	return false
end
local function key(name)
	Input.InputBegan:Fire({ KeyCode = Enum.KeyCode[name], UserInputType = Enum.UserInputType.Keyboard }, false)
end
local function use(works) -- (E, at home: Home.use)
	Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.E, UserInputType = Enum.UserInputType.Keyboard }, false)
	Body.press(works)
end
-- `each`: what they do on every frame, `seconds` from the start. Handed back: when they were first taken for each
-- thing, and the most they were of it.
local function live(me, seconds, each, fresh)
	if fresh ~= false then
		Body.reset()
		Sense.reset()
		Load.clock += 1000
		table.clear(said)
		up = nil
	end
	local began, seen, most = Load.clock, {}, {}
	for k = 1, seconds * 20 do
		Load.clock += 0.05
		local t = Load.clock - began
		me.jump = false
		each(t, me, k)
		local a = math.rad(me.yaw)
		local b = me.battle
		Body.step({ now = Load.clock, at = me.at + Vector3.new(0, if me.jump then 2 else 0, 0), eye = Vector3.new(math.sin(a), -0.2, math.cos(a)), rise = if me.jump then 45 else 0, menu = me.menu, busy = me.busy == true, battle = b }, me.save.won)
		local what = Body.mostly(Body.how)
		if what and not seen[what] then
			seen[what] = t
		end
		for name, v in Body.how do
			most[name] = math.max(most[name] or 0, v)
		end
		if up then
			upFor += 0.05
			if answer and upFor > 1 then
				local how, it = answer, up
				up = nil
				if how == "wave" then
					Orin.waved()
				else
					it.go.act()
				end
			elseif upFor > 8 then
				up = nil
			end
		end
		if b then
			Sense.left()
		else
			Sense.step({
				now = Load.clock, save = me.save, at = me.at, free = me.menu == nil and up == nil and not me.busy, how = Body.how, take = function() end,
				about = function()
					return { now = 0, me = 1, income = 2, pad = 0, day = nil, storm = false, friends = 1, invite = false, near = (me.at - HOME).Magnitude < 50, sight = Ideas.sight(me.save, me.at, me.been) }
				end,
				saw = function(what_, id)
					Mind.heard(me.save.mind, me.save.rides, what_, id)
				end,
			})
		end
		for _, sight in Plot.Sights do
			if Vector3.new(me.at.X - sight.at.X, 0, me.at.Z - sight.at.Z).Magnitude < sight.near then
				me.been[sight.id], me.save.orin.explore = true, true
			end
		end
	end
	return seen, most, began
end
local function first(began)
	local s = said[1]
	return if s then s.at - began else nil, if s then s.id else nil, s
end
local rows = {}
local function row(who, seen, does)
	local list = {}
	for _, what in { "idle", "cross", "lost", "bored", "keen" } do
		if seen[what] then
			table.insert(list, string.format("%s after %.0f s", what, seen[what]))
		end
	end
	table.insert(rows, string.format("  %-14s %-44s %s", who, if #list > 0 then table.concat(list, ", ") else "nothing out of the way", does))
end
local function told()
	local all = {}
	for _, s in said do
		table.insert(all, s.lines[#s.lines].say)
	end
	return table.concat(all, " / ")
end
local function battle(me, phase, over)
	local b = { phase = phase, late = false, playing = true, out = false, robbed = false, won = me.save.won, swung = -math.huge, foe = function() return false end }
	for k, v in over or {} do
		b[k] = v
	end
	return b
end

---------------------------------------------------------------------------------------------------
-- At home
---------------------------------------------------------------------------------------------------
do
	-- Hops on the spot, and swings the camera about.
	local me = somebody()
	local seen, _, began = live(me, 60, function(t, m, k)
		m.jump = k % 18 < 3
		m.yaw += 5
	end)
	local at, id, s = first(began)
	check("somebody hopping on the spot: he can see they're bored, and doesn't leave them to it for long", seen.bored and seen.bored < 12 and at and at < 24 and not seen.lost, tostring(seen.bored) .. " " .. tostring(at))
	check("...with something they've never done", s and id == "explore", id)
	row("bored hopper", seen, string.format("at %.0f s: %s", at or -1, s and s.lines[#s.lines].say or "nothing"))
end
do
	-- Round and round.
	local me = somebody({ orin = { done = true, goals = true, explore = true } })
	local seen, _, began = live(me, 60, function(t, m)
		m.at = HOME + Vector3.new(math.sin(t * 2.2) * 7, 0, math.cos(t * 2.2) * 7)
		m.yaw = t * 60
	end)
	local at, id = first(began)
	check("round and round in circles is bored, and not lost", seen.bored and seen.bored < 15 and not seen.lost and at and at < 25, tostring(seen.bored) .. " " .. tostring(seen.lost) .. " " .. tostring(at))
	row("circler", seen, string.format("at %.0f s: %s", at or -1, told()))
	check("...and isn't offered the same old thing", id ~= "again" and id ~= "train", id)
end
do
	-- Up and down, stops, looks round, presses things that do nothing. (And a cocoon that's ready, which they
	-- haven't seen.)
	local me = somebody({ rides = 4, hatching = { { nest = 1, rarity = "Rare", opens = 0, of = 30 } } })
	local leg, stop, dir = 0, 0, 1
	local seen, _, began = live(me, 60, function(t, m)
		if t < stop then
			m.yaw += 4.5
			if stop - t < 0.05 then
				use(false)
			end
			return
		end
		m.at += FRAME:VectorToWorldSpace(Vector3.new(0, 0, dir * 0.6))
		leg += 0.6
		if leg > 14 then
			leg, dir, stop = 0, -dir, t + 1.6
			key("F")
		end
	end)
	local at, id = first(began)
	check("somebody lost is seen to be, within half a minute", seen.lost and seen.lost < 25 and (not seen.bored or seen.bored > seen.lost), tostring(seen.lost) .. " " .. tostring(seen.bored))
	check("...and is told the one plain next thing", at and at < 32 and id == "nest", tostring(at) .. " " .. tostring(id))
	row("lost newcomer", seen, string.format("at %.0f s: %s", at or -1, told()))
end
do
	-- On a phone, looking about as they go: every turn of the camera is a finger put down.
	local me = somebody({ rides = 3 })
	local seen, most = live(me, 40, function(t, m, k)
		if k % 30 == 0 then
			Input.InputBegan:Fire({ KeyCode = Enum.KeyCode.Unknown, UserInputType = Enum.UserInputType.Touch }, false)
		end
		m.yaw += if k % 30 < 10 then 2 else 0
		m.at = HOME + FRAME:VectorToWorldSpace(Vector3.new(0, 0, t * 6))
	end)
	check("on a phone, turning the camera isn't pressing the wrong thing", not seen.lost and most.lost < 0.3, most.lost)
end
do
	-- Slowly round their base, reading what there is.
	local me = somebody({ rides = 3 })
	local spots, n, wait = { Vector3.new(-20, 2, -31), Vector3.new(10, 2, -44), Vector3.new(17, 0, -9), Vector3.new(-20, 2, -51), Vector3.new(0, 2, -30) }, 1, 0
	local seen, most, began = live(me, 90, function(t, m)
		if t < wait then
			m.menu = if wait - t > 1 and n % 2 == 0 then "Pets" else nil
			return
		end
		m.menu = nil
		if go(m, FRAME * spots[n], 9) then
			n = n % #spots + 1
			wait = t + 9
			use(true)
			m.save.levels.grip += 1
		end
	end)
	check("a careful beginner, going slowly and reading everything, is neither bored nor lost", not seen.bored and not seen.lost and not seen.cross and most.busy > 0.4, tostring(most.bored) .. " " .. tostring(most.lost))
	row("careful", seen, string.format("%d said in 90 s: %s", #said, told()))
end
do
	-- Off across the island at a stroll, stopping to look at things. Then home again.
	local me = somebody({ orin = { done = true, goals = true, explore = true } })
	local path = {}
	for _, id in { "Style", "Abilities", "Weapons", "Leaders", "Event", "Pond", "Gate", "Summerhouse" } do
		for _, sight in Plot.Sights do
			if sight.id == id then
				table.insert(path, sight.at)
			end
		end
	end
	local n, wait = 1, 0
	local seen, most = live(me, 100, function(t, m)
		if t < wait then
			m.yaw += 1.5
		elseif go(m, path[n], 16) then
			n = math.min(#path, n + 1)
			wait = t + 2
		end
	end)
	local early = #said
	check("somebody having a stroll round the island is left to enjoy it", not seen.bored and not seen.lost and early <= 1, tostring(most.bored) .. " " .. tostring(most.lost) .. " " .. early)
	local where = {}
	for _, s in said do
		where[s.lines[#s.lines].say] = true
	end
	local sent = false
	for _, about in Ideas.SIGHTS do
		sent = sent or where[about.say] == true
	end
	check("...and isn't told there's an island", not sent, told())
	row("wanderer", seen, string.format("%d said in 100 s: %s", early, told()))
end
do
	-- Nobody there.
	local me = somebody({ save = nil })
	local seen, _, began = live(me, 400, function() end)
	check("nobody at the keyboard: one thing said, before that was plain, and then never a word", seen.idle and seen.idle < 40 and #said <= 1, #said)
	row("away", seen, string.format("%d said in 400 s", #said))
	-- And back.
	table.clear(said)
	local back = live(me, 60, function(t, m)
		go(m, HOME + Vector3.new(math.sin(t / 4) * 14, 0, math.cos(t / 4) * 14), 10)
	end, false)
	check("...and he's there again when they are", #said >= 1, #said)
end
do
	-- Shuts everything, and waves him away.
	local me = somebody()
	answer = "wave"
	local seen = live(me, 600, function(t, m, k)
		m.at = HOME + Vector3.new(math.sin(t) * 9, 0, math.cos(t * 0.7) * 7)
		m.menu = if k % 160 < 12 then "Pets" else nil
	end)
	answer = nil
	local gaps = {}
	for k = 2, #said do
		table.insert(gaps, math.floor(said[k].at - said[k - 1].at))
	end
	check("somebody who waves everything away: three at the very most, further and further apart, however bored they look", #said <= 3 and #said >= 1 and (gaps[2] == nil or gaps[2] > gaps[1]) and (gaps[1] == nil or gaps[1] > 40), #said .. ": " .. table.concat(gaps, ", "))
	check("...and it's remembered", Mind.read(me.save.mind, "listen") < 0.5)
	row("hard to please", seen, #said .. " said in 600 s, " .. table.concat(gaps, " s and then ") .. " s apart; and then he stops")
	me.save.settings.tips = false
	table.clear(said)
	live(me, 120, function(_, m, k)
		m.jump = k % 18 < 3
	end)
	check("tips turned off: nothing, whatever they look like", #said == 0, #said)
end

---------------------------------------------------------------------------------------------------
-- Battles, and home from them
---------------------------------------------------------------------------------------------------
do
	-- Straight back up, time after time, winning some.
	local me = somebody({ rides = 12 })
	local keen
	for n = 1, 4 do
		live(me, 30, function(t, m)
			m.battle = battle(m, if t < 26 then "Fight" else "Results")
			go(m, HOME + Vector3.new(math.sin(t / 3) * 40, 0, math.cos(t / 3) * 40), 18)
			if t > 26.5 and n % 2 == 1 and not m.counted then
				m.save.won += 1
				m.counted = true
			end
		end, n == 1)
		me.battle, me.counted = nil, nil
		me.save.rides += 1
		live(me, 6, function(_, m)
			go(m, HOME + Vector3.new(0, 0, 30), 16)
			keen = keen or (if Body.how.keen >= Body.SURE then n else nil)
		end, false)
	end
	table.clear(said)
	Sense.reset()
	local seen, _, began = live(me, 60, function() end, false)
	local at, id = first(began)
	check("one battle straight after another is somebody who can't get enough", keen ~= nil and keen <= 3 and not seen.cross, keen)
	check("...and what he has for them is another one, or a harder one", id == "again" or id == "boss" or id == "road" or id == "storm" or id == "mentor", id)
	table.insert(rows, string.format("  %-14s %-44s %s", "enthusiastic", "keen by battle " .. tostring(keen), string.format("at %.0f s: %s", at or -1, told())))
end
local function rotten(me)
	-- Loses one; then has the next taken off them with four seconds to go, hits every key there is, and goes.
	live(me, 20, function(t, m)
		m.battle = battle(m, if t < 15 then "Fight" else "Results")
		go(m, HOME + Vector3.new(math.sin(t / 3) * 40, 0, math.cos(t / 3) * 40), 18)
	end)
	return live(me, 24, function(t, m, k)
		local late = t > 18
		m.battle = battle(m, "Fight", { late = late, robbed = t > 20 })
		if t > 20 and k % 4 == 0 then
			key(({ "F", "E", "Q", "One" })[k // 4 % 4 + 1])
		end
	end, false)
end
do
	local me = somebody({ money = 1e6, rides = 8, orin = { done = true, goals = true, explore = true, cuddle = true, phone = true } })
	local seen = rotten(me)
	check("robbed at the very end, and hammering on the keys: that's cross, and it shows within seconds", seen.cross and seen.cross > 20 and seen.cross < 24.1, seen.cross)
	me.battle = nil
	table.clear(said)
	local after, _, began = live(me, 45, function() end, false)
	local at, id, s = first(began)
	local kind = false
	for _, list in Book.CROSS do
		for _, l in list do
			kind = kind or (s ~= nil and s.lines[1] == l)
		end
	end
	check("...home again, he says something kind first, and quickly", kind and at < 8 and Body.why() == "robbed", tostring(at) .. " " .. (s and s.lines[1].say or "nothing"))
	check("...then something nice to do: not another battle, and nothing to buy, though they could afford the lot", s and #s.lines == 2 and not BUYS[id] and id ~= "again" and id ~= "boss" and id ~= "train" and not s.go.no, id)
	check("...and nothing more for a good while", #said == 1, told())
	row("angry loser", { cross = seen.cross - 20 }, string.format("%.0f s after they're home: %s %s", at or -1, s and s.lines[1].say or "nothing", s and s.lines[#s.lines].say or ""))
	-- However it falls, and whatever they own: never a thing to buy.
	local someone_ = me.save
	local wrong, walks = {}, 0
	for seed = 1, 240 do
		local sight = Plot.Sights[seed % #Plot.Sights + 1].id
		local r = Load.Random.new(seed)
		local someone = somebody({ money = 10 ^ r:NextNumber(0, 8), rides = r:NextInteger(2, 90), won = r:NextInteger(0, 60), spaces = 1, hatching = if seed % 3 == 0 then { { nest = 1, rarity = "Epic", opens = 0, of = 1 } } else {} })
		for _, k in { "explore", "cuddle", "phone", "book" } do
			someone.save.orin[k] = r:NextNumber() < 0.5 or nil
		end
		local gotten = Ideas.best(someone.save, { now = 9, me = 1, income = 50, pad = r:NextNumber(0, 1e5), day = { open = true, opens = 0, cost = 10, beaten = false }, storm = true, friends = 0, invite = true, near = true, sight = sight }, {}, "cross")
		walks += if gotten and gotten.id == "explore" then 1 else 0
		if gotten and ((gotten.id == "explore" and not Ideas.SIGHTS[sight].calm) or BUYS[gotten.id] or gotten.go.play or gotten.go.menu == "Shop" or gotten.go.menu == "Weapons" or gotten.go.menu == "Abilities" or gotten.go.menu == "Style" or gotten.ask) then
			table.insert(wrong, gotten.id)
		end
	end
	check("nobody who's cross is ever offered anything to buy, or a fight, or walked to a shop", #wrong == 0 and walks > 0, walks .. " " .. table.concat(wrong, " "))
	local calm = true
	for _, sight in Plot.Sights do
		local id = Ideas.sight(someone_, sight.at, {}, true)
		calm = calm and id ~= nil and Ideas.SIGHTS[id].calm == true
	end
	check("...wherever they're standing", calm)
	-- And somebody who took it well.
	local calm = somebody({ rides = 8 })
	live(calm, 20, function(t, m)
		m.battle = battle(m, if t < 15 then "Fight" else "Results")
	end)
	calm.battle = nil
	local well = live(calm, 40, function(t, m)
		go(m, HOME + Vector3.new(30 * math.sin(t / 5), 0, 30 * math.cos(t / 5)), 14)
	end, false)
	check("losing one, and walking off quite happily, isn't cross", not well.cross, Body.how.cross)
end
do
	-- Can't read it: swings at nothing, presses the wrong keys, stands and looks. In their fourth battle.
	local me = somebody({ rides = 4, won = 0 })
	local swung, helped = -math.huge, nil
	local seen = live(me, 70, function(t, m, k)
		if k % 34 == 0 then
			swung = Load.clock
			if k % 68 == 0 then
				Body.press(false)
			end
		end
		if t % 9 < 6 then
			m.at += Vector3.new(math.sin(t // 9 * 3.1), 0, math.cos(t // 9 * 3.1)) * 0.6
		else
			m.yaw += 4
		end
		m.battle = battle(m, "Fight", { swung = swung })
		if not helped and Coach.help(1, Body.how.lost >= Body.SURE, 0, 4) == 2 then
			helped = t
		end
	end)
	check("swinging at air with nobody about, and at the wrong keys: lost, inside a quarter of the battle", seen.lost and seen.lost < 23, seen.lost)
	check("...and then they're helped every step of the way, in their fourth battle as in their first", helped ~= nil and Coach.patience(2, "grab", 0, 0, true) < 1 and Coach.patience(2, "grab", 0, 2, true) ~= nil and Coach.patience(2, "grab", 0, 4, true) == nil and Coach.LINGERS > Coach.STAYS, helped)
	row("can't read", seen, string.format("every step of it on the screen again from %.0f s, and for %d s at a time", helped or -1, Coach.LINGERS))
	-- The same battle, somebody who's in the thick of it: back and forth, swinging, and none of that's lost.
	local fighter = somebody({ rides = 4 })
	swung = -math.huge
	local s2 = live(fighter, 70, function(t, m, k)
		swung = if k % 20 == 0 then Load.clock else swung
		m.at = HOME + Vector3.new(math.sin(t * 2) * 7, 0, math.cos(t * 3) * 5)
		m.battle = battle(m, "Fight", { swung = swung, foe = function() return true end })
	end)
	check("...but in the thick of a fight, back and forth is only sense", not s2.lost and not s2.bored, tostring(s2.lost) .. " " .. tostring(s2.bored))
end
check("somebody who does it all before they can be told isn't told, even in their first battle; and an old hand who's lost is only helped when stuck", Coach.help(2, false, Coach.KNACK, 1) == 0 and Coach.help(2, false, Coach.KNACK - 1, 1) == 2 and Coach.help(0, true, 0, 300) == 1 and Coach.help(0, false, 0, 300) == 0)

---------------------------------------------------------------------------------------------------
-- And none of it's cheating
---------------------------------------------------------------------------------------------------
do
	-- It's this screen's guess, and it stays here: no remote knows any of these words.
	local out = {}
	for name in Body.how do
		if Mind.SCREEN[name] then
			table.insert(out, name)
		end
	end
	check("the server's never told how anybody looks", #out == 0, table.concat(out, " "))
end
do
	-- (What it costs, a frame.)
	Body.reset()
	local from = os.clock()
	for k = 1, 20000 do
		Body.step({ now = Load.clock + k / 60, at = Vector3.new(math.sin(k / 50) * 30, 0, k / 20), eye = Vector3.new(math.sin(k / 90), 0, math.cos(k / 90)), rise = 0, busy = false }, 0)
	end
	local each = (os.clock() - from) / 20000 * 1e6
	check("it costs next to nothing", each < 60, string.format("%.1f millionths of a second a frame", each))
end
print("What they're taken for, and what comes of it:")
for _, r in rows do
	print(r)
end
check("ten people", #rows == 10, #rows)
Load.done()
