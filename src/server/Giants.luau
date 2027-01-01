--!strict
-- The giants (Config.Unleash): somebody's own pet, grown as tall as a house for a few seconds. What the rules make
-- of one is in Shared/Contest; this is what one does out in the arena. It comes down with a stomp that throws
-- everybody near its owner off their feet; then it does the one thing only its kind can (Shared/Signature says where
-- that lands and when); and then it goes about with them and puts its paw down on whoever has a cocoon. The rarer it
-- is, the further, harder and oftener. Everything after the stomp is marked on the floor first, so it can be run out of.
--
-- How a giant looks and moves is each screen's own (client/Views/GiantView): here it's wherever its owner is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Closing = require(ReplicatedStorage.Shared.Closing)
local Config = require(ReplicatedStorage.Shared.Config)
local Contest = require(ReplicatedStorage.Shared.Contest)
local Nav = require(ReplicatedStorage.Shared.Nav)
local Room = require(ReplicatedStorage.Shared.Room)
local Signature = require(ReplicatedStorage.Shared.Signature)

local U = Config.Unleash
local Giants = {}

-- Its own attack, on the way: what's going to land, and for everybody near, which of it's still to come for them.
export type Cast = { plan: Signature.Plan, began: number, at: Vector3, ahead: { [string]: { [number]: boolean } }, tugs: number }
export type Giant = {
	rank: number,
	stompAt: number, stomped: boolean,
	swipeAt: number, paw: { at: Vector3, lands: number }?,
	casts: { Cast },
	signAt: number, signs: number, -- when it next does it, and how often it still will
	volleyAt: number, volleys: number, -- for a kind that comes in volleys: the same
	seen: { [string]: Vector3 }, seenAt: number, -- where everybody was a beat ago
	going: { [string]: Vector3 }, -- and so how fast they're going, and which way
}
-- What this needs of the match it's in (Server/Match).
export type Field = {
	contest: Contest.Contest,
	left: number,
	random: Random,
	ids: () -> { string },
	feet: (id: string) -> Vector3?,
	flying: (id: string) -> boolean,
	-- Through the air to somewhere, in this long; or only back a bit.
	throw: (id: string, to: Vector3, time: number) -> (),
	push: (id: string, way: Vector3, far: number) -> (),
	land: (object: number, at: Vector3) -> (),
	settle: () -> (),
}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Giants.new(now: number, rank: number): Giant
	return {
		rank = rank,
		stompAt = now + U.rise, stomped = false,
		swipeAt = now + U.rise + 1, paw = nil,
		casts = {},
		signAt = now + U.rise + U.signAfter, signs = U.signs[rank].times,
		volleyAt = math.huge, volleys = 0,
		seen = {}, seenAt = now, going = {},
	}
end

-- Off through the air, `far` that way, and down somewhere they can stand.
local function send(field: Field, id: string, from: Vector3, way: Vector3, far: number): Vector3
	local to = Closing.inside(from + way * far, field.left, 3)
	local spot = Nav.safe(to.X, to.Z)
	field.throw(id, spot, U.flight)
	return spot
end

-- What it shook out of somebody's hands comes down nearer whoever's giant it is: the finer, the nearer.
local function toss(field: Field, held: number?, from: Vector3, to: Vector3, share: number)
	if held and field.contest.objects[held].holder == nil then
		local at = from:Lerp(to, share)
		field.land(held, Nav.safe(at.X, at.Z))
	end
end

-- Everybody within reach goes flying, and what they had lands half way back to them.
local function stomp(field: Field, id: string, rank: number, feet: Vector3, now: number)
	local reach = U.reach[rank]
	local hits: { string } = {}
	for _, other in field.ids() do
		local at = if other ~= id then field.feet(other) else nil
		local gap = if at then flat(at - feet) else nil
		if not at or not gap or gap.Magnitude > reach then
			continue
		end
		local held = field.contest.fighters[other].holding
		local did = field.contest:stomp(id, other, now)
		if did == "hurt" or did == "loose" then
			table.insert(hits, other)
			send(field, other, at, if gap.Magnitude > 0.5 then gap.Unit else Vector3.new(0, 0, 1), U.throw[rank])
		end
		field.settle()
		if did == "loose" or did == "out" then
			toss(field, held, at, feet, math.max(0.5, U.draws[rank]))
		end
	end
	field.contest:tell({ kind = "stomp", who = id, at = feet, amount = reach, hits = hits })
end

-- Who it's for, the best first: a cocoon near its owner, or whoever comes near its owner's. Nobody with either, and it's
-- whoever's close.
type Near = { id: string, at: Vector3, score: number }
local function near(field: Field, id: string, feet: Vector3, now: number, seek: number, guard: number): { Near }
	local guards = field.contest.fighters[id].holding ~= nil
	local list: { Near } = {}
	for _, other in field.ids() do
		local them = field.contest.fighters[other]
		local at = if other ~= id and not them.outUntil and them.bubbleUntil <= now then field.feet(other) else nil
		local far = if at then flat(at - feet).Magnitude else math.huge
		if at and far <= (if guards or not them.holding then guard else seek) then
			table.insert(list, { id = other, at = at, score = far + (if not guards and not them.holding then 100 else 0) })
		end
	end
	table.sort(list, function(a, b)
		return if a.score ~= b.score then a.score < b.score else a.id < b.id
	end)
	return list
end

-- Where somebody will have got to in a moment, if they keep on as they are. (The finer the giant, the less it's fooled by
-- somebody running in a straight line.)
local function ahead(giant: Giant, other: Near): Vector3
	local go = giant.going[other.id]
	return if go then other.at + go * U.leads[giant.rank] else other.at
end

-- It begins. False if there's nobody for it: it waits till there is.
local function begin(giant: Giant, field: Field, id: string, feet: Vector3, now: number, volley: number): boolean
	local s: Config.Sign = U.signs[giant.rank]
	local list = near(field, id, feet, now, U.signSeek, U.signSeek)
	local first = list[1]
	if not first and not s.hitsAll then
		return false
	end
	local aim = if first then ahead(giant, first) else Vector3.zero
	local gap = flat(aim - feet)
	local look = if gap.Magnitude > 0.5 then gap.Unit else Vector3.new(0, 0, -1)
	-- (Some of them stand between their owner and whoever it's for; the others come down right on top of them.)
	local at = if s.eye or s.rings or s.lanes or s.sweep then feet + look * math.min(gap.Magnitude, 9) else aim
	at = Vector3.new(at.X, (Room.ground(at.X, at.Z)), at.Z)
	local points: { Vector3 }? = nil
	if s.volleys or s.stars then
		local all: { Vector3 } = {}
		for k, other in list do
			if k <= (s.most or 6) then
				table.insert(all, ahead(giant, other))
			end
		end
		points = all
	end
	local seed = field.random:NextInteger(1, 1e6)
	local plan = Signature.plan(giant.rank, at, look, seed, points)
	-- (One it wouldn't be here to finish isn't begun.)
	if now + plan.long >= field.contest.fighters[id].effects.Unleashed then
		return false
	end
	table.insert(giant.casts, { plan = plan, began = now, at = at, ahead = {}, tugs = 0 })
	field.contest:tell({ kind = "sign", who = id, target = if first then first.id else nil, at = at, look = look, amount = giant.rank, seed = seed, points = points, volley = volley })
	return true
end

-- What of it has come for anybody, this beat. False once it's over.
local function strike(cast: Cast, field: Field, id: string, now: number): boolean
	local s: Config.Sign = U.signs[cast.plan.rank]
	local t = now - cast.began + 1e-6
	-- (A black hole has hold of everybody near it: a tug, and a moment to run, and another.)
	local tug = s.pulls and t < s.warn and t >= (s.from or 0) + cast.tugs * (s.every or 1)
	cast.tugs += if tug then 1 else 0
	local hits: { string }, points: { Vector3 } = {}, {}
	for _, other in field.ids() do
		local at = if other ~= id then field.feet(other) else nil
		if not at then
			cast.ahead[other] = nil
			continue
		end
		local them = field.contest.fighters[other]
		if tug and not them.outUntil and them.bubbleUntil <= now and not field.contest:has(other, "Shield", now) and not field.contest:has(other, "Mercy", now) and not field.flying(other) then
			local gap = flat(cast.at - at)
			if gap.Magnitude > 2 and gap.Magnitude <= (s.pulls or 0) then
				field.push(other, gap.Unit, math.min(s.tug or 0, gap.Magnitude - 1))
			end
		end
		-- (It gets them if it was still to come for where they were a moment ago, and has come for where they are now.
		-- So nobody's hit by what they've run out of, or run into after.)
		local was = cast.ahead[other] or {}
		local ahead: { [number]: boolean } = {}
		local by: Signature.Strike? = nil
		for k, one in cast.plan.strikes do
			local comes = Signature.when(one, at)
			if comes and comes > t then
				ahead[k] = true
			elseif comes and was[k] then
				by = one
			end
		end
		cast.ahead[other] = ahead
		if by then
			local held = them.holding
			local did = field.contest:smite(id, other, s.damage * (if by.big then 1 else 0.7), s.grip, now)
			if did == "hurt" or did == "loose" then
				table.insert(hits, other)
				table.insert(points, send(field, other, at, Signature.away(by, at), s.throw))
			end
			field.settle()
			local home = field.feet(id)
			if home and (did == "loose" or did == "out") then
				toss(field, held, at, home, U.draws[cast.plan.rank])
			end
		end
	end
	if #hits > 0 then
		field.contest:tell({ kind = "struck", who = id, at = cast.at, amount = cast.plan.rank, hits = hits, points = points })
	end
	return t < cast.plan.long + 0.1
end

-- Somewhere better to be than here, for somebody near this giant who can see what's marked on the floor (`sees`: seconds
-- they take to). Nil: here's fine.
function Giants.out(giant: Giant, feet: Vector3, now: number, sees: number): Vector3?
	for _, cast in giant.casts do
		local t = now - cast.began
		if t >= sees then
			local s: Config.Sign = U.signs[cast.plan.rank]
			local gap = flat(feet - cast.at)
			if s.pulls and gap.Magnitude < (s.reach or 0) + 7 then
				return feet + (if gap.Magnitude > 0.5 then gap.Unit else Vector3.new(0, 0, 1)) * ((s.reach or 0) + 9 - gap.Magnitude)
			end
			local to = Signature.out(cast.plan, feet, t, t + 2.6)
			if to then
				return to
			end
		end
	end
	return nil
end

-- One beat of one giant. False when it's done.
function Giants.step(giant: Giant, field: Field, id: string, now: number): boolean
	local feet = if field.contest.fighters[id] then field.feet(id) else nil
	if not feet or not field.contest:has(id, "Unleashed", now) then
		return false
	end
	local beat = math.max(now - giant.seenAt, 0.01)
	giant.seenAt = now
	for _, other in field.ids() do
		local at, was = field.feet(other), giant.seen[other]
		local go = if at and was then flat(at - was) / beat else Vector3.zero
		-- (Nobody runs that fast: they've been thrown, or carried off.)
		giant.going[other] = if go.Magnitude < 32 then go else Vector3.zero
		if at then
			giant.seen[other] = at
		end
	end
	local rank = giant.rank
	if not giant.stomped then
		if now >= giant.stompAt then
			giant.stomped = true
			stomp(field, id, rank, feet, now)
		end
		return true
	end
	-- What's on its way.
	for k = #giant.casts, 1, -1 do
		if not strike(giant.casts[k], field, id, now) then
			table.remove(giant.casts, k)
			giant.swipeAt = math.max(giant.swipeAt, now + 0.5)
		end
	end
	local s: Config.Sign = U.signs[rank]
	if giant.volleys > 0 and now >= giant.volleyAt then
		begin(giant, field, id, feet, now, (s.volleys or 1) - giant.volleys + 1)
		giant.volleys -= 1
		giant.volleyAt = now + (s.every or 1)
	end
	local busy = #giant.casts > 0 or giant.volleys > 0
	local paw = giant.paw
	if paw and now >= paw.lands then
		giant.paw = nil
		local reach = U.swipeReach[rank]
		local hits: { string } = {}
		for _, other in field.ids() do
			local at = if other ~= id then field.feet(other) else nil
			local gap = if at then flat(at - paw.at) else nil
			if at and gap and gap.Magnitude <= reach then
				local held = field.contest.fighters[other].holding
				local did = field.contest:smite(id, other, U.swipeDamage[rank], U.swipeGrip[rank], now)
				if did == "hurt" or did == "loose" then
					table.insert(hits, other)
					local away = flat(at - feet)
					field.push(other, if away.Magnitude > 0.5 then away.Unit else Vector3.new(0, 0, 1), U.swipeThrow)
				end
				field.settle()
				if did == "loose" or did == "out" then
					toss(field, held, at, feet, U.draws[rank])
				end
			end
		end
		field.contest:tell({ kind = "swat", who = id, at = paw.at, amount = reach, hits = hits })
	elseif not paw and not busy and giant.signs > 0 and now >= giant.signAt and begin(giant, field, id, feet, now, 1) then
		giant.signs -= 1
		giant.signAt = now + U.signAgain
		giant.volleys = (s.volleys or 1) - 1
		giant.volleyAt = now + (s.every or 1)
	elseif not paw and not busy and now >= giant.swipeAt then
		local first = near(field, id, feet, now, U.seek, U.guard)[1]
		if first then
			giant.swipeAt = now + U.swipeEvery[rank]
			giant.paw = { at = first.at, lands = now + U.swipeWarn }
			field.contest:tell({ kind = "swipe", who = id, target = first.id, at = first.at, amount = U.swipeWarn, volley = rank })
		end
	end
	return true
end

return Giants
