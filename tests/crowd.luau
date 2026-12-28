-- Not a test: a crowd. Servers of one to six people of every sort (Person) play twenty rounds each with the
-- real match, getting better, trained and armed as they go; some have bought things for Robux. One line
-- of JSON for every person-round, to a file. lune run tests/crowd.luau <seed> <servers> adapt|fixed <file>
local Load = require("./load")
local Arena = require("./arena")
local Person = require("./person")
local Room = Load.module("src/shared/Room")
local Skill = Load.module("src/shared/Skill")
local Surprise = Load.module("src/shared/Surprise")
local Config = Load.module("src/shared/Config")
local process, fs, serde = require("@lune/process"), require("@lune/fs"), require("@lune/serde")
local seed, servers, how, file = tonumber(process.args[1]), tonumber(process.args[2]), process.args[3], process.args[4]
local ROUNDS = tonumber(process.args[5]) or 20
if process.args[6] then -- (another nudge than the usual)
	Config.Bots.lonely = { tonumber(process.args[6]), 200 }
end
local random = Load.Random.new(seed * 977)
local chance = Load.Random.new(seed * 977 + 1) -- (its own, so the people are the same with or without surprises)
local WEAPONS = { "Bat", "Squeaker", "Pillow", "Slap", "Trout", "Glove", "Lolly", "Pan" }
local FREE = { "Dash", "Repel", "Magnet", "Hop", "Wind", "Hook", "Shield", "Trap", "Decoy", "Swap" }
local GROUPS = { 1, 1, 1, 1, 2, 2, 3, 4, 6 }
local lines = {}
for s = 1, servers do
	local size = GROUPS[(s - 1) % #GROUPS + 1]
	local people = {}
	for k = 1, size do
		-- (Most are middling or worse; a few are very good.)
		local base = math.clamp((random:NextNumber() + random:NextNumber() + random:NextNumber()) / 3 * 1.1 - 0.1, 0.05, 0.95)
		people[k] = { id = seed * 1000 + s * 10 + k, base = base, learns = random:NextNumber(0.002, 0.015), level = Config.Skill.start, slump = 0, ever = false,
			paid = random:NextNumber() < 0.08 and random:NextInteger(1, 3) or 0 }
	end
	for n = 1, ROUNDS do
		local levels, weapons, slots, marks, drivers = {}, {}, {}, {}, {}
		local train, brought, mean = math.min(100, math.floor(n * 1.5)), if n > 14 then 3 elseif n > 6 then 1 else 0, 0
		local total = if size >= Config.Round.enough then size else math.max(if n <= 3 then Config.Round.gentle else Config.Round.least, size)
		for k = 1, size do
			local p = people[k]
			p.skill = math.min(1, p.base + p.learns * n)
			mean += p.level / size
			marks[k] = if how == "adapt" then p.level else nil
			levels[k], weapons[k], slots[k] = train, if n > 5 then WEAPONS[random:NextInteger(1, #WEAPONS)] else "Bat", {}
			for b = 1, brought do
				slots[k][b] = FREE[random:NextInteger(1, #FREE)]
			end
			if p.paid == 1 then
				weapons[k] = "Moon"
			elseif p.paid == 2 then
				weapons[k] = "Storm"
			elseif p.paid == 3 then
				slots[k] = { "Freeze", "Guard" }
			end
			drivers[k] = Person.new("f" .. k, p.skill, seed * 100000 + s * 1000 + n * 10 + k)
		end
		for k = size + 1, total do
			levels[k], weapons[k], slots[k] = train, WEAPONS[random:NextInteger(1, #WEAPONS)], {}
			marks[k] = if how == "adapt" then mean else 0.5
			for b = 1, brought do
				slots[k][b] = FREE[random:NextInteger(1, #FREE)]
			end
		end
		Room.use(Room.ORDER[n % #Room.ORDER + 1])
		local begun = false
		local runs, dull, quiet = {}, {}, {}
		-- (As often as in the game, and never in anybody's first rounds.)
		local could = Surprise.for_(Room.map)
		local surprise = if n > 3 and chance:NextNumber() * 100 < Config.Surprise.chance then could[chance:NextInteger(1, #could)] else nil
		local won, match = Arena.round({ seed = seed * 10000 + s * 100 + n, levels = levels, weapons = weapons, slots = slots, people = size, level = marks, surprise = surprise,
			drive = function(m, bodies, now, left)
				if not begun then
					begun = true
					for k = 1, size do
						m.contest.fighters["f" .. k].fresh = n <= 3
						-- (As Bases.comeback has it.)
						local W, p = Config.Comeback, people[k]
						local from = if p.ever then W.from else 1
						m.contest.fighters["f" .. k].comeback = if p.slump >= from then math.min(W.most, W.first + (p.slump - from) * W.more) else 0
						if how ~= "adapt" then
							m.contest.fighters["f" .. k].skill = nil
						end
					end
				end
				for k = 1, size do
					drivers[k].drive(m, bodies, now, left)
					-- (Quiet: holding one with nobody within thirty studs, so nothing to do.)
					local f = m.contest.fighters["f" .. k]
					if f.holding then
						local near = math.huge
						for j, b in bodies do
							if j ~= k and not m.contest.fighters["f" .. j].holding then
								near = math.min(near, (b.at - bodies[k].at).Magnitude)
							end
						end
						quiet[k] = (quiet[k] or 0) + (if near > 30 then 0.1 else 0)
						-- (A run of it longer than eight seconds is dull.)
						runs[k] = if near > 30 then (runs[k] or 0) + 0.1 else 0
						dull[k] = (dull[k] or 0) + (if runs[k] > 8 then 0.1 else 0)
					end
				end
			end })
		for k = 1, size do
			local p, id = people[k], "f" .. k
			local d = match.report.did[id]
			local mine, saved = 0, false
			for object, who in won do
				if who == id then
					mine += 1
					saved = match.report.atTen[object] ~= id
				end
			end
			local lostLate = false
			for object, who in match.report.atTen do
				lostLate = lostLate or (who == id and won[object] ~= id)
			end
			local did = { won = mine, held = match.report.held[id], swings = d.swings, hits = d.hits, took = match.report.hitsOn[id], outs = match.report.outs[id], grabs = d.grabs }
			local score = Skill.score(did)
			table.insert(lines, serde.encode("json", { who = p.id, n = n, size = size, skill = p.skill, base = p.base, paid = p.paid, level = if how == "adapt" then p.level else 0.5, won = mine, held = did.held, swings = did.swings, hits = did.hits, took = did.took, outs = did.outs, quiet = quiet[k] or 0, dull = dull[k] or 0, late = saved, lostLate = lostLate, kos = d.outs }))
			p.slump, p.ever = if mine > 0 then 0 else p.slump + 1, p.ever or mine > 0
			if score and size < total then
				p.level = Skill.after(p.level, score, (total - size) / (total - 1))
			end
		end
	end
end
fs.writeFile(file, table.concat(lines, "\n") .. "\n")
print(#lines .. " person-rounds")
