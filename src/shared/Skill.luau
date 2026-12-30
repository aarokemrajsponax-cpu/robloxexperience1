--!strict
-- How good somebody is at rounds, from 0 (just started) to 1 (as good as they come), read from what they
-- do in them; and the computer players are only ever as good as that. It works like a thermostat: a
-- round that went better than it should puts the number up a little, a worse one brings it down, so
-- whoever they are they end up winning about as often as is fun. Computer players that are "better" think
-- faster, miss less, run smarter, use their abilities, and go for somebody together (Server/Rival). And the
-- further somebody has come, the more is asked of them: every battle asks a bit more than the one before did,
-- so it climbs slowly at first and then quicker and quicker, up to a limit. Not for somebody who's having a
-- hard time of it, though: how it has been going lately counts for as much as how long they've been at it. They never have more health, speed or grip than the people they meet.

local Config = require(script.Parent.Config)
local Mind = require(script.Parent.Mind)

local S = Config.Skill

local Skill = {}

-- What somebody did in a round, as far as this goes.
export type Did = { won: number, held: number, swings: number, hits: number, took: number, outs: number, grabs: number, knocks: number? } -- (`knocks`: rivals they knocked out)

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

-- How far somebody has come, from 0 to nearly 1: battles, training and pets found, all told. What the game
-- asks of them goes by this.
export type Kept = { rides: number, levels: { [string]: number }, found: { [string]: any }, skill: number, mind: Mind.Kept? }
function Skill.far(save: Kept): number
	local F = S.further
	local trained, ways, pets = 0, 0, 0
	for _, level in save.levels do
		trained += level
		ways += 1
	end
	for _ in save.found do
		pets += 1
	end
	local function part(what: string, much: number): number
		return F.counts[what] * much / (much + F.half[what])
	end
	return part("battles", math.max(0, save.rides - 1)) + part("training", trained / math.max(1, ways)) + part("pets", pets)
end

-- What this battle of theirs asks of anybody: so many times what the last one did, until it's as much as it's
-- ever going to be.
function Skill.due(rides: number): number
	local C = S.climb
	return math.min(C.most, C.from * C.times ^ math.max(0, rides - 1))
end

-- How good the computer players are against them: as good as they are, and never less than they've come to be
-- due for; a bit less than that if they've been losing, and a bit more for somebody who wants it (Shared/Mind).
function Skill.of(save: Kept): number
	local mind = save.mind
	local well = if mind then Skill.blend(S.climb.form, Mind.read(mind, "form")) else 1
	return math.clamp(math.max(save.skill, S.further.floor * Skill.far(save), Skill.due(save.rides) * well) + (if mind then Mind.push(mind) else 0), 0, 1)
end

-- Their number after a round. `share`: how many of their rivals were computer players, from 0 to 1.
-- (Losing to a friend says little about the computer players.) `paid`: with something bought for Robux. `far`:
-- how far they've come. (The further, the less easily a round's meant to go, so the rivals go on getting better.)
function Skill.after(was: number, score: number, share: number, paid: boolean?, far: number?): number
	local aim = S.aim + (S.further.aim - S.aim) * (far or 0)
	return math.clamp(was + S.step * share * (score - aim - (if paid then S.paid else 0)), 0, 1)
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
