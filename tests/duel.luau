-- Not a test: how long the battle with Vespera lasts, and who wins it. lune run tests/duel.luau [runs]
local Siege = require("./siege")
local runs = tonumber(require("@lune/process").args[1]) or 12
print("people  skill  level   won    time  phase2 phase3  downs  hurt/min  blooms lost")
for _, s in { { 1, 0.35 }, { 1, 0.6 }, { 1, 0.85 }, { 2, 0.6 }, { 4, 0.35 }, { 4, 0.6 }, { 4, 0.85 }, { 8, 0.35 }, { 8, 0.6 }, { 8, 0.85 }, { 1, 0.6, "Hard" }, { 4, 0.6, "Hard" }, { 1, 0.35, "Gentle" } } do
	local won, time, p2, p3, downs, hurt, lost, n2, n3 = 0, 0, 0, 0, 0, 0, 0, 0, 0
	for k = 1, runs do
		local r = Siege.run({ n = s[1], skill = s[2], level = s[3], seed = k * 77, power = 3, speed = 3 })
		won += if r.won then 1 else 0
		time += r.time / runs
		if r.phases[2] then p2 += r.phases[2]; n2 += 1 end
		if r.phases[3] then p3 += r.phases[3]; n3 += 1 end
		lost += r.bloomsLost / runs
		for _, m in r.minds do
			downs += m.downs / runs / s[1]
			hurt += m.hurt / runs / s[1] / (r.time / 60)
		end
	end
	print(string.format("%4d   %5.2f  %-6s %4d%%  %5.0f  %5.0f  %5.0f   %4.1f   %5.0f     %4.1f", s[1], s[2], s[3] or "Normal", won / runs * 100 + 0.5, time, p2 / math.max(1, n2), p3 / math.max(1, n3), downs, hurt, lost))
end
