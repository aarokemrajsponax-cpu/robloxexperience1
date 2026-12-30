-- Not a test: how a person's rounds go against five computer players, and how those carry themselves.
-- lune run tests/first.luau [rounds] [skill] [Garden|Observatory] [their weapon] [an ability, or two with a +]
-- (Below 0.3 they're in one of their first battles. LUCK=1.5 gives them that much of Config.Comeback with it,
-- as in the very first. FIRST=2: which of their battles it is, for what's in it (Server/Rival). IDLE=1: they never touch a thing. OVER=1: they're clumsy, but past those battles. LEVEL: how good the others are. EASE: how easy they go.)
local Load = require("./load")
local Arena = require("./arena")
local Person = require("./person")
local Vector3 = Load.Vector3
local Config = Load.module("src/shared/Config")
local Room = Load.module("src/shared/Room")
local process = require("@lune/process")
local N = tonumber(process.args[1]) or 40
local WEAPONS = { "Bat", "Squeaker", "Slap", "Glove", "Pan" }
local slots = if process.args[5] then string.split(process.args[5], "+") else nil
for _, map in Room.ORDER do
	if process.args[3] and process.args[3] ~= map then
		continue
	end
	Room.use(map)
	for _, skill in { 0.2, 0.5, 0.85 } do
		if process.args[2] and tonumber(process.args[2]) ~= skill then
			continue
		end
		local won, grabbed, held, hits, onMe, outs, most, crowd, heldT, ganged, bots = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
		local chased, robbed, back = 0, 0, 0
		local mobs, beaten, woken = 0, 0, 0
		local still, moving, turns, close, frozen, longest, empty = 0, 0, 0, 0, 0, 0, 0
		for s = 1, N do
			local p = Person.new("f1", skill, s)
			p.guided = process.env.FIRST == "1"
			local weapons = { process.args[4] or "Bat" }
			local all_ = if skill < 0.3 and not process.env.OVER then 6 else 7
			for k = 2, all_ do
				weapons[k] = WEAPONS[(s * 3 + k * 7) % 5 + 1]
			end
			local last = {}
			local wins, match = Arena.round({
				seed = s, levels = if skill < 0.3 and not process.env.OVER then { 0, 0, 0, 0, 0, 0 } else { 0, 0, 0, 0, 0, 0, 0 }, people = 1, fresh = skill < 0.3 and not process.env.OVER, comeback = tonumber(process.env.LUCK or ""), objects = math.floor(Config.Round.least * Config.Round.cocoonsPerFighter + 0.5), level = tonumber(process.env.LEVEL or ""), ease = tonumber(process.env.EASE or ""), first = tonumber(process.env.FIRST or ""), surprise = if process.env.FIRST == "2" then "Moth" else nil, weapons = weapons, slots = { slots }, drive = if process.env.IDLE then nil else p.drive,
				onEvent = function(e)
					if e.kind == "hurt" and e.target == "f1" and not e.object then
						empty += 1
					end
					mobs += if e.kind == "gang" then 1 else 0
					beaten += if e.kind == "gangBeat" then 1 else 0
					woken += if e.kind == "hunt" and e.power == "idle" then 1 else 0
				end,
				watch = function(m, all, now)
					for k = 2, all_ do
						local b = all[k]
						local l = last[b.id] or { at = b.at, for_ = 0 }
						last[b.id] = l
						if m.contest.fighters[b.id].outUntil or b.held or b.landAt then
							l.way, l.for_ = nil, 0
							continue
						end
						-- (Which way it means to walk: turning right round, twice in under a second, is dithering.)
						local gap = if b.to then Vector3.new(b.to.X - b.at.X, 0, b.to.Z - b.at.Z) else nil
						if gap and gap.Magnitude > 1 then
							if l.way and gap.Unit:Dot(l.way) < -0.5 then
								turns += if l.turnAt and now - l.turnAt < 0.9 then 1 else 0
								l.turnAt = now
							end
							l.way = gap.Unit
						end
						if (b.at - l.at).Magnitude > 0.2 then
							moving += 1
							l.for_ = 0
						else
							still += 1
							l.for_ += 0.05
							longest = math.max(longest, l.for_)
							frozen += if l.for_ > 4 then 0.05 else 0
						end
						for j = k + 1, all_ do
							close += if (all[j].at - b.at).Magnitude < 2 then 0.05 else 0
						end
						l.at = b.at
					end
				end,
			})
			for id in match.things do
				if wins[id] == "f1" then
					won += 1
				elseif wins[id] then
					bots += 1
				end
			end
			local d = match.report.did.f1
			grabbed += d.grabs
			hits += d.hits
			held += match.report.held.f1
			onMe += match.report.hitsOn.f1
			outs += match.report.outs.f1
			most = math.max(most, p.crowdMost)
			crowd += p.crowd
			heldT += p.held
			ganged += p.ganged
			local rival = match.rivals.f1
			if rival then
				chased += rival.chased
				robbed += if rival.robbed then 1 else 0
				back += if rival.regained then 1 else 0
			end
		end
		print(string.format("%-12s skill %.2f: wins %d%% (a bot %d%%); grabs %.1f, holds %.0f s, lands %.1f, takes %.1f (%.1f with empty hands), out %.2f", map, skill, won / N * 100, bots / N / (if skill < 0.3 and not process.env.OVER then 5 else 6) * 100, grabbed / N, held / N, hits / N, onMe / N, empty / N, outs / N))
		if woken > 0 then
			print(string.format("    come for because they were standing about: %.1f times a round", woken / N))
		end
		if mobs > 0 then
			print(string.format("    ganged up on in %d%% of them, and beat the gang in %d%% of those; robbed %d%%, got it back %d%% of those", mobs / N * 100, beaten / mobs * 100, robbed / N * 100, back / math.max(1, robbed) * 100))
		end
		if process.env.FIRST == "1" then
			print(string.format("    the first battle's story: %.1f sent after them, robbed %d%%, got it back %d%% of those", chased / N, robbed / N * 100, back / math.max(1, robbed) * 100))
		end
		print(string.format("    after them while they hold: %.1f, %d at most, 3 or more %d%% of the time. The bots: %.1f about-turns, standing %d%% (over 4 s at a time: %.0f s a round, longest %.0f), inside each other %.1f s", crowd / math.max(1, heldT), most, ganged / math.max(1, heldT) * 100, turns / N, still / (still + moving) * 100, frozen / N, longest, close / N))
	end
end
