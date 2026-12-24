--!strict
-- The rules of the fight: who holds what, and who wins it at zero. Pure rules with no Roblox
-- services in them: the caller says what time it is and who can reach what. The server runs this,
-- and nothing a client says changes anything in here directly.
--
-- Every object has a state of its own:
--   untouched  nobody has held it yet
--   held       one holder, whose grip is being worn down by hits
--   loose      on the floor; `last` is who wins it if nobody picks it up by zero

local Config = require(script.Parent.Config)
local Stats = require(script.Parent.Stats)

local C = Config.Contest

local Contest = {}
Contest.__index = Contest

export type Fighter = {
	id: string,
	stats: Stats.Stats,
	holding: number?,
	hitAt: number,
	shoveAt: number,
	pending: { object: number, doneAt: number }?, -- picking something up
}
export type Object = {
	id: number,
	state: "untouched" | "held" | "loose",
	holder: string?,
	last: string?,
	grip: number,
	maxGrip: number,
	grabbedAt: number,
	hurtAt: number,
	lockout: { [string]: number },
	grabs: number, -- how many times it has been picked up
}
export type Event = { kind: string, who: string?, target: string?, object: number?, from: string? }

type Self = {
	fighters: { [string]: Fighter },
	objects: { [number]: Object },
	events: { Event },
	open: boolean, -- grabbing allowed
	reach: (who: string, object: number) -> boolean,
}
export type Contest = typeof(setmetatable({} :: Self, Contest))

-- `reach(who, object)`: whether that fighter is close enough to pick that object up right now.
function Contest.new(reach: (who: string, object: number) -> boolean): Contest
	return setmetatable({ fighters = {}, objects = {}, events = {}, open = false, reach = reach } :: Self, Contest)
end

local function tell(self: Contest, event: Event)
	table.insert(self.events, event)
end

-- What has happened since this was last asked.
function Contest.take(self: Contest): { Event }
	local list = self.events
	self.events = {}
	return list
end

function Contest.addFighter(self: Contest, id: string, stats: Stats.Stats)
	self.fighters[id] = { id = id, stats = stats, holding = nil, hitAt = -math.huge, shoveAt = -math.huge, pending = nil }
end

function Contest.addObject(self: Contest, id: number)
	self.objects[id] = {
		id = id,
		state = "untouched",
		holder = nil,
		last = nil,
		grip = 0,
		maxGrip = 0,
		grabbedAt = -math.huge,
		hurtAt = -math.huge,
		lockout = {},
		grabs = 0,
	}
end

local function letGo(self: Contest, object: Object, now: number, keepsClaim: boolean, by: string?)
	local holder = object.holder
	if not holder then
		return
	end
	local fighter = self.fighters[holder]
	if fighter then
		fighter.holding = nil
	end
	object.state = "loose"
	object.holder = nil
	object.last = if keepsClaim then holder else nil
	object.grip = 0
	object.lockout[holder] = now + C.lockout
	tell(self, { kind = "loose", object = object.id, from = holder, who = by })
end

-- Someone has left the round. What they held falls loose, and they can't win anything any more.
function Contest.removeFighter(self: Contest, id: string, now: number)
	local fighter = self.fighters[id]
	if not fighter then
		return
	end
	local held = fighter.holding
	if held then
		letGo(self, self.objects[held], now, false, nil)
	end
	for _, object in self.objects do
		if object.last == id then
			object.last = nil
		end
	end
	self.fighters[id] = nil
end

-- Starts picking an object up. It takes the fighter's grab time, and they must stay close.
function Contest.grab(self: Contest, id: string, objectId: number, now: number): (boolean, string?)
	local fighter, object = self.fighters[id], self.objects[objectId]
	if not self.open then
		return false, "Not yet"
	elseif not fighter or not object then
		return false, "Nothing there"
	elseif fighter.holding then
		return false, "Hands full"
	elseif object.state == "held" then
		return false, "Someone has it"
	elseif (object.lockout[id] or -math.huge) > now then
		return false, "You just lost it"
	elseif not self.reach(id, objectId) then
		return false, "Too far"
	end
	local pending = fighter.pending
	if pending and pending.object == objectId then
		return true, nil -- (already on its way)
	end
	fighter.pending = { object = objectId, doneAt = now + fighter.stats.grab }
	tell(self, { kind = "reaching", who = id, object = objectId })
	return true, nil
end

local function finishGrab(self: Contest, fighter: Fighter, object: Object, now: number)
	-- (Picking up another object gives up any claim to one left on the floor.)
	for _, other in self.objects do
		if other ~= object and other.last == fighter.id and other.state == "loose" then
			other.last = nil
		end
	end
	local from = object.last
	fighter.holding = object.id
	object.state = "held"
	object.holder = fighter.id
	object.last = fighter.id
	object.maxGrip = fighter.stats.grip
	object.grip = fighter.stats.grip
	object.grabbedAt = now
	object.hurtAt = -math.huge
	object.grabs += 1
	tell(self, { kind = "grabbed", who = fighter.id, object = object.id, from = if from ~= fighter.id then from else nil })
end

-- A hit. `target` is who the server found in front of them, if anyone. Returns what it did:
--   "wait"   too soon after the last one
--   "miss"   nobody there
--   "push"   landed on someone with empty hands
--   "safe"   the holder only just picked it up
--   "hurt"   took some grip
--   "loose"  knocked it out of their hands
function Contest.hit(self: Contest, id: string, target: string?, now: number): string
	local fighter = self.fighters[id]
	if not self.open or not fighter or fighter.holding or now - fighter.hitAt < C.hitCooldown then
		return "wait"
	end
	fighter.hitAt = now
	fighter.pending = nil
	local other = if target then self.fighters[target] else nil
	if not other or other == fighter then
		tell(self, { kind = "miss", who = id })
		return "miss"
	end
	other.pending = nil -- (a hit interrupts picking something up)
	if not other.holding then
		tell(self, { kind = "push", who = id, target = target })
		return "push"
	end
	local object = self.objects[other.holding]
	if now - object.grabbedAt < C.secure then
		tell(self, { kind = "safe", who = id, target = target, object = object.id })
		return "safe"
	end
	object.grip -= fighter.stats.hit
	object.hurtAt = now
	if object.grip <= 1e-6 then
		tell(self, { kind = "hurt", who = id, target = target, object = object.id })
		letGo(self, object, now, true, id)
		return "loose"
	end
	tell(self, { kind = "hurt", who = id, target = target, object = object.id })
	return "hurt"
end

-- A shove, only while holding. The caller pushes whoever is close.
function Contest.shove(self: Contest, id: string, now: number): boolean
	local fighter = self.fighters[id]
	if not self.open or not fighter or not fighter.holding or now - fighter.shoveAt < C.shoveCooldown then
		return false
	end
	fighter.shoveAt = now
	tell(self, { kind = "shove", who = id })
	return true
end

-- Puts the object down on purpose, which gives up any claim to it.
function Contest.drop(self: Contest, id: string, now: number, keepsClaim: boolean?): boolean
	local fighter = self.fighters[id]
	local held = fighter and fighter.holding
	if not held then
		return false
	end
	letGo(self, self.objects[held], now, keepsClaim == true, nil)
	return true
end

-- Pick-ups that are done, and grip coming back.
function Contest.step(self: Contest, now: number, dt: number)
	if not self.open then
		return
	end
	-- (The first to finish gets it: sorted, so two at the same moment are settled by time.)
	local due: { Fighter } = {}
	for _, fighter in self.fighters do
		local pending = fighter.pending
		if pending then
			local object = self.objects[pending.object]
			if fighter.holding or object.state == "held" or not self.reach(fighter.id, pending.object) then
				fighter.pending = nil
			elseif now >= pending.doneAt then
				table.insert(due, fighter)
			end
		end
	end
	table.sort(due, function(a, b)
		local pa, pb = a.pending, b.pending
		local ta, tb = if pa then pa.doneAt else 0, if pb then pb.doneAt else 0
		return if ta ~= tb then ta < tb else a.id < b.id
	end)
	for _, fighter in due do
		local pending = fighter.pending
		fighter.pending = nil
		if pending then
			local object = self.objects[pending.object]
			if object.state ~= "held" then
				finishGrab(self, fighter, object, now)
			end
		end
	end
	for _, object in self.objects do
		local holder = if object.state == "held" and object.holder then self.fighters[object.holder] else nil
		if holder then
			-- (Grip tightens the longer they hold on: a reason to have it early.)
			local settled = math.min(C.settleMost, math.floor((now - object.grabbedAt) / C.settleEvery + 1e-6) * C.settleBy)
			local most = holder.stats.grip * (1 + settled)
			if most > object.maxGrip + 1e-6 then
				object.grip += most - object.maxGrip
				object.maxGrip = most
				tell(self, { kind = "settled", who = holder.id, object = object.id })
			end
			if now - object.hurtAt >= C.regenWait then
				object.grip = math.min(object.maxGrip, object.grip + C.regen * dt)
			end
		end
	end
end

-- Who would win an object if time ran out right now.
function Contest.winnerOf(self: Contest, objectId: number): string?
	local object = self.objects[objectId]
	if not object then
		return nil
	end
	local who = if object.state == "held" then object.holder else object.last
	return if who and self.fighters[who] then who else nil
end

-- Zero. Each object goes to its last valid holder, and nothing can change hands after this.
function Contest.finish(self: Contest): { [number]: string }
	self.open = false
	local won: { [number]: string } = {}
	local taken: { [string]: boolean } = {}
	for id in self.objects do
		local who = self:winnerOf(id)
		if who and not taken[who] then -- (one a round: the rules above already see to it)
			taken[who] = true
			won[id] = who
		end
	end
	for _, fighter in self.fighters do
		fighter.pending = nil
	end
	return won
end

return Contest
