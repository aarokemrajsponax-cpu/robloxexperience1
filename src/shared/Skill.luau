--!strict
-- How good somebody is at rounds, from 0 (just started) to 1 (as good as they come), read from what they
-- do in them; and the computer players are only ever as good as that. It works like a thermostat: a
-- round that went better than it should puts the number up a little, a worse one brings it down, so
-- whoever they are they end up winning about as often as is fun. Computer players that are "better" think
-- faster, miss less and run smarter. They never have more health, speed or grip than the people they meet.

local Config = require(script.Parent.Config)

local S = Config.Skill

local Skill = {}

-- What somebody did in a round, as far as this goes.
export type Did = { won: number, held: number, swings: number, hits: number, took: number, outs: number, grabs: number }

-- How well a round went, from 0 to 1. Nothing at all if they didn't really play it.
function Skill.score(d: Did): number?
	if d.swings + d.grabs < S.least then
		return nil
	end
	local W = S.weigh
	local won = if d.won > 0 then 1 else 0
	local held = math.clamp(d.held / S.long, 0, 1)
	local aim = if d.swings > 0 then math.clamp(d.hits / d.swings, 0, 1) else 0.5
	local trade = if d.hits + d.took > 0 then d.hits / (d.hits + d.took) else 0.5
	return math.clamp(W.won * won + W.held * held + W.aim * aim + W.trade * trade - W.out * math.min(d.outs, 3), 0, 1)
end

-- Their number after a round. `share`: how many of their rivals were computer players, from 0 to 1.
-- (Losing to a friend says little about the computer players.) `paid`: with something bought for Robux.
function Skill.after(was: number, score: number, share: number, paid: boolean?): number
	return math.clamp(was + S.step * share * (score - S.aim - (if paid then S.paid else 0)), 0, 1)
end

-- A number for each of three marks (worst, middling, best), and what's in between.
function Skill.blend(marks: { number }, level: number): number
	local t = math.clamp(level, 0, 1) * 2
	return if t <= 1 then marks[1] + (marks[2] - marks[1]) * t else marks[2] + (marks[3] - marks[2]) * (t - 1)
end

-- Which step of the ladder that is, for people to see: its number, name and what it adds to a round's pay.
function Skill.rung(level: number): number
	local at = 1
	for k, r in S.rungs do
		if level >= r.from then
			at = k
		end
	end
	return at
end

return Skill
