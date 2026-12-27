--!strict
-- What happens in the middle of some rounds (Config.Surprises): a golden moth to chase, a crown on the
-- best cocoon, and in each arena some weather of its own. Everything about one is decided here: where it
-- is, who it met, and what it pays, which is added to the round's pay at the end. The screens are only
-- told. It goes by its own clock, so an Extra Time in the middle of one changes nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Contest = require(ReplicatedStorage.Shared.Contest)
local Nav = require(ReplicatedStorage.Shared.Nav)
local Room = require(ReplicatedStorage.Shared.Room)
local Surprise = require(ReplicatedStorage.Shared.Surprise)
local Swing = require(ReplicatedStorage.Shared.Swing)
local Match = require(script.Parent.Match)

local Surprises = {}
Surprises.__index = Surprises

local HEIGHT = 6 -- how far above or below somebody it still gets them

-- How it went: who did best at it, and the number to say about it.
export type Told = { kind: string, who: string, name: string, n: number }
type Self = {
	kind: string,
	seed: number,
	from: number, -- when it begins
	ends: number,
	done: boolean,
	object: number?, -- the cocoon with the crown on it
	m: Match.Match,
	random: Random,
	pay: { [string]: number },
	hits: { [string]: number }, -- on the moth
	names: { [string]: string },
	leader: string?, -- who has hit it most (and got there first)
	thieves: { [string]: boolean }, -- who has been paid for taking the crown
	again: { [any]: number }, -- when somebody (or a cocoon) can be thrown again
	falling: { { at: Vector3, lands: number } }, -- stars, on their way down
	nextAt: number,
	told: Told?,
}
export type Surprises = typeof(setmetatable({} :: Self, Surprises))

local function level(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- `from`: when it begins. (Until then it's only been announced.)
function Surprises.new(kind: string, m: Match.Match, seed: number, from: number, random: Random): Surprises
	local about = Config.Surprises[kind]
	local self: Surprises = setmetatable({
		kind = kind,
		seed = seed,
		from = from,
		ends = if about.time then from + about.time else math.huge,
		done = false,
		object = nil,
		m = m,
		random = random,
		pay = {},
		hits = {},
		names = {},
		leader = nil,
		thieves = {},
		again = {},
		falling = {},
		nextAt = from,
		told = nil,
	} :: Self, Surprises)
	if kind == "Crown" then
		-- (The finest there is; of two the same, the one somebody has.)
		local best, bestScore: number? = nil, -1
		for id, thing in m.things do
			local object = m.contest.objects[id]
			local score = Config.Rarities[thing.rarity].order * 10 + (if object.state == "held" then 1 else 0) - id / 1000
			if score > (bestScore or -1) then
				best, bestScore = id, score
			end
		end
		self.object = best
	elseif kind == "Moth" then
		m.swung = function(id: string, now: number)
			self:swing(id, now)
		end
	end
	return self
end

local function earn(self: Surprises, id: string, amount: number)
	self.pay[id] = (self.pay[id] or 0) + amount
end

-- Somebody has swung at something: was it the moth? (A person swings at where it was on their screen.)
function Surprises.swing(self: Surprises, id: string, now: number)
	local about, m = Config.Surprises[self.kind], self.m
	local body, fighter = m.bodies[id], m.contest.fighters[id]
	local feet = body and body.feet()
	local t = now - self.from
	if not body or not fighter or not feet or not Surprise.low(t) then
		return
	end
	local back = if body.late then math.min(0.4, body.late()) else 0
	local lates: { number } = if back > 0 then { 0, back / 2, back } else { 0 }
	for _, late in lates do
		local at = Surprise.at(self.kind, self.seed, t - late)
		if Swing.meets(fighter.weapon, feet, body.facing(), at, about.reach) then
			local n = (self.hits[id] or 0) + 1
			self.hits[id] = n
			self.names[id] = body.name
			if n <= (about.most or 0) then
				earn(self, id, about.coin or 0)
			end
			if not self.leader or n > self.hits[self.leader] then
				self.leader = id
			end
			m.contest:tell({ kind = "mothHit", who = id, at = at + Vector3.new(0, Surprise.high(t - late), 0), amount = n, power = if n <= (about.most or 0) then "coin" else nil })
			return
		end
	end
end

-- Something the rules have just said: is it the crown, changing heads? (Each thief is paid once.)
function Surprises.heard(self: Surprises, event: Contest.Event)
	local who = event.who
	if self.kind == "Crown" and event.kind == "grabbed" and event.object == self.object and event.from and who and self.m.clock >= self.from then
		local new = not self.thieves[who]
		if new then
			self.thieves[who] = true
			earn(self, who, Config.Surprises.Crown.coin or 0)
		end
		local body = self.m.bodies[who]
		self.m.onEvent({ kind = "crowned", who = who, object = self.object, name = if body then body.name else "", amount = if new then Config.Surprises.Crown.coin else 0 })
	end
end

-- Whether it can move somebody just now. (Never anyone still learning: no surprise begins with one of them in
-- the round, but they can ride up in the middle of it.)
local function can(m: Match.Match, id: string): boolean
	local fighter, body = m.contest.fighters[id], m.bodies[id]
	return fighter ~= nil and not fighter.fresh and not fighter.outUntil and not m.iced[id] and not body.flying()
end

-- The whirlwind: anyone it touches goes up in the air and comes down somewhere else, still holding what
-- they had. A cocoon on the ground goes too.
local function whirl(self: Surprises, now: number, t: number)
	local about, m = Config.Surprises[self.kind], self.m
	local at, look = Surprise.at(self.kind, self.seed, t)
	local reach, throw = about.reach or 4, about.throw or 20
	m.danger = { { at = at + look * 3, reach = reach + 1 } }
	if t < 0.8 then
		return -- (still gathering itself)
	end
	local function out(far: number): Vector3
		local turn = math.atan2(look.Z, look.X) + self.random:NextNumber(-1.3, 1.3)
		return Nav.safe(math.clamp(at.X + math.cos(turn) * far, -78, 78), math.clamp(at.Z + math.sin(turn) * far, -78, 78))
	end
	for id, body in m.bodies do
		local feet = if can(m, id) then body.feet() else nil
		if feet and now >= (self.again[id] or 0) and level(feet - at).Magnitude <= reach and math.abs(feet.Y - at.Y) <= HEIGHT then
			self.again[id] = now + (about.every or 3)
			if not m.contest:parry(nil, id, now) then
				m:throw(id, out(throw))
				m.contest:tell({ kind = "whirled", who = id, at = feet })
			end
		end
	end
	for id, object in m.contest.objects do
		local there = m.things[id].at
		if object.state ~= "held" and now >= (self.again[id] or 0) and level(there - at).Magnitude <= reach and math.abs(there.Y - at.Y) <= HEIGHT then
			self.again[id] = now + (about.every or 3)
			m:blow(id, out(throw * 0.7))
		end
	end
end

-- Falling stars: a circle on the ground first, for as long as it takes to walk out of it.
local function shower(self: Surprises, now: number, t: number)
	local about, m = Config.Surprises[self.kind], self.m
	local wide, wait_ = about.reach or 6, about.wait or 1.5
	if now >= self.nextAt and t <= (about.time or 0) - wait_ then
		self.nextAt = now + (about.every or 1)
		-- (Every other one near somebody, likelier if they're holding a cocoon.)
		local at: Vector3? = nil
		if self.random:NextNumber() < 0.55 then
			local list: { Vector3 } = {}
			for id, body in m.bodies do
				local fighter = m.contest.fighters[id]
				local feet = if fighter and not fighter.outUntil then body.feet() else nil
				if feet then
					table.insert(list, feet)
					if fighter.holding then
						table.insert(list, feet)
					end
				end
			end
			if #list > 0 then
				local near = list[self.random:NextInteger(1, #list)]
				at = Nav.safe(math.clamp(near.X + self.random:NextNumber(-4, 4), -78, 78), math.clamp(near.Z + self.random:NextNumber(-4, 4), -78, 78))
			end
		end
		local spot = at or Room.Spots[self.random:NextInteger(1, #Room.Spots)]
		table.insert(self.falling, { at = spot, lands = now + wait_ })
		m.contest:tell({ kind = "star", at = spot, amount = wait_ })
	end
	m.danger = {}
	for k = #self.falling, 1, -1 do
		local star = self.falling[k]
		if now < star.lands then
			table.insert(m.danger, { at = star.at, reach = wide })
			continue
		end
		table.remove(self.falling, k)
		m.contest:tell({ kind = "starLand", at = star.at })
		for id, body in m.bodies do
			local fighter = m.contest.fighters[id]
			local feet = if can(m, id) then body.feet() else nil
			local gap = if feet then level(feet - star.at) else nil
			if feet and gap and gap.Magnitude <= wide and math.abs(feet.Y - star.at.Y) <= HEIGHT and not m.contest:parry(nil, id, now) then
				-- (Half as far with a cocoon: nobody's carried to safety by one.)
				body.push(if gap.Magnitude > 0.1 then gap.Unit else body.facing(), (about.throw or 10) * (if fighter.holding then 0.5 else 1))
				m.contest:tell({ kind = "starred", who = id })
			end
		end
		for id, object in m.contest.objects do
			local gap = level(m.things[id].at - star.at)
			if object.state ~= "held" and gap.Magnitude <= wide and math.abs(m.things[id].at.Y - star.at.Y) <= HEIGHT then
				local way = if gap.Magnitude > 0.1 then gap.Unit else Vector3.new(1, 0, 0)
				m:blow(id, Nav.safe(math.clamp(star.at.X + way.X * (wide + 3), -78, 78), math.clamp(star.at.Z + way.Z * (wide + 3), -78, 78)))
			end
		end
	end
end

-- A beat of it. False once it's over.
function Surprises.step(self: Surprises, now: number): boolean
	local m, t = self.m, now - self.from
	if now >= self.ends then
		self:over()
		return false
	elseif t < 0 then
		return true
	end
	if self.kind == "Moth" then
		m.prize = if Surprise.low(t) then Surprise.at(self.kind, self.seed, t) else nil
	elseif self.kind == "Crown" then
		m.crowned = self.object
	elseif self.kind == "Stars" then
		shower(self, now, t)
	else
		whirl(self, now, t)
	end
	return true
end

-- It's gone: the last word on it, and nobody goes on running from (or after) what isn't there.
function Surprises.over(self: Surprises)
	local m = self.m
	if self.done then
		return
	end
	self.done = true
	m.prize, m.crowned, m.swung = nil, nil, nil
	m.danger = {}
	local who = self.leader
	if self.kind == "Moth" and who then
		self.told = { kind = "Moth", who = who, name = self.names[who], n = self.hits[who] }
		earn(self, who, Config.Surprises.Moth.best or 0)
		m.onEvent({ kind = "mothOver", who = who, name = self.names[who], amount = self.hits[who] })
	end
end

-- The round is over too: `won` is who won each cocoon. What it all pays, by fighter; and who to mention.
function Surprises.finish(self: Surprises, won: { [number]: string }): ({ [string]: number }, Told?)
	self:over()
	local object = self.object
	local who = if object then won[object] else nil
	if who and self.m.clock >= self.from then
		local body = self.m.bodies[who]
		self.told = { kind = "Crown", who = who, name = if body then body.name else "", n = Config.Surprises.Crown.best or 0 }
		earn(self, who, Config.Surprises.Crown.best or 0)
	end
	return self.pay, self.told
end

return Surprises
