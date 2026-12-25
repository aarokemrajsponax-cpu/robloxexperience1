--!strict
-- Which season it is. All of it from the date in UTC, the same for everyone, so a countdown on a
-- screen is to a real end that nobody can move.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local List = require(script.Parent.SeasonList)

local Seasons = {}
export type Season = List.Season

Seasons.list = List
Seasons.byId = {} :: { [string]: Season }
Seasons.byCocoon = {} :: { [string]: Season }
for _, s in List do
	Seasons.byId[s.id] = s
	Seasons.byCocoon[s.cocoon] = s
end

local DAY = 86400

-- Days since the first of January 1970, for any date.
local function days(y: number, m: number, d: number): number
	local a = if m <= 2 then y - 1 else y
	local era = a // 400
	local yoe = a - era * 400
	local doy = (153 * (m + (if m > 2 then -3 else 9)) + 2) // 5 + d - 1
	local doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
	return era * 146097 + doe - 719468
end
function Seasons.utc(y: number, m: number, d: number): number
	return days(y, m, d) * DAY
end

-- The date `now` (seconds since 1970) falls on: year, month, day, and the day of the week (1 is Sunday).
function Seasons.date(now: number): (number, number, number, number)
	local z = now // DAY + 719468
	local era = z // 146097
	local doe = z - era * 146097
	local yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
	local doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
	local mp = (5 * doy + 2) // 153
	local d = doy - (153 * mp + 2) // 5 + 1
	local m = if mp < 10 then mp + 3 else mp - 9
	return yoe + era * 400 + (if m <= 2 then 1 else 0), m, d, (now // DAY + 4) % 7 + 1
end

export type Now = { season: Season, year: number, key: string, from: number, to: number }

-- The season on at `now`: which one, and exactly when it began and ends. `key` tells this year's
-- from last year's.
function Seasons.at(now: number): Now
	local year = Seasons.date(now)
	-- (The last one in the list begins late in the year and the first on the first of January.)
	local best, from = List[#List], Seasons.utc(year - 1, List[#List].from[1], List[#List].from[2])
	local k = 0
	for n, s in List do
		local at = Seasons.utc(year, s.from[1], s.from[2])
		if at <= now then
			best, from, k = s, at, n
		end
	end
	local after = List[k + 1]
	local to = if after then Seasons.utc(year, after.from[1], after.from[2]) else Seasons.utc(year + 1, List[1].from[1], List[1].from[2])
	local began = Seasons.date(from)
	return { season = best, year = began, key = best.id .. began, from = from, to = to }
end

-- For a screen: the one the server says is on (its owner can put on another), how likely a round is to
-- have its cocoon, and if today's its big day. `to` is 0 when no end is set.
function Seasons.running(now: number): (Now, number, boolean)
	local f = ReplicatedStorage:FindFirstChild("Season")
	local id = f and f:GetAttribute("Id")
	local s = if type(id) == "string" then Seasons.byId[id] else nil
	if not f or not s then
		return Seasons.at(now), 0, false
	end
	local a = f:GetAttributes() :: any
	return { season = s, year = 0, key = a.Key, from = a.From, to = a.To }, a.Chance, a.Day == true
end

-- When a season next begins (or began, if it's on now), and when it ends.
function Seasons.when(id: string, now: number): (number, number)
	local current = Seasons.at(now)
	if current.season.id == id then
		return current.from, current.to
	end
	local at = current.to
	for _ = 1, #List do
		local s = Seasons.at(at)
		if s.season.id == id then
			return s.from, s.to
		end
		at = s.to
	end
	return current.from, current.to
end

-- The season's big day: from the first place on Earth to reach that date until the last to leave it.
function Seasons.day(now: Now): (number, number)
	local d = now.season.day
	local at = Seasons.utc(now.year, d[1], d[2])
	return at - 14 * 3600, at + 36 * 3600
end
function Seasons.isDay(now: number): boolean
	local from, to = Seasons.day(Seasons.at(now))
	return now >= from and now < to
end

-- Saturday and Sunday: the season's cocoon turns up twice as often.
function Seasons.weekend(now: number): boolean
	local _, _, _, w = Seasons.date(now)
	return w == 1 or w == 7
end

local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
function Seasons.short(at: number): string
	local _, m, d = Seasons.date(at)
	return MONTHS[m] .. " " .. d
end

-- "6 days", "14 hours", "9 minutes": how long until something.
function Seasons.left(seconds: number): string
	local function say(n: number, what: string): string
		return n .. " " .. what .. (if n == 1 then "" else "s")
	end
	if seconds >= 2 * DAY then
		return say(math.floor(seconds / DAY), "day")
	elseif seconds >= 2 * 3600 then
		return say(math.floor(seconds / 3600), "hour")
	end
	return say(math.max(1, math.ceil(seconds / 60)), "minute")
end

return Seasons
