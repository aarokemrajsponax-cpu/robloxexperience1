-- Not a test: how alive a battle is. Stand-ins for people of different sorts (tests/person.luau) play their first
-- battles one after another against the real match, eased and helped the way the game does it, and this adds up what
-- it was like: how many ended with a cocoon, how often cocoons changed hands, how soon there was a fight, and how long
-- anybody went with nothing happening to them.
--   lune run tests/pulse.luau [people] [battles] [skill] [seed]
local process = require("@lune/process")
local Load = require("./load")
local Arena = require("./arena")
local Person = require("./person")
local Config = Load.module("src/shared/Config")
local First = Load.module("src/shared/First")
local Mind = Load.module("src/shared/Mind")
local Room = Load.module("src/shared/Room")
local Skill = Load.module("src/shared/Skill")
local PEOPLE, BATTLES, ONLY, SEED = tonumber(process.args[1]) or 12, tonumber(process.args[2]) or 8, tonumber(process.args[3]), tonumber(process.args[4]) or 0
local WEAPONS = { "Bat", "Squeaker", "Slap", "Pillow", "Slap" }
local E, W = Config.Economy, Config.Comeback
-- (What counts as something happening to somebody, whichever side of it they're on.)
local TOUCHES = { hurt = true, safe = true, grabbed = true, loose = true, out = true, back = true, hunt = true, gang = true, gangBeat = true, stomp = true, unleash = true, swipe = true, blown = true }

for _, skill in { 0.1, 0.25, 0.5, 0.8 } do
	if ONLY and ONLY ~= skill then
		continue
	end
	local n, won, first, passes, steals, quiet, dull, clash, kos, run, worst, late, fills, stomps, theirs, filledAt, close = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, {}, 0
	local giantAt = {}
	for who = 1, PEOPLE do
		local level, mind, slump, ever, dry = Config.Skill.start, Mind.new(), 0, 0, 0
		for battle = 1, BATTLES do
			local seed = (SEED + who) * 1000 + battle
			Room.use(Room.ORDER[seed % #Room.ORDER + 1])
			local save = { rides = battle, won = ever, levels = { speed = battle * 0.7 }, found = table.create(math.ceil(battle * 0.4), 1), skill = level, mind = mind }
			local learning = First.learning(save)
			-- (One fewer to fight while they're learning, and as many to go for: RoundService.sizes.)
			local all = if learning then Config.Round.gentle else Config.Round.least
			local weapons = { "Bat" }
			for k = 2, all do
				weapons[k] = WEAPONS[(seed * 3 + k * 7) % 5 + 1]
			end
			local from = if ever == 0 then 1 else W.from
			local p = Person.new("f1", skill, seed)
			p.guided = battle == 1
			local last, start, hit = nil, nil, nil
			local now_ = 0
			local wins, match = Arena.round({
				seed = seed, levels = table.create(all, 0), people = 1, objects = math.floor(Config.Round.least * Config.Round.cocoonsPerFighter + 0.5), fresh = learning, ease = First.ease(save), weapons = weapons,
				comeback = if slump >= from then math.min(W.most, W.first + (slump - from) * W.more) else nil,
				drive = p.drive, level = Skill.of(save), first = battle, surprise = if battle == 2 then "Moth" else nil,
				onEvent = function(e)
					if TOUCHES[e.kind] and (e.who == "f1" or e.target == "f1" or e.from == "f1") then
						if last then
							local gap = now_ - last
							quiet = math.max(quiet, 0)
							dull += if gap > 8 then gap - 8 else 0
							worst = math.max(worst, gap)
						end
						last = now_
					end
					if e.kind == "hurt" and not hit then
						hit = now_
					end
					passes += if e.kind == "grabbed" and e.from then 1 else 0
					kos += if e.kind == "out" then 1 else 0
					fills += if e.kind == "charged" and e.who == "f1" then 1 else 0
					if e.kind == "charged" and e.who == "f1" and not filledAt[battle * 1000 + who] then
						filledAt[battle * 1000 + who] = now_ - (start or now_)
					end
					stomps += if e.kind == "unleash" and e.who == "f1" then 1 else 0
					theirs += if e.kind == "unleash" and e.who ~= "f1" then 1 else 0
					if e.kind == "unleash" and not giantAt[battle * 1000 + who] then
						giantAt[battle * 1000 + who] = now_ - (start or now_)
					end
				end,
				watch = function(m, bodies, now)
					start = start or now
					last = last or now
					now_ = now
					if m.contest.open and Config.Round.fightTime - (now - start) <= 10 then
						local here = bodies[1].at
						for k = 2, #bodies do
							close += if (bodies[k].at - here).Magnitude < 30 then 0.05 / 10 else 0
						end
					end
				end,
			})
			dull += math.max(0, now_ - (last or now_) - 8)
			local mine = 0
			for id in match.things do
				mine += if wins[id] == "f1" then 1 else 0
			end
			n += 1
			won += mine
			first += if battle == 1 then mine else 0
			steals += match.report.did.f1.snatched
			clash += if hit then hit - start else Config.Round.fightTime
			dry = if mine > 0 then 0 else dry + 1
			run = math.max(run, dry)
			slump = if mine > 0 then 0 else slump + 1
			ever += mine
			for object, steal in match.steals do
				late += if wins[object] == steal.who then 1 else 0
			end
			local d = match.report.did.f1
			local did = { won = mine, held = match.report.held.f1, swings = d.swings, hits = d.hits, took = match.report.hitsOn.f1, outs = match.report.outs.f1, grabs = d.grabs }
			Mind.see(mind, if mine > 0 then "won" else "lost")
			local score = Skill.score(did)
			level = if score then Skill.after(level, score, 1, false, Skill.far(save)) else level
		end
	end
	local minutes = n * Config.Round.fightTime / 60
	local at, filled, giant, giants = 0, 0, 0, 0
	for _, t in giantAt do
		giant += t
		giants += 1
	end
	for _, t in filledAt do
		at += t
		filled += 1
	end
	print(string.format("skill %.2f: a cocoon in %d%% (the very first battle %d%%), %d dry in a row at worst; cocoons change hands %.1f a minute, they steal %.1f a battle, %.1f knocked out; first blow %.1f s; dull %.1f s a battle, longest %.0f s; %.2f steals in the last 3 s; %.1f others near them in the last ten", skill, won / n * 100, first / PEOPLE * 100, run, passes / minutes, steals / n, kos / n, clash / n, dull / n, worst, late / n, close / n))
	if filled > 0 then
		print(string.format("            their meter fills %.1f times a battle, first at %.0f s (in %d%% of battles); they unleash %.1f, the others %.1f; the first giant at %.0f s (in %d%%)", fills / n, at / filled, filled / n * 100, stomps / n, theirs / n, giant / math.max(1, giants), giants / n * 100))
	end
end
