--!strict
-- The rules of the battle with Vespera: what she does, when it lands, who it catches, her three
-- phases and her last stand, and how the fallen get up. Pure rules with no Roblox services in them,
-- like Shared/Contest: the caller says what time it is and where everyone stands.
--
-- Everything she does is a hazard: a shape on the floor that shows itself first and hurts later, so
-- it can always be seen coming. Shapes:
--   circle  a disc                      cone    a fan in front of her (`angle` each side)
--   line    a strip from `at` along `look` (and round, if it has a `turn`)
--   sector  a slice of the whole floor  ring    a wave running outward: jump over it
-- Places are measured from the middle of her floor, which is level (Shared/Domain).

local Config = require(script.Parent.Config)
local Domain = require(script.Parent.Domain)

local V = Config.Vespera
local A = V.attacks
local new = Vector3.new

local Vespera = {}
Vespera.__index = Vespera

export type Person = {
	at: Vector3, -- where they really are
	seems: Vector3?, -- where they seem to be (a copy running); nil: where they are
	out: boolean, -- knocked out
	hidden: boolean, -- not to be picked on just now
}
export type People = { [string]: Person }
export type Hazard = {
	id: number,
	kind: string,
	shape: string,
	at: Vector3,
	look: Vector3,
	reach: number, -- a disc's size, a strip's length, how far a wave runs
	wide: number, -- a strip's width; how many degrees each side for a fan or a slice
	from: number,
	lands: number,
	ends: number,
	damage: number,
	push: number?,
	speed: number?, -- a wave's
	turn: number?, -- a strip going round, in radians a second
	every: number?, -- keeps hurting this often while it lasts
	low: boolean?, -- can be jumped over
	who: string?, -- goes where they go until it lands
	share: boolean?, -- split between everyone inside
}
type Live = Hazard & { done: boolean, hit: { [string]: number } }
export type Moth = { id: number, at: Vector3, look: Vector3, health: number, biteAt: number, near: number }
export type Drop = { id: number, at: Vector3, ends: number }
export type Bloom = { k: number, at: Vector3, charge: number, lit: boolean }
type Fighter = {
	points: number, -- how much of the work they've done
	lives: number,
	outAt: number?,
	help: number, -- 0 to 1: how nearly a friend has them up
	helpers: { [string]: boolean },
	safeTo: number, -- just caught by something
	airAt: number, -- last seen off the ground
	near: number, -- how long they've been standing right beside her
}
-- What happened: `kind` says which of these mean anything.
export type Event = {
	kind: string,
	who: string?,
	by: string?,
	hazard: Hazard?,
	name: string?,
	at: Vector3?,
	look: Vector3?,
	amount: number?,
	push: Vector3?,
	id: number?,
	time: number?,
	n: number?,
	ok: boolean?,
}
type Job = { at: number, act: () -> () }
type Self = {
	random: Random,
	now: number,
	began: number,
	phase: number, -- 1 to 3; 0 before she's come in
	state: string, -- "enter", "fight", "turn", "blooms", "last", "won", "lost"
	at: Vector3,
	look: Vector3,
	up: number, -- how high she is off the floor
	goal: Vector3?,
	high: number, -- how high she's going
	speed: number,
	health: number,
	most: number,
	level: { health: number, damage: number },
	guard: boolean, -- nothing hurts her
	openTo: number, -- her guard is down until then
	freeAt: number, -- when she does something next
	bag: { string },
	last: string,
	slashAt: number,
	bloomAt: number,
	jobs: { Job },
	hazards: { [number]: Live },
	moths: { [number]: Moth },
	drops: { [number]: Drop },
	blooms: { Bloom },
	bloomsTo: number,
	fighters: { [string]: Fighter },
	ids: number,
	reach: number, -- how much of the floor is left
	events: { Event },
	people: People,
}
export type Vespera = typeof(setmetatable({} :: Self, Vespera))

local LATE = 0.12 -- somebody's own screen is a little ahead of the server: the last step out counts
local HIGH = 13 -- up there, nobody reaches her
local ENTER, TURN = 9, 6.5 -- her coming in, and changing between phases

local function flat(v: Vector3): Vector3
	return new(v.X, 0, v.Z)
end
local function gap(a: Vector3, b: Vector3): number
	return new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function facing(from: Vector3, to: Vector3, otherwise: Vector3): Vector3
	local g = flat(to - from)
	return if g.Magnitude > 0.05 then g.Unit else otherwise
end
local function spin(v: Vector3, a: number): Vector3
	local c, s = math.cos(a), math.sin(a)
	return new(v.X * c + v.Z * s, 0, v.Z * c - v.X * s)
end
Vespera.spin = spin

function Vespera.new(random: Random, level: string?): Vespera
	return setmetatable({
		random = random,
		now = 0,
		began = 0,
		phase = 0,
		state = "enter",
		at = new(0, 0, -30),
		look = new(0, 0, 1),
		up = 34,
		goal = nil,
		high = 0,
		speed = V.glide[1],
		health = 0,
		most = 0,
		level = V.levels[level or "Normal"] or V.levels.Normal,
		guard = true,
		openTo = -math.huge,
		freeAt = math.huge,
		bag = {},
		last = "",
		slashAt = -math.huge,
		bloomAt = math.huge,
		jobs = {},
		hazards = {},
		moths = {},
		drops = {},
		blooms = {},
		bloomsTo = 0,
		fighters = {},
		ids = 0,
		reach = Domain.RADIUS,
		events = {},
		people = {},
	} :: Self, Vespera)
end

local function tell(self: Vespera, e: Event)
	table.insert(self.events, e)
end
-- What has happened since this was last asked.
function Vespera.take(self: Vespera): { Event }
	local list = self.events
	self.events = {}
	return list
end

local function count(self: Vespera): number
	local n = 0
	for _ in self.fighters do
		n += 1
	end
	return n
end

-- How hard she hits: a little softer on one or two, who have nobody (or only each other) to get them up.
function Vespera.bite(self: Vespera): number
	return self.level.damage * V.softer[math.clamp(count(self), 1, #V.softer)]
end

-- One more to fight her. She grows by what one more is worth, and keeps the wounds she has.
function Vespera.join(self: Vespera, id: string)
	if self.fighters[id] then
		return
	end
	local more = (if count(self) == 0 then V.health.first else V.health.each) * self.level.health
	local share = if self.most > 0 then self.health / self.most else 1
	self.most += more
	self.health = self.most * share
	self.fighters[id] = { points = 0, lives = V.lives, outAt = nil, help = 0, helpers = {}, safeTo = -math.huge, airAt = -math.huge, near = 0 }
end

-- Someone has gone: she's only as strong as those who are left.
function Vespera.leave(self: Vespera, id: string)
	if not self.fighters[id] then
		return
	end
	self.fighters[id] = nil
	if count(self) > 0 then
		local share = self.health / self.most
		self.most -= V.health.each * self.level.health
		self.health = self.most * share
	end
end

function Vespera.begin(self: Vespera, now: number)
	self.now, self.began = now, now
	self.freeAt = now + ENTER
	self.phase = 0
	self.state = "enter"
	self.goal, self.high = new(0, 0, -16), 0
	self.speed = 4
	tell(self, { kind = "act", name = "Enter", time = ENTER })
	tell(self, { kind = "say", name = "Enter" })
end

---------------------------------------------------------------------------------------------------
-- Small helpers
---------------------------------------------------------------------------------------------------
local function later(self: Vespera, seconds: number, act: () -> ())
	table.insert(self.jobs, { at = self.now + seconds, act = act })
end

local function step3<T>(list: { T }, phase: number): T
	return list[math.clamp(phase, 1, #list)]
end

-- Everyone on their feet, in the same order every time.
local function standing(self: Vespera, picked: boolean?): { string }
	local list: { string } = {}
	for id in self.fighters do
		local p = self.people[id]
		if p and not p.out and not (picked and p.hidden) then
			table.insert(list, id)
		end
	end
	if picked and #list == 0 then
		return standing(self, false)
	end
	table.sort(list)
	return list
end

local function spotOf(self: Vespera, id: string): Vector3
	local p = self.people[id]
	return flat(if p then p.seems or p.at else Vector3.zero)
end

local function anyone(self: Vespera): string?
	local list = standing(self, true)
	return if #list > 0 then list[self.random:NextInteger(1, #list)] else nil
end

local BASE = { shape = "circle", reach = 6, wide = 0 }
local function hazard(self: Vespera, h: { [string]: any }): Live
	self.ids += 1
	local made: any = { id = self.ids, look = self.look, from = self.now, done = false, hit = {} }
	for k, v in BASE do
		made[k] = v
	end
	for k, v in h do
		made[k] = v
	end
	made.damage *= self:bite()
	made.ends = made.ends or made.lands + 0.5
	self.hazards[made.id] = made
	-- (What's told is the same table, without what's only for the rules.)
	local seen = table.clone(made)
	seen.done, seen.hit = nil, nil
	tell(self, { kind = "hazard", hazard = seen })
	return made
end

local function act(self: Vespera, name: string, time: number)
	tell(self, { kind = "act", name = name, time = time, at = self.at, look = self.look })
end

-- Everything she had planned, forgotten: a phase has ended.
local function hush(self: Vespera)
	table.clear(self.jobs)
	table.clear(self.hazards)
	tell(self, { kind = "hush" })
end

-- Her guard down: a while when everything hurts her more.
local function open(self: Vespera, seconds: number, how: string)
	self.openTo = self.now + seconds
	self.freeAt = math.max(self.freeAt, self.now + seconds)
	self.goal = nil
	self.high = 0
	tell(self, { kind = "open", time = seconds, name = how })
end

local function hurt(self: Vespera, id: string, amount: number, from: Vector3, push: number?, name: string)
	local f, p = self.fighters[id], self.people[id]
	if not f or not p or p.out or f.safeTo > self.now then
		return
	end
	-- (Caught once, not three times over by three things that land together.)
	f.safeTo = self.now + 0.6
	tell(self, { kind = "hurt", who = id, amount = amount, name = name, push = if push then facing(from, p.at, -self.look) * push else nil })
end

---------------------------------------------------------------------------------------------------
-- What she does. Each says how long she's busy with it.
---------------------------------------------------------------------------------------------------
local DO: { [string]: (self: Vespera, warn: number) -> number } = {}

-- Round about her: for anyone who thinks standing beside her is a plan.
function DO.Slash(self, warn)
	local a = A.Slash
	act(self, "Slash", warn)
	hazard(self, { kind = "Slash", at = flat(self.at), reach = a.reach, lands = self.now + warn, damage = a.damage, push = a.push })
	self.slashAt = self.now
	return warn + 0.5
end

-- Petals, falling where people stand and here and there about them.
function DO.Petals(self, warn)
	local a = A.Petals
	local waves = step3(a.waves, self.phase)
	act(self, "Petals", warn + (waves - 1) * 1.05)
	for w = 1, waves do
		later(self, (w - 1) * 1.05, function()
			local people = standing(self, true)
			for _, id in people do
				hazard(self, { kind = "Petals", at = Domain.within(spotOf(self, id), self.reach - 3), reach = a.reach, lands = self.now + warn, damage = a.damage })
			end
			for _ = 1, 2 + self.phase + #people // 2 do
				local near = if #people > 0 then spotOf(self, people[self.random:NextInteger(1, #people)]) else Vector3.zero
				local out = spin(new(0, 0, 1), self.random:NextNumber(0, math.pi * 2)) * self.random:NextNumber(11, 26)
				hazard(self, { kind = "Petals", at = Domain.within(near + out, self.reach - 4), reach = a.reach, lands = self.now + warn, damage = a.damage })
			end
		end)
	end
	return warn + (waves - 1) * 1.05 + 0.3
end

-- One beat of her wings: a gale in front of her. Behind her is safe, and she's tired afterwards.
function DO.Gust(self, warn)
	local a = A.Gust
	local waves = step3(a.waves, self.phase)
	for w = 1, waves do
		later(self, (w - 1) * (warn + 0.35), function()
			local id = anyone(self)
			if id then
				self.look = facing(self.at, spotOf(self, id), self.look)
			end
			act(self, "Gust", warn)
			hazard(self, { kind = "Gust", shape = "cone", at = flat(self.at), look = self.look, reach = a.reach, wide = a.angle, lands = self.now + warn, damage = a.damage, push = a.push })
		end)
	end
	local all = waves * (warn + 0.35)
	later(self, all, function()
		open(self, V.down, "Tired")
	end)
	return all + 0.1
end

-- Waves of dusk running out across the floor: jump.
function DO.Ring(self, warn)
	local a = A.Ring
	local waves = step3(a.waves, self.phase)
	act(self, "Ring", warn + (waves - 1) * a.every)
	for w = 1, waves do
		later(self, (w - 1) * a.every, function()
			hazard(self, { kind = "Ring", shape = "ring", at = flat(self.at), reach = Domain.RADIUS * 1.6, speed = a.speed, lands = self.now + warn, ends = self.now + warn + Domain.RADIUS * 1.6 / a.speed, damage = a.damage, low = true })
		end)
	end
	return warn + (waves - 1) * a.every + 0.8
end

-- Moths out of the dark. Each leaves a drop of nectar when it's knocked down.
function DO.Brood(self, warn)
	local a = A.Brood
	act(self, "Brood", warn + 0.4)
	later(self, warn, function()
		local alive = 0
		for _ in self.moths do
			alive += 1
		end
		local n = math.min(a.most - alive, 1 + math.ceil(#standing(self) * 0.9))
		for k = 1, n do
			self.ids += 1
			local out = spin(self.look, k / n * math.pi * 2 + 0.4)
			self.moths[self.ids] = { id = self.ids, at = Domain.within(self.at + out * 9, self.reach - 4), look = out, health = a.health * self.level.health, biteAt = self.now + 1.5, near = 0 }
			tell(self, { kind = "moth", id = self.ids, at = self.moths[self.ids].at })
		end
	end)
	return warn + 0.6
end

-- Beams of light turning about the middle of the floor: go round with them, or jump.
function DO.Beams(self, warn)
	local a = A.Beams
	local n = step3(a.beams, self.phase)
	self.goal, self.speed = Vector3.zero, 40
	local there = gap(self.at, Vector3.zero) / 40 + 0.2
	later(self, there, function()
		act(self, "Beams", warn + a.time)
		local id = anyone(self)
		local first = facing(Vector3.zero, if id then spotOf(self, id) else self.look, self.look)
		local way = if self.random:NextNumber() < 0.5 then 1 else -1
		for k = 1, n do
			-- (They begin away from whoever she's looking at.)
			hazard(self, { kind = "Beams", shape = "line", at = Vector3.zero, look = spin(first, (k - 0.5) / n * math.pi * 2), reach = Domain.RADIUS, wide = a.wide, lands = self.now + warn, ends = self.now + warn + a.time, damage = a.damage, turn = a.turn * way, every = 0.8, low = true })
		end
	end)
	return there + warn + a.time + 0.3
end

-- Her sorrow, on one of them: too heavy for one, light for a few. Stand together.
function DO.Mark(self, warn)
	local a = A.Mark
	local people = standing(self, true)
	local all = #standing(self)
	act(self, "Mark", 1.2)
	for k = 1, if all >= 6 then 2 else 1 do
		local id = table.remove(people, if #people > 0 then self.random:NextInteger(1, #people) else 1)
		if id then
			hazard(self, { kind = "Mark", at = spotOf(self, id), reach = a.reach, lands = self.now + warn, damage = a.damage * math.min(4, math.ceil(all / k)), who = id, share = true })
		end
	end
	return warn + 0.4
end

-- A slice of the garden withers for a while.
function DO.Thorns(self, warn)
	local a = A.Thorns
	local id = anyone(self)
	local look = facing(Vector3.zero, if id then spotOf(self, id) else self.look, self.look)
	act(self, "Thorns", warn)
	hazard(self, { kind = "Thorns", shape = "sector", at = Vector3.zero, look = look, reach = Domain.RADIUS, wide = a.angle, lands = self.now + warn, ends = self.now + warn + a.time, damage = a.damage, every = 0.9 })
	return 1.6 -- (she carries on while it lasts)
end

-- Right across the floor and out the other side, once for each wave.
function DO.Dive(self, warn)
	local a = A.Dive
	local waves = step3(a.waves, self.phase)
	local each = warn + 0.75
	self.high = 7
	for w = 1, waves do
		later(self, 0.5 + (w - 1) * each, function()
			local id = anyone(self)
			local to = if id then spotOf(self, id) else Vector3.zero
			self.look = facing(self.at, to, self.look)
			local from = flat(self.at)
			-- (To the far edge.)
			local b = from:Dot(self.look)
			local long = -b + math.sqrt(math.max(0, b * b - from:Dot(from) + (self.reach - 6) ^ 2))
			act(self, "Dive", warn)
			hazard(self, { kind = "Dive", shape = "line", at = from, look = self.look, reach = long, wide = a.wide, lands = self.now + warn, damage = a.damage, push = a.push })
			later(self, warn - 0.05, function()
				self.goal, self.speed = from + self.look * long, long / 0.35
				self.high = 1
			end)
		end)
	end
	later(self, 0.5 + waves * each, function()
		open(self, V.down, "Tired")
	end)
	return 0.6 + waves * each
end

-- From high over the middle: arms of falling light, turning. The way through turns with them.
function DO.Storm(self, warn)
	local a = A.Storm
	local waves = step3(a.waves, self.phase)
	self.goal, self.speed, self.high = Vector3.zero, 34, HIGH
	local first = self.random:NextNumber(0, math.pi * 2)
	local way = if self.random:NextNumber() < 0.5 then 1 else -1
	later(self, 1.2, function()
		act(self, "Storm", warn + (waves - 1) * a.every)
	end)
	for w = 0, waves - 1 do
		later(self, 1.2 + w * a.every, function()
			for arm = 0, 2 do
				for k, far in { 9, 21, 33, 45, 57, 69 } do
					if far < self.reach then
						local turn = first + way * w * math.rad(21) + arm * math.pi * 2 / 3 + k * 0.16
						hazard(self, { kind = "Storm", at = spin(new(0, 0, 1), turn) * far, reach = a.reach, lands = self.now + warn, damage = a.damage })
					end
				end
			end
		end)
	end
	later(self, 1.2 + (waves - 1) * a.every + warn, function()
		open(self, V.down, "Tired")
	end)
	return 1.3 + (waves - 1) * a.every + warn
end

-- What each phase chooses from. (Never the same twice running, and everything before anything again.)
local BAGS: { { string } } = {
	{ "Petals", "Gust", "Ring", "Brood" },
	{ "Petals", "Gust", "Ring", "Brood", "Beams", "Thorns", "Mark" },
	{ "Petals", "Ring", "Brood", "Beams", "Mark", "Dive", "Storm", "Dive" },
}
Vespera.BAGS = BAGS

local function pick(self: Vespera): string
	if #self.bag == 0 then
		self.bag = table.clone(BAGS[self.phase])
		for i = #self.bag, 2, -1 do
			local j = self.random:NextInteger(1, i)
			self.bag[i], self.bag[j] = self.bag[j], self.bag[i]
		end
		if self.bag[#self.bag] == self.last then
			table.insert(self.bag, 1, table.remove(self.bag) :: string)
		end
	end
	local name = table.remove(self.bag) :: string
	-- (Alone, there's nobody to share her sorrow with.)
	if name == "Mark" and #standing(self) < 2 then
		name = "Petals"
	end
	self.last = name
	return name
end

---------------------------------------------------------------------------------------------------
-- The blooms: she can't be hurt until they're all lit
---------------------------------------------------------------------------------------------------
local function grow(self: Vespera, last: boolean)
	local a = if last then A.Eclipse else A.Blooms
	hush(self)
	self.state = if last then "last" else "blooms"
	self.guard = true
	self.goal, self.speed, self.high = Vector3.zero, 30, HIGH
	self.openTo = -math.huge
	table.clear(self.moths)
	local n = math.clamp(1 + math.ceil(#standing(self) / 2), 2, 4)
	self.blooms = {}
	for _, k in Domain.BLOOMS[n] do
		table.insert(self.blooms, { k = k, at = Domain.Blooms[k], charge = 0, lit = false })
	end
	self.bloomsTo = self.now + a.time
	self.freeAt = math.huge
	act(self, if last then "Eclipse" else "Guard", a.time)
	tell(self, { kind = "say", name = if last then "Last" else "Blooms" })
	tell(self, { kind = "blooms", n = n, time = a.time, ok = last })
	-- (A few petals, to keep everyone moving.)
	for w = 1, math.floor((a.time - 5) / 3.4) do
		later(self, w * 3.4, function()
			local id = anyone(self)
			if id then
				hazard(self, { kind = "Petals", at = Domain.within(spotOf(self, id), self.reach - 3), reach = A.Petals.reach, lands = self.now + 1.7, damage = A.Petals.damage * 0.7 })
			end
		end)
	end
end

local function finish(self: Vespera, won: boolean)
	hush(self)
	self.state = if won then "won" else "lost"
	self.blooms = {}
	table.clear(self.moths)
	table.clear(self.drops)
	self.freeAt = math.huge
	self.guard = true
	if won then
		self.health = 0
		self.goal, self.high = Vector3.zero, 0
	end
	act(self, if won then "Fall" else "Triumph", 8)
	tell(self, { kind = "say", name = if won then "Fall" else "Triumph" })
	tell(self, { kind = "over", ok = won })
end

local function bloomed(self: Vespera, dt: number)
	local last = self.state == "last"
	local a = if last then A.Eclipse else A.Blooms
	local all = true
	for _, b in self.blooms do
		if not b.lit then
			local near = 0
			for id, f in self.fighters do
				local p = self.people[id]
				if p and not p.out and gap(p.at, b.at) <= a.reach and p.at.Y < 9 then
					near += 1
					f.points += dt * 14
				end
			end
			if near > 0 then
				-- (Two are quicker than one.)
				b.charge = math.min(1, b.charge + dt / a.charge * (1 + (near - 1) * 0.35))
				if b.charge >= 1 then
					b.lit = true
					tell(self, { kind = "lit", n = b.k, at = b.at })
				end
			else
				b.charge = math.max(0, b.charge - dt * 0.12)
			end
		end
		all = all and b.lit
	end
	if all then
		self.blooms = {}
		tell(self, { kind = "bloomsDone", ok = true })
		if last then
			finish(self, true)
			return
		end
		hush(self)
		self.state, self.guard = "fight", false
		self.freeAt = self.now
		open(self, V.stun, "Stunned")
		tell(self, { kind = "say", name = "Stunned" })
	elseif self.now >= self.bloomsTo then
		self.blooms = {}
		tell(self, { kind = "bloomsDone", ok = false })
		hush(self)
		for id in self.fighters do
			hurt(self, id, a.damage * self:bite(), self.at, nil, "Night")
		end
		tell(self, { kind = "night" })
		self.state, self.guard = "fight", false
		self.high = 0
		self.freeAt = self.now + 2.5
		if last then
			self.health = math.min(self.most, self.health + self.most * A.Eclipse.heals)
		end
	end
	-- (And again, later in the phase.)
	self.bloomAt = self.now + 55
end

---------------------------------------------------------------------------------------------------
-- Phases
---------------------------------------------------------------------------------------------------
local function enter(self: Vespera, phase: number)
	self.phase = phase
	self.state, self.guard = "fight", false
	self.bag = {}
	self.high = 0
	self.speed = V.glide[phase]
	self.freeAt = self.now + 1
	self.bloomAt = if phase == 2 then self.now + 6 elseif phase == 3 then self.now + 48 else math.huge
end

local function turn(self: Vespera, phase: number)
	hush(self)
	self.state, self.guard = "turn", true
	self.openTo = -math.huge
	self.goal, self.speed, self.high = Vector3.zero, 26, 9
	self.freeAt = self.now + TURN
	act(self, if phase == 3 then "Transform" else "Rage", TURN)
	tell(self, { kind = "say", name = "Phase" .. phase })
	tell(self, { kind = "phase", n = phase, time = TURN })
	if phase == 3 then
		-- The outside of the floor falls away: it says so first.
		hazard(self, { kind = "Collapse", shape = "edge", at = Vector3.zero, reach = Domain.RADIUS, wide = Domain.INNER, lands = self.now + TURN - 1.2, damage = 20 })
		later(self, TURN - 1.2, function()
			self.reach = Domain.INNER
			tell(self, { kind = "collapse" })
		end)
	end
end

-- Hits land on her until the edge of a phase, never past it: every phase is always fought.
local function floorOf(self: Vespera): number
	return self.most * (if self.phase <= 1 then V.edges[1] elseif self.phase == 2 then V.edges[2] else V.last)
end

-- Somebody hits her. "hit", "guard" (nothing gets through just now) or "miss".
function Vespera.strike(self: Vespera, id: string, damage: number, now: number): string
	local f = self.fighters[id]
	if not f or self.state == "won" or self.state == "lost" or self.phase == 0 then
		return "miss"
	elseif self.guard or self.up > 5 then
		return "guard"
	end
	local dealt = math.min(self.health - floorOf(self), damage * (if self.openTo > now then V.open else 1))
	self.health -= dealt
	f.points += dealt
	tell(self, { kind = "struck", who = id, amount = dealt, ok = self.openTo > now })
	if self.health <= floorOf(self) + 1e-6 then
		self.now = now
		if self.phase < 3 then
			turn(self, self.phase + 1)
		else
			grow(self, true)
		end
	end
	return "hit"
end

function Vespera.swat(self: Vespera, id: string, moth: number, damage: number, now: number): string
	local m, f = self.moths[moth], self.fighters[id]
	if not m or not f then
		return "miss"
	end
	m.health -= damage
	tell(self, { kind = "swatted", who = id, id = moth, at = m.at, ok = m.health <= 0 })
	if m.health <= 0 then
		self.moths[moth] = nil
		f.points += 10
		self.ids += 1
		self.drops[self.ids] = { id = self.ids, at = flat(m.at), ends = now + 16 }
		tell(self, { kind = "drop", id = self.ids, at = flat(m.at) })
	end
	return "hit"
end

---------------------------------------------------------------------------------------------------
-- Every beat
---------------------------------------------------------------------------------------------------
-- Is this place inside a hazard that's on the floor?
function Vespera.inside(h: Hazard, at: Vector3, now: number): boolean
	local g = flat(at - h.at)
	if h.shape == "circle" then
		return g.Magnitude <= h.reach
	elseif h.shape == "edge" then
		return g.Magnitude > h.wide
	elseif h.shape == "cone" or h.shape == "sector" then
		return g.Magnitude <= h.reach and (g.Magnitude < 2 or g.Unit:Dot(h.look) >= math.cos(math.rad(h.wide)))
	elseif h.shape == "line" then
		local look = if h.turn then spin(h.look, h.turn * math.max(0, now - h.lands)) else h.look
		local along = g:Dot(look)
		return along >= -1 and along <= h.reach and (g - look * along).Magnitude <= h.wide / 2 + 0.8
	end
	return false
end

local function land(self: Vespera, h: Live, now: number)
	if h.share then
		-- (Everyone under it takes a part.)
		local under: { string } = {}
		for _, id in standing(self) do
			if Vespera.inside(h, self.people[id].at, now) then
				table.insert(under, id)
			end
		end
		for _, id in under do
			hurt(self, id, math.min(A.Mark.most * self:bite(), h.damage / #under), h.at, nil, h.kind)
			if #under > 1 then
				self.fighters[id].points += 8
			end
		end
		tell(self, { kind = "shared", at = h.at, n = #under })
		return
	end
	for _, id in standing(self) do
		if Vespera.inside(h, self.people[id].at, now) then
			-- (Off to the side of a strip, not along it.)
			local from = h.at
			if h.shape == "line" then
				local g = flat(self.people[id].at - h.at)
				from = h.at + h.look * g:Dot(h.look)
			end
			hurt(self, id, h.damage, from, h.push, h.kind)
		end
	end
end

local function hazards(self: Vespera, now: number)
	for id, h in self.hazards do
		if h.who and now < h.lands then
			local p = self.people[h.who]
			if p and not p.out then
				h.at = flat(p.at)
			end
		end
		if h.shape == "ring" then
			local front = (now - h.lands) * (h.speed or 1)
			for _, who in standing(self) do
				local f, far = self.fighters[who], gap(self.people[who].at, h.at)
				local passed = h.hit[who]
				if not passed and front >= far and far > 3 then
					h.hit[who] = now
				elseif passed and passed > 0 and now >= passed + 0.2 then
					h.hit[who] = -1
					if f.airAt < passed - 0.25 then
						hurt(self, who, h.damage, h.at, h.push, h.kind)
					end
				end
			end
		elseif h.every then
			if now >= h.lands + LATE and now <= h.ends then
				for _, who in standing(self) do
					local p = self.people[who]
					if now - (h.hit[who] or -math.huge) >= h.every and not (h.low and now - self.fighters[who].airAt < 0.2) and Vespera.inside(h, p.at, now) and gap(p.at, h.at) > 3 then
						h.hit[who] = now
						hurt(self, who, h.damage, h.at, h.push, h.kind)
					end
				end
			end
		elseif not h.done and now >= h.lands + LATE then
			h.done = true
			land(self, h, now)
		end
		if now > h.ends + 0.3 then
			self.hazards[id] = nil
		end
	end
end

local function moths(self: Vespera, now: number, dt: number)
	local a = A.Brood
	local people = standing(self, true)
	for _, m in self.moths do
		local target: string?, best = nil, math.huge
		for _, id in people do
			local far = gap(spotOf(self, id), m.at)
			if far < best then
				target, best = id, far
			end
		end
		if target then
			local to = spotOf(self, target)
			m.look = facing(m.at, to, m.look)
			-- (They keep out of each other's way.)
			local apart = Vector3.zero
			for _, other in self.moths do
				local g = flat(m.at - other.at)
				if other ~= m and g.Magnitude < 5 and g.Magnitude > 0.01 then
					apart += g.Unit * 0.7
				end
			end
			if best > 3 then
				m.at = Domain.within(m.at + (m.look + apart) * a.run * dt, self.reach - 2)
				m.near = math.max(0, m.near - dt)
			else
				m.near += dt
			end
			local p = self.people[target]
			-- (Right beside somebody for a moment before it bites.)
			if m.near >= 0.55 and now >= m.biteAt and p.at.Y < 6 and gap(p.at, m.at) < 5 then
				m.biteAt, m.near = now + 1.9, 0
				tell(self, { kind = "bite", id = m.id, who = target })
				hurt(self, target, a.damage * self:bite(), m.at, nil, "Brood")
			end
		end
	end
	for id, d in self.drops do
		for _, who in standing(self) do
			if gap(self.people[who].at, d.at) < 4.5 then
				self.drops[id] = nil
				tell(self, { kind = "nectar", who = who, id = id, amount = V.nectar })
				break
			end
		end
		if self.drops[id] and now > d.ends then
			self.drops[id] = nil
			tell(self, { kind = "dried", id = id })
		end
	end
end

-- The fallen: a friend standing over them gets them up, or they manage it by themselves, so many times.
local function fallen(self: Vespera, now: number, dt: number)
	for id, f in self.fighters do
		local p = self.people[id]
		if not p or not p.out then
			f.outAt, f.help = nil, 0
			table.clear(f.helpers)
			continue
		end
		local since = f.outAt or now
		f.outAt = since
		local hands = 0
		for _, other in standing(self) do
			if other ~= id and gap(self.people[other].at, p.at) <= V.reach then
				hands += 1
				f.helpers[other] = true
			end
		end
		f.help = if hands > 0 then f.help + dt / V.rescue * (1 + (hands - 1) * 0.4) else math.max(0, f.help - dt * 0.3)
		if f.help >= 1 then
			for other in f.helpers do
				local h = self.fighters[other]
				if h then
					h.points += 30
				end
				tell(self, { kind = "rescued", who = id, by = other })
			end
			f.outAt, f.help = nil, 0
			table.clear(f.helpers)
			tell(self, { kind = "up", who = id, amount = 0.7 })
		elseif f.lives > 0 and now - since >= V.back then
			f.lives -= 1
			f.outAt, f.help = nil, 0
			tell(self, { kind = "up", who = id, amount = 0.6, n = f.lives })
		end
	end
end

-- Can anyone still get up? If not, the night has won.
local function hopeless(self: Vespera): boolean
	for id, f in self.fighters do
		local p = self.people[id]
		if not p or not p.out or f.lives > 0 then
			return false
		end
	end
	return next(self.fighters) ~= nil
end

local function glide(self: Vespera, dt: number)
	self.up += math.clamp(self.high - self.up, -26 * dt, 22 * dt)
	local goal = self.goal
	if goal then
		local g = flat(goal - self.at)
		local far = self.speed * dt
		if g.Magnitude <= far then
			self.at, self.goal = flat(goal), nil
		else
			self.at += g.Unit * far
		end
	end
end

function Vespera.step(self: Vespera, now: number, dt: number, people: People)
	self.now, self.people = now, people
	for id, f in self.fighters do
		local p = people[id]
		if p and p.at.Y > 1.3 then
			f.airAt = now
		end
	end
	if self.state == "won" or self.state == "lost" then
		glide(self, dt)
		return
	end
	-- (Jobs can add jobs: only the ones here now, soonest first.)
	local due: { Job } = {}
	for i = #self.jobs, 1, -1 do
		if self.jobs[i].at <= now then
			table.insert(due, table.remove(self.jobs, i) :: Job)
		end
	end
	table.sort(due, function(a, b)
		return a.at < b.at
	end)
	for _, job in due do
		job.act()
	end
	glide(self, dt)
	hazards(self, now)
	moths(self, now, dt)
	fallen(self, now, dt)
	if self.state == "blooms" or self.state == "last" then
		bloomed(self, dt)
		if (self.state :: string) == "won" then
			return
		end
	end
	if hopeless(self) or now - self.began > V.limit then
		finish(self, false)
		return
	end
	-- Standing right beside her.
	local hugged = false
	for id, f in self.fighters do
		local p = people[id]
		f.near = if p and not p.out and gap(p.at, self.at) < 12 then f.near + dt else 0
		hugged = hugged or f.near > 3.4
	end
	if self.state == "fight" and self.phase > 0 and self.openTo <= now then
		-- She turns to whoever's nearest, and drifts after them between one thing and the next.
		local best: string?, bestFar = nil, math.huge
		for _, id in standing(self, true) do
			local far = gap(spotOf(self, id), self.at)
			if far < bestFar then
				best, bestFar = id, far
			end
		end
		if best and now >= self.freeAt - V.rest[self.phase] and #self.jobs == 0 then
			local to = spotOf(self, best)
			self.look = facing(self.at, to, self.look)
			if bestFar > 9 then
				self.speed = V.glide[self.phase]
				self.goal = Domain.within(to - self.look * 8, self.reach - 8)
			else
				self.goal = nil
			end
		end
	end
	if now >= self.freeAt then
		if self.state == "enter" then
			enter(self, 1)
			tell(self, { kind = "phase", n = 1, time = 0 })
		elseif self.state == "turn" then
			enter(self, self.phase + 1)
		elseif self.state == "fight" and #standing(self) > 0 then
			self.high = 0
			if now >= self.bloomAt and self.up < 1 then
				grow(self, false)
				return
			end
			local name = if hugged and now - self.slashAt > 9 then "Slash" else pick(self)
			self.goal = nil
			local busy = DO[name](self, step3(A[name].warn, self.phase))
			self.freeAt = now + busy + V.rest[self.phase] * (if name == "Slash" then 0.5 else 1)
		end
	end
end

-- Whether somebody did enough of it to be rewarded.
function Vespera.earned(self: Vespera, id: string): boolean
	local f = self.fighters[id]
	return f ~= nil and f.points >= self.most / math.max(1, count(self)) * V.part
end

-- How far a battle got: 1 to 3.
function Vespera.reached(self: Vespera): number
	return math.clamp(self.phase, 1, 3)
end

return Vespera
