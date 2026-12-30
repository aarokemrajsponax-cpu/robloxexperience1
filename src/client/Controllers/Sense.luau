--!strict
-- Orin's sense for when somebody has run out of things to do. They're standing about; or wandering round and
-- getting nowhere; or they've been up for a battle, opened what they won and spent the money, and that's
-- everything they know about. Then, once, he says one thing they could do next (Shared/Ideas) with a button
-- that takes them to it. And the moment there's something they've never been able to do and now can (their
-- first power, say), he says that without waiting for them to be bored. He never says the same thing twice in a visit, leaves whoever isn't there alone,
-- and stops when he's told to: the tips can be turned off, and waving him away counts.
--
-- How long he waits goes by how they look to be getting on (Controllers/Body): not long for somebody hopping about
-- with nothing to do, or up and down as if they've lost something; a good while longer for somebody who's enjoying
-- themselves; for ever, for somebody who isn't there. And what he comes out with goes by it too. Somebody who's just
-- had a rotten end to a battle gets a kind word and something nice to do, and no talk of battles or shops at all.
--
-- What comes of each of them is noted (Shared/Mind), and that's what makes him good company: whoever goes along
-- with his ideas hears a few more, and whoever would sooner find things out for themselves is left to it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Book = require(ReplicatedStorage.Shared.OrinBook)
local First = require(ReplicatedStorage.Shared.First)
local Ideas = require(ReplicatedStorage.Shared.Ideas)
local Mind = require(ReplicatedStorage.Shared.Mind)
local Body = require(script.Parent.Body)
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
local EARLY = 45 -- still being shown the ropes, and nothing to show for it in this long: perhaps they'd sooner do something else
local LEAST = 28 -- and however they look, never sooner after the last than this
local QUICK, SLOW = 0.62, 1.2 -- how much sooner it all is for somebody who couldn't look more bored, and how much later for somebody who couldn't look less
local PLAIN = 12 -- plainly bored, or plainly lost, with nothing to show for this long: that'll do
local KIND = 3.5 -- somebody who's cross hears something kind once they've been home this long

export type View = {
	now: number,
	save: any,
	at: Vector3?,
	free: boolean, -- nothing else is going on, on the screen or off it
	about: () -> Ideas.Now,
	take: (go: Ideas.Go) -> (), -- they'd like to be shown
	saw: (what: string, id: string?) -> (), -- something to remember about them (Mind.SCREEN)
	how: Body.How, -- how they look to be getting on
}

local anchor: Vector3? = nil
local stillAt, didAt, gotAt, saidAt, homeAt = 0, 0, 0, -math.huge, nil :: number? -- (`gotAt`: when something last came of what they did)
local freeAt: number? = nil
local moved = true -- since he last said something
local askedAt = 0
local waves = 0
local missed = 0 -- how many he's said, one after another, that nothing came of
local told: { [string]: boolean } = {}
local was: { [string]: number } = {}
local done: { [string]: boolean } = {}
local why, last = "", ""
local soothed = false -- they've had their kind word, since they got home
local words = 0
local up: { id: string, seen: boolean }? = nil -- the one he's saying, and nothing has come of yet
local saw = function(_what: string, _id: string?) end

Orin.waved = function()
	waves += 1
	local u = up
	if u then
		up = nil
		saw("waved", u.id)
	end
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
	saw = v.saw
	local u = up
	if u then
		if Orin.suggesting() then
			u.seen = true
		elseif u.seen then
			-- (It came and went.)
			up = nil
			saw("passed", u.id)
		elseif Orin.quiet() then
			up = nil -- (he never got round to it)
		end
	end
	-- (How much they like to hear from him; and how much they look as if they could do with it.)
	local how = v.how
	local mood = Body.mostly(how)
	local haste = (1 - QUICK * math.max(how.bored, how.lost)) * (1 + SLOW * math.max(how.busy, how.keen * 0.6))
	local gap = (if save.mind then Mind.gap(save.mind, save.rides) else 1) * haste
	local ease = math.sqrt(math.max(1, gap / haste)) * haste
	local home = homeAt or now
	if not homeAt then
		homeAt, stillAt, didAt, gotAt = now, now, now, now
	end
	for name, n in sums(save) do
		if was[name] ~= n then
			if was[name] then
				didAt, gotAt, moved, missed = now, now, true, 0
				done[name] = true
			end
			was[name] = n
		end
	end
	local from = anchor
	if at and (not from or Vector3.new(at.X - from.X, 0, at.Z - from.Z).Magnitude > STEP) then
		anchor, stillAt, moved = at, now, true
	end
	if not v.free then
		-- (A menu, a cocoon opening, a chat: they've something to be getting on with.)
		freeAt = nil
		if how.bored < Body.SURE then -- (unless they've shut it again before they could have read a word)
			stillAt, didAt = now, now
		end
		return
	end
	local since = freeAt or now
	freeAt = since
	-- (Somebody new has the line at the top to go by. If they aren't going by it, there's more here than what it says:
	-- but nothing for somebody who looks lost, who needs one thing to do and not two.)
	local guided = First.guided(save)
	local early = guided and now - gotAt > EARLY and mood ~= "lost"
	if save.settings.tips == false or (guided and not early) or not (early or save.orin.done) or waves >= ENOUGH or not moved then
		return
	elseif mood == "idle" then
		return -- (there's nobody to say it to. It'll keep till they're back)
	elseif now - since < 1.5 or now - home < (if mood == "cross" then KIND else SETTLE) or now - saidAt < LEAST then
		return
	end
	local idea: Ideas.Idea? = nil
	local kind = mood == "cross" and not soothed
	if kind then
		-- (Before anything else. If there's nothing nice to do, then nothing's said.)
		idea, soothed = Ideas.best(save, v.about(), told, "cross"), true
		if not idea then
			return
		end
		why = "cross"
	elseif how.cross > 0.25 then
		return -- (they've heard it, and they're getting over it. Nothing to buy, and nothing to try, till they have)
	elseif now - saidAt >= SOON * (1 + waves) * gap and now - since > 3 and now - askedAt >= 1 then
		askedAt = now
		idea = Ideas.chance(save, v.about(), told)
		why = if idea then "chance" else why
	end
	if not idea then
		if now - saidAt < GAP * (1 + waves) * gap * 2 ^ math.clamp(missed - 1, 0, 2) then
			return
		end
		local set = done.battle and done.hatch and done.train
		why = if set and now - didAt > AFTER then "done" elseif early then "early" elseif now - stillAt > STILL * ease then "still" elseif (mood == "bored" or mood == "lost") and now - didAt > PLAIN * math.max(1, gap / haste) then mood elseif now - didAt > WANDER * ease then "wander" else ""
		if why == "" then
			return
		end
		why = if mood == "bored" or mood == "lost" then mood else why
		idea = Ideas.best(save, v.about(), told, mood)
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
	up = { id = idea.id, seen = false }
	local lines: { any } = {}
	if kind then
		local list = Book.CROSS[Body.why()] or Book.CROSS.lost
		words = words % #list + 1
		table.insert(lines, list[words])
	end
	for _, say in idea.before or ({} :: { string }) do
		table.insert(lines, { say = say, mood = idea.mood, act = "Think" })
	end
	table.insert(lines, { say = idea.say, mood = idea.mood, act = idea.act })
	Orin.suggest(lines, {
		word = if idea.ask then "Yes" else idea.word or "Show me",
		act = function()
			waves, missed, up = 0, 0, nil
			v.saw(if idea.ask then "herYes" else "took", idea.id)
			v.take(idea.go)
			if idea.ask then
				Orin.answered(true)
			end
		end,
		-- (No is an answer like any other. It isn't held against him, and it isn't asked again for a long while.)
		no = if idea.ask then function()
			missed, up = 0, nil
			v.saw("herNo", idea.id)
			told[idea.id] = nil -- (when he may ask again is Mind.may's business from here on)
			Orin.answered(false)
		end else nil,
	})
end

-- Gone from home.
function Sense.left()
	homeAt, freeAt, anchor, up, soothed = nil, nil, nil, nil, false
end

-- These have been brought up some other way: he needn't.
function Sense.said(ids: { string })
	for _, id in ids do
		told[id] = true
	end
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
