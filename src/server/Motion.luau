--!strict
-- Watches how fast a player is really moving. A phone on a poor connection stutters, so it looks at
-- the distance covered over a couple of seconds and leaves room for lag; only what legs, falls and
-- shoves can't explain is caught.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local M = Config.Movement

local Motion = {}

export type Track = { points: { { t: number, at: Vector3 } }, good: Vector3?, extra: number, shutUntil: number }

function Motion.new(): Track
	return { points = {}, good = nil, extra = 0, shutUntil = -math.huge }
end

-- The game moved them itself: start afresh.
function Motion.placed(track: Track, at: Vector3)
	track.points = {}
	track.good = at
	track.extra = 0
end

-- A shove took them this far.
function Motion.pushed(track: Track, distance: number)
	track.extra += distance
end

-- Where they are now. False if nobody could have got there on foot.
function Motion.sample(track: Track, now: number, at: Vector3, run: number): boolean
	local points = track.points
	table.insert(points, { t = now, at = at })
	while #points > 2 and now - points[1].t > M.window do
		table.remove(points, 1)
		track.extra = math.max(0, track.extra - 1)
	end
	local function tooFar(from: { t: number, at: Vector3 }): boolean
		local gap = Vector3.new(at.X - from.at.X, 0, at.Z - from.at.Z).Magnitude
		return gap > run * M.allowance * (now - from.t) + M.slack + track.extra
	end
	-- (Since the window began, and since the last place they were seen to stand: if their screen
	-- froze there a while, they've that long to have walked.)
	local last = math.max(1, #points - 1)
	while last > 1 and (points[last - 1].at - points[last].at).Magnitude < 0.05 do
		last -= 1
	end
	if tooFar(points[1]) or tooFar(points[last]) then
		track.points = { { t = now, at = at } }
		track.shutUntil = now + M.shut
		return false
	end
	track.good = at
	return true
end

return Motion
