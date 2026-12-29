-- Not a test: people against people. Rounds with no computer players in them (or few), and somebody
-- different in every body: how good they are, how they play, what they hit with and how trained they are.
-- For finding out who always wins, who never does, and who can spoil it for the rest.
--   lune run tests/versus.luau skill|style|weapon|against|levels|grief|friends|away|first [rounds] [seed]
-- The people are stand-ins (tests/person.luau). What happens to them is measured; whether they'd mind isn't.
local process = require("@lune/process")
local Load = require("./load")
local Arena = require("./arena")
local Person = require("./person")
local Room = Load.module("src/shared/Room")
local Config = Load.module("src/shared/Config")
local how, N, SEED = process.args[1] or "skill", tonumber(process.args[2]) or 40, tonumber(process.args[3]) or 0

-- `who`: { name, skill, style, mark (its place in the list), weapon, level (trained), slots }. They
-- change places from round to round. What each did, added up under its name. `bots`: how many computer players.
local sums, order = {}, {}
local function play(seed, who, bots)
	Room.use(Room.ORDER[seed % #Room.ORDER + 1])
	local n = #who
	local place, levels, weapons, slots, minds = {}, {}, {}, {}, {}
	for k in who do
		place[k] = (k + seed) % n + 1
	end
	for k, w in who do
		local at = place[k]
		levels[at], weapons[at], slots[at] = w.level or 0, w.weapon or "Bat", w.slots or false
		minds[at] = Person.new("f" .. at, w.skill or 0.5, seed * 11 + k, w.style, if w.mark then "f" .. place[w.mark] else nil)
	end
	for k = n + 1, n + (bots or 0) do
		levels[k], weapons[k], slots[k] = 0, "Bat", false
	end
	local own = {}
	for k, s in slots do
		own[k] = if s then s else nil
	end
	local by, outBy, wait, longest = {}, {}, {}, {}
	local won, match = Arena.round({ seed = seed, levels = levels, people = n, weapons = weapons, slots = own, level = 0.5,
		drive = function(match, bodies, now, left)
			for _, m in minds do
				m.drive(match, bodies, now, left)
			end
			for id, f in match.contest.fighters do
				-- (Out of it, lying there: how long at a stretch they've had nothing to press.)
				wait[id] = if f.outUntil then (wait[id] or 0) + 0.1 else 0
				longest[id] = math.max(longest[id] or 0, wait[id])
			end
		end,
		onEvent = function(e)
			if e.kind == "out" and e.who and e.target then
				outBy[e.target] = outBy[e.target] or {}
				outBy[e.target][e.who] = (outBy[e.target][e.who] or 0) + 1
			end
		end })
	for k, w in who do
		local id = "f" .. place[k]
		local s = sums[w.name]
		if not s then
			s = { rounds = 0, won = 0, held = 0, hits = 0, swings = 0, took = 0, outs = 0, grabs = 0, same = 0, empty = 0, most = 0 }
			sums[w.name] = s
			table.insert(order, w.name)
		end
		local d = match.report.did[id]
		s.rounds += 1
		for object in match.things do
			s.won += if won[object] == id then 1 else 0
		end
		s.held += match.report.held[id]
		s.hits += d.hits
		s.swings += d.swings
		s.took += match.report.hitsOn[id]
		s.outs += match.report.outs[id]
		s.grabs += d.grabs
		s.empty += if d.grabs == 0 and w.style ~= "away" and w.style ~= "griefer" then 1 else 0
		local same = 0
		for _, times in outBy[id] or {} do
			same = math.max(same, times)
		end
		s.same += same
		s.most = math.max(s.most, same)
	end
	return match
end
local function tell(title)
	print("\n" .. title)
	print("who                    wins   holds  grabs  never got one  lands  of    takes  out   by one person (most)")
	for _, name in order do
		local s = sums[name]
		local n = s.rounds
		print(string.format("%-22s %3.0f%%  %4.0f s  %4.1f   %8.0f%%     %5.1f  %4.1f  %5.1f  %4.2f  %4.2f (%d)", name, s.won / n * 100, s.held / n, s.grabs / n, s.empty / n * 100, s.hits / n, s.swings / n, s.took / n, s.outs / n, s.same / n, s.most))
	end
	table.clear(sums)
	table.clear(order)
end

if how == "skill" then
	-- One of everybody, from a first go to as good as it gets, all with the same bat.
	for s = 1, N do
		local who = {}
		for _, k in { 0.1, 0.25, 0.4, 0.5, 0.6, 0.75, 0.9, 1 } do
			table.insert(who, { name = string.format("skill %.2f", k), skill = k })
		end
		play(SEED + s, who)
	end
	tell("Eight people, all sorts, the same bat (8 fighters, " .. math.floor(8 * Config.Round.cocoonsPerFighter + 0.5) .. " cocoons)")
elseif how == "style" then
	for s = 1, N do
		local who = { { name = "just plays" }, { name = "runner", style = "runner" }, { name = "brawler", style = "brawler" }, { name = "vulture", style = "vulture" }, { name = "camper", style = "camper" }, { name = "masher", style = "masher" }, { name = "just plays 2" }, { name = "just plays 3" } }
		for _, w in who do
			w.skill = 0.6
		end
		play(SEED + s, who)
	end
	tell("Eight ways to play, all as good as each other")
elseif how == "weapon" then
	local list = if process.args[4] then { "Bat", "Squeaker", "Pillow", "Slap", "Trout", "Glove", "Lolly", "Anchor" } else { "Bat", "Trout", "Glove", "Pan", "Wand", "Scepter", "Moon", "Storm" }
	for s = 1, N do
		local who = {}
		for _, w in list do
			table.insert(who, { name = w .. (if Config.Weapons[w].premium then " (Robux)" else ""), weapon = w, skill = 0.6 })
		end
		play(SEED + s, who)
	end
	tell("Eight weapons, in the hands of eight people as good as each other")
elseif how == "against" then
	-- Four with the first bat, four with something else (the fourth argument): much the surest way to tell.
	for s = 1, N do
		local who = {}
		for k = 1, 8 do
			table.insert(who, { name = if k % 2 == 0 then "Bat" else process.args[4], weapon = if k % 2 == 0 then "Bat" else process.args[4], skill = 0.6 })
		end
		play(SEED + s, who)
	end
	tell("The first bat against one other weapon")
elseif how == "levels" then
	for s = 1, N do
		local who = {}
		for _, l in { 0, 0, 5, 15, 30, 50, 75, 100 } do
			table.insert(who, { name = "trained to " .. l, level = l, skill = 0.6 })
		end
		play(SEED + s, who)
	end
	tell("Trained and untrained, as good as each other")
elseif how == "grief" then
	for s = 1, N do
		play(SEED + s, { { name = "picked on", skill = 0.4 }, { name = "griefer", skill = 0.8, style = "griefer", mark = 1 }, { name = "others", skill = 0.5 }, { name = "others", skill = 0.5 }, { name = "others", skill = 0.5 }, { name = "others", skill = 0.5 } })
	end
	tell("Somebody good who only wants to spoil it for one person")
elseif how == "friends" then
	for s = 1, N do
		play(SEED + s, { { name = "friends", skill = 0.5, style = "friend", mark = 2 }, { name = "friends", skill = 0.5, style = "friend", mark = 1 }, { name = "on their own", skill = 0.5 }, { name = "on their own", skill = 0.5 }, { name = "on their own", skill = 0.5 }, { name = "on their own", skill = 0.5 } })
	end
	tell("Two friends who play together, against four who don't")
elseif how == "away" then
	for s = 1, N do
		play(SEED + s, { { name = "plays", skill = 0.4 }, { name = "plays", skill = 0.6 }, { name = "away", style = "away" }, { name = "away", style = "away" }, { name = "away", style = "away" }, { name = "away", style = "away" } })
	end
	tell("Four of the six have put their phones down")
elseif how == "first" then
	-- Somebody's very first round, on a server where everybody else has been at it for weeks.
	for s = 1, N do
		local who = { { name = "very first round", skill = 0.15 } }
		for _ = 1, 7 do
			table.insert(who, { name = "old hands", skill = 0.8, level = 40, weapon = "Lolly", slots = { "Dash", "Repel" } })
		end
		play(SEED + s, who)
	end
	tell("A first round among seven old hands")
end
