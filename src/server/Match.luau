--!strict
-- One round being played: the rules (Shared/Contest), where everyone is, and what a press of a
-- button turns into. It works through "bodies", so it doesn't care whether a fighter is a player,
-- a computer player or a stand-in in a test, and it touches no Roblox service itself.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Contest = require(ReplicatedStorage.Shared.Contest)
local Nav = require(ReplicatedStorage.Shared.Nav)
local Room = require(ReplicatedStorage.Shared.Room)
local Stats = require(ReplicatedStorage.Shared.Stats)
local BotBrain = require(ReplicatedStorage.Shared.BotBrain)

local C = Config.Contest

local Match = {}
Match.__index = Match

export type Body = {
	id: string,
	name: string,
	bot: boolean,
	feet: () -> Vector3?, -- where they stand (nil: no character just now)
	facing: () -> Vector3, -- level, one long
	walk: (to: Vector3?, face: Vector3?) -> (), -- computer players only
	pace: (speed: number) -> (),
	push: (direction: Vector3, distance: number) -> (),
	fling: (from: Vector3, to: Vector3) -> (), -- off a launch pad
	flying: () -> boolean,
	place: (at: Vector3, look: Vector3) -> (), -- put down somewhere else
	still: (on: boolean) -> (), -- held where they are (knocked out)
}
export type Thing = { id: number, rarity: string, at: Vector3 }
export type Report = {
	grabs: { [number]: number },
	atTen: { [number]: string }, -- who'd have won each object with ten seconds left
	won: { [number]: string },
	held: { [string]: number }, -- seconds each fighter held something
	hitsOn: { [string]: number },
	outs: { [string]: number },
}

type Path = { to: Vector3, points: { Vector3 }, k: number, at: number }
type Self = {
	contest: Contest.Contest,
	bodies: { [string]: Body },
	things: { [number]: Thing },
	brains: { [string]: BotBrain.Brain },
	paths: { [string]: Path },
	lastFeet: { [string]: Vector3 }, -- where each was last seen standing
	paces: { [string]: number }, -- the speed each was last set to
	padAt: { [string]: number },
	portalUsed: boolean,
	stations: { { at: Vector3, readyAt: number, power: string } },
	random: Random,
	report: Report,
	onEvent: (event: Contest.Event) -> (),
}
export type Match = typeof(setmetatable({} :: Self, Match))

local MIDDLE = Vector3.new(0, 3, 0) -- from someone's feet to their middle
local LIFT = Vector3.new(0, 1.5, 0) -- from the floor to the middle of an object

local function level(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Match.new(random: Random, onEvent: (event: Contest.Event) -> ()): Match
	local self: Match
	self = setmetatable({
		contest = Contest.new(function(who: string, object: number): boolean
			local body = self.bodies[who]
			local feet = body and body.feet()
			return feet ~= nil and (feet + MIDDLE - self:objectAt(object) - LIFT).Magnitude <= C.grabReach
		end),
		bodies = {},
		things = {},
		brains = {},
		paths = {},
		lastFeet = {},
		paces = {},
		padAt = {},
		portalUsed = false,
		stations = {},
		random = random,
		report = { grabs = {}, atTen = {}, won = {}, held = {}, hitsOn = {}, outs = {} },
		onEvent = onEvent,
	} :: Self, Match)
	for _, at in Room.Stations do
		table.insert(self.stations, { at = at, readyAt = 0, power = self:nextPower() })
	end
	return self
end

-- What a power station holds next.
function Match.nextPower(self: Match): string
	local names = {}
	for name in Config.Arena.powers do
		table.insert(names, name)
	end
	table.sort(names)
	return names[self.random:NextInteger(1, #names)]
end

function Match.addFighter(self: Match, body: Body, levels: Stats.Levels, k: number, weapon: string?)
	local stats = Stats.of(levels)
	self.bodies[body.id] = body
	self.contest:addFighter(body.id, stats, weapon)
	self.report.held[body.id] = 0
	self.report.hitsOn[body.id] = 0
	self.report.outs[body.id] = 0
	if body.bot then
		self.brains[body.id] = BotBrain.new(body.id, k, self.random)
	end
	self.paces[body.id] = stats.run
	body.pace(stats.run)
end

function Match.addThing(self: Match, thing: Thing)
	self.things[thing.id] = thing
	self.contest:addObject(thing.id)
end

function Match.removeFighter(self: Match, id: string, now: number)
	self.contest:removeFighter(id, now)
	self:settle()
	self.bodies[id] = nil
	self.brains[id] = nil
	self.paths[id] = nil
	self.paces[id] = nil
end

-- Where an object is, at floor height (held: where its holder stands).
function Match.objectAt(self: Match, id: number): Vector3
	local object = self.contest.objects[id]
	local holder = object and object.holder
	local body = if holder then self.bodies[holder] else nil
	local feet = body and body.feet()
	return feet or (if holder then self.lastFeet[holder] else nil) or self.things[id].at
end

function Match.open(self: Match)
	self.contest.open = true
end

-- Who a swing would land on, nearest first (holders before anyone else).
function Match.inFront(self: Match, id: string): { string }
	local body, fighter = self.bodies[id], self.contest.fighters[id]
	local feet = body and body.feet()
	if not body or not fighter or not feet then
		return {}
	end
	local weapon = Config.Weapons[fighter.weapon]
	local look = body.facing()
	local found: { { id: string, score: number } } = {}
	for other, there in self.bodies do
		local at = if other ~= id then there.feet() else nil
		local them = self.contest.fighters[other]
		if at and them and not them.outUntil then
			local gap = level(at - feet)
			local far = gap.Magnitude
			local ahead = far < 3 or gap.Unit:Dot(look) >= weapon.cone
			if far <= weapon.reach and math.abs(at.Y - feet.Y) <= C.height and ahead and Room.sees(feet, at) then
				table.insert(found, { id = other, score = far + (if them.holding then 0 else 100) })
			end
		end
	end
	table.sort(found, function(a, b)
		return if a.score ~= b.score then a.score < b.score else a.id < b.id
	end)
	local out = {}
	for _, f in found do
		table.insert(out, f.id)
	end
	return out
end

-- The nearest object a fighter could pick up from where they stand.
function Match.nearest(self: Match, id: string, now: number): number?
	local body = self.bodies[id]
	local feet = body and body.feet()
	if not feet then
		return nil
	end
	local best: number?, bestFar = nil, C.grabReach
	for objectId, object in self.contest.objects do
		if object.state ~= "held" and (object.lockout[id] or -math.huge) <= now then
			local far = (feet + MIDDLE - self:objectAt(objectId) - LIFT).Magnitude
			if far <= bestFar then
				best, bestFar = objectId, far
			end
		end
	end
	return best
end

-- Everyone near a point is pushed away from it.
function Match.blast(self: Match, id: string, reach: number, distance: number): { string }
	local body = self.bodies[id]
	local feet = body and body.feet()
	local moved = {}
	if not body or not feet then
		return moved
	end
	for other, there in self.bodies do
		local at = if other ~= id then there.feet() else nil
		local them = self.contest.fighters[other]
		if at and them and not them.outUntil then
			local gap = level(at - feet)
			if gap.Magnitude <= reach and math.abs(at.Y - feet.Y) <= C.height then
				there.push(if gap.Magnitude > 0.1 then gap.Unit else body.facing(), distance)
				table.insert(moved, other)
			end
		end
	end
	return moved
end

-- A button pressed: "grab", "action" (swing with empty hands, shove while holding), "boost" or "drop".
function Match.press(self: Match, id: string, button: string, now: number, objectId: number?)
	local fighter, body = self.contest.fighters[id], self.bodies[id]
	local feet = body and body.feet()
	if not fighter or not feet or fighter.outUntil then
		return
	end
	if button == "grab" then
		local object = objectId or self:nearest(id, now)
		if object then
			self.contest:grab(id, object, now)
		end
	elseif button == "drop" then
		self.contest:drop(id, now)
	elseif button == "boost" then
		self.contest:boost(id, now)
	elseif button == "action" then
		if fighter.holding then
			if self.contest:shove(id, now) then
				self:blast(id, C.shoveReach, fighter.stats.shove)
			end
		elseif self.contest:canHit(id, now) then
			local weapon = Config.Weapons[fighter.weapon]
			local targets = self:inFront(id)
			local held: { [string]: boolean } = {}
			for _, target in targets do
				held[target] = self.contest.fighters[target].holding ~= nil
			end
			local did: { [string]: string } = self.contest:hit(id, targets, now) or ({} :: { [string]: string })
			for target, result in did do
				local there = self.bodies[target]
				local at = there and there.feet()
				if there and at and result ~= "miss" then
					self.report.hitsOn[target] += 1
					if result == "hurt" or result == "loose" then
						-- (A holder is knocked half as far: a hit shouldn't carry them to safety.)
						local gap = level(at - feet)
						there.push(if gap.Magnitude > 0.1 then gap.Unit else body.facing(), weapon.knock * (if held[target] then 0.5 else 1))
					end
				end
			end
		end
	end
	self:settle()
end

-- The arrival point furthest from everyone.
function Match.quietest(self: Match): Vector3
	local best, clearest = Room.Arrivals[1], -1
	for _, at in Room.Arrivals do
		local nearest = math.huge
		for id, body in self.bodies do
			local fighter = self.contest.fighters[id]
			local feet = if fighter and not fighter.outUntil then body.feet() else nil
			if feet then
				nearest = math.min(nearest, (feet - at).Magnitude)
			end
		end
		if nearest > clearest then
			best, clearest = at, nearest
		end
	end
	return best
end

-- What the rules decided, carried out: where a loose object lies, and how fast everyone goes.
function Match.settle(self: Match)
	for _, event in self.contest:take() do
		if event.kind == "loose" and event.object and event.from then
			local body = self.bodies[event.from]
			local feet = (body and body.feet()) or self.lastFeet[event.from]
			if feet then
				self.things[event.object].at = Nav.safe(feet.X, feet.Z)
			end
		elseif event.kind == "grabbed" and event.object then
			self.report.grabs[event.object] = (self.report.grabs[event.object] or 0) + 1
		end
		self.onEvent(event)
		-- Knocked out: wrapped up at the quietest edge of the arena until they're ready.
		local target = event.target
		if event.kind == "out" and target and self.bodies[target] then
			self.report.outs[target] += 1
			local home = self:quietest()
			self.bodies[target].place(home, -home)
			self.bodies[target].still(true)
			self.lastFeet[target] = home
			self.paths[target] = nil
		elseif event.kind == "back" and event.who and self.bodies[event.who] then
			self.bodies[event.who].still(false)
		end
	end
end

local function follow(self: Match, body: Body, wish: BotBrain.Wish, now: number)
	if body.flying() then
		return
	end
	local feet, go = body.feet(), wish.go
	if not feet or not go then
		self.paths[body.id] = nil
		body.walk(nil, wish.face)
		return
	end
	local known: Path? = self.paths[body.id]
	-- (A new way when the goal has moved, or every so often in case they were shoved off it. The
	-- further the goal, the less it matters that it has moved a little.)
	local far = level(go - feet).Magnitude
	local path: Path
	if known and not (((known.to - go).Magnitude > math.max(4, far * 0.3) and now - known.at > 0.25) or now - known.at > 1.5) then
		path = known
	else
		path = { to = go, points = Nav.path(feet, go), k = 1, at = now }
		self.paths[body.id] = path
	end
	while path.k < #path.points and level(path.points[path.k] - feet).Magnitude < 2.2 do
		path.k += 1
	end
	local step = path.points[path.k]
	if path.k == #path.points and level(step - feet).Magnitude < 2 then
		body.walk(nil, wish.face)
	else
		body.walk(step, wish.face)
	end
end

-- Pads, the portal and the power stations: whoever steps on one.
local function gadgets(self: Match, now: number)
	local A = Config.Arena
	for id, body in self.bodies do
		local fighter = self.contest.fighters[id]
		local feet = if fighter and not fighter.outUntil and not body.flying() then body.feet() else nil
		if fighter and feet then
			for k, pad in Room.Pads do
				if level(feet - pad.at).Magnitude <= 4 and math.abs(feet.Y - pad.at.Y) < 2.5 and now - (self.padAt[id] or -math.huge) > A.padAgain then
					self.padAt[id] = now
					self.paths[id] = nil
					body.fling(feet, pad.to)
					self.onEvent({ kind = "pad", who = id, object = k })
				end
			end
			-- (The portal is for people: whoever is first through closes it for the round.)
			if not self.portalUsed and not body.bot and self.contest.open then
				for k, portal in Room.Portals do
					if level(feet - portal.at).Magnitude <= A.portalReach and math.abs(feet.Y - portal.at.Y) < 4 then
						local other = Room.Portals[3 - k]
						self.portalUsed = true
						body.place(other.at + other.look * 7, other.look)
						self.onEvent({ kind = "portal", who = id, object = k })
						break
					end
				end
			end
			for k, station in self.stations do
				if now >= station.readyAt and self.contest.open and level(feet - station.at).Magnitude <= A.stationReach and math.abs(feet.Y - station.at.Y) < 3 then
					local name = station.power
					local power = A.powers[name]
					station.readyAt = now + A.stationEvery
					station.power = self:nextPower()
					if name == "Heal" then
						fighter.health = Config.Health.full
					else
						self.contest:give(id, name, now + power.time)
					end
					self.onEvent({ kind = "station", who = id, object = k, power = name })
				end
			end
		end
	end
end

-- A beat: pick-ups finishing, grip coming back, and the computer players' turns.
function Match.step(self: Match, now: number, dt: number, left: number)
	self.contest:step(now, dt)
	self:settle()
	gadgets(self, now)
	for id, fighter in self.contest.fighters do
		if fighter.holding then
			self.report.held[id] += dt
		end
		self.lastFeet[id] = self.bodies[id].feet() or self.lastFeet[id]
		-- (Boosts and powers come and go: everyone's speed is kept up with them.)
		local pace = self.contest:pace(id, now)
		if math.abs(pace - (self.paces[id] or 0)) > 0.01 then
			self.paces[id] = pace
			self.bodies[id].pace(pace)
		end
	end
	local after: { [number]: number } = {}
	for _, brain in self.brains do
		if brain.target then
			after[brain.target] = (after[brain.target] or 0) + 1
		end
	end
	for id, brain in self.brains do
		local body = self.bodies[id]
		local mine = brain.target
		local wish = BotBrain.think(brain, {
			now = now,
			left = left,
			contest = self.contest,
			where = function(who: string): Vector3?
				local other = self.bodies[who]
				return other and other.feet()
			end,
			objectAt = function(object: number): Vector3
				return self:objectAt(object)
			end,
			worth = function(object: number): number
				return Config.Rarities[self.things[object].rarity].order
			end,
			after = function(object: number): number
				return (after[object] or 0) - (if mine == object then 1 else 0)
			end,
		})
		follow(self, body, wish, now)
		if wish.act and self.contest.open and not body.flying() then
			self:press(id, if wish.act == "grab" or wish.act == "boost" then wish.act else "action", now, wish.object)
		end
	end
	if left <= Config.Round.finalTime and next(self.report.atTen) == nil then
		for id in self.things do
			self.report.atTen[id] = self.contest:winnerOf(id) or "nobody"
		end
	end
end

function Match.finish(self: Match): { [number]: string }
	local won = self.contest:finish()
	self:settle()
	self.report.won = won
	return won
end

return Match
