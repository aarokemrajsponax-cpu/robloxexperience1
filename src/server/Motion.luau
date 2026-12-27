--!strict
-- Watches how fast a player is really moving. A phone on a poor connection stutters, so it looks at
-- the distance covered over a couple of seconds and leaves room for lag; only what legs, falls and
-- shoves can't explain is caught. It also watches for anyone who stays up in the air, sinks into the
-- floor or walks through the wall.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Room = require(ReplicatedStorage.Shared.Room)
local M = Config.Movement

local Motion = {}

type Point = { t: number, at: Vector3, may: number } -- `may`: how far legs could have taken them by then, all told
export type Track = {
	points: { Point },
	good: Vector3?, -- where they last honestly were
	floor: Vector3?, -- where they last had something under their feet
	upSince: number?, -- in the air since then
	shoved: number, -- by the game, since they were last looked at
	shoves: { { t: number, far: number } }, -- and lately
	run: number, -- their speed when last looked at
	quiet: number, -- just put somewhere by the game: their device may not know it until then
	was: { t: number, at: Vector3, to: Vector3 }?, -- when that was, where they were, and where they were put
	shutUntil: number,
	caught: { number }, -- when they were caught, lately
}

function Motion.new(): Track
	return { points = {}, good = nil, floor = nil, upSince = nil, shoved = 0, shoves = {}, run = 0, quiet = -math.huge, was = nil, shutUntil = -math.huge, caught = {} }
end

-- The game moved them itself: start afresh, from there. `from`: where they were, if that's known.
function Motion.placed(track: Track, at: Vector3, from: Vector3?)
	local now = os.clock()
	local last = track.points[#track.points]
	local was = from or (if last then last.at else nil)
	track.was = if was then { t = now, at = was, to = at } else nil
	track.points = { { t = now, at = at, may = 0 } }
	track.quiet = now + M.quiet
	track.good = at
	track.floor = at
	track.upSince = nil
	track.shoved, track.shoves = 0, {}
end

-- Their old body has gone and a new one is on its way: where it first appears says nothing about them.
function Motion.pause(track: Track)
	track.points = {}
	track.quiet = os.clock() + M.fresh
	track.was = nil
	track.upSince = nil
end

-- On a slow connection their device can go on saying where they were for a good while after the game
-- has put them somewhere else. So for `late` seconds, being no further from the old place than legs
-- could have taken them isn't running: they just haven't heard.
local function unheard(track: Track, now: number, at: Vector3, run: number): boolean
	local was = track.was
	if not was or now - was.t > M.late then
		track.was = nil
		return false
	end
	local gap = Vector3.new(at.X - was.at.X, 0, at.Z - was.at.Z).Magnitude
	return gap <= M.slack + run * M.allowance * (now - was.t)
end

-- Caught. True if it keeps happening: then it isn't their connection.
function Motion.again(track: Track, now: number): boolean
	table.insert(track.caught, now)
	while #track.caught > 0 and now - track.caught[1] > M.memory do
		table.remove(track.caught, 1)
	end
	return #track.caught >= M.strikes
end

-- Where there's something to stand on. (The arena, unless told otherwise.)
export type Ground = { footing: (x: number, z: number) -> number, outside: (at: Vector3) -> boolean, within: (at: Vector3) -> Vector3 }
local ARENA: Ground = {
	footing = Room.footing,
	outside = function(at: Vector3): boolean
		local half = Room.SIZE / 2
		return math.abs(at.X) > half + 1 or math.abs(at.Z) > half + 1 or at.Y < -5
	end,
	within = function(at: Vector3): Vector3
		local half = Room.SIZE / 2
		return Vector3.new(math.clamp(at.X, 2 - half, half - 2), at.Y, math.clamp(at.Z, 2 - half, half - 2))
	end,
}

-- In the arena: false if they've been in the air too long, or are under the floor or outside the
-- walls. `flying`: a launch pad has thrown them.
function Motion.grounded(track: Track, now: number, at: Vector3, flying: boolean, ground: Ground?): boolean
	if now < track.quiet then
		return true
	end
	local where = ground or ARENA
	local footing = where.footing(at.X, at.Z)
	local outside = where.outside(at)
	local was = track.was
	if outside and was and where.outside(was.at) and unheard(track, now, at, track.run) then
		return true -- (they've come from somewhere else altogether: the island, say)
	end
	if at.Y - footing <= 3 and not outside then
		track.upSince = nil
		track.floor = where.within(at)
		return true
	elseif flying then
		track.upSince = now
		return true
	end
	track.upSince = track.upSince or now
	if outside or now - (track.upSince or now) > M.airMost then
		track.upSince = nil
		track.shutUntil = now + M.shut
		return false
	end
	return true
end

-- A shove took them this far.
function Motion.pushed(track: Track, distance: number)
	track.shoved += distance
end

-- Where they are now. False if nobody could have got there on foot.
function Motion.sample(track: Track, now: number, at: Vector3, run: number): boolean
	if now < track.quiet then
		return true
	end
	local points = track.points
	-- (Added up as it goes: a boost that's just run out still explains the ground it covered.)
	local before = points[#points]
	local legs = math.max(run, track.run)
	local may = if before then before.may + legs * (now - before.t) else 0
	track.run = run
	table.insert(points, { t = now, at = at, may = may })
	while #points > 2 and now - points[1].t > M.window do
		table.remove(points, 1)
	end
	-- (A shove explains the ground it covered and is then forgotten: it can't be saved up for a leap.)
	local extra = 0
	if track.shoved > 0 then
		table.insert(track.shoves, { t = now, far = track.shoved })
		track.shoved = 0
	end
	for k = #track.shoves, 1, -1 do
		if now - track.shoves[k].t > M.window + M.late then
			table.remove(track.shoves, k)
		else
			extra += track.shoves[k].far
		end
	end
	local function tooFar(from: Point): boolean
		local gap = Vector3.new(at.X - from.at.X, 0, at.Z - from.at.Z).Magnitude
		return gap > (may - from.may) * M.allowance + M.slack + extra
	end
	-- (Since the window began, and since the last place they were seen to stand: if their screen
	-- froze there a while, they've that long to have walked.)
	local last = math.max(1, #points - 1)
	while last > 1 and (points[last - 1].at - points[last].at).Magnitude < 0.05 do
		last -= 1
	end
	if tooFar(points[1]) or tooFar(points[last]) then
		if unheard(track, now, at, legs) then
			-- (It counts for nothing, and nobody grabs from a place they've left.)
			table.remove(points)
			track.shutUntil = math.max(track.shutUntil, now + M.quiet / 2)
			return true
		end
		track.points = { { t = now, at = at, may = 0 } }
		track.shutUntil = now + M.shut
		return false
	end
	-- (Someone just caught has to behave for a moment before where they are counts.)
	if now >= track.shutUntil then
		track.good = at
	end
	return true
end

return Motion
