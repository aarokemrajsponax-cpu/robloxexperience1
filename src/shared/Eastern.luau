--!strict
-- New York's clock, worked out from UTC: Vespera's gate opens at the same hour there every day,
-- summer time or not. The United States puts its clocks forward at two in the morning on the second
-- Sunday of March and back on the first Sunday of November.

local Config = require(script.Parent.Config)
local Seasons = require(script.Parent.Seasons)

local Eastern = {}

local HOUR, DAY = 3600, 86400

-- The n-th Sunday of a month, as seconds since 1970 (midnight, UTC).
local function sunday(year: number, month: number, n: number): number
	local first = Seasons.utc(year, month, 1)
	local _, _, _, weekday = Seasons.date(first)
	return first + ((8 - weekday) % 7 + (n - 1) * 7) * DAY
end

-- How far New York is from UTC at `now`, in seconds.
function Eastern.offset(now: number): number
	local year = Seasons.date(now)
	local summer = now >= sunday(year, 3, 2) + 7 * HOUR and now < sunday(year, 11, 1) + 6 * HOUR
	return if summer then -4 * HOUR else -5 * HOUR
end

-- From New York's clock to UTC. (Only asked for hours that happen exactly once a day.)
local function utc(there: number): number
	local summer = there + 4 * HOUR
	return if Eastern.offset(summer) == -4 * HOUR then summer else there + 5 * HOUR
end

export type Window = {
	open: boolean,
	from: number, -- when it last opened
	to: number, -- when that closes, or closed
	next: number, -- when it opens again
	day: number, -- the date it opened on, there: 20261225
}

-- The day's opening at `now`: the one that's on, or the last one if it's over.
function Eastern.window(now: number): Window
	local E = Config.Vespera
	local there = now + Eastern.offset(now)
	local today = there // DAY * DAY
	local from = utc(today + E.opens * HOUR)
	if from > now then
		today -= DAY
		from = utc(today + E.opens * HOUR)
	end
	local next_ = utc(today + DAY + E.opens * HOUR)
	-- (Never past the next one, on the day an hour goes missing.)
	local to = math.min(from + E.hours * HOUR, next_)
	local y, m, d = Seasons.date(today)
	return { open = now < to, from = from, to = to, next = next_, day = y * 10000 + m * 100 + d }
end

-- "3 AM", for signs.
function Eastern.clock(hour: number): string
	local h = hour % 24
	return ((h + 11) % 12 + 1) .. (if h < 12 then " AM" else " PM")
end

return Eastern
