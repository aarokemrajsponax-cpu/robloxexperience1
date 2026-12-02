--!strict
-- (Build 116) The house's festive calendar and its seasonal currency, "Fests" (the code's own
-- word: a guest never sees it). Each festive season has its own currency, named for the season
-- (Candy Canes at Christmas, Heart Arrows at Valentine's...), earned in the Grand Ballroom's games
-- and a little in the Grand Prix, and spent on most outfits and player tags, some auras and trails,
-- and the season's own limited pieces and brainrot. A season's currency is only seen while its
-- season is on; when the season ends the balance goes with it (a new season starts everyone at
-- nothing), and everything bought with it is kept for good.
--
-- This is the one calendar the house keeps for its festive seasons (the owner's dates). The
-- house's mood (shared/Seasons), its holiday games (shared/HolidayGames) and the Live Operations
-- calendar (shared/LiveCalendar) all follow it, so every season starts and ends on the same day
-- everywhere: midnight in the house's reference time zone (Config.LiveOps.timezone).
--
--   New Year's       30 December to 3 January      Champagne Glasses
--   Valentine's      7 to 16 February               Heart Arrows
--   Deep Winter      18 to 24 February              Snowflakes
--   St Patrick's     10 to 18 March                 Shamrocks
--   Easter           10 days before Easter Sunday to 3 days after (St Patrick's keeps its own
--                    days where the two meet)       Eggs
--   High Summer      31 July to 10 August           Seashells
--   Halloween        8 to 31 October                Candy Corn
--   Thanksgiving     1 to 27 November               Turkey Legs
--   Christmas        29 November to 28 December     Candy Canes

local HouseEvents = require(script.Parent.HouseEvents)

local Fests = {}

export type Season = {
	id: string,
	name: string, -- the season, as a guest reads it
	currency: string, -- its currency, plural (what every screen says)
	one: string, -- ...and one of it
	glyph: string,
	colour: Color3,
	from: { number }?, -- {month, day}, inclusive (nil for Easter: it moves)
	to: { number }?,
	mood: string, -- its shared/Seasons mood (the house's dress and its season pieces)
	line: string,
	brainrot: string, -- its limited brainrot (shared/Curios), sold for its currency
}

local rgb = Color3.fromRGB

-- In order: where two seasons meet (St Patrick's and an early Easter), the first listed keeps the day.
Fests.Seasons = {
	{ id = "newYear", name = "New Year's", currency = "Champagne Glasses", one = "Champagne Glass", glyph = "🥂", colour = rgb(246, 214, 120), from = { 12, 30 }, to = { 1, 3 }, mood = "toast", brainrot = "festBollicino", line = "Fireworks over the Maison, and Champagne Glasses for every party game." },
	{ id = "valentines", name = "Valentine's", currency = "Heart Arrows", one = "Heart Arrow", glyph = "💘", colour = rgb(255, 92, 140), from = { 2, 7 }, to = { 2, 16 }, mood = "rose", brainrot = "festCupidello", line = "Roses in the Foyer. Heart Arrows for every party game." },
	{ id = "deepWinter", name = "Deep Winter", currency = "Snowflakes", one = "Snowflake", glyph = "❄️", colour = rgb(170, 214, 255), from = { 2, 18 }, to = { 2, 24 }, mood = "frost", brainrot = "festFiocco", line = "Snow on the glass. Snowflakes for every party game." },
	{ id = "stPatrick", name = "St Patrick's", currency = "Shamrocks", one = "Shamrock", glyph = "☘️", colour = rgb(80, 210, 110), from = { 3, 10 }, to = { 3, 18 }, mood = "emerald", brainrot = "festTrifoglio", line = "The luck of the Irish. Shamrocks for every party game." },
	{ id = "easter", name = "Easter", currency = "Eggs", one = "Egg", glyph = "🥚", colour = rgb(250, 190, 226), mood = "easter", brainrot = "festConiglietto", line = "Painted eggs through the house. Eggs for every party game." },
	{ id = "highSummer", name = "High Summer", currency = "Seashells", one = "Seashell", glyph = "🐚", colour = rgb(255, 196, 140), from = { 7, 31 }, to = { 8, 10 }, mood = "summer", brainrot = "festConchiglio", line = "Warm nights on the Terrace. Seashells for every party game." },
	{ id = "halloween", name = "Halloween", currency = "Candy Corn", one = "Candy Corn", glyph = "🍬", colour = rgb(255, 150, 50), from = { 10, 8 }, to = { 10, 31 }, mood = "hallows", brainrot = "festZuccone", line = "Trick or treat on Hallows Lane. Candy Corn for every party game." },
	{ id = "thanksgiving", name = "Thanksgiving", currency = "Turkey Legs", one = "Turkey Leg", glyph = "🍗", colour = rgb(214, 140, 70), from = { 11, 1 }, to = { 11, 27 }, mood = "longtable", brainrot = "festTacchino", line = "Copper and candlelight. Turkey Legs for every party game." },
	{ id = "christmas", name = "Christmas", currency = "Candy Canes", one = "Candy Cane", glyph = "🍭", colour = rgb(236, 60, 70), from = { 11, 29 }, to = { 12, 28 }, mood = "yule", brainrot = "festBastoncino", line = "Snow on the Maison. Candy Canes for every party game." },
} :: { Season }

Fests.byId = {} :: { [string]: Season }
for _, s in Fests.Seasons do
	Fests.byId[s.id] = s
end

-- Easter's window: this many days before Easter Sunday to this many after.
Fests.EASTER_BEFORE = 10
Fests.EASTER_AFTER = 3

---------------------------------------------------------------------------------------------------
-- Dates
---------------------------------------------------------------------------------------------------

-- Days since 1 January 1970 for a calendar date (Howard Hinnant's days_from_civil).
function Fests.dayNumber(year: number, month: number, day: number): number
	local y = if month <= 2 then year - 1 else year
	local era = (if y >= 0 then y else y - 399) // 400
	local yoe = y - era * 400
	local mp = (month + 9) % 12
	local doy = (153 * mp + 2) // 5 + day - 1
	local doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
	return era * 146097 + doe - 719468
end

-- A season's window that holds or starts in `year`, as day numbers (first and last day, inclusive).
-- New Year's runs from 30 December of `year` to 3 January of the next; its window for a date in
-- early January is the one that began the December before.
function Fests.window(id: string, year: number): (number, number)
	local s = Fests.byId[id]
	if id == "easter" then
		local m, d = HouseEvents.easter(year)
		local on = Fests.dayNumber(year, m, d)
		return on - Fests.EASTER_BEFORE, on + Fests.EASTER_AFTER
	end
	local from, to = s.from :: { number }, s.to :: { number }
	local first = Fests.dayNumber(year, from[1], from[2])
	local lastYear = if to[1] < from[1] then year + 1 else year
	return first, Fests.dayNumber(lastYear, to[1], to[2])
end

-- A season's days in a year as they're kept: its window, with Easter starting the day after St
-- Patrick's where the two meet.
function Fests.span(id: string, year: number): (number, number)
	local first, last = Fests.window(id, year)
	if id == "easter" then
		local pf, pl = Fests.window("stPatrick", year)
		if first <= pl and last >= pf then
			first = math.max(first, pl + 1)
		end
	end
	return first, last
end

-- The festive season on a date (and the year its window began), or nil on an ordinary day.
function Fests.seasonOn(year: number, month: number, day: number): (Season?, number?)
	local today = Fests.dayNumber(year, month, day)
	for _, s in Fests.Seasons do
		for _, y in { year, year - 1 } do
			local first, last = Fests.window(s.id, y)
			if today >= first and today <= last then
				return s, y
			end
		end
	end
	return nil, nil
end

-- The season's key for a run of it: its id and the year it began ("christmas-2026"). A guest's
-- balance belongs to one key; a new key starts them at nothing.
function Fests.key(id: string, year: number): string
	return id .. "-" .. tostring(year)
end

-- The date in the house's reference time zone at an instant (Config.LiveOps.timezone).
local function localDate(utc: number): { year: number, month: number, day: number }
	local ok, LiveCalendar = pcall(require, script.Parent.LiveCalendar)
	if ok and LiveCalendar then
		return (LiveCalendar :: any).localDate(utc)
	end
	return os.date("!*t", utc) :: any
end
Fests.localDate = localDate

-- The house's reference zone's offset at an instant (seconds), for midnight-to-instant sums.
local function offset(utc: number): number
	local ok, LiveCalendar = pcall(require, script.Parent.LiveCalendar)
	if ok and LiveCalendar then
		return (LiveCalendar :: any).offset(utc)
	end
	return 0
end

export type Now = { season: Season, key: string, starts: number, ends: number }

-- The season on now (UTC instant `utc`, default the clock), with its key and its window as UTC
-- instants (from midnight on its first day to midnight after its last, in the reference zone).
function Fests.now(utc: number?): Now?
	local t = utc or os.time()
	local d = localDate(t)
	local s, y = Fests.seasonOn(d.year, d.month, d.day)
	if not s or not y then
		return nil
	end
	local first, last = Fests.span(s.id, y)
	local startLocal, endLocal = first * 86400, (last + 1) * 86400
	return { season = s, key = Fests.key(s.id, y), starts = startLocal - offset(startLocal), ends = endLocal - offset(endLocal) }
end

-- The next season to begin after `utc` (its id and the UTC instant it starts).
function Fests.nextAfter(utc: number?): (Season?, number?)
	local t = utc or os.time()
	local d = localDate(t)
	local today = Fests.dayNumber(d.year, d.month, d.day)
	local best: Season?, bestDay: number? = nil, nil
	for _, s in Fests.Seasons do
		for _, y in { d.year, d.year + 1 } do
			local first = Fests.span(s.id, y)
			if first > today and (not bestDay or first < bestDay) then
				best, bestDay = s, first
			end
		end
	end
	if not best or not bestDay then
		return nil, nil
	end
	local startLocal = (bestDay :: number) * 86400
	return best, startLocal - offset(startLocal)
end

-- A figure with its currency's name: "1 Candy Cane", "25 Candy Canes".
function Fests.amount(s: Season, n: number): string
	return string.format("%d %s", n, if n == 1 then s.one else s.currency)
end

---------------------------------------------------------------------------------------------------
-- Earning
---------------------------------------------------------------------------------------------------

-- What each game pays in the season's currency. The Grand Ballroom's games are the main way to
-- earn it; the Grand Prix pays a little. A guest earns at most `DAILY` a day.
Fests.Earn = {
	-- The Grand Ballroom (shared/Gala's REWARDS, by the same keys).
	danceMinute = 2,
	triviaCorrect = 2,
	triviaWin = 25,
	runwayWalk = 5,
	runwayWin = 25,
	runwayVote = 1,
	arenaTakePart = 5,
	arenaWin = 25,
	photoSet = 3,
	-- Lights Out on the Ballroom's floor: the last lamp standing, and anyone who played.
	lightsOutWin = 25,
	lightsOutPlay = 5,
	-- The Grand Prix: by place, and anyone who finished.
	race1 = 15,
	race2 = 10,
	race3 = 8,
	raceFinish = 4,
} :: { [string]: number }
Fests.DAILY = 300

---------------------------------------------------------------------------------------------------
-- Spending
---------------------------------------------------------------------------------------------------

-- What a piece costs in the season's currency, by its rarity.
Fests.Price = {
	Common = 60,
	Uncommon = 100,
	Rare = 160,
	Epic = 260,
	Legendary = 400,
	Limited = 300, -- the season's own pieces
} :: { [string]: number }
Fests.BRAINROT_PRICE = 600 -- the season's limited brainrot

-- Whether a Wardrobe piece is sold for a season's currency, and its price. Most outfits and most
-- player tags (nameplate frames); auras and trails only up to Rare; the season's own pieces (in
-- its mood's colours) only in that season. Nothing Mythic, nothing from the Black Card, the Gold
-- Key, the Advent Calendar, a standing, a trophy or a prestige.
function Fests.priceOf(item: { [string]: any }, s: Season): number?
	local kind = item.kind
	if kind ~= "look" and kind ~= "aura" and kind ~= "trail" and kind ~= "nameplate" then
		return nil
	end
	local source = item.source
	if source == "season" then
		if item.season ~= s.mood then
			return nil
		end
		return Fests.Price.Limited
	end
	if source ~= "boutique" and source ~= "gilt" then
		return nil
	end
	local rarity = if type(item.rarity) == "string" then item.rarity else "Uncommon"
	if rarity == "Mythic" or rarity == "Limited" or rarity == "Secret" then
		return nil
	end
	if (kind == "aura" or kind == "trail") and (rarity == "Epic" or rarity == "Legendary") then
		return nil
	end
	return Fests.Price[rarity] or Fests.Price.Uncommon
end

return Fests
