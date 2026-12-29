--!strict
-- The runaway cocoon (Config.Runaway): where it is at any moment. The server sets it going and says so in the
-- attributes of ReplicatedStorage.Runaway each time it's tagged (Services/Runaway); from those alone every
-- screen works out the same run (client/Views/RunawayView), so nothing's sent while it's running.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)
local Plot = require(script.Parent.Plot)
local R = Config.Runaway

local Runaway = {}

-- `from`: which way round the island it was at `since`, in degrees; `way`: 1 or -1. `left`: tags still to go.
export type State = { from: number, way: number, since: number, left: number, of: number, ends: number, rarity: string }

-- The one that's loose; nil: none is.
function Runaway.on(now: number): State?
	local f = ReplicatedStorage:FindFirstChild("Runaway")
	local ends = f and f:GetAttribute("Ends")
	if not f or type(ends) ~= "number" or now >= ends then
		return nil
	end
	local left = tonumber(f:GetAttribute("Left")) or 0
	if left <= 0 then
		return nil
	end
	return {
		from = tonumber(f:GetAttribute("From")) or 0,
		way = if f:GetAttribute("Way") == -1 then -1 else 1,
		since = tonumber(f:GetAttribute("Since")) or now,
		left = left,
		of = tonumber(f:GetAttribute("Of")) or left,
		ends = ends,
		rarity = tostring(f:GetAttribute("Rarity")),
	}
end

-- Which way round the island it is by now: a dash first, then a run.
function Runaway.turn(s: State, now: number): number
	local t = math.max(0, now - s.since)
	local far = R.speed * t + (R.dash.speed - R.speed) * math.min(t, R.dash.time)
	return s.from + s.way * math.deg(far / Plot.ROAD)
end

-- Its feet, and which way it's facing: from side to side of the road as it goes, never off it.
function Runaway.at(turn: number, way: number): CFrame
	local out = Plot.out(turn)
	local ahead = Plot.out(turn + 90) * way
	local weave = math.sin(math.rad(turn) * 11)
	local at = Plot.CENTRE + out * (Plot.ROAD + weave * 4) + Vector3.new(0, 0.35, 0)
	return CFrame.lookAt(at, at + ahead + out * math.cos(math.rad(turn) * 11) * 0.42 * way)
end

-- It's only just been tagged: nobody can again yet.
function Runaway.dashing(s: State, now: number): boolean
	return now - s.since < R.dash.time
end

-- How many tags it takes with this many people on the island.
function Runaway.tags(people: number): number
	return math.min(R.tags.most, R.tags.first + R.tags.each * math.max(0, people - 1))
end

return Runaway
