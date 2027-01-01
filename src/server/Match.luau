--!strict
-- One round being played: the rules (Shared/Contest), where everyone is, and what a press of a
-- button turns into. It works through "bodies", so it doesn't care whether a fighter is a player,
-- a computer player or a stand-in in a test, and it touches no Roblox service itself.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Closing = require(ReplicatedStorage.Shared.Closing)
local Config = require(ReplicatedStorage.Shared.Config)
local Contest = require(ReplicatedStorage.Shared.Contest)
local Nav = require(ReplicatedStorage.Shared.Nav)
local Room = require(ReplicatedStorage.Shared.Room)
local Signature = require(ReplicatedStorage.Shared.Signature)
local Skill = require(ReplicatedStorage.Shared.Skill)
local Stats = require(ReplicatedStorage.Shared.Stats)
local BotBrain = require(ReplicatedStorage.Shared.BotBrain)
local Swing = require(ReplicatedStorage.Shared.Swing)
local Giants = require(script.Parent.Giants)
local Rival = require(script.Parent.Rival)

local C = Config.Contest
local FALL = 1.35 -- seconds somebody knocked out stays where it happened: down they go, and up comes the silk
local STEP = 0.1 -- seconds between beats
local SEEN = 4 -- beats back that a swing can still count from (Body.late)
local WAITS = 0.3 -- a swing pressed this much too soon is made as soon as it can be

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
	push: (direction: Vector3, distance: number, after: number?) -> (), -- `after`: seconds from now
	fling: (from: Vector3, to: Vector3, time: number?) -> (), -- off a launch pad (`time`: seconds in the air, if not as long as that)
	flying: () -> boolean,
	place: (at: Vector3, look: Vector3) -> (), -- put down somewhere else
	still: (on: boolean) -> (), -- held where they are (knocked out)
	late: (() -> number)?, -- how long ago what's on their screen was true, in seconds (people only)
}
export type Thing = { id: number, rarity: string, at: Vector3 }
export type Report = {
	grabs: { [number]: number },
	atTen: { [number]: string }, -- who'd have won each object with ten seconds left
	won: { [number]: string },
	held: { [string]: number }, -- seconds each fighter held something
	longest: { [string]: number }, -- ...and the longest any one of them stayed in their hands
	hitsOn: { [string]: number },
	outs: { [string]: number },
	-- What each fighter did to others. (`snatched`: cocoons that came straight out of somebody's hands. `run`:
	-- knocked out since they last went down themselves; `fires`: times that set them on fire.)
	did: { [string]: { hits: number, outs: number, grabs: number, swings: number, snatched: number, run: number, fires: number } },
}
-- A cocoon that changed hands in the last seconds, and how many were left.
export type Steal = { object: number, who: string, name: string, from: string, fromName: string, left: number }

type Helper = { owner: string?, kind: string?, at: Vector3, untilTime: number, hitAt: number, look: Vector3 }
type Decoy = { at: Vector3, look: Vector3, untilTime: number }
type Trap = { at: Vector3, untilTime: number }
type Comet = { who: string, at: Vector3, lands: number }
type Path = { to: Vector3, points: { Vector3 }, k: number, at: number }
type Self = {
	contest: Contest.Contest,
	bodies: { [string]: Body },
	things: { [number]: Thing },
	brains: { [string]: BotBrain.Brain },
	paths: { [string]: Path },
	planned: number, -- ways found this beat
	lastFeet: { [string]: Vector3 }, -- where each was last seen standing
	seen: { [string]: { Vector3 } }, -- ...and in the last few beats, newest first
	early: { [string]: number }, -- swings pressed a touch too soon, and when each can be made
	missing: { [string]: number }, -- whose body has gone, and since when
	falls: { [string]: number }, -- who has just been knocked out: seconds until they're carried off
	paces: { [string]: number }, -- the speed each was last set to
	padAt: { [string]: number },
	portalUsed: boolean,
	stations: { { at: Vector3, readyAt: number, power: string } },
	helpers: { [string]: Helper }, -- by whose they are (a bodyguard: with a "!" after it)
	iced: { [string]: boolean }, -- held still by a rival's Freeze
	decoys: { [string]: Decoy },
	traps: { [string]: Trap }, -- by whose they are: one each
	comets: { Comet }, -- on their way down
	random: Random,
	report: Report,
	clock: number, -- when this beat is, and how long was left in it
	left: number,
	looseAt: { [number]: number }, -- when each object last came out of somebody's hands
	steals: { [number]: Steal }, -- the last late steal of each object
	-- What a surprise adds to it (Server/Surprises), for the computer players to see: something worth
	-- hitting, a cocoon worth more than it looks, and ground to keep off. And who to tell of a swing.
	prize: Vector3?,
	crowned: number?,
	danger: { { at: Vector3, reach: number, quick: boolean? } },
	pets: { [string]: string }, -- what each of them unleashes: its id, and its coat after a colon
	giants: { [string]: Giants.Giant }, -- by whose they are
	paws: { { at: Vector3, reach: number, quick: boolean? } }, -- where a giant's about to put its paw, for the computer players
	giantAt: number, -- when one of the computer players may next do it...
	giantsDone: number, -- ...and how many of theirs there have been
	learner: string?, -- somebody in their very first battle, who has theirs before anybody else...
	taught: boolean, -- ...and has had it
	began: number?, -- when the fight did
	gustAt: number, -- when the wind outside the ring next blows (Shared/Closing)
	rushed: boolean, -- the last stretch has begun
	rivals: { [string]: Rival.Rival }, -- what's in store for each of the people in it
	still: { [string]: { at: Vector3, since: number, swings: number } }, -- where each player last moved from, and when
	prods: { [string]: number }, -- which computer players have been sent to wake somebody up, and until when
	woken: { [string]: number }, -- how often that's been done for each player
	bonus: { [string]: number }, -- what somebody's owed on top of the round's pay
	leave: { [number]: number }, -- cocoons the computer players leave alone, and until when
	swung: ((id: string, now: number) -> ())?,
	onEvent: (event: Contest.Event) -> (),
}
export type Match = typeof(setmetatable({} :: Self, Match))

local MIDDLE = Vector3.new(0, 3, 0) -- from someone's feet to their middle
local LIFT = Vector3.new(0, 1.5, 0) -- from the floor to the middle of an object

local function level(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Nobody takes anything through a wall. (One that has ended up inside a wall can be had from any side.)
local function open(feet: Vector3, at: Vector3): boolean
	return Room.sees(feet, at) or Room.walled(at)
end

function Match.new(random: Random, onEvent: (event: Contest.Event) -> ()): Match
	local self: Match
	self = setmetatable({
		contest = Contest.new(function(who: string, object: number): boolean
			local body = self.bodies[who]
			local feet = body and body.feet()
			local at = self:objectAt(object)
			return feet ~= nil and (feet + MIDDLE - at - LIFT).Magnitude <= C.grabReach and open(feet, at)
		end),
		bodies = {},
		things = {},
		brains = {},
		paths = {},
		planned = 0,
		lastFeet = {},
		seen = {},
		early = {},
		missing = {},
		falls = {},
		paces = {},
		padAt = {},
		portalUsed = false,
		stations = {},
		helpers = {},
		iced = {},
		decoys = {},
		traps = {},
		comets = {},
		random = random,
		report = { grabs = {}, atTen = {}, won = {}, held = {}, longest = {}, hitsOn = {}, outs = {}, did = {} },
		clock = 0,
		left = math.huge,
		looseAt = {},
		steals = {},
		prize = nil,
		crowned = nil,
		danger = {},
		pets = {},
		giants = {},
		paws = {},
		giantAt = -math.huge,
		giantsDone = 0,
		learner = nil,
		taught = false,
		began = nil,
		gustAt = -math.huge,
		rushed = false,
		rivals = {},
		still = {},
		prods = {},
		woken = {},
		bonus = {},
		leave = {},
		swung = nil,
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

function Match.addFighter(self: Match, body: Body, levels: Stats.Levels, k: number, weapon: string?, slots: { string }?, level: number?)
	local stats = Stats.of(levels)
	self.bodies[body.id] = body
	self.contest:addFighter(body.id, stats, weapon, slots)
	self.report.held[body.id], self.report.longest[body.id] = 0, 0
	self.report.hitsOn[body.id] = 0
	self.report.outs[body.id] = 0
	self.report.did[body.id] = { hits = 0, outs = 0, grabs = 0, swings = 0, snatched = 0, run = 0, fires = 0 }
	if body.bot then
		self.brains[body.id] = BotBrain.new(body.id, k, self.random, level)
	end
	self.pets[body.id] = if body.bot then self.brains[body.id].who.pet else Config.Unleash.lent
	-- (A person's number is what the computer players go by when they deal with them.)
	self.contest.fighters[body.id].skill = if body.bot then nil else level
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
	if self.iced[id] then
		self.bodies[id].still(false)
	end
	self.bodies[id] = nil
	self.brains[id] = nil
	self.paths[id] = nil
	self.paces[id] = nil
	self.helpers[id] = nil
	self.helpers[id .. "!"] = nil
	self.iced[id] = nil
	self.decoys[id] = nil
	self.traps[id] = nil
	self.rivals[id], self.still[id], self.prods[id] = nil, nil, nil
	self.giants[id], self.pets[id] = nil, nil
	self.learner = if self.learner == id then nil else self.learner
	self.missing[id] = nil
	self.falls[id] = nil
	self.seen[id] = nil
	self.early[id] = nil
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
	local look = body.facing()
	-- (A person swings at what's on their screen, which was true a moment ago: where someone was then
	-- counts too, or anybody running away on a slow connection could never be hit.)
	local back = if body.late then math.clamp(math.ceil(body.late() / STEP - 0.3), 0, SEEN) else 0
	local found: { { id: string, score: number } } = {}
	for other, there in self.bodies do
		local at = if other ~= id then there.feet() else nil
		local them = self.contest.fighters[other]
		if at and them and not them.outUntil then
			local met = Swing.meets(fighter.weapon, feet, look, at)
			local was = self.seen[other]
			for k = 1, if was then math.min(back, #was) else 0 do
				met = met or Swing.meets(fighter.weapon, feet, look, was[k])
			end
			if met then
				table.insert(found, { id = other, score = level(at - feet).Magnitude + (if them.holding then 0 else 100) })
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
	for objectId in self.contest.objects do
		if self.contest:free(id, objectId, now) then
			local at = self:objectAt(objectId)
			local far = (feet + MIDDLE - at - LIFT).Magnitude
			if far <= bestFar and open(feet, at) then
				best, bestFar = objectId, far
			end
		end
	end
	return best
end

-- Everyone near a point is pushed away from it.
function Match.blast(self: Match, id: string, reach: number, distance: number, now: number): { string }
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
			if gap.Magnitude <= reach and math.abs(at.Y - feet.Y) <= C.height and Room.sees(feet, at) and them.bubbleUntil <= now and not self.contest:has(other, "Shield", now) then
				there.push(if gap.Magnitude > 0.1 then gap.Unit else body.facing(), distance)
				table.insert(moved, other)
			end
		end
	end
	return moved
end

-- The nearest free cocoon an ability could pull in.
local function loose(self: Match, id: string, feet: Vector3, within: number, now: number): number?
	local best: number?, bestFar = nil, within
	for objectId in self.contest.objects do
		if self.contest:free(id, objectId, now) then
			local far = level(self:objectAt(objectId) - feet).Magnitude
			if far <= bestFar then
				best, bestFar = objectId, far
			end
		end
	end
	return best
end

-- The rival a fighter is facing: near, in sight, and as good as straight ahead.
local function ahead(self: Match, id: string, reach: number, cone: number, now: number): string?
	local body = self.bodies[id]
	local feet = body and body.feet()
	if not body or not feet then
		return nil
	end
	local look = body.facing()
	local best: string?, bestScore = nil, math.huge
	for other, there in self.bodies do
		local them = self.contest.fighters[other]
		local at = if other ~= id and them and not them.outUntil and not self.contest:has(other, "Freeze", now) then there.feet() else nil
		if at then
			local gap = level(at - feet)
			local far = gap.Magnitude
			local square = if far > 0.1 then gap.Unit:Dot(look) else 1
			local score = far * (2 - square)
			if far <= reach and square >= cone and score < bestScore and Room.sees(feet, at) then
				best, bestScore = other, score
			end
		end
	end
	return best
end

-- An ability, and what it does to the arena and everyone in it.
function Match.ability(self: Match, id: string, slot: number, now: number)
	local fighter, body = self.contest.fighters[id], self.bodies[id]
	local feet = body and body.feet()
	local name = fighter and fighter.slots[slot]
	local about = if name then Config.Abilities[name] else nil
	if not fighter or not body or not feet or not about then
		return
	end
	-- (Nothing to pull: it isn't used up.)
	local pulled = if name == "Magnet" then loose(self, id, feet, about.reach or 0, now) else nil
	if name == "Magnet" and (not pulled or fighter.holding) then
		return
	end
	-- (Nor for these two with nobody in front.)
	local mark = if about.cone then ahead(self, id, about.reach or 0, about.cone, now) else nil
	if (name == "Hook" or name == "Swap") and not mark or name == "Hop" and body.flying() then
		return
	end
	local look = body.facing()
	if not self.contest:use(id, slot, now, feet, look) then
		return
	end
	local foe = if mark then self.bodies[mark] else nil
	local spot = foe and foe.feet()
	if name == "Dash" then
		body.push(look, if fighter.holding then about.carry or 0 else about.reach or 0)
	elseif name == "Repel" then
		for _, other in self:blast(id, about.reach or 0, about.push or 0, now) do
			self.contest:harm(id, other, about.damage or 0, about.grip or 0, now, nil)
		end
	elseif name == "Magnet" and pulled then
		self.things[pulled].at = Nav.safe(feet.X + look.X * 3.5, feet.Z + look.Z * 3.5)
		self.contest:tell({ kind = "pulled", who = id, object = pulled })
		self.contest:grab(id, pulled, now)
	elseif name == "Decoy" then
		self.decoys[id] = { at = feet, look = look, untilTime = now + (about.time or 0) }
	elseif name == "Helper" or name == "Guard" then
		self.helpers[if name == "Guard" then id .. "!" else id] = { owner = id, kind = name, at = feet - look * 3, look = look, hitAt = now + 0.6, untilTime = now + (about.time or 0) }
	elseif name == "Hop" then
		local far = if fighter.holding then about.carry or 0 else about.reach or 0
		self.paths[id] = nil
		body.fling(feet, Nav.safe(feet.X + look.X * far, feet.Z + look.Z * far))
	elseif name == "Trap" then
		self.traps[id] = { at = feet, untilTime = now + (about.time or 0) }
	elseif name == "Hook" and mark and foe and spot then
		local did = self.contest:harm(id, mark, about.damage or 0, about.grip or 0, now, nil)
		if did == "hurt" or did == "loose" then
			local gap = level(feet - spot)
			foe.push(if gap.Magnitude > 0.1 then gap.Unit else -look, math.max(0, gap.Magnitude - 4))
			self.contest:tell({ kind = "hooked", who = id, target = mark })
		end
	elseif name == "Swap" and mark and foe and spot then
		if not self.contest:parry(id, mark, now) then
			local way = foe.facing()
			body.place(spot, look)
			foe.place(feet, way)
			self.paths[id], self.paths[mark], self.seen[id], self.seen[mark] = nil, nil, nil, nil
			self.contest:tell({ kind = "swapped", who = id, target = mark, at = feet, to = spot })
		end
	elseif name == "Comet" then
		local at = spot or Nav.safe(feet.X + look.X * 18, feet.Z + look.Z * 18)
		table.insert(self.comets, { who = id, at = at, lands = now + (about.wait or 0) })
		self.contest:tell({ kind = "comet", who = id, at = at, amount = about.wait })
	elseif name == "Freeze" or name == "Glitch" then
		-- (Everyone near enough, with nothing tall in between.)
		for other, there in self.bodies do
			local at = if other ~= id then there.feet() else nil
			if at and level(at - feet).Magnitude <= (about.reach or 0) and math.abs(at.Y - feet.Y) <= C.height * 1.5 and Room.sees(feet, at) and name and self.contest:hack(id, other, name, now) then
				self.paths[other] = nil
				if name == "Glitch" then
					self.helpers[other], self.decoys[other] = nil, nil
				end
			end
		end
		self:chill(now)
	end
end

-- Ice holds a fighter where they are; it lets go when it breaks or melts.
function Match.chill(self: Match, now: number)
	for id, fighter in self.contest.fighters do
		local iced = fighter.outUntil == nil and self.contest:has(id, "Freeze", now) == true
		if iced ~= (self.iced[id] == true) then
			self.iced[id] = (if iced then true else nil) :: any
			-- (Knocked out in it: they're held still for that already.)
			if not fighter.outUntil then
				self.bodies[id].still(iced)
			end
		end
	end
end

-- Helpers chase whoever is nearest their owner (someone carrying first); copies run straight on.
local function company(self: Match, now: number, dt: number)
	for key, h in self.helpers do
		local about, id = Config.Abilities[h.kind or "Helper"], h.owner or key
		local owner = self.contest.fighters[id]
		local home = if self.bodies[id] then self.bodies[id].feet() else nil
		if now >= h.untilTime or not owner or owner.outUntil then
			self.helpers[key] = nil
			continue
		end
		if not home then
			continue
		end
		local target: string?, bestScore = nil, math.huge
		for other, there in self.bodies do
			local them = self.contest.fighters[other]
			local at = if other ~= id and them and not them.outUntil then there.feet() else nil
			if at and level(at - home).Magnitude <= (about.reach or 0) then
				local score = level(at - h.at).Magnitude + (if them.holding then 0 else 20)
				if score < bestScore then
					target, bestScore = other, score
				end
			end
		end
		local to = if target then self.bodies[target].feet() else nil
		local go = to or home
		local gap = level(go - h.at)
		if gap.Magnitude > 3 then
			local step = gap.Unit * math.min(gap.Magnitude - 2.5, (about.run or 16) * dt)
			local x, z = h.at.X + step.X, h.at.Z + step.Z
			local y, shut = Room.ground(x, z)
			-- (It hops over what's low and floats back to its owner if it's stuck behind something tall.)
			if shut or math.abs(y - h.at.Y) > 9 then
				if level(home - h.at).Magnitude > 12 then
					h.at = home
				end
			else
				h.at = Vector3.new(x, y, z)
			end
			h.look = gap.Unit
		end
		if target and to and now >= h.hitAt and level(to - h.at).Magnitude < 5 and math.abs(to.Y - h.at.Y) < C.height then
			h.hitAt = now + (about.every or 1)
			self.contest:tell({ kind = "bonk", who = id, target = target, power = h.kind })
			self.contest:harm(id, target, about.damage or 0, about.grip or 0, now, nil)
		end
	end
	-- Honey on the floor: the first rival into it is stuck, and that's the end of it.
	for id, t in self.traps do
		local spent = now >= t.untilTime or not self.contest.fighters[id]
		for other, there in self.bodies do
			local at = if other ~= id and not spent and not there.flying() then there.feet() else nil
			if at and level(at - t.at).Magnitude <= (Config.Abilities.Trap.reach or 0) and math.abs(at.Y - t.at.Y) < 2.5 then
				spent = self.contest:snare(id, other, now)
			end
		end
		if spent then
			self.traps[id] = nil
		end
	end
	for k = #self.comets, 1, -1 do
		local comet = self.comets[k]
		if now >= comet.lands then
			table.remove(self.comets, k)
			local about = Config.Abilities.Comet
			self.contest:tell({ kind = "crash", who = comet.who, at = comet.at })
			for other, there in self.bodies do
				local at = if other ~= comet.who then there.feet() else nil
				local gap = if at then level(at - comet.at) else nil
				if at and gap and gap.Magnitude <= (about.wide or 0) and math.abs(at.Y - comet.at.Y) <= C.height * 1.5 then
					local did = self.contest:harm(comet.who, other, about.damage or 0, about.grip or 0, now, nil)
					if did == "hurt" or did == "loose" then
						there.push(if gap.Magnitude > 0.1 then gap.Unit else there.facing(), about.push or 0)
					end
				end
			end
		end
	end
	for id, d in self.decoys do
		if now >= d.untilTime or not self.contest:has(id, "Decoy", now) then
			self.decoys[id] = nil
			continue
		end
		local x, z = d.at.X + d.look.X * 16 * dt, d.at.Z + d.look.Z * 16 * dt
		local y, shut = Room.ground(x, z)
		if not shut and math.abs(y - d.at.Y) < 5 then
			d.at = Vector3.new(x, y, z)
		end
	end
end

-- Where a fighter seems to be: whoever has sent a copy running looks to be where it is.
local function seems(self: Match, who: string): Vector3?
	local decoy = self.decoys[who]
	local other = self.bodies[who]
	return if decoy then decoy.at else other and other.feet()
end

-- A button pressed: "grab", "action" (swing with empty hands, shove while holding), "boost", "drop",
-- "unleash", "ability1" to "ability4".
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
	elseif button == "unleash" then
		-- (Nobody waits for a computer player's: theirs goes home early.)
		if not body.bot and fighter.charge >= 100 and self.contest:giants(now) >= Config.Unleash.most then
			for other in self.giants do
				if self.bodies[other] and self.bodies[other].bot then
					self.contest:give(other, "Unleashed", -math.huge)
					break
				end
			end
		end
		self.clock = math.max(self.clock, now)
		fighter.rank = Signature.rank(self.pets[id])
		self.contest:unleash(id, now)
	elseif Contest.BUTTONS[button] then
		self:ability(id, Contest.BUTTONS[button], now)
	elseif button == "action" then
		if fighter.holding then
			if self.contest:shove(id, now) then
				self:blast(id, C.shoveReach, fighter.stats.shove, now)
			end
		elseif self.contest:canHit(id, now) then
			local weapon = Config.Weapons[fighter.weapon]
			local targets = self:inFront(id)
			self.report.did[id].swings += 1
			local swung = self.swung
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
						-- (A holder is knocked half as far, and never very far: a hit shouldn't carry them to safety.)
						local gap = level(at - feet)
						there.push(if gap.Magnitude > 0.1 then gap.Unit else body.facing(), if held[target] then math.min(weapon.knock / 2, Config.Contest.heldKnock) else weapon.knock, weapon.lands)
					end
				end
			end
			if swung then
				swung(id, now)
			end
			self:chill(now)
		elseif not body.bot then
			-- (Messages bunch up on a poor connection: two swings made in good time can arrive too close
			-- together. The second waits for its moment, rather than being swung on their screen only.)
			local ready = fighter.hitAt + Config.Weapons[fighter.weapon].cooldown - C.early
			if ready > now and ready - now <= WAITS then
				self.early[id] = ready
			end
		end
	end
	self:settle()
end

-- Sent through the air by something that isn't a launch pad; and a cocoon on the ground, moved.
function Match.throw(self: Match, id: string, to: Vector3)
	local body = self.bodies[id]
	local feet = body and body.feet()
	if feet then
		self.paths[id] = nil
		body.fling(feet, to)
	end
end
function Match.blow(self: Match, object: number, to: Vector3)
	local from = self.things[object].at
	self.things[object].at = to
	self.contest:tell({ kind = "blown", object = object, at = from, to = to })
end

-- The arrival point furthest from everyone.
function Match.quietest(self: Match): Vector3
	-- (Once the ring's closing, that's the edge of the ring.)
	local all, radius = Room.Arrivals, Closing.radius(self.left)
	if radius then
		all = {}
		for k = 1, 8 do
			local a = k * math.pi / 4 + 0.3
			local to = Closing.inside(Vector3.new(math.sin(a) * radius, 0, math.cos(a) * radius), self.left - 1.5, 5)
			local half = Room.SIZE / 2 - 5
			table.insert(all, Nav.safe(math.clamp(to.X, -half, half), math.clamp(to.Z, -half, half)))
		end
	end
	local best, clearest = all[1], -1
	for _, at in all do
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

-- Whoever has just been knocked out, off to the edge.
local function carry(self: Match, id: string)
	if self.falls[id] then
		self.falls[id] = nil
		local home = self:quietest()
		self.bodies[id].place(home, -home)
		self.bodies[id].still(true)
		self.lastFeet[id] = home
		self.seen[id] = nil
	end
end

-- Somebody has just picked up what somebody else had. Straight out of their hands, it's counted; and
-- with next to no time left, everyone hears about it.
local function stolen(self: Match, event: Contest.Event)
	local who, from, object = event.who, event.from, event.object
	local did = if who then self.report.did[who] else nil
	if not who or not from or not object or not did then
		return
	end
	if self.clock - (self.looseAt[object] or -math.huge) <= C.snatch then
		did.snatched += 1
	end
	if self.left <= C.last then
		local a, b = self.bodies[who], self.bodies[from]
		local steal: Steal = { object = object, who = who, name = if a then a.name else "", from = from, fromName = if b then b.name else "", left = math.max(0.1, math.floor(self.left * 10 + 0.5) / 10) }
		self.steals[object] = steal
		self.onEvent({ kind = "lastSteal", who = who, from = from, name = steal.name, fromName = steal.fromName, object = object, amount = steal.left, power = self.things[object].rarity })
	end
end

-- Which battle of theirs this is, and how good the others are for them: somebody will be coming for them
-- (Server/Rival).
function Match.first(self: Match, id: string, battle: number, level: number?)
	self.rivals[id] = Rival.new(id, battle, level, self.random)
	self.learner = if battle == 1 then id else self.learner
end
local function arena(self: Match): Rival.Round
	return {
		contest = self.contest,
		brains = self.brains,
		where = function(who: string): Vector3?
			local body = self.bodies[who]
			return body and body.feet()
		end,
		spare = function(object: number, till: number)
			self.leave[object] = till
		end,
		pay = function(who: string, much: number)
			self.bonus[who] = (self.bonus[who] or 0) + much
		end,
	}
end

-- Nobody gets anywhere by standing there: a player who's done nothing at all for a while has a couple of the
-- others come over and see to them, and again if that didn't do it. (Whoever has a cocoon and is past their
-- first few battles is somebody the others are after anyway: Shared/BotBrain.)
local function prod(self: Match, now: number)
	local I = Config.Bots.idle
	for id, till in self.prods do
		local brain = self.brains[id]
		local them = if brain and brain.sent then self.contest.fighters[brain.sent] else nil
		if not brain or now >= till or not them or them.outUntil then
			if brain then
				brain.sent, brain.bully = nil, 0
			end
			self.prods[id] = nil
		end
	end
	for id, body in self.bodies do
		local fighter = self.contest.fighters[id]
		local feet = if not body.bot and not fighter.outUntil then body.feet() else nil
		local did = self.report.did[id]
		local was = self.still[id]
		if not feet or not was or level(feet - was.at).Magnitude > 2.5 or (did and did.swings ~= was.swings) then
			if feet then
				self.still[id] = { at = feet, since = now, swings = if did then did.swings else 0 }
			else
				self.still[id] = nil
			end
			continue
		end
		local rival: Rival.Rival? = self.rivals[id]
		local wait_ = if fighter.holding then (if rival and rival.battle <= Config.First.gang.to then I.hold else math.huge) elseif rival and rival.battle == 1 then I.first else I.after
		if now - was.since < wait_ then
			continue
		end
		local found: { { id: string, far: number } } = {}
		for other, brain in self.brains do
			local them, at = self.contest.fighters[other], self.bodies[other].feet()
			if brain.sent == nil and at and not them.holding and not them.outUntil then
				table.insert(found, { id = other, far = level(at - feet).Magnitude })
			end
		end
		table.sort(found, function(a, b)
			return a.far < b.far
		end)
		for k = 1, math.min(I.most, #found) do
			local brain = self.brains[found[k].id]
			brain.sent, brain.bully, brain.asleep = id, now + I.long, false
			self.prods[found[k].id] = now + I.long
		end
		if #found > 0 then
			was.since = now + I.long - I.after
			self.woken[id] = (self.woken[id] or 0) + 1
			if self.woken[id] <= I.told then
				self.contest:tell({ kind = "hunt", who = found[1].id, target = id, power = "idle" })
			end
		end
	end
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
			self.looseAt[event.object] = self.clock
		elseif event.kind == "grabbed" and event.object then
			self.report.grabs[event.object] = (self.report.grabs[event.object] or 0) + 1
		elseif event.kind == "unleash" and event.who and self.bodies[event.who] then
			local who, body = event.who, self.bodies[event.who]
			local rank = self.contest.fighters[who].rank
			self.giants[who] = Giants.new(self.clock, rank)
			event.power, event.name, event.at = self.pets[who], body.name, body.feet()
			self.taught = self.taught or who == self.learner
			if body.bot then
				self.giantsDone += 1
			end
			self.giantAt = self.clock + Config.Unleash.rise + Config.Unleash.time[rank] + Config.Unleash.botsWait
			self:chill(self.clock)
		end
		local did = if event.who then self.report.did[event.who] else nil
		if did then
			did.hits += if event.kind == "hurt" then 1 else 0
			did.outs += if event.kind == "out" then 1 else 0
			did.grabs += if event.kind == "grabbed" then 1 else 0
			if event.kind == "out" and event.target ~= event.who then
				did.run += 1
				did.fires += if did.run == C.fire then 1 else 0
			end
		end
		self.onEvent(event)
		if event.kind == "grabbed" then
			if event.from then
				stolen(self, event)
			end
			for _, rival in self.rivals do
				rival:grabbed(arena(self), self.clock, self.left, event)
			end
		end
		-- Knocked out: held where they were hit for a moment, so everyone sees it land; then wrapped
		-- up at the quietest edge of the arena until they're ready.
		local target = event.target
		if event.kind == "out" and target and self.bodies[target] then
			self.report.outs[target] += 1
			self.report.did[target].run = 0
			-- (A hard round: the computer players ease off them till the end of it.)
			local them = self.contest.fighters[target]
			them.skill = if them.skill then math.max(0, them.skill - Config.Skill.mercy) else nil
			self.bodies[target].still(true)
			self.falls[target] = FALL
			self.paths[target] = nil
		elseif event.kind == "back" and event.who and self.bodies[event.who] then
			carry(self, event.who)
			self.bodies[event.who].still(false)
		end
	end
end

-- Finding a way is the dearest thing a beat does: this many at most, so they never all land at once.
local PLANS = 3

local function follow(self: Match, body: Body, wish: BotBrain.Wish, now: number)
	if body.flying() then
		return
	end
	local feet, go = body.feet(), wish.go
	-- (Inside the ring, if there is one: they go by where it'll be by the time they're there.)
	-- (Brought in, it's on the floor that's there: the middle of an arena is higher than the rest of it, and
	-- somewhere to go that's inside a step is a wall to run at.)
	local asked = go
	if feet and Closing.outside(feet, self.left - 1.5) > -3 then
		asked = feet
		go = Closing.inside(feet, self.left - 2.5, 9)
	elseif go then
		go = Closing.inside(go, self.left - 1.5, 4)
	end
	if go and go ~= asked then
		go = Nav.safe(go.X, go.Z)
	end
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
	if known and (self.planned >= PLANS or not (((known.to - go).Magnitude > math.max(4, far * 0.3) and now - known.at > 0.25) or now - known.at > 1.5)) then
		path = known
	elseif self.planned >= PLANS then
		-- (Their turn comes in the next beat or two.)
		body.walk(nil, wish.face)
		return
	else
		self.planned += 1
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
						self.seen[id] = nil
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

-- The giants, for a beat: what they do, and where one's about to put its paw.
local function giants(self: Match, now: number)
	local field: Giants.Field = {
		contest = self.contest,
		left = self.left,
		random = self.random,
		ids = function(): { string }
			local ids = {}
			for id in self.bodies do
				table.insert(ids, id)
			end
			table.sort(ids)
			return ids
		end,
		feet = function(id: string): Vector3?
			local body = self.bodies[id]
			return body and body.feet()
		end,
		flying = function(id: string): boolean
			return self.bodies[id].flying()
		end,
		throw = function(id: string, to: Vector3, time: number)
			local feet = self.bodies[id].feet()
			if feet then
				self.paths[id] = nil
				self.bodies[id].fling(feet, to, time)
			end
		end,
		push = function(id: string, way: Vector3, far: number)
			self.bodies[id].push(way, far)
		end,
		land = function(object: number, at: Vector3)
			self:blow(object, at)
		end,
		settle = function()
			self:settle()
		end,
	}
	table.clear(self.paws)
	for id, giant in self.giants do
		if not Giants.step(giant, field, id, now) then
			self.giants[id] = nil
		elseif giant.paw and giant.paw.lands - now < Config.Unleash.swipeWarn * 0.6 then
			-- (They see it when anybody would, not the moment it's thought of.)
			table.insert(self.paws, { at = giant.paw.at, reach = Config.Unleash.swipeReach[giant.rank] })
		end
	end
	-- The computer players have theirs one at a time, with a rest between; and in somebody's first battle, one
	-- of them once, and only after that somebody has seen what their own can do.
	local U, began = Config.Unleash, self.began or now
	if now - began < U.botsFrom or now < self.giantAt or next(self.giants) ~= nil or (self.learner and (not self.taught or self.giantsDone > 0)) then
		return
	end
	local shown: string? = nil
	for id, brain in self.brains do
		local fighter = self.contest.fighters[id]
		if not fighter.outUntil and not brain.asleep and (fighter.charge >= 100 or self.learner ~= nil) and BotBrain.rouse(brain, self:sight(id, brain, now, self.left)) and (shown == nil or id < shown) then
			shown = id
		end
	end
	if shown then
		self.contest:fill(shown, 100, now)
		self:press(shown, "unleash", now)
	end
end

-- The wind outside the ring: whoever's in it is blown in, and loses their hold on what they've got. Cocoons on
-- the floor come in with it.
local function gust(self: Match, now: number, dt: number, left: number)
	if not Closing.radius(left) then
		return
	end
	local K = Config.Closing
	local blows = now >= self.gustAt
	self.gustAt = if blows then now + K.every else self.gustAt
	for id, body in self.bodies do
		local fighter = self.contest.fighters[id]
		local feet = if fighter and not fighter.outUntil then body.feet() else nil
		if feet and Closing.outside(feet, left) > 0 then
			self.contest:slip(id, K.slip * dt, now)
			if blows and not body.flying() then
				local far, to = Closing.outside(feet, left), Closing.inside(feet, left - 1.5, 8)
				if far > K.lost or (far > K.over and not Nav.clear(feet, to)) then
					-- (Something's in the way, like the side of the middle when the way up it is out in the
					-- wind; or nobody's there to walk. Over it, then.)
					self.paths[id] = nil
					body.fling(feet, Nav.safe(to.X, to.Z))
				else
					body.push(-level(feet).Unit, K.blow)
				end
				self.contest:tell({ kind = "gust", who = id })
			end
		end
	end
	for object, thing in self.things do
		if self.contest.objects[object].state ~= "held" and Closing.outside(thing.at, left) > -1 then
			local to = Closing.inside(thing.at, left - 1.5, K.keep)
			self:blow(object, Nav.safe(to.X, to.Z))
		end
	end
end

-- Where somebody would do better to be than where they are, with what a giant's about to do marked on the floor (`sees`:
-- how long they take to take it in). Nil: they're all right.
function Match.out(self: Match, id: string, now: number, sees: number): Vector3?
	local feet = if next(self.giants) then self.bodies[id].feet() else nil
	for who, giant in self.giants do
		local to = if feet and who ~= id then Giants.out(giant, feet, now, sees) else nil
		if to then
			return to
		end
	end
	return nil
end

-- What a computer player can see.
function Match.sight(self: Match, id: string, brain: BotBrain.Brain, now: number, left: number): BotBrain.View
	local danger = self.danger
	if #self.paws > 0 then
		danger = table.clone(self.danger)
		table.move(self.paws, 1, #self.paws, #danger + 1, danger)
	end
	-- (Somebody's pet is about to come down: the ring on the floor shows how far, and the better ones look.)
	for who, giant in self.giants do
		local at = if who ~= id and not giant.stomped and giant.stompAt - now < Config.Unleash.rise - Skill.blend(Config.Bots.sees, brain.level) then self.bodies[who].feet() else nil
		if at then
			danger = if danger == self.danger then table.clone(danger) else danger
			table.insert(danger, 1, { at = at, reach = Config.Unleash.reach[giant.rank], quick = true })
		end
	end
	-- (And its own attack: whichever way is out, they go as they would from a paw.)
	local feet, out = self.bodies[id].feet(), self:out(id, now, Skill.blend(Config.Bots.reads, brain.level))
	if feet and out then
		local gap = level(out - feet)
		danger = if danger == self.danger then table.clone(danger) else danger
		table.insert(danger, 1, { at = feet - gap.Unit * 0.5, reach = math.max(0.6 - Skill.blend(Config.Bots.wary, brain.level), gap.Magnitude - 2), quick = true })
	end
	return {
		now = now,
		left = left,
		contest = self.contest,
		where = function(who: string): Vector3?
			return if who == id then self.bodies[id].feet() else seems(self, who)
		end,
		objectAt = function(object: number): Vector3
			local holder = self.contest.objects[object].holder
			return if holder and self.decoys[holder] then self.decoys[holder].at else self:objectAt(object)
		end,
		worth = function(object: number): number
			return Config.Rarities[self.things[object].rarity].order
		end,
		after = function(object: number): number
			local n = 0
			for _, other in self.brains do
				n += if other ~= brain and other.target == object and not other.watching then 1 else 0
			end
			return n
		end,
		cross = function(who: string): number
			local n = 0
			for _, other in self.brains do
				n += if other ~= brain and other.foe == who then 1 else 0
			end
			return n
		end,
		prize = self.prize,
		crowned = self.crowned,
		danger = danger,
		leave = function(object: number): boolean
			return (self.leave[object] or -math.huge) > now
		end,
	}
end

-- Before the round is open: the computer players shift about where they came in.
function Match.warm(self: Match, now: number)
	self.planned = 0
	for id, brain in self.brains do
		follow(self, self.bodies[id], BotBrain.warm(brain, self:sight(id, brain, now, Config.Round.fightTime)), now)
	end
end

-- A beat: pick-ups finishing, grip coming back, and the computer players' turns.
function Match.step(self: Match, now: number, dt: number, left: number)
	self.planned = 0
	self.clock, self.left = now, left
	self.contest:step(now, dt)
	if left <= Config.Round.rushTime and not self.rushed then
		self.rushed = true
		self.contest:rush()
	end
	if self.contest.open then
		self.began = self.began or now
		self:settle()
		giants(self, now)
		gust(self, now, dt, left)
		company(self, now, dt)
		for _, rival in self.rivals do
			rival:step(arena(self), now, dt, left)
		end
		prod(self, now)
	end
	self:settle()
	self:chill(now)
	for id, left_ in self.falls do
		self.falls[id] = left_ - dt
		if left_ <= dt then
			carry(self, id)
		end
	end
	gadgets(self, now)
	for id, at in self.early do
		if now >= at then
			self.early[id] = nil
			if not self.contest.fighters[id].holding then
				self:press(id, "action", now)
			end
		end
	end
	for id, fighter in self.contest.fighters do
		local feet = self.bodies[id].feet()
		if fighter.holding then
			self.report.held[id] += dt
			self.report.longest[id] = math.max(self.report.longest[id], now - self.contest.objects[fighter.holding].grabbedAt)
		end
		-- (How long somebody's had one with nobody about.)
		if fighter.skill and fighter.holding and feet then
			local near = math.huge
			for other, body in self.bodies do
				local them = self.contest.fighters[other]
				local at = if other ~= id and not them.holding and not them.outUntil then body.feet() else nil
				near = if at then math.min(near, level(at - feet).Magnitude) else near
			end
			fighter.calm = if near < Config.Bots.about then 0 else (fighter.calm or 0) + dt
		else
			fighter.calm = nil
		end
		self.lastFeet[id] = feet or self.lastFeet[id]
		if feet then
			local was = self.seen[id] or {}
			self.seen[id] = was
			table.insert(was, 1, feet)
			was[SEEN + 1] = nil
		end
		-- (Nobody can hold on without a body to do it with: there'd be nothing to hit.)
		local since = if feet then now else self.missing[id] or now
		self.missing[id] = since
		if fighter.holding and now - since > Config.Movement.lost then
			self.contest:drop(id, now)
		end
		-- (Boosts and powers come and go: everyone's speed is kept up with them.)
		local pace = self.contest:pace(id, now)
		if math.abs(pace - (self.paces[id] or 0)) > 0.01 then
			self.paces[id] = pace
			self.bodies[id].pace(pace)
		end
	end
	for id, brain in self.brains do
		local body = self.bodies[id]
		local wish = BotBrain.think(brain, self:sight(id, brain, now, left))
		follow(self, body, wish, now)
		if wish.act and self.contest.open and not body.flying() then
			self:press(id, if wish.act == "hit" or wish.act == "shove" then "action" else wish.act, now, wish.object)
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
	table.clear(self.helpers)
	table.clear(self.decoys)
	table.clear(self.giants)
	table.clear(self.paws)
	for id in self.iced do
		self.contest:give(id, "Freeze", -math.huge)
	end
	self:chill(math.huge)
	self:settle()
	self.report.won = won
	return won
end

-- The late steals that stuck: whoever took it still had it at zero. The one everybody will be talking
-- about is first (the latest; and of two in the same beat, the finer cocoon).
function Match.lastSteals(self: Match): { Steal }
	local list: { Steal } = {}
	for object, steal in self.steals do
		if self.report.won[object] == steal.who then
			table.insert(list, steal)
		end
	end
	table.sort(list, function(a, b)
		local ra, rb = Config.Rarities[self.things[a.object].rarity].order, Config.Rarities[self.things[b.object].rarity].order
		return if a.left ~= b.left then a.left < b.left elseif ra ~= rb then ra > rb else a.object < b.object
	end)
	return list
end

return Match
