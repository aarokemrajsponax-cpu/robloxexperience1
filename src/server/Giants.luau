--!strict
-- The giants (Config.Unleash): somebody's own pet, grown as tall as a house for a few seconds. What the rules make
-- of one is in Shared/Contest; this is what one does out in the arena. It comes down with a stomp that throws
-- everybody near its owner off their feet, then goes about with them and puts its paw down on whoever has a cocoon.
-- Every paw is marked on the floor first, so it can be run out of.
--
-- How a giant looks and moves is each screen's own (client/Views/GiantView): here it's wherever its owner is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Closing = require(ReplicatedStorage.Shared.Closing)
local Config = require(ReplicatedStorage.Shared.Config)
local Contest = require(ReplicatedStorage.Shared.Contest)
local Nav = require(ReplicatedStorage.Shared.Nav)

local U = Config.Unleash
local Giants = {}

export type Giant = { stompAt: number, stomped: boolean, swipeAt: number, paw: { at: Vector3, lands: number }? }
-- What this needs of the match it's in (Server/Match).
export type Field = {
	contest: Contest.Contest,
	left: number,
	ids: () -> { string },
	feet: (id: string) -> Vector3?,
	bot: (id: string) -> boolean,
	-- Through the air to somewhere, in this long; or only back a bit.
	throw: (id: string, to: Vector3, time: number) -> (),
	push: (id: string, way: Vector3, far: number) -> (),
	land: (object: number, at: Vector3) -> (),
	settle: () -> (),
}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Giants.new(now: number): Giant
	return { stompAt = now + U.rise, stomped = false, swipeAt = now + U.rise + 1, paw = nil }
end

-- Everybody within reach goes flying, and what they had lands half way back to whoever's giant it is.
local function stomp(field: Field, id: string, feet: Vector3, now: number)
	field.contest:tell({ kind = "stomp", who = id, at = feet, amount = U.reach })
	for _, other in field.ids() do
		local at = if other ~= id then field.feet(other) else nil
		local gap = if at then flat(at - feet) else nil
		if not at or not gap or gap.Magnitude > U.reach then
			continue
		end
		local held = field.contest.fighters[other].holding
		local did = field.contest:stomp(id, other, now)
		if did == "hurt" or did == "loose" then
			local way = if gap.Magnitude > 0.5 then gap.Unit else Vector3.new(0, 0, 1)
			local to = Closing.inside(at + way * U.throw, field.left, 3)
			field.throw(other, Nav.safe(to.X, to.Z), U.flight)
		end
		field.settle()
		if held and (did == "loose" or did == "out") then
			local half = feet:Lerp(at, 0.5)
			field.land(held, Nav.safe(half.X, half.Z))
		end
	end
end

-- Who its paw is for: a cocoon near its owner, or whoever comes near its owner's. Nobody with either, and it's
-- whoever's close.
local function mark(field: Field, id: string, feet: Vector3, now: number): string?
	local guards = field.contest.fighters[id].holding ~= nil
	local best: string?, bestFar = nil, math.huge
	for _, other in field.ids() do
		local them = field.contest.fighters[other]
		local at = if other ~= id and not them.outUntil and them.bubbleUntil <= now then field.feet(other) else nil
		if at then
			local far = flat(at - feet).Magnitude
			if far > (if guards or not them.holding then U.guard else U.seek) then
				continue
			end
			local score = far + (if not guards and not them.holding then 100 else 0)
			if score < bestFar then
				best, bestFar = other, score
			end
		end
	end
	return best
end

-- One beat of one giant. False when it's done.
function Giants.step(giant: Giant, field: Field, id: string, now: number): boolean
	local feet = if field.contest.fighters[id] then field.feet(id) else nil
	if not feet or not field.contest:has(id, "Unleashed", now) then
		return false
	end
	if not giant.stomped then
		if now >= giant.stompAt then
			giant.stomped = true
			stomp(field, id, feet, now)
		end
		return true
	end
	local paw = giant.paw
	if paw and now >= paw.lands then
		giant.paw = nil
		field.contest:tell({ kind = "swat", who = id, at = paw.at, amount = U.swipeReach })
		for _, other in field.ids() do
			local at = if other ~= id then field.feet(other) else nil
			local gap = if at then flat(at - paw.at) else nil
			if gap and gap.Magnitude <= U.swipeReach then
				local did = field.contest:harm(id, other, U.swipeDamage, U.swipeGrip, now)
				if did == "hurt" or did == "loose" then
					local away = flat((at :: Vector3) - feet)
					field.push(other, if away.Magnitude > 0.5 then away.Unit else Vector3.new(0, 0, 1), U.swipeThrow)
				end
				field.settle()
			end
		end
	elseif not paw and now >= giant.swipeAt then
		local other = mark(field, id, feet, now)
		local at = if other then field.feet(other) else nil
		if other and at then
			giant.swipeAt = now + U.swipeEvery
			giant.paw = { at = at, lands = now + U.swipeWarn }
			field.contest:tell({ kind = "swipe", who = id, target = other, at = at, amount = U.swipeWarn })
		end
	end
	return true
end

return Giants
