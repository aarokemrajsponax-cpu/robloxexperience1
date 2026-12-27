-- Not a test: prints how rounds go, for tuning. lune run tests/tune.luau [rounds]
local Arena = require("./arena")
local Room = require("./load").module("src/shared/Room")
local process = require("@lune/process")
local N = tonumber(process.args[1]) or 60
local cases = {
	{ "six, all level 0", { 0, 0, 0, 0, 0, 0 } },
	{ "eight, all level 0", { 0, 0, 0, 0, 0, 0, 0, 0 } },
	{ "one new, seven maxed", { 0, 100, 100, 100, 100, 100, 100, 100 } },
	{ "one maxed, seven new", { 100, 0, 0, 0, 0, 0, 0, 0 } },
	{ "one new, seven half", { 0, 25, 25, 25, 25, 25, 25, 25 } },
	{ "a weapon each", { 0, 0, 0, 0, 0 }, nil, { "Bat", "Squeaker", "Slap", "Glove", "Pan" } },
	{ "all with two abilities", { 0, 0, 0, 0, 0, 0 }, nil, nil, { { "Dash", "Shield" }, { "Repel", "Grip" }, { "Magnet", "Wind" }, { "Decoy", "Dash" }, { "Helper", "Shield" }, { "Grip", "Decoy" } } },
	{ "two abilities, five none", { 0, 0, 0, 0, 0, 0 }, nil, nil, { { "Shield", "Grip" } } },
	{ "an ability each", { 0, 0, 0, 0, 0, 0, 0, 0 }, nil, nil, { { "Dash" }, { "Repel" }, { "Magnet" }, { "Wind" }, { "Shield" }, { "Decoy" }, { "Grip" }, { "Helper" } } },
	{ "one waits for last 15 s", { 0, 0, 0, 0, 0, 0 }, 15 },
	-- What's sold for Robux, in one fighter's hands: `one` is what they have, and everyone takes turns at it
	-- (some computer players win more than others whatever they hold).
	{ "nobody has anything", { 0, 0, 0, 0, 0, 0 }, one = {} },
	{ "one Moonblade", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Moon" } },
	{ "one Storm Hammer", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Storm" } },
	{ "one Pan", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Pan" } },
	{ "one Freeze and Guard", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Freeze", "Guard" } } },
	{ "one Freeze", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Freeze" } } },
	{ "one Guard", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Guard" } } },
	{ "one Glitch", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Glitch" } } },
	{ "one Shield and Grip", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Shield", "Grip" } } },
	{ "Storm, Freeze and Guard", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Storm", slots = { "Freeze", "Guard" } } },
	{ "a mix, one Moonblade", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Moon" }, mix = true },
	{ "a mix, one Storm Hammer", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Storm" }, mix = true },
	{ "a mix, one Bat", { 0, 0, 0, 0, 0, 0 }, one = {}, mix = true },
	{ "a mix, one Pan", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Pan" }, mix = true },
	{ "a mix, one Slap", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Slap" }, mix = true },
	{ "a mix, one Glove", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Glove" }, mix = true },
	{ "a mix, one Squeaker", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Squeaker" }, mix = true },
	{ "a mix, one Pillow", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Pillow" }, mix = true },
	{ "a mix, one Trout", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Trout" }, mix = true },
	{ "a mix, one Lolly", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Lolly" }, mix = true },
	{ "a mix, one Anchor", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Anchor" }, mix = true },
	{ "a mix, one Wand", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Wand" }, mix = true },
	{ "a mix, one Scepter", { 0, 0, 0, 0, 0, 0 }, one = { weapon = "Scepter" }, mix = true },
	{ "one Hop", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Hop" } } },
	{ "one Hook", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Hook" } } },
	{ "one Trap", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Trap" } } },
	{ "one Swap", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Swap" } } },
	{ "one Comet", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Comet" } } },
	{ "one Repel", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Repel" } } },
	{ "one Decoy", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Decoy" } } },
	{ "four each, one four", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Comet", "Swap", "Trap", "Hook" } }, both = true },
	-- (And against rivals who've two abilities each already, bought with the game's own money.)
	{ "two each, one plain", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Shield", "Grip" } }, both = true },
	{ "two each, one Freeze Guard", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Freeze", "Guard" } }, both = true },
	{ "two each, one Glitch Shield", { 0, 0, 0, 0, 0, 0 }, one = { slots = { "Glitch", "Shield" } }, both = true },
}
local PAIRS = { { "Dash", "Shield" }, { "Repel", "Grip" }, { "Magnet", "Wind" }, { "Decoy", "Dash" }, { "Helper", "Shield" }, { "Grip", "Decoy" } }
local MIX = { "Bat", "Squeaker", "Pillow", "Slap", "Trout", "Glove", "Lolly", "Pan", "Anchor", "Wand", "Scepter" }
local which = tonumber(process.args[2])
for c, case in cases do
	if not which or which == c then
		local wins, same, total, grabs, nobody, worst, stuck, hitsMin, hitsMax = {}, 0, 0, 0, 0, 0, 0, 0, 0
		local held, outs = 0, 0
		local mine, hits, took = 0, 0, 0
		local freed, gained, lost = 0, 0, 0 -- cocoons they knocked loose; picked up; had knocked out of their hands
		for s = 1, N do
			local weapons, slots = case[4], case[5]
			local who = (s - 1) % 6 + 1
			if case.one then
				weapons, slots = {}, {}
				for k = 1, 6 do
					weapons[k] = if k == who then case.one.weapon or "Bat" elseif case.mix then MIX[(s * 3 + k * 2) % #MIX + 1] else "Bat"
					slots[k] = if k == who and case.one.slots then case.one.slots elseif case.both then PAIRS[(s + k) % #PAIRS + 1] else {}
				end
			end
			Room.use(Room.ORDER[s % #Room.ORDER + 1])
			local won, match, bodies, slow = Arena.round({ seed = s, levels = case[2], waits = case[3], weapons = weapons, slots = slots, onEvent = case.one and function(e)
				local f = "f" .. who
				freed += if e.kind == "loose" and e.who == f then 1 else 0
				gained += if e.kind == "grabbed" and e.who == f then 1 else 0
				lost += if e.kind == "loose" and e.from == f then 1 else 0
			end or nil })
			if case.one then
				for _, id in won do
					mine += if id == "f" .. who then 1 else 0
				end
				hits += match.report.did["f" .. who].hits
				took += match.report.hitsOn["f" .. who]
			end
			worst = math.max(worst, slow)
			for id in match.things do
				total += 1
				grabs += match.report.grabs[id] or 0
				if won[id] then
					wins[won[id]] = (wins[won[id]] or 0) + 1
					same += if match.report.atTen[id] == won[id] then 1 else 0
				else
					nobody += 1
				end
			end
			for _, b in bodies do
				stuck += b.stuck
				held += match.report.held[b.id]
				outs += match.report.outs[b.id]
			end
		end
		if case.one then
			print(string.format("%-26s wins %4.1f%% (give or take %.0f) | the others %.1f%% | lands %.1f hits, takes %.1f | knocks %.1f loose, picks %.1f up, loses %.1f | knocked out %.1f a round", case[1], 100 * mine / N, 100 * math.sqrt(mine / N * (1 - mine / N) / N), 100 * (total - nobody - mine) / N / 5, hits / N, took / N, freed / N, gained / N, lost / N, outs / N))
			continue
		end
		local line = {}
		for k = 1, #case[2] do
			table.insert(line, string.format("%d", 100 * (wins["f" .. k] or 0) / N))
		end
		print(string.format("%-24s wins%% %s | grabs/object %.1f | same at T-10 %d%% | nobody %.1f%% | stuck s/round %.1f | held share %d%% | slowest beat %.1f ms | knocked out %.1f a round", case[1], table.concat(line, " "), grabs / total, 100 * same / total, 100 * nobody / total, stuck / N, 100 * held / (total * 90), worst * 1000, outs / N))
	end
end
