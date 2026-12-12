--!strict
-- (Build 143) The House Regulars: the rules both sides read (server/Regulars keeps the record and
-- pays; UI/TodayPanel's Regulars tab shows it).
--
--   A regular week   four or more days played in one week (Monday 00:00 UTC to Monday, the same
--                    weeks as the week's card). Days are counted, not hours: a short visit is a day.
--   The ladder       regular weeks counted for good: they need not be in a row, and a week away
--                    never takes one back. Each rung pays Gilt (hours of the guest's own earning,
--                    with a floor) and, from the fourth week, a Wardrobe piece that's never sold.
--   Rest days        every regular week banks one (two at most). A day missed spends one, so the
--                    daily streak holds; a gap longer than the bank breaks it as before.
--
-- Nothing here is sold, nothing is random, and nothing is taken away.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Living = require(ReplicatedStorage.Shared.LivingHouse)

local Regulars = {}

export type Rung = { weeks: number, name: string, line: string, hours: number, floor: number, piece: string? }

-- The ladder, in regular weeks (counted, never reset).
Regulars.Rungs = {
	{ weeks = 1, name = "Regular", line = "Your first regular week. The house knows your face.", hours = 2, floor = 1500 },
	{ weeks = 2, name = "Familiar Face", line = "Two regular weeks: the staff say your name.", hours = 2, floor = 2000 },
	{ weeks = 4, name = "Fixture", line = "Four regular weeks: a brass key of your own.", hours = 3, floor = 3000, piece = "aura_regular_key" },
	{ weeks = 8, name = "Pillar of the House", line = "Eight regular weeks: the lamps light your way.", hours = 4, floor = 4000, piece = "trail_regular_lamplighter" },
	{ weeks = 13, name = "Part of the Furniture", line = "A season of regular weeks: the regular's top hat.", hours = 6, floor = 6000, piece = "look_regular_tophat" },
	{ weeks = 26, name = "Keeper of the Keys", line = "Half a year of regular weeks: the house's keys circle you.", hours = 8, floor = 8000, piece = "aura_regular_keeper" },
	{ weeks = 52, name = "Heart of the House", line = "A year of regular weeks: the house's own cape.", hours = 12, floor = 12000, piece = "look_regular_cape" },
} :: { Rung }

local function cfg(): { [string]: any }
	local c = (Config.data :: any).Regulars
	return if type(c) == "table" then c else {}
end

function Regulars.enabled(): boolean
	return cfg().enabled ~= false
end

-- Days played in a week that make it a regular week.
function Regulars.daysForWeek(): number
	return math.clamp(math.floor(tonumber(cfg().daysForWeek) or 4), 1, 7)
end

-- Rest days banked at most.
function Regulars.restMost(): number
	return math.clamp(math.floor(tonumber(cfg().restMost) or 2), 0, 7)
end

-- Days kept in the record (enough for this week and the last four).
Regulars.KEEP = 35

function Regulars.day(t: number): number
	return Living.day(t)
end

function Regulars.week(t: number): number
	return Living.week(t)
end

-- The week a day falls in.
function Regulars.weekOfDay(day: number): number
	return (day + 3) // 7
end

-- The first day (UTC day number) of a week.
function Regulars.firstDay(week: number): number
	return week * 7 - 3
end

-- How many of `days` fall in `week`.
function Regulars.daysIn(days: { number }, week: number): number
	local n = 0
	for _, d in days do
		if Regulars.weekOfDay(d) == week then
			n += 1
		end
	end
	return n
end

-- The rung reached with `weeks` regular weeks (0 for none yet), and the next one (nil at the top).
function Regulars.rungFor(weeks: number): (number, Rung?)
	local at = 0
	for i, r in Regulars.Rungs do
		if weeks >= r.weeks then
			at = i
		end
	end
	return at, Regulars.Rungs[at + 1]
end

-- The title a guest carries for `weeks` regular weeks ("" before the first).
function Regulars.title(weeks: number): string
	local at = Regulars.rungFor(weeks)
	local r = Regulars.Rungs[at]
	return if r then r.name else ""
end

return Regulars
