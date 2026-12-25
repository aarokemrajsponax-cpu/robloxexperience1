-- Not a test: prints how rounds go, for tuning. lune run tests/tune.luau [rounds]
local Arena = require("./arena")
local process = require("@lune/process")
local N = tonumber(process.args[1]) or 60
local cases = {
	{ "six, all level 0", { 0, 0, 0, 0, 0, 0 } },
	{ "eight, all level 0", { 0, 0, 0, 0, 0, 0, 0, 0 } },
	{ "one new, seven maxed", { 0, 10, 10, 10, 10, 10, 10, 10 } },
	{ "one maxed, seven new", { 10, 0, 0, 0, 0, 0, 0, 0 } },
	{ "one new, seven half", { 0, 5, 5, 5, 5, 5, 5, 5 } },
	{ "a weapon each", { 0, 0, 0, 0, 0 }, nil, { "Bat", "Squeaker", "Slap", "Glove", "Pan" } },
	{ "all with two abilities", { 0, 0, 0, 0, 0, 0 }, nil, nil, { { "Dash", "Shield" }, { "Repel", "Grip" }, { "Magnet", "Wind" }, { "Decoy", "Dash" }, { "Helper", "Shield" }, { "Grip", "Decoy" } } },
	{ "two abilities, five none", { 0, 0, 0, 0, 0, 0 }, nil, nil, { { "Shield", "Grip" } } },
	{ "an ability each", { 0, 0, 0, 0, 0, 0, 0, 0 }, nil, nil, { { "Dash" }, { "Repel" }, { "Magnet" }, { "Wind" }, { "Shield" }, { "Decoy" }, { "Grip" }, { "Helper" } } },
	{ "one waits for last 15 s", { 0, 0, 0, 0, 0, 0 }, 15 },
	-- What's sold for Robux, in one fighter's hands.
	{ "one Moonblade, five bats", { 0, 0, 0, 0, 0, 0 }, nil, { "Moon", "Bat", "Bat", "Bat", "Bat", "Bat" } },
	{ "one Storm, five bats", { 0, 0, 0, 0, 0, 0 }, nil, { "Storm", "Bat", "Bat", "Bat", "Bat", "Bat" } },
	{ "one Pan, five bats", { 0, 0, 0, 0, 0, 0 }, nil, { "Pan", "Bat", "Bat", "Bat", "Bat", "Bat" } },
	{ "Freeze and Guard, five none", { 0, 0, 0, 0, 0, 0 }, nil, nil, { { "Freeze", "Guard" } } },
	{ "all of it, five kitted out", { 0, 0, 0, 0, 0, 0 }, nil, { "Storm", "Pan", "Slap", "Glove", "Pan", "Slap" }, { { "Freeze", "Guard" }, { "Dash", "Shield" }, { "Repel", "Grip" }, { "Shield", "Grip" }, { "Helper", "Shield" }, { "Grip", "Decoy" } } },
}
local which = tonumber(process.args[2])
for c, case in cases do
	if not which or which == c then
		local wins, same, total, grabs, nobody, worst, stuck, hitsMin, hitsMax = {}, 0, 0, 0, 0, 0, 0, 0, 0
		local held, outs = 0, 0
		for s = 1, N do
			local won, match, bodies, slow = Arena.round({ seed = s, levels = case[2], waits = case[3], weapons = case[4], slots = case[5] })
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
		local line = {}
		for k = 1, #case[2] do
			table.insert(line, string.format("%d", 100 * (wins["f" .. k] or 0) / N))
		end
		print(string.format("%-24s wins%% %s | grabs/object %.1f | same at T-10 %d%% | nobody %.1f%% | stuck s/round %.1f | held share %d%% | slowest beat %.1f ms | knocked out %.1f a round", case[1], table.concat(line, " "), grabs / total, 100 * same / total, 100 * nobody / total, stuck / N, 100 * held / (total * 90), worst * 1000, outs / N))
	end
end
