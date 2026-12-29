--!strict
-- The Cocoon Road (Config.Road): how far along today's somebody is, and what's next on it. The server
-- counts the steps and hands over what's there (Services/Daily); the screens read the same sums.

local Config = require(script.Parent.Config)
local Goals = require(script.Parent.Goals)

local Road = {}

-- What a save keeps: the day it's about, and the steps taken that day.
export type Kept = { day: number, steps: number }
export type Stop = { at: number, cocoon: string?, minutes: number?, least: number? }

local R = Config.Road
Road.LONG = R.stops[#R.stops].at

function Road.steps(kept: Kept, now: number): number
	return if kept.day == Goals.day(now) then math.min(Road.LONG, kept.steps) else 0
end

-- The next place with something at it, and which one that is. nil: they've walked it all.
function Road.next(steps: number): (Stop?, number)
	for k, stop in R.stops do
		if stop.at > steps then
			return stop, k
		end
	end
	return nil, #R.stops + 1
end

-- What a money one comes to.
function Road.pay(stop: Stop, income: number): number
	return math.ceil(math.max(stop.least or 0, income * (stop.minutes or 0) * 60))
end

return Road
