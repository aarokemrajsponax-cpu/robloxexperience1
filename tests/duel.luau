-- Not a test: how long the battle with Vespera lasts, and who wins it. lune run tests/duel.luau [runs]
local Siege = require("./siege")
local runs = tonumber(require("@lune/process").args[1]) or 12
print("who                               level   won   time  phase2 phase3  falls  hurt/min  blooms lost  answered  left when lost")
local F, A, G, Y = "first", "again", "good", "young"
for _, s in { { { Y } }, { { F } }, { { A } }, { { G } }, { { F, F } }, { { F, A, A, G } }, { { Y, Y, F, F } }, { { G, G, G, G } }, { { Y, Y, F, F, F, A, A, G } }, { { Y }, "Normal", 1 }, { { Y }, "Normal", 2 }, { { Y }, "Normal", 3 }, { { F }, "Normal", 1 }, { { F }, "Normal", 2 }, { { F }, "Gentle" }, { { G }, "Hard" }, { { A, A, G, G }, "Hard" } } do
	local who, level = s[1], s[2]
	local won, time, p2, p3, downs, hurt, lost, answered, left, n2, n3 = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	for k = 1, runs do
		local r = Siege.run({ who = who, level = level, lost = s[3], seed = k * 77 })
		won += if r.won then 1 else 0
		time += r.time / runs
		if r.phases[2] then p2 += r.phases[2]; n2 += 1 end
		if r.phases[3] then p3 += r.phases[3]; n3 += 1 end
		lost += r.bloomsLost / runs
		left += if r.won then 0 else r.left
		for _, m in r.minds do
			downs += m.downs / runs / #who
			hurt += m.hurt / runs / #who / (r.time / 60)
			answered += m.answers / runs
		end
	end
	print(string.format("%-33s %-6s %4d%%  %5.0f  %5.0f  %5.0f   %4.1f   %5.0f     %6.1f      %5.1f     %4.0f%%", table.concat(who, " ") .. (if s[3] then ", lost " .. s[3] else ""), level or "Normal", won / runs * 100 + 0.5, time, p2 / math.max(1, n2), p3 / math.max(1, n3), downs, hurt, lost, answered, left / math.max(1, runs - won) * 100))
end
