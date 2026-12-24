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
}
export type Thing = { id: number, rarity: string, at: Vector3 }
export type Report = {
	grabs: { [number]: number },
	atTen: { [number]: string }, -- who'd have won each object with ten seconds left
	won: { [number]: string },
	held: { [string]: number }, -- seconds each fighter held something
	hitsOn: { [string]: number },
}

type Path = { to: Vector3, points: { Vector3 }, k: number, at: number }
type Self = {
	contest: Contest.Contest,
	bodies: { [string]: Body },
	things: { [number]: Thing },
	brains: { [string]: BotBrain.Brain },
	paths: { [string]: Path },
	lastFeet: { [string]: Vector3 }, -- where each was last seen standing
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
		random = random,
		report = { grabs = {}, atTen = {}, won = {}, held = {}, hitsOn = {} },
		onEvent = onEvent,
	} :: Self, Match)
	return self
end

function Match.addFighter(self: Match, body: Body, levels: Stats.Levels, k: number)
	local stats = Stats.of(levels)
	self.bodies[body.id] = body
	self.contest:addFighter(body.id, stats)
	self.report.held[body.id] = 0
	self.report.hitsOn[body.id] = 0
	if body.bot then
		self.brains[body.id] = BotBrain.new(body.id, k, self.random)
	end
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

-- Who a hit would land on: a holder in front if there is one, else whoever is nearest in front.
function Match.inFront(self: Match, id: string): string?
	local body = self.bodies[id]
	local feet = body and body.feet()
	if not body or not feet then
		return nil
	end
	local look = body.facing()
	local best: string?, bestScore = nil, math.huge
	for other, there in self.bodies do
		local at = if other ~= id then there.feet() else nil
		if at and self.contest.fighters[other] then
			local gap = level(at - feet)
			local far = gap.Magnitude
			local ahead = far < 3 or gap.Unit:Dot(look) >= C.hitCone
			if far <= C.hitReach and math.abs(at.Y - feet.Y) <= 7 and ahead and Room.sees(feet, at) then
				local score = far + (if self.contest.fighters[other].holding then 0 else 100)
				if score < bestScore then
					best, bestScore = other, score
				end
			end
		end
	end
	return best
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

-- A button pressed: "grab", "action" (hit with empty hands, shove while holding) or "drop".
function Match.press(self: Match, id: string, button: string, now: number, objectId: number?)
	local fighter, body = self.contest.fighters[id], self.bodies[id]
	local feet = body and body.feet()
	if not fighter or not feet then
		return
	end
	if button == "grab" then
		local object = objectId or self:nearest(id, now)
		if object then
			self.contest:grab(id, object, now)
		end
	elseif button == "drop" then
		self.contest:drop(id, now)
	elseif button == "action" then
		if fighter.holding then
			if self.contest:shove(id, now) then
				for other, there in self.bodies do
					local at = if other ~= id then there.feet() else nil
					if at then
						local gap = level(at - feet)
						if gap.Magnitude <= C.shoveReach and math.abs(at.Y - feet.Y) <= 7 then
							there.push(if gap.Magnitude > 0.1 then gap.Unit else body.facing(), fighter.stats.shove)
						end
					end
				end
			end
		else
			local target = self:inFront(id)
			local did = self.contest:hit(id, target, now)
			local there = if target then self.bodies[target] else nil
			local at = there and there.feet()
			if there and at and did ~= "wait" then
				self.report.hitsOn[there.id] += 1
				if did == "push" then
					local gap = level(at - feet)
					there.push(if gap.Magnitude > 0.1 then gap.Unit else body.facing(), C.hitPush)
				end
			end
		end
	end
	self:settle()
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
		local who = if event.kind == "loose" then event.from else event.who
		local body = if who then self.bodies[who] else nil
		local fighter = if who then self.contest.fighters[who] else nil
		if body and fighter and (event.kind == "loose" or event.kind == "grabbed") then
			body.pace(fighter.stats.run * (if fighter.holding then fighter.stats.carry else 1))
		end
		self.onEvent(event)
	end
end

local function follow(self: Match, body: Body, wish: BotBrain.Wish, now: number)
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

-- A beat: pick-ups finishing, grip coming back, and the computer players' turns.
function Match.step(self: Match, now: number, dt: number, left: number)
	self.contest:step(now, dt)
	self:settle()
	for id, fighter in self.contest.fighters do
		if fighter.holding then
			self.report.held[id] += dt
		end
		self.lastFeet[id] = self.bodies[id].feet() or self.lastFeet[id]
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
		if wish.act and self.contest.open then
			self:press(id, if wish.act == "grab" then "grab" else "action", now, wish.object)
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
