--!strict
-- What a computer player decides to do. It sees only what a person could see (where everyone is
-- and who holds what), takes a moment to react, and follows every rule a player does: it asks for
-- a grab, a hit or a shove, and the same Contest says yes or no.
--
-- Three habits, so rounds don't all feel alike:
--   collector  goes for whatever is on the floor
--   chaser     would rather take one off somebody
--   patient    plays safe, then goes after holders late in the round

local Config = require(script.Parent.Config)
local Contest = require(script.Parent.Contest)
local Room = require(script.Parent.Room)

local B = Config.Bots

local BotBrain = {}

export type Habit = "collector" | "chaser" | "patient"
export type Brain = {
	id: string,
	habit: Habit,
	target: number?, -- the object it is after
	thinkAt: number,
	actAt: number, -- it can't act on anything before this
	fleeTo: Vector3?,
	fleeUntil: number,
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
}
export type Act = "grab" | "hit" | "shove" | "boost" | "ability1" | "ability2" | nil
export type Wish = { go: Vector3?, act: Act, object: number?, face: Vector3? }

local HABITS: { Habit } = { "collector", "chaser", "patient" }

function BotBrain.new(id: string, k: number, random: Random): Brain
	return {
		id = id,
		habit = HABITS[(k - 1) % #HABITS + 1],
		target = nil,
		thinkAt = 0,
		actAt = 0,
		fleeTo = nil,
		fleeUntil = 0,
		random = random,
	}
end

local function flat(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function pick(brain: Brain, view: View, here: Vector3): number?
	local best: number?, bestScore = nil, math.huge
	for id, object in view.contest.objects do
		local score = flat(here, view.objectAt(id)) / (1 + 0.3 * (view.worth(id) - 1))
		score += B.crowd * view.after(id)
		if (object.lockout[brain.id] or 0) > view.now then
			score += 30
		end
		if object.state == "held" then
			local late = view.left <= B.lateJoin
			score += if brain.habit == "chaser" then -10 elseif brain.habit == "patient" and not late then 60 elseif late then 0 else 25
		end
		score += brain.random:NextNumber(0, 34)
		if score < bestScore then
			best, bestScore = id, score
		end
	end
	return best
end

-- Somewhere to run to: far from the chasers, and not past them to get there.
local function flee(brain: Brain, here: Vector3, chasers: { Vector3 }): Vector3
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
		local score = math.min(nearest, 70) * 0.6 + turn * 14 - (if edge > 0.8 then 12 else 0) + brain.random:NextNumber(0, 12)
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

-- One look at the round. `go` is where to walk; `act` is a button to press.
function BotBrain.think(brain: Brain, view: View): Wish
	local me = view.contest.fighters[brain.id]
	local here = view.where(brain.id)
	if not me or not here or me.outUntil then
		return {}
	end
	local now = view.now
	local canBoost = now >= view.contest:boostReady(brain.id) and view.contest.open
	local function ready(): boolean
		if now < brain.actAt then
			return false
		end
		brain.actAt = now + brain.random:NextNumber(B.react[1], B.react[2])
		return true
	end

	-- An ability it has, that's ready, and that would help right now.
	local function ability(want: { [string]: boolean }): Act
		if not view.contest.open then
			return nil
		end
		for k, name in me.slots do
			if want[name] and view.contest:readyAt(brain.id, k) <= now and now >= brain.actAt and brain.random:NextNumber() < 0.12 then
				return if k == 1 then "ability1" else "ability2"
			end
		end
		return nil
	end

	if me.holding then
		brain.target = nil
		local chasers: { Vector3 } = {}
		local nearest = math.huge
		for id, other in view.contest.fighters do
			local p = if id ~= brain.id and not other.holding and not other.outUntil then view.where(id) else nil
			if p then
				local d = flat(here, p)
				nearest = math.min(nearest, d)
				if d < B.fleeFrom then
					table.insert(chasers, p)
				end
			end
		end
		local power = if nearest < 13
			then ability({ Repel = nearest < 9, Shield = true, Grip = true, Decoy = true, Wind = me.health < 55, Dash = brain.fleeTo ~= nil, Helper = true, Guard = true, Freeze = nearest < 12, Glitch = nearest < 12 })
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
			brain.fleeTo = flee(brain, here, chasers)
			brain.fleeUntil = now + brain.random:NextNumber(0.9, 1.8)
		elseif #chasers == 0 then
			brain.fleeTo = nil
		end
		return { go = brain.fleeTo }
	end

	-- Empty hands: after an object, wherever it is.
	brain.fleeTo = nil
	local target = brain.target
	local pending = me.pending
	if pending then
		return { go = view.objectAt(pending.object), object = pending.object }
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
	if object.state == "held" then
		local weapon = Config.Weapons[me.weapon]
		local power = ability({ Dash = gap > 13 and gap < 26, Helper = gap < 18, Guard = gap < 18, Freeze = gap < 12, Glitch = gap < 12, Shield = gap < 8 and me.health < 50, Wind = me.health < 50 })
		if power and ready() then
			local wish: Wish = { go = at, act = power :: any, face = at }
			return wish
		elseif gap < weapon.reach - 1.5 and now - me.hitAt >= weapon.cooldown and ready() then
			return { go = at, act = "hit", face = at }
		elseif gap > 14 and gap < 45 and canBoost and brain.random:NextNumber() < 0.08 then
			return { go = at, act = "boost" }
		end
	elseif gap > 12 and gap < 28 and (object.lockout[brain.id] or 0) <= now and brain.random:NextNumber() < 0.3 then
		local power = ability({ Magnet = true, Dash = gap < 24 })
		if power and ready() then
			local wish: Wish = { go = at, act = power :: any, face = at }
			return wish
		end
	elseif gap < Config.Contest.grabReach - 2 and (object.lockout[brain.id] or 0) <= now and ready() then
		return { go = at, act = "grab", object = target }
	end
	return { go = at, face = if gap < 14 then at else nil }
end

return BotBrain
