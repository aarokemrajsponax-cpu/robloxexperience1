-- Not a test: how much it's worth to have a finer pet to let out (Config.Unleash). Battles with stand-ins for people
-- (tests/person.luau), the same ones over again with a different pet, and how often whoever has it goes home with a
-- cocoon.
--   lune run tests/pets.luau duel|arena|bots [battles] [skill] [ranks, like 1,5,10] [seed]
--     duel   two people and one cocoon: theirs against a Common
--     arena  seven people, four cocoons, everybody else with a Common
--     bots   one person and six computer players, as it usually is
--     grind  ...and somebody with a Common, with everybody else's as fine as that
local process = require("@lune/process")
local Load = require("./load")
local Arena = require("./arena")
local Person = require("./person")
local Config = Load.module("src/shared/Config")
local Pets = Load.module("src/shared/Pets")
local Room = Load.module("src/shared/Room")
local how, N, SKILL, SEED = process.args[1] or "bots", tonumber(process.args[2]) or 60, tonumber(process.args[3]) or 0.5, tonumber(process.args[5]) or 0
local ranks = {}
for r in string.gmatch(process.args[4] or "1,10", "%d+") do
	table.insert(ranks, tonumber(r))
end
-- (One of each kind.)
local PET = {}
for _, p in Pets.list do
	local order = Config.Rarities[p.rarity].order
	PET[order] = PET[order] or p.id
end
local first = nil
for _, rank in ranks do
	local wins, n, lets, signs, hit, marked, swats, swatted, drops, outs, held, mercy, theirs = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	for k = 1, N do
		local seed = SEED * 1000 + k
		Room.use(Room.ORDER[seed % #Room.ORDER + 1])
		local people = if how == "duel" then 2 elseif how == "bots" then 1 else 7
		local all = if how == "duel" then 2 else 7
		-- (Whoever has it is somebody else every time: no place is better than another.)
		local own = if people == 1 then 1 else seed % people + 1
		local minds = {}
		for i = 1, people do
			minds[i] = Person.new("f" .. i, SKILL, seed * 11 + i)
		end
		local set = false
		local won, match = Arena.round({ seed = seed, levels = table.create(all, 0), people = people, objects = if how == "duel" then 1 else nil, level = SKILL,
			drive = function(m, bodies, now, left)
				if not set then
					set = true
					for i = 1, all do
						m.pets["f" .. i] = if how == "grind" then (if i == own then "hamster" else PET[rank]) else if i == own then PET[rank] elseif i <= people then "hamster" else m.pets["f" .. i]
					end
				end
				for _, mind in minds do
					mind.drive(m, bodies, now, left)
				end
			end,
			onEvent = function(e)
				local mine = e.who == "f" .. own
				if e.kind == "unleash" then
					lets += if mine then 1 else 0
					theirs += if mine then 0 else 1
				elseif mine and e.kind == "sign" then
					signs += 1
				elseif mine and e.kind == "struck" then
					hit += #e.hits
				elseif mine and e.kind == "swat" then
					swats += 1
					swatted += #e.hits
				end
				drops += if e.kind == "loose" and mine and e.from ~= e.who then 1 else 0
			end })
		for object in match.things do
			wins += if won[object] == "f" .. own then 1 else 0
		end
		n += 1
		outs += match.report.outs["f" .. own]
		held += match.report.held["f" .. own]
	end
	local share = wins / n
	first = first or share
	print(string.format("%s, rank %2d: wins %4.1f%% (%.2f times the first); lets it out %.2f a battle, others %.2f; its own attack %.2f, hitting %.2f each; a paw hits %.2f; knocks %.1f cocoons loose, holds %.0f s, out %.2f", how, rank, share * 100, share / first, lets / n, theirs / n, signs / n, hit / math.max(1, signs), swatted / math.max(1, swats), drops / n, held / n, outs / n))
end
