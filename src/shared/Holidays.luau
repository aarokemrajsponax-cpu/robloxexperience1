--!strict
-- The holidays: on the day itself its show (Config.Shows.List, by `season`) starts by itself, once an hour, on
-- every server at the same moment. All of it comes from the clock, so there's nothing to send: which show, when,
-- and its seed. A day here is as long as it's that day anywhere on Earth. And New Year: on the hour, every hour,
-- for as long as it's midnight somewhere, with the countdown's end on the hour to the second.

local Config = require(script.Parent.Config)
local Seasons = require(script.Parent.Seasons)
local Shows = require(script.Parent.Shows)

local HOUR, DAY = 3600, 86400
local MINUTE = 20 -- past the hour: clear of the Cocoon Storm and Vespera's gate
local NEW_YEAR = "NewYear"

local Holidays = {}

-- Where it's midnight at each hour of New Year's Eve and after, by how far it is ahead of UTC.
local CITIES: { [number]: string } = {
	[14] = "Kiritimati", [13] = "Auckland", [12] = "Fiji", [11] = "Sydney", [10] = "Brisbane", [9] = "Tokyo", [8] = "Singapore", [7] = "Bangkok",
	[6] = "Dhaka", [5] = "Karachi", [4] = "Dubai", [3] = "Istanbul", [2] = "Cairo", [1] = "Paris", [0] = "London", [-1] = "Cape Verde",
	[-2] = "Greenland", [-3] = "Rio", [-4] = "Puerto Rico", [-5] = "New York", [-6] = "Chicago", [-7] = "Denver", [-8] = "Los Angeles", [-9] = "Alaska",
	[-10] = "Hawaii", [-11] = "American Samoa", [-12] = "everybody",
}
-- (Each hour is somebody's: the first is 14 hours ahead, the last 12 behind.)
local EAST, WEST = 14, 12

-- Easter Sunday: month and day. (The usual sum, for any year.)
function Holidays.easter(year: number): (number, number)
	local a, b, c = year % 19, year // 100, year % 100
	local d = (19 * a + b - b // 4 - (b - (b + 8) // 25 + 1) // 3 + 15) % 30
	local e = (32 + 2 * (b % 4) + 2 * (c // 4) - d - c % 4) % 7
	local m = (a + 11 * d + 22 * e) // 451
	local n = d + e - 7 * m + 114
	return n // 31, n % 31 + 1
end

-- The midnight nearest to `now` that a New Year began at in UTC, and that year.
local function newYear(now: number): (number, number)
	local year = Seasons.date(now + 30 * DAY)
	return Seasons.utc(year, 1, 1), year
end
-- Where the new year begins just then, at `now` (or as good as); nil: nowhere. And which year it is.
function Holidays.midnight(now: number): (string?, number)
	local at, year = newYear(now)
	local ahead = math.floor((at - now) / HOUR + 0.5)
	return if math.abs((at - now) - ahead * HOUR) < 300 then CITIES[ahead] else nil, year
end

-- How long a show that counts down has been on when it's midnight in it: start it so long before. (Its parts are as
-- long whichever way it goes: any plan of it says. It's asked for all the time, and never Shows.plan, which is only
-- for the one that's on.)
type Long = { lead: number?, over: number }
local longs: { [string]: Long } = {}
local function long(id: string): Long
	local it = longs[id]
	if not it then
		local plan = Shows.make(id, 1, "home")
		it = { lead = Shows.zero(plan), over = plan.over }
		longs[id] = it
	end
	return it
end
function Holidays.lead(id: string): number?
	return if Config.Shows.List[id] then long(id).lead else nil
end

local ids: { [string]: string } = {} -- the show for each season's day
for id, about in Config.Shows.List do
	if about.season and id ~= NEW_YEAR then
		ids[about.season] = id
	end
end

-- Whose day it is at `now`, somewhere: the id of its show. (Two at once: the one that's begun last.)
function Holidays.today(now: number): string?
	local year = Seasons.date(now)
	local best, from = nil, -math.huge
	for _, s in Seasons.list do
		local id = ids[s.id]
		local month, day = s.day[1], s.day[2]
		if id == "Easter" then
			month, day = Holidays.easter(year)
		end
		if id then
			local at = Seasons.utc(year, month, day)
			local began, ends = at - EAST * HOUR, at + DAY + WEST * HOUR
			if now >= began and now < ends and began > from then
				best, from = id, began
			end
		end
	end
	return best
end

-- This hour's: its show, when it starts (which may have been), and its seed. nil: it's nobody's day.
export type Due = { id: string, at: number, seed: number }
local function due(id: string, at: number): Due
	-- (From the hour, and nothing else: the same on every server.)
	return { id = id, at = at, seed = (at // HOUR * 7919 + 13) % 9999999 + 1 }
end
function Holidays.due(now: number): Due?
	local lead = Holidays.lead(NEW_YEAR) or 0
	-- (The hour whose countdown's next, or has only just been.)
	local over = long(NEW_YEAR).over - lead
	local hour = math.ceil((now - over) / HOUR) * HOUR
	local year = newYear(now)
	if hour >= year - EAST * HOUR and hour <= year + WEST * HOUR then
		return due(NEW_YEAR, hour - lead)
	end
	local at = now // HOUR * HOUR + MINUTE * 60
	local id = Holidays.today(at)
	return if id then due(id, at) else nil
end

return Holidays
