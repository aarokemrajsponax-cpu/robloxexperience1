-- Not a test: how people of every sort get on against computer players of every sort, and where Skill
-- takes each of them. lune run tests/fair.luau grid|climb [rounds] [skill] [level]
local Load = require("./load")
local Arena = require("./arena")
local Person = require("./person")
local Room = Load.module("src/shared/Room")
local Skill = Load.module("src/shared/Skill")
local Mind = Load.module("src/shared/Mind")
local First = Load.module("src/shared/First")
local Config = Load.module("src/shared/Config")
local process = require("@lune/process")
local how, N, SKILL, LEVEL = process.args[1] or "climb", tonumber(process.args[2]) or 30, tonumber(process.args[3]), tonumber(process.args[4])
-- (To try other rounds: FIGHTERS and OBJECTS in the environment.)
local FIGHTERS = tonumber(process.env.FIGHTERS) or Config.Round.least
local WEAPONS = { "Bat", "Squeaker", "Slap", "Pillow", "Slap" } -- (what they bring against somebody with the first one)

local Fair = {}
-- One round: the person first, the rest computer players. What they did, how it scored, and whether it was close.
-- (STYLE in the environment: how they play, as in tests/person.luau.)
function Fair.round(seed, skill, level, fresh, levels, ease, battle)
	Room.use(Room.ORDER[seed % #Room.ORDER + 1])
	local p = Person.new("f1", skill, seed, process.env.STYLE)
	local weapons = { "Bat" }
	for k = 2, FIGHTERS do
		weapons[k] = WEAPONS[(seed * 3 + k * 7) % 5 + 1]
	end
	local out, last = {}, 0
	local won, match = Arena.round({ seed = seed, levels = levels or table.create(FIGHTERS, 0), people = 1, objects = tonumber(process.env.OBJECTS), fresh = fresh, ease = ease, weapons = weapons, drive = p.drive, level = level, first = battle,
		watch = function(m, _, now)
			out.busy = (out.busy or 0) + (if (m.contest.fighters.f1.holding and now - m.contest.fighters.f1.hurtAt < 6) or not m.contest.fighters.f1.holding then 0.05 else 0)
			last = now
		end })
	local d = match.report.did.f1
	local mine = 0
	for id in match.things do
		mine += if won[id] == "f1" then 1 else 0
	end
	local did = { won = mine, held = match.report.held.f1, swings = d.swings, hits = d.hits, took = match.report.hitsOn.f1, outs = match.report.outs.f1, grabs = d.grabs }
	out.did, out.score = did, Skill.score(did)
	return out
end

if how == "grid" then
	for _, skill in { 0.1, 0.3, 0.5, 0.7, 0.85, 1 } do
		if SKILL and SKILL ~= skill then
			continue
		end
		for _, level in { 0, 0.25, 0.5, 0.75, 1 } do
			if LEVEL and LEVEL ~= level then
				continue
			end
			local won, score, held, took, outs, hits, swings, busy = 0, 0, 0, 0, 0, 0, 0, 0
			for s = 1, N do
				local r = Fair.round(s, skill, level)
				won += r.did.won
				score += r.score or 0
				held += r.did.held
				took += r.did.took
				outs += r.did.outs
				hits += r.did.hits
				swings += r.did.swings
				busy += r.busy
			end
			print(string.format("skill %.2f, bots %.2f: wins %3d%%, score %.2f, holds %2.0f s, lands %4.1f of %4.1f, takes %4.1f, out %.2f, busy %2.0f s", skill, level, won / N * 100, score / N, held / N, hits / N, swings / N, took / N, outs / N, busy / N))
		end
	end
elseif how == "sweep" then
	-- (Each round by itself, bots from hopeless to very good and back: for working out what a curve would do.)
	local from = tonumber(process.args[5]) or 0
	for s = 1, N do
		local level = ((s * 0.618034 + from * 0.37) % 1) * 0.75
		local r = Fair.round(from * 1000 + s, SKILL, level, false, nil, 0, 10)
		print(string.format("%.2f %.3f %d %.3f %.3f", SKILL, level, if r.did.won > 0 then 1 else 0, r.score or -1, if r.did.outs > 0 then 1 else 0))
	end
elseif how == "climb" then
	local from = tonumber(process.args[5]) or 0
	for _, skill in { 0.1, 0.3, 0.5, 0.7, 0.85, 1 } do
		if SKILL and SKILL ~= skill then
			continue
		end
		local people = LEVEL or 4
		local wins, sum = {}, {}
		for who = 1, people do
			local level, mind = Config.Skill.start, Mind.new()
			for n = 1, N do
				-- (What somebody ordinary has by their nth battle: some training, some pets.)
				local save = { rides = n, levels = { speed = n * 0.7 }, found = table.create(math.ceil(n * 0.4), 1), skill = level, mind = mind }
				local meets = Skill.of(save)
				local r = Fair.round((from + who) * 1000 + n, skill, meets, n <= Config.Economy.learning, nil, First.ease(save), n)
				Mind.see(mind, if r.did.won > 0 then "won" else "lost")
				wins[n] = (wins[n] or 0) + r.did.won
				level = if r.score then Skill.after(level, r.score, 1, false, Skill.far(save)) else level
				sum[n] = (sum[n] or 0) + meets
			end
		end
		local function part(list, from, to)
			local t = 0
			for k = from, to do
				t += list[k]
			end
			return t / (to - from + 1) / people
		end
		print(string.format("skill %.2f: wins %d%% of the first 5, %d%% of the next 10, %d%% after; bots at %.2f after 5, %.2f after 15, %.2f at the end", skill, part(wins, 1, 5) * 100, part(wins, 6, math.min(15, N)) * 100, part(wins, math.min(16, N), N) * 100, sum[5] / people, sum[math.min(15, N)] / people, sum[N] / people))
	end
end
return Fair
