--!strict
-- The rules of the fight: who holds what, who's hurt, and who wins each cocoon at zero. Pure rules
-- with no Roblox services in them: the caller says what time it is and who can reach what. The
-- server runs this, and nothing a client says changes anything in here directly.
--
-- Every cocoon has a state of its own:
--   untouched  nobody has held it yet
--   held       one holder, whose grip is being worn down by hits
--   loose      on the floor; `last` is who wins it if nobody picks it up by zero
--
-- A hit always takes some health. If its target is holding a cocoon it loosens their grip too, and
-- grip goes first: you lose the cocoon before you're knocked out.

local Config = require(script.Parent.Config)
local Stats = require(script.Parent.Stats)

local C = Config.Contest
local H = Config.Health
local B = Config.Boost
local U = Config.Unleash

local Contest = {}
Contest.__index = Contest

-- The abilities' buttons, by what a screen sends for them.
Contest.BUTTONS = {} :: { [string]: number }
for k = 1, Config.Slots do
	Contest.BUTTONS["ability" .. k] = k
end

export type Fighter = {
	id: string,
	stats: Stats.Stats,
	weapon: string,
	holding: number?,
	health: number,
	hurtAt: number,
	hurtBy: string?, -- who did that
	outUntil: number?, -- knocked out until then
	bubbleUntil: number, -- just back in, and safe
	hitAt: number,
	shoveAt: number,
	boostAt: number,
	slots: { string }, -- the abilities they brought ("" for none)
	usedAt: { [string]: number },
	soaks: number, -- hits their shield will still take
	ice: number, -- hits the ice round them will still take
	skill: number?, -- how good they are (Shared/Skill): people only
	calm: number?, -- people only: seconds they've been holding one with nobody about
	fresh: boolean?, -- still learning the game: the hacker powers leave them alone
	ease: number?, -- how much of the room computer players give a beginner they get: 1 all of it (Shared/First)
	comeback: number?, -- how much help they get, for having lost and lost (Config.Comeback)
	effects: { [string]: number }, -- what's on them (a power, an ability), and until when
	charge: number, -- how full their meter is, out of 100 (Config.Unleash)
	wants: boolean, -- pressed, and there were two giants out already: theirs is next
	rank: number, -- how rare the pet they let out is, 1 to 10 (Shared/Signature)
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
	owed: string?, -- shaken loose by this one's giant: theirs to pick up, and nobody else's until then
	owedUntil: number,
	grabs: number, -- how many times it has been picked up
}
export type Event = {
	kind: string,
	who: string?,
	target: string?,
	object: number?,
	from: string?,
	weapon: string?,
	amount: number?,
	power: string?,
	at: Vector3?,
	look: Vector3?,
	to: Vector3?,
	name: string?, -- `who` and `from`, by name: either may have left by the time it's read
	fromName: string?,
	-- (A giant's own attack: what its luck was, where people were, which volley of it this is, and who it hit.)
	seed: number?,
	points: { Vector3 }?,
	volley: number?,
	hits: { string }?,
}

type Self = {
	fighters: { [string]: Fighter },
	objects: { [number]: Object },
	events: { Event },
	open: boolean, -- grabbing and hitting allowed
	mend: number, -- how fast health comes back, against the usual
	run: number, -- and how fast everyone runs, how tight every grip is, and how long boosts and
	grip: number, -- abilities take to come back (a round's twist changes these)
	wait: number,
	reach: (who: string, object: number) -> boolean,
}
export type Contest = typeof(setmetatable({} :: Self, Contest))

-- `reach(who, object)`: whether that fighter is close enough to pick that cocoon up right now.
function Contest.new(reach: (who: string, object: number) -> boolean): Contest
	return setmetatable({ fighters = {}, objects = {}, events = {}, open = false, mend = 1, run = 1, grip = 1, wait = 1, reach = reach } :: Self, Contest)
end

local function tell(self: Contest, event: Event)
	table.insert(self.events, event)
end
Contest.tell = tell

-- They were picking something up, and now they aren't. `why`: "hit", "far" or "beaten" (somebody else has it).
local function fumble(self: Contest, fighter: Fighter, why: string?)
	local pending = fighter.pending
	fighter.pending = nil
	if pending and why then
		tell(self, { kind = "fumbled", who = fighter.id, object = pending.object, power = why })
	end
end

-- What has happened since this was last asked.
function Contest.take(self: Contest): { Event }
	local list = self.events
	self.events = {}
	return list
end

function Contest.addFighter(self: Contest, id: string, stats: Stats.Stats, weapon: string?, slots: { string }?)
	self.fighters[id] = {
		id = id,
		stats = stats,
		weapon = weapon or "Bat",
		holding = nil,
		health = H.full,
		hurtAt = -math.huge,
		outUntil = nil,
		bubbleUntil = -math.huge,
		hitAt = -math.huge,
		shoveAt = -math.huge,
		boostAt = -math.huge,
		slots = slots or {},
		usedAt = {},
		soaks = 0,
		ice = 0,
		effects = {},
		charge = 0,
		wants = false,
		rank = 1,
		pending = nil,
	}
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
		owed = nil,
		owedUntil = -math.huge,
		grabs = 0,
	}
end

-- Whether something (a power, an ability) is on a fighter now.
function Contest.has(self: Contest, id: string, effect: string, now: number): boolean
	local fighter = self.fighters[id]
	return fighter ~= nil and (fighter.effects[effect] or -math.huge) > now
end

function Contest.give(self: Contest, id: string, effect: string, untilTime: number)
	local fighter = self.fighters[id]
	if fighter then
		fighter.effects[effect] = untilTime
	end
end

-- Something that fills their meter. (Not while their giant's out: one can't pay for the next.)
function Contest.fill(self: Contest, id: string?, much: number, now: number)
	local fighter = if id then self.fighters[id] else nil
	if not id or not fighter or not self.open or fighter.charge >= 100 or self:has(id, "Unleashed", now) then
		return
	end
	fighter.charge = math.min(100, fighter.charge + much)
	if fighter.charge >= 100 then
		tell(self, { kind = "charged", who = id })
	end
end

-- How many giants are out.
function Contest.giants(self: Contest, now: number): number
	local n = 0
	for id in self.fighters do
		n += if self:has(id, "Unleashed", now) then 1 else 0
	end
	return n
end

-- Whether a hacker power has taken their boost and abilities away for now.
function Contest.stopped(self: Contest, id: string, now: number): boolean
	return self:has(id, "Freeze", now) or self:has(id, "Glitch", now)
end

-- How fast a fighter goes right now.
function Contest.pace(self: Contest, id: string, now: number): number
	local fighter = self.fighters[id]
	if not fighter then
		return 16
	end
	local speed = fighter.stats.run * self.run
	local boosting = now - fighter.boostAt < B.time
	if fighter.holding then
		speed *= fighter.stats.carry * (if boosting then B.carry else 1)
	else
		speed *= (if boosting then B.run else 1)
		if self:has(id, "Zoom", now) then
			speed *= Config.Arena.powers.Zoom.run or 1
		end
	end
	if self:has(id, "Unleashed", now) then
		speed *= U.run[self.fighters[id].rank]
	end
	if self:has(id, "Slow", now) then
		speed *= 0.7
	end
	if self:has(id, "Glitch", now) then
		speed *= Config.Abilities.Glitch.run or 1
	end
	if self:has(id, "Stuck", now) then
		speed *= Config.Abilities.Trap.run or 1
	end
	return if self:has(id, "Freeze", now) then 0 else speed
end

-- How much stronger somebody is for having lost and lost: what they hold, and what they knock loose.
local function stronger(fighter: Fighter): number
	return 1 + Config.Comeback.stronger * (fighter.comeback or 0)
end

-- How tight a fighter's grip is when they've just taken hold.
function Contest.hold(self: Contest, id: string): number
	local fighter = self.fighters[id]
	return if fighter then fighter.stats.grip * self.grip * stronger(fighter) else 1
end

-- When their boost is ready again (in the past: now).
function Contest.boostReady(self: Contest, id: string): number
	local fighter = self.fighters[id]
	return if fighter then fighter.boostAt + B.cooldown * self.wait else math.huge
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
	if by and by ~= holder then
		self:fill(holder, U.robbed, now)
	end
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

-- Whether somebody could pick a cocoon up, if they were near enough: it's on the floor, they haven't only just
-- lost it, and it isn't somebody else's for the moment.
function Contest.free(self: Contest, id: string, objectId: number, now: number): boolean
	local object = self.objects[objectId]
	return object ~= nil and object.state ~= "held" and (object.lockout[id] or -math.huge) <= now and (object.owed == nil or object.owed == id or object.owedUntil <= now)
end

-- Starts picking a cocoon up. It takes the fighter's grab time, and they must stay close.
function Contest.grab(self: Contest, id: string, objectId: number, now: number): (boolean, string?)
	local fighter, object = self.fighters[id], self.objects[objectId]
	if not self.open then
		return false, "Not yet"
	elseif not fighter or not object or fighter.outUntil then
		return false, "Nothing there"
	elseif self:has(id, "Freeze", now) then
		return false, "Frozen"
	elseif fighter.holding then
		return false, "Hands full"
	elseif object.state == "held" then
		return false, "Someone has it"
	elseif (object.lockout[id] or -math.huge) > now then
		return false, "You just lost it"
	elseif not self:free(id, objectId, now) then
		return false, "Not yours yet"
	elseif not self.reach(id, objectId) then
		return false, "Too far"
	end
	local pending = fighter.pending
	if pending and pending.object == objectId then
		return true, nil -- (already on its way)
	end
	fighter.pending = { object = objectId, doneAt = now + fighter.stats.grab }
	tell(self, { kind = "reaching", who = id, object = objectId, amount = fighter.stats.grab })
	return true, nil
end

local function finishGrab(self: Contest, fighter: Fighter, object: Object, now: number)
	-- (Picking up another cocoon gives up any claim to one left on the floor.)
	for _, other in self.objects do
		if other ~= object and other.last == fighter.id and other.state == "loose" then
			other.last = nil
		end
	end
	local from = object.last
	fighter.holding = object.id
	fighter.bubbleUntil = -math.huge
	object.state = "held"
	object.holder = fighter.id
	object.last = fighter.id
	object.maxGrip = self:hold(fighter.id)
	object.grip = object.maxGrip
	object.grabbedAt = now
	object.hurtAt = -math.huge
	object.grabs += 1
	object.owed = nil
	self:fill(fighter.id, U.grab + (if from and from ~= fighter.id then U.steal else 0), now)
	tell(self, { kind = "grabbed", who = fighter.id, object = object.id, from = if from ~= fighter.id then from else nil })
end

-- Whether a fighter could swing right now.
function Contest.canHit(self: Contest, id: string, now: number): boolean
	local fighter = self.fighters[id]
	return self.open and fighter ~= nil and not fighter.outUntil and not fighter.holding and not self:has(id, "Freeze", now) and now - fighter.hitAt >= Config.Weapons[fighter.weapon].cooldown - C.early
end

-- Something a bubble or a shield stops: true if one did. (A shield wears out; a bubble only pops.)
local function safe(self: Contest, by: string?, target: string, now: number, weapon: string?): boolean
	local other = self.fighters[target]
	if other.bubbleUntil <= now and not self:has(target, "Shield", now) then
		return false
	end
	if other.bubbleUntil <= now then
		other.soaks -= 1
		if other.soaks <= 0 then
			other.effects.Shield = -math.huge
		end
	end
	tell(self, { kind = "safe", who = by, target = target, weapon = weapon })
	return true
end

-- (For what isn't a hit but is stopped by the same things.)
Contest.parry = safe

-- Into somebody's trap: held by the feet for a moment. (They can still swing, and use what they have.)
-- Says if the trap is spent.
function Contest.snare(self: Contest, by: string, target: string, now: number): boolean
	local other = self.fighters[target]
	if not other or other.outUntil or not self.open or self:has(target, "Stuck", now) then
		return false
	elseif not safe(self, by, target, now) then
		other.effects.Stuck = now + (Config.Abilities.Trap.stick or 0)
		tell(self, { kind = "snared", who = by, target = target })
	end
	return true
end

-- The hacker powers, on one fighter: "Freeze" or "Glitch". Says if it took.
function Contest.hack(self: Contest, by: string, target: string, name: string, now: number): boolean
	local other, about = self.fighters[target], Config.Abilities[name]
	if not other or other.outUntil or other.fresh or not self.open or self:has(target, "No" .. name, now) then
		return false
	end
	-- (A glitch goes through a shield, and takes it away. Nothing goes through a bubble.)
	if (name == "Freeze" or other.bubbleUntil > now) and safe(self, by, target, now) then
		return false
	end
	other.effects[name] = now + (about.time or 0)
	other.effects["No" .. name] = now + (about.time or 0) + (about.rest or 0)
	fumble(self, other, "hit")
	if name == "Freeze" then
		other.ice = about.hits or 1
	else
		for _, what in { "Shield", "Grip", "Decoy" } do
			other.effects[what] = -math.huge
		end
	end
	tell(self, { kind = "hacked", who = by, target = target, power = name })
	return true
end

-- Takes some health (and grip, if they're holding). Says what it did:
--   "safe"   they've only just come back in, or a shield took it
--   "hurt"   it landed      "loose"  and the cocoon came out of their hands      "out"  and that's them
function Contest.harm(self: Contest, by: string?, target: string, damage: number, grip: number, now: number, weapon: string?): string
	local other = self.fighters[target]
	if not other or other.outUntil or not self.open then
		return "miss"
	end
	if safe(self, by, target, now, weapon) then
		other.pending = nil
		return "safe"
	end
	fumble(self, other, "hit") -- (being hit interrupts picking something up)
	-- (Ice cracks, then breaks: a frozen fighter can't be hit to pieces.)
	if self:has(target, "Freeze", now) then
		other.ice -= 1
		if other.ice <= 0 then
			other.effects.Freeze = -math.huge
		end
	end
	-- (With a giant at their side, they can take more of it: the finer, the more.)
	local tough = if self:has(target, "Unleashed", now) then U.tough[other.rank] else 1
	damage, grip = damage * tough, grip * tough
	other.health -= damage
	other.hurtAt = now
	other.hurtBy = by
	self:fill(by, U.hit, now)
	local held = other.holding
	local result = "hurt"
	-- (`power` says if their hold is too new for this to loosen it, so a screen can say why nothing moved.)
	local firm = held ~= nil and now - self.objects[held].grabbedAt < C.secure
	tell(self, { kind = "hurt", who = by, target = target, object = held, weapon = weapon, amount = math.floor(damage + 0.5), power = if firm then "firm" else nil })
	if held then
		local object = self.objects[held]
		-- (Only just picked up: it hurts, but it doesn't loosen their grip yet.)
		if now - object.grabbedAt >= C.secure then
			object.grip -= if self:has(target, "Grip", now) then grip * (Config.Abilities.Grip.share or 1) else grip
			object.hurtAt = now
			if object.grip <= 1e-6 then
				letGo(self, object, now, true, by)
				result = "loose"
			end
		end
	end
	if other.health <= 0 then
		other.health = 0
		local still = other.holding
		if still then
			letGo(self, self.objects[still], now, true, by)
		end
		other.outUntil = now + H.out
		other.effects = {}
		other.wants = false
		tell(self, { kind = "out", who = by, target = target, weapon = weapon })
		self:fill(by, U.out, now)
		self:fill(target, U.downed, now)
		result = "out"
	end
	return result
end

-- A swing, at whoever the server found in front of them (nearest first). Returns what it did to each.
function Contest.hit(self: Contest, id: string, targets: { string }, now: number): { [string]: string }?
	if not self:canHit(id, now) then
		return nil
	end
	local fighter = self.fighters[id]
	local weapon = Config.Weapons[fighter.weapon]
	-- (One that arrives a touch early over a poor connection counts, and the next waits for it.)
	fighter.hitAt = math.max(now, math.min(now + C.early, fighter.hitAt + weapon.cooldown))
	fighter.pending = nil
	fighter.bubbleUntil = -math.huge -- (swinging bursts your own bubble, and gives you away)
	fighter.effects.Decoy = -math.huge
	tell(self, { kind = "swing", who = id, weapon = fighter.weapon })
	local power = fighter.stats.hit * (if self:has(id, "Mighty", now) then Config.Arena.powers.Mighty.hit or 1 else 1)
	local did: { [string]: string } = {}
	for k, target in targets do
		if k > weapon.targets then
			break
		end
		if target ~= id then
			did[target] = self:harm(id, target, weapon.damage * power, weapon.grip * power * stronger(fighter) * (if self:has(id, "Unleashed", now) then U.loosens[fighter.rank] else 1), now, fighter.weapon)
		end
	end
	return did
end

-- A shove, only while holding. The caller pushes whoever is close.
function Contest.shove(self: Contest, id: string, now: number): boolean
	local fighter = self.fighters[id]
	if not self.open or not fighter or fighter.outUntil or not fighter.holding or self:has(id, "Freeze", now) or now - fighter.shoveAt < C.shoveCooldown - C.early then
		return false
	end
	fighter.shoveAt = now
	tell(self, { kind = "shove", who = id })
	return true
end

-- The Boost button.
function Contest.boost(self: Contest, id: string, now: number): boolean
	local fighter = self.fighters[id]
	if not fighter or fighter.outUntil or self:stopped(id, now) or now < self:boostReady(id) then
		return false
	end
	fighter.boostAt = now
	tell(self, { kind = "boost", who = id })
	return true
end

-- The big button: the meter's full, and out it comes. With two of them out already it's kept, and theirs is next
-- (Contest.step). Nothing touches them until it has stomped, and whatever was holding them lets go.
function Contest.unleash(self: Contest, id: string, now: number): (boolean, string?)
	local fighter = self.fighters[id]
	if not fighter or not self.open or fighter.charge < 100 then
		return false, "Not full yet"
	elseif fighter.outUntil then
		return false, "Knocked out"
	elseif self:giants(now) >= U.most then
		fighter.wants = true
		return false, "Next"
	end
	fighter.charge, fighter.wants = 0, false
	for _, what in { "Freeze", "Glitch", "Stuck" } do
		fighter.effects[what] = -math.huge
	end
	fighter.effects.Unleashed = now + U.rise + U.time[fighter.rank]
	fighter.bubbleUntil = math.max(fighter.bubbleUntil, now + U.rise)
	tell(self, { kind = "unleash", who = id })
	return true, nil
end

-- Hit by a giant, whatever it did it with. Once they have been, no giant can touch them for a moment (`mercy`): they're
-- sent flying, and it's theirs to run with what's left. (`harm` asks whether a bubble or a shield stops it, as it does
-- for everything.) `all`: whatever they had flies out of their hands, however tight they were holding it. What does
-- come loose is for whoever's giant it is to pick up first.
function Contest.smite(self: Contest, by: string, target: string, damage: number, grip: number, now: number, all: boolean?): string
	local other = self.fighters[target]
	if self:has(target, "Mercy", now) then
		return "miss"
	end
	local held = other and other.holding
	local did = self:harm(by, target, damage, grip, now, "Giant")
	if all and held and other.holding == held and did == "hurt" then
		letGo(self, self.objects[held], now, true, by)
		did = "loose"
	end
	if did == "hurt" or did == "loose" then
		other.effects.Mercy = now + U.mercy
	end
	if held and (did == "loose" or did == "out") then
		self.objects[held].owed, self.objects[held].owedUntil = by, now + U.first[self.fighters[by].rank]
	end
	return did
end
-- Its foot comes down near them.
function Contest.stomp(self: Contest, by: string, target: string, now: number): string
	local giant = self.fighters[by]
	return self:smite(by, target, U.damage[if giant then giant.rank else 1], 0, now, true)
end

-- The wind outside the ring (Shared/Closing) works at whatever they're holding, and at nothing else.
function Contest.slip(self: Contest, id: string, much: number, now: number)
	local fighter = self.fighters[id]
	local held = fighter and fighter.holding
	if held and self.open then
		local object = self.objects[held]
		object.grip -= much
		object.hurtAt = now
		if object.grip <= 0 then
			letGo(self, object, now, true, nil)
		end
	end
end

-- The last stretch: everybody can boost again, at once.
function Contest.rush(self: Contest)
	for _, fighter in self.fighters do
		fighter.boostAt = -math.huge
	end
	tell(self, { kind = "rush" })
end

-- When an ability is ready again (in the past: now).
function Contest.readyAt(self: Contest, id: string, slot: number): number
	local fighter = self.fighters[id]
	local name = fighter and fighter.slots[slot]
	local ability = if name then Config.Abilities[name] else nil
	return if fighter and name and ability then (fighter.usedAt[name] or -math.huge) + ability.cooldown * self.wait else math.huge
end

-- An ability's button. Gives back its name if it can be used, and starts its clock; what it does out
-- in the arena is the caller's part, and what it does to a fighter is done here.
function Contest.use(self: Contest, id: string, slot: number, now: number, at: Vector3?, look: Vector3?): string?
	local fighter = self.fighters[id]
	if not self.open or not fighter or fighter.outUntil or self:stopped(id, now) or now < self:readyAt(id, slot) - C.early then
		return nil
	end
	local name = fighter.slots[slot]
	local ability = Config.Abilities[name]
	fighter.usedAt[name] = now
	if name == "Shield" or name == "Grip" or name == "Decoy" then
		fighter.effects[name] = now + (ability.time or 0)
		fighter.soaks = if name == "Shield" then ability.hits or 1 else fighter.soaks
	elseif name == "Wind" then
		fighter.health = math.min(H.full, fighter.health + (ability.health or 0))
		local held = fighter.holding
		if held then
			local object = self.objects[held]
			object.grip = math.min(object.maxGrip, object.grip + object.maxGrip * (ability.share or 0))
		end
	end
	tell(self, { kind = "ability", who = id, power = name, at = at, look = look })
	return name
end

-- Puts the cocoon down on purpose, which gives up any claim to it.
function Contest.drop(self: Contest, id: string, now: number, keepsClaim: boolean?): boolean
	local fighter = self.fighters[id]
	local held = fighter and fighter.holding
	if not held then
		return false
	end
	letGo(self, self.objects[held], now, keepsClaim == true, nil)
	return true
end

-- Pick-ups that are done, grip and health coming back, and anyone knocked out getting up.
function Contest.step(self: Contest, now: number, dt: number)
	-- (The first to finish gets it: sorted, so two at the same moment are settled by time.)
	local due: { Fighter } = {}
	for id, fighter in self.fighters do
		if fighter.outUntil then
			if now >= fighter.outUntil then
				fighter.outUntil = nil
				fighter.health = H.full
				fighter.bubbleUntil = now + H.bubble
				tell(self, { kind = "back", who = id })
			end
		elseif fighter.health < H.full and now - fighter.hurtAt >= H.regenWait then
			fighter.health = math.min(H.full, fighter.health + H.regen * self.mend * dt)
		end
		if fighter.holding then
			self:fill(id, U.hold * dt, now)
		end
		if fighter.wants and self:giants(now) < U.most then
			self:unleash(id, now)
		end
		local pending = fighter.pending
		if pending then
			local object = self.objects[pending.object]
			if not self.open or fighter.holding or fighter.outUntil or object.state == "held" or not self.reach(fighter.id, pending.object) then
				fumble(self, fighter, if not self.open or fighter.outUntil then nil elseif object.state == "held" then "beaten" else "far")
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
			else
				tell(self, { kind = "fumbled", who = fighter.id, object = object.id, power = "beaten" })
			end
		end
	end
	for _, object in self.objects do
		local holder = if object.state == "held" and object.holder then self.fighters[object.holder] else nil
		if holder then
			-- (Grip tightens the longer they hold on: a reason to have it early.)
			local settled = math.min(C.settleMost, math.floor((now - object.grabbedAt) / C.settleEvery + 1e-6) * C.settleBy)
			local most = self:hold(holder.id) * (1 + settled)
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

-- Who would win a cocoon if time ran out right now.
function Contest.winnerOf(self: Contest, objectId: number): string?
	local object = self.objects[objectId]
	if not object then
		return nil
	end
	local who = if object.state == "held" then object.holder else object.last
	return if who and self.fighters[who] then who else nil
end

-- Zero. Each cocoon goes to its last valid holder, and nothing can change hands after this.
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
		fighter.wants = false
		fighter.effects.Unleashed = -math.huge
	end
	return won
end

return Contest
