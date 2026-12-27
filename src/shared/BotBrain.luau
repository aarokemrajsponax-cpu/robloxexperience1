--!strict
-- What a computer player decides to do. It sees only what a person could see (where everyone is
-- and who holds what), takes a moment to react, and follows every rule a player does: it asks for
-- a grab, a hit or a shove, and the same Contest says yes or no.
--
-- Three habits, so rounds don't all feel alike:
--   collector  goes for whatever is on the floor
--   chaser     would rather take one off somebody
--   patient    plays safe, then goes after holders late in the round
-- ...and a temper of its own: how quick it is, how soon it runs, how often it swings at nothing, and
-- whether it hits back. The same name always has the same one, so you get to know them.
--
-- And it's as good as whoever it's up against (Shared/Skill): against a beginner it dawdles, misses and
-- runs into corners; against somebody good it's quick, careful and after them.

local Config = require(script.Parent.Config)
local Contest = require(script.Parent.Contest)
local Room = require(script.Parent.Room)
local Skill = require(script.Parent.Skill)

local B = Config.Bots

local BotBrain = {}

export type Habit = "collector" | "chaser" | "patient"
export type Temper = { quick: number, nerve: number, slip: number, cross: number }
export type Brain = {
	id: string,
	habit: Habit,
	temper: Temper,
	level: number, -- how good it is, with nobody in particular in front of it
	target: number?, -- the object it is after
	thinkAt: number,
	actAt: number, -- it can't act on anything before this
	fleeTo: Vector3?,
	fleeUntil: number,
	home: Vector3?, -- where it came in
	strollTo: Vector3?, -- nobody about: a walk, and a look round...
	restUntil: number, -- ...now and then
	foe: string?, -- who it means to hit back, and until when
	foeUntil: number,
	foeAgain: number,
	by: boolean, -- close enough to whoever it's after
	random: Random,
}
export type View = {
	now: number,
	left: number, -- seconds of the fight left
	contest: Contest.Contest,
	where: (id: string) -> Vector3?, -- a fighter's feet
	objectAt: (id: number) -> Vector3,
	worth: (id: number) -> number, -- 1 for the plainest rarity, more for finer
	after: (id: number) -> number, -- how many others are already after an object
	cross: (who: string) -> number, -- how many others mean to hit somebody back
}
export type Act = "grab" | "hit" | "shove" | "boost" | "ability1" | "ability2" | "ability3" | "ability4" | nil
export type Wish = { go: Vector3?, act: Act, object: number?, face: Vector3? }

local HABITS: { Habit } = { "collector", "chaser", "patient" }
-- quick: times the usual wait before they act. nerve: times the usual distance they run at. slip: how
-- often a swing is made too far away. cross: how often they hit back.
local TEMPERS: { Temper } = {
	{ quick = 1, nerve = 1.15, slip = 0.16, cross = 0.25 }, -- Pip, jumpy
	{ quick = 0.85, nerve = 0.75, slip = 0.22, cross = 0.7 }, -- Mo, first in and always swinging
	{ quick = 1.1, nerve = 1, slip = 0.08, cross = 0.15 }, -- Zuzu, careful
	{ quick = 0.95, nerve = 0.85, slip = 0.14, cross = 0.4 },
	{ quick = 1.15, nerve = 0.95, slip = 0.18, cross = 0.55 }, -- Fig, slow to start and never lets go
	{ quick = 1, nerve = 1.05, slip = 0.12, cross = 0.3 },
	{ quick = 0.9, nerve = 1, slip = 0.2, cross = 0.35 },
}

function BotBrain.new(id: string, k: number, random: Random, level: number?): Brain
	return {
		id = id,
		habit = HABITS[(k - 1) % #HABITS + 1],
		temper = TEMPERS[(k - 1) % #TEMPERS + 1],
		level = level or 0.5,
		target = nil,
		thinkAt = 0,
		actAt = 0,
		fleeTo = nil,
		fleeUntil = 0,
		home = nil,
		strollTo = nil,
		restUntil = 0,
		foe = nil,
		foeUntil = 0,
		foeAgain = 0,
		by = false,
		random = random,
	}
end

local function flat(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- How good it is against somebody: as good as they are, if they're a person.
local function against(brain: Brain, view: View, who: string?): number
	local them = if who then view.contest.fighters[who] else nil
	return them and them.skill or brain.level
end

local function pick(brain: Brain, view: View, here: Vector3): number?
	local best: number?, bestScore = nil, math.huge
	for id, object in view.contest.objects do
		local score = flat(here, view.objectAt(id)) / (1 + 0.3 * (view.worth(id) - 1))
		-- (More of them will go after the same one if whoever has it can take it.)
		local able = against(brain, view, object.holder)
		score += (if object.state == "held" then Skill.blend(B.apart, able) else B.crowd) * view.after(id)
		if (object.lockout[brain.id] or 0) > view.now then
			score += 30
		end
		if object.state == "held" then
			local late = view.left <= B.lateJoin
			score += if brain.habit == "chaser" then -10 elseif brain.habit == "patient" and not late then 60 elseif late then 0 else 25
			-- (Somebody in their first rounds is left alone a little longer.)
			local holder = if object.holder then view.contest.fighters[object.holder] else nil
			score += (if holder and holder.fresh then B.easy else 0) + (if holder and holder.skill then Skill.blend(B.shy, able) else 0)
			-- (...but nobody's left with nothing to do: the longer it's been quiet round them, the likelier it is.)
			score -= if holder and holder.calm then math.min(B.lonely[2], math.max(0, holder.calm - Skill.blend(B.calm, able)) * B.lonely[1]) else 0
		end
		score += brain.random:NextNumber(0, 34)
		if score < bestScore then
			best, bestScore = id, score
		end
	end
	return best
end

-- Somewhere to run to: far from the chasers, and not past them to get there.
local function flee(brain: Brain, here: Vector3, chasers: { Vector3 }, able: number): Vector3
	local best, bestScore = here, -math.huge
	local function try(p: Vector3)
		local nearest, turn = math.huge, 0
		for _, c in chasers do
			nearest = math.min(nearest, flat(p, c))
			-- (Heading at a chaser is worse the closer they are.)
			local away = Vector3.new(here.X - c.X, 0, here.Z - c.Z)
			local way = Vector3.new(p.X - here.X, 0, p.Z - here.Z)
			if away.Magnitude > 0.1 and way.Magnitude > 0.1 then
				turn += away.Unit:Dot(way.Unit) * 40 / math.max(8, away.Magnitude)
			end
		end
		local edge = math.max(math.abs(p.X), math.abs(p.Z)) / (Room.SIZE / 2)
		local score = math.min(nearest, 70) * 0.6 + turn * 14 - (if edge > 0.8 then 12 * math.min(1, able * 2) else 0) + brain.random:NextNumber(0, Skill.blend(B.muddle, able))
		if score > bestScore then
			best, bestScore = p, score
		end
	end
	for _, spot in Room.Spots do
		try(spot)
	end
	for k = 1, 8 do
		local a = k * math.pi / 4
		local x = math.clamp(here.X + math.cos(a) * 34, -72, 72)
		local z = math.clamp(here.Z + math.sin(a) * 34, -72, 72)
		local h, shut = Room.ground(x, z)
		if not shut then
			try(Vector3.new(x, h, z))
		end
	end
	return best
end

-- A point near another that can be stood on, or nothing.
local function beside(at: Vector3, angle: number, far: number): Vector3?
	local x = math.clamp(at.X + math.cos(angle) * far, -84, 84)
	local z = math.clamp(at.Z + math.sin(angle) * far, -84, 84)
	local h, shut = Room.ground(x, z)
	return if shut or math.abs(h - at.Y) > 6 then nil else Vector3.new(x, h, z)
end

-- Before it starts: a few steps this way and that, with an eye on the one it fancies.
function BotBrain.warm(brain: Brain, view: View): Wish
	local here = view.where(brain.id)
	if not here then
		return {}
	end
	local home = brain.home or here
	brain.home = home
	local target = brain.target
	if not target then
		-- (It takes a moment to look round first.)
		brain.target = pick(brain, view, here)
		brain.restUntil = view.now + brain.random:NextNumber(0.5, 1.8)
		return {}
	end
	if view.now >= brain.restUntil then
		brain.restUntil = view.now + brain.random:NextNumber(0.9, 2.2)
		brain.strollTo = if brain.random:NextNumber() < 0.7 then beside(home, brain.random:NextNumber(0, math.pi * 2), brain.random:NextNumber(2, 6)) else nil
	end
	local to = brain.strollTo
	return { go = if to and flat(here, to) > 1.5 then to else nil, face = view.objectAt(target) }
end

-- One look at the round. `go` is where to walk; `act` is a button to press.
function BotBrain.think(brain: Brain, view: View): Wish
	local me = view.contest.fighters[brain.id]
	local here = view.where(brain.id)
	if not me or not here or me.outUntil then
		return {}
	end
	local now = view.now
	local canBoost = now >= view.contest:boostReady(brain.id) and view.contest.open
	local able = brain.level -- (against whoever it's dealing with: set below)
	local function ready(slower: number?): boolean
		if now < brain.actAt then
			return false
		end
		brain.actAt = now + brain.random:NextNumber(B.react[1], B.react[2]) * brain.temper.quick * Skill.blend(B.wait, able) * (slower or 1)
		return true
	end

	-- An ability it has, that's ready, and that would help right now.
	local function ability(want: { [string]: boolean }): Act
		if not view.contest.open then
			return nil
		end
		for k, name in me.slots do
			if want[name] and view.contest:readyAt(brain.id, k) <= now and now >= brain.actAt and brain.random:NextNumber() < Skill.blend(B.use, able) then
				return ("ability" .. k) :: any
			end
		end
		return nil
	end

	if me.holding then
		brain.target, brain.foe = nil, nil
		local chasers: { Vector3 }, seen: { { at: Vector3, far: number } } = {}, {}
		local nearest, nearAt = math.huge, nil :: Vector3?
		local who: string? = nil
		for id, other in view.contest.fighters do
			local p = if id ~= brain.id and not other.holding and not other.outUntil then view.where(id) else nil
			if p then
				local d = flat(here, p)
				if d < nearest then
					nearest, nearAt, who = d, p, id
				end
				table.insert(seen, { at = p, far = d })
			end
		end
		able = against(brain, view, who)
		local far = B.fleeFrom * brain.temper.nerve * Skill.blend(B.nerve, able)
		for _, s in seen do
			if s.far < far then
				table.insert(chasers, s.at)
			end
		end
		local power = if nearest < 13
			then ability({ Repel = nearest < 9, Shield = true, Grip = true, Decoy = true, Wind = me.health < 55, Dash = brain.fleeTo ~= nil, Helper = true, Guard = true, Freeze = nearest < 12, Glitch = nearest < 12, Hop = brain.fleeTo ~= nil, Trap = nearest > 4, Swap = nearest < 9, Comet = nearest > 6 })
			else nil
		if power and ready() then
			local wish: Wish = { go = brain.fleeTo, act = power :: any }
			return wish
		elseif nearest < Config.Contest.shoveReach - 1 and now - me.shoveAt >= Config.Contest.shoveCooldown and ready() then
			return { go = brain.fleeTo, act = "shove" }
		elseif nearest < 18 and canBoost and ready() then
			return { go = brain.fleeTo, act = "boost" }
		end
		if #chasers > 0 and (now >= brain.fleeUntil or not brain.fleeTo or flat(here, brain.fleeTo) < 5) then
			brain.fleeTo = flee(brain, here, chasers, able)
			brain.fleeUntil = now + brain.random:NextNumber(0.9, 1.8)
		elseif #chasers == 0 then
			brain.fleeTo = nil
			-- (Nobody near: it wanders off somewhere quieter, stopping to look back at whoever's closest.)
			local to = brain.strollTo
			if now >= brain.restUntil then
				local turn = brain.random:NextNumber(0, math.pi * 2)
				brain.strollTo = nil
				for k = 0, 5 do
					brain.strollTo = brain.strollTo or beside(here, turn + k * 1.05, brain.random:NextNumber(9, 24))
				end
				brain.strollTo = brain.strollTo or Room.Spots[brain.random:NextInteger(1, #Room.Spots)]
				brain.restUntil = now + brain.random:NextNumber(2.4, 5)
			elseif to and flat(here, to) < 2 then
				brain.strollTo = nil
			elseif to then
				return { go = to }
			end
			return { face = nearAt }
		end
		brain.strollTo = nil
		return { go = brain.fleeTo }
	end
	brain.strollTo = nil

	-- Empty hands: after an object, wherever it is.
	brain.fleeTo = nil
	local target = brain.target
	local pending = me.pending
	if pending then
		return { object = pending.object, face = view.objectAt(pending.object) }
	end

	-- Up to somebody, but not on top of them; then a swing. (Two after the same one spread out round
	-- them.) Now and then it swings too soon, from too far away, as anyone does.
	local weapon = Config.Weapons[me.weapon]
	local function strike(who: string?, at: Vector3): Wish
		local them = if who then view.contest.fighters[who] else nil
		able = against(brain, view, who)
		local gap = flat(here, at)
		local stand = math.clamp(weapon.reach * 0.55, 3.6, 6.5)
		brain.by = gap < (if brain.by then stand + 1.4 else stand)
		local go: Vector3? = if brain.by then nil else at
		if brain.by then
			for id in view.contest.fighters do
				local p = if id ~= brain.id then view.where(id) else nil
				if p and flat(p, here) < 2.4 and flat(p, at) > 1 and id < brain.id then
					go = beside(at, math.atan2(here.Z - at.Z, here.X - at.X) + 0.9, stand)
				end
			end
		end
		local reach = weapon.reach - 1.5 + (if brain.random:NextNumber() < brain.temper.slip * Skill.blend(B.slip, able) then 4 else 0)
		if gap < reach and math.abs(here.Y - at.Y) < Config.Contest.height and now - me.hitAt >= weapon.cooldown and view.contest.open and ready(if them and them.fresh then B.slower else 1) then
			return { go = go, act = "hit", face = at }
		end
		return { go = go, face = at }
	end

	-- Hit by somebody a moment ago, for no good reason: some of them hit back. (One at a time.)
	local by = me.hurtBy
	if by and now - me.hurtAt < 0.25 and now >= brain.foeAgain and view.cross(by) == 0 and brain.random:NextNumber() < brain.temper.cross * Skill.blend(B.spite, against(brain, view, by)) * (if view.contest.fighters[by] and view.contest.fighters[by].fresh then 0.4 else 1) then
		brain.foe = by
		brain.foeUntil = now + brain.random:NextNumber(1.4, 2.8)
		brain.foeAgain = now + 9
	end
	local foe = brain.foe
	if foe then
		local them, at = view.contest.fighters[foe], view.where(foe)
		if them and at and not them.outUntil and now < brain.foeUntil and flat(here, at) < 18 then
			return strike(foe, at)
		end
		brain.foe = nil
	end
	if now >= brain.thinkAt or not target or not view.contest.objects[target] then
		target = pick(brain, view, here)
		brain.target = target
		brain.thinkAt = now + brain.random:NextNumber(B.rethink[1], B.rethink[2])
	end
	if not target then
		return {}
	end
	local object = view.contest.objects[target]
	local at = view.objectAt(target)
	local gap = (here - at).Magnitude
	able = against(brain, view, object.holder)
	if object.state == "held" then
		local power = ability({ Dash = gap > 13 and gap < 26, Helper = gap < 18, Guard = gap < 18, Freeze = gap < 20, Glitch = gap < 20, Shield = gap < 8 and me.health < 50, Wind = me.health < 50, Hook = gap > 9 and gap < 26, Hop = gap > 22 and gap < 40, Comet = gap < 28, Swap = gap > 16 and gap < 40 })
		if power and ready() then
			local wish: Wish = { go = at, act = power :: any, face = at }
			return wish
		elseif gap < weapon.reach + 4 then
			return strike(object.holder, at)
		elseif gap > 14 and gap < 45 and canBoost and brain.random:NextNumber() < 0.08 then
			return { go = at, act = "boost" }
		end
	elseif gap > 12 and gap < 28 and (object.lockout[brain.id] or 0) <= now and brain.random:NextNumber() < 0.3 then
		local power = ability({ Magnet = true, Dash = gap < 24, Hop = gap > 18 })
		if power and ready() then
			local wish: Wish = { go = at, act = power :: any, face = at }
			return wish
		end
	elseif gap < Config.Contest.grabReach - 2 and (object.lockout[brain.id] or 0) <= now then
		-- (Somebody's already picking it up: a brawler knocks them off it. Nobody who's still learning.)
		if brain.habit == "chaser" then
			for id, other in view.contest.fighters do
				local p = if id ~= brain.id and not other.fresh and other.pending and other.pending.object == target then view.where(id) else nil
				if p and flat(here, p) < weapon.reach then
					return strike(id, p)
				end
			end
		end
		if ready() then
			return { act = "grab", object = target, face = at }
		end
	end
	return { go = if gap < 4 then nil else at, face = if gap < 14 then at else nil }
end

return BotBrain
