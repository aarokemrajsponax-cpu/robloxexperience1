--!strict
-- Orin's sense for when somebody has run out of things to do. They're standing about; or wandering round and
-- getting nowhere; or they've been up for a battle, opened what they won and spent the money, and that's
-- everything they know about. Then, once, he says one thing they could do next (Shared/Ideas) with a button
-- that takes them to it. And the moment there's something they've never been able to do and now can (their
-- first power, say), he says that without waiting for them to be bored. He never says the same thing twice in a visit, leaves whoever isn't there alone,
-- and stops when he's told to: the tips can be turned off, and waving him away counts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local First = require(ReplicatedStorage.Shared.First)
local Ideas = require(ReplicatedStorage.Shared.Ideas)
local Orin = require(script.Parent.Orin)

local Sense = {}

local STILL = 13 -- seconds on one spot
local WANDER = 38 -- and of moving about without anything coming of it
local AFTER = 4 -- after the last of a battle, a cocoon and a workout
local SETTLE = 9 -- they've been home this long
local GAP = 75 -- between one thing and the next: longer each time nothing comes of it, and longer again once he's been waved away
local SOON = 40 -- for something they can do for the first time, it's only this long
local ENOUGH = 3 -- waved away this often, and that's it for this visit
local STEP = 3 -- studs: less than this is standing still

export type View = {
	now: number,
	save: any,
	at: Vector3?,
	free: boolean, -- nothing else is going on, on the screen or off it
	about: () -> Ideas.Now,
	take: (go: Ideas.Go) -> (), -- they'd like to be shown
}

local anchor: Vector3? = nil
local stillAt, didAt, saidAt, homeAt = 0, 0, -math.huge, nil :: number?
local freeAt: number? = nil
local moved = true -- since he last said something
local askedAt = 0
local waves = 0
local missed = 0 -- how many he's said, one after another, that nothing came of
local told: { [string]: boolean } = {}
local was: { [string]: number } = {}
local done: { [string]: boolean } = {}
local why, last = "", ""

Orin.waved = function()
	waves += 1
end

-- How much of each sort of thing they've ever done.
local function sums(save: any): { [string]: number }
	local levels, bought = 0, save.spaces + (save.stars or 0)
	for _, level in save.levels do
		levels += level
	end
	for _, list in { save.weapons, save.abilities, save.styles } do
		for _ in list do
			bought += 1
		end
	end
	return { battle = save.rides, hatch = save.opened, train = levels, bought = bought }
end

-- At home, every frame.
function Sense.step(v: View)
	local now, save, at = v.now, v.save, v.at
	local home = homeAt or now
	if not homeAt then
		homeAt, stillAt, didAt = now, now, now
	end
	for name, n in sums(save) do
		if was[name] ~= n then
			if was[name] then
				didAt, moved, missed = now, true, 0
				done[name] = true
			end
			was[name] = n
		end
	end
	local from = anchor
	if at and (not from or (at - from).Magnitude > STEP) then
		anchor, stillAt, moved = at, now, true
	end
	if not v.free then
		-- (A menu, a cocoon opening, a chat: they've something to be getting on with.)
		freeAt, stillAt, didAt = nil, now, now
		return
	end
	local since = freeAt or now
	freeAt = since
	if save.settings.tips == false or First.fresh(save) or not save.orin.done or waves >= ENOUGH or not moved then
		return
	elseif now - since < 1.5 or now - home < SETTLE then
		return
	end
	local idea: Ideas.Idea? = nil
	if now - saidAt >= SOON * (1 + waves) and now - since > 3 and now - askedAt >= 1 then
		askedAt = now
		idea = Ideas.chance(save, v.about(), told)
		why = if idea then "chance" else why
	end
	if not idea then
		if now - saidAt < GAP * (1 + waves) * 2 ^ math.clamp(missed - 1, 0, 2) then
			return
		end
		local set = done.battle and done.hatch and done.train
		why = if set and now - didAt > AFTER then "done" elseif now - stillAt > STILL then "still" elseif now - didAt > WANDER then "wander" else ""
		if why == "" then
			return
		end
		idea = Ideas.best(save, v.about(), told)
	end
	saidAt = now
	if not idea then
		-- (He's been through everything: from the top again, in a while.)
		table.clear(told)
		return
	end
	told[idea.id], last, moved = true, idea.id, false
	missed += 1
	table.clear(done)
	Orin.suggest({ say = idea.say, mood = idea.mood, act = idea.act }, {
		word = idea.word or "Show me",
		act = function()
			waves, missed = 0, 0
			v.take(idea.go)
		end,
	})
end

-- Gone from home.
function Sense.left()
	homeAt, freeAt, anchor = nil, nil, nil
end

-- (For tests.)
function Sense.peek(): { why: string, last: string, waves: number, told: { [string]: boolean } }
	return { why = why, last = last, waves = waves, told = told }
end
function Sense.reset()
	Sense.left()
	askedAt = 0
	saidAt, waves, missed, moved, why, last = -math.huge, 0, 0, true, "", ""
	table.clear(told)
	table.clear(was)
	table.clear(done)
end

return Sense
