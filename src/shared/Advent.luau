--!strict
-- (Build 111) The Christmas Calendar: from the first of December to Twelfth Night, the daily
-- calendar is an advent calendar of twenty-five gifts. Every day a guest visits, they unwrap the
-- next one (one a day; a missed day loses nothing: the next gift simply waits). Every gift is
-- shown before it's opened, exactly as it is: Gilt that grows towards Christmas, and on the 5th,
-- 10th, 15th, 20th, 24th and 25th a Christmas piece for the wardrobe that's only ever had from this
-- calendar (a trail, auras, outfits). Nothing here is random, and nothing here is sold.
--
-- The day turns at midnight UTC (shared/Evenings.today), the same moment for everyone.

local Config = require(script.Parent.Config)
local Fortune = require(script.Parent.Fortune)
local Rules = require(script.Parent.Income)

local Advent = {}

export type Gift = { name: string, glyph: string, gilt: number, xp: number, item: string? }

Advent.DAYS = 25

Advent.Gifts = {
	{ name = "A Sprig of Holly", glyph = "🎄", gilt = 300, xp = 0 },
	{ name = "Silver Bells", glyph = "🔔", gilt = 350, xp = 0 },
	{ name = "Gingerbread", glyph = "🍪", gilt = 400, xp = 60 },
	{ name = "A Stocking", glyph = "🧦", gilt = 450, xp = 0 },
	{ name = "The Candy Cane Trail", glyph = "🍬", gilt = 300, xp = 0, item = "trail_candycane" },
	{ name = "A Snowman", glyph = "⛄", gilt = 500, xp = 0 },
	{ name = "First Snow", glyph = "❄️", gilt = 600, xp = 100 },
	{ name = "Candlelight", glyph = "🕯️", gilt = 650, xp = 0 },
	{ name = "The Reindeer", glyph = "🦌", gilt = 700, xp = 0 },
	{ name = "The Snowfall Aura", glyph = "🌨️", gilt = 400, xp = 0, item = "aura_snowfall" },
	{ name = "Carols", glyph = "🎶", gilt = 750, xp = 0 },
	{ name = "A Bright Star", glyph = "🌟", gilt = 800, xp = 120 },
	{ name = "Hot Cocoa", glyph = "☕", gilt = 850, xp = 0 },
	{ name = "Ribbons", glyph = "🎀", gilt = 900, xp = 0 },
	{ name = "The Tinsel Chain", glyph = "✨", gilt = 500, xp = 0, item = "look_tinselchain" },
	{ name = "Mistletoe", glyph = "🌿", gilt = 950, xp = 0 },
	{ name = "The Sleigh", glyph = "🛷", gilt = 1000, xp = 150 },
	{ name = "A Wreath", glyph = "💚", gilt = 1050, xp = 0 },
	{ name = "Crackers", glyph = "🎉", gilt = 1100, xp = 0 },
	{ name = "The Velvet Santa Cape", glyph = "🎅", gilt = 600, xp = 0, item = "look_santacape" },
	{ name = "Christmas Lights", glyph = "💡", gilt = 1200, xp = 0 },
	{ name = "The Feast", glyph = "🍗", gilt = 1300, xp = 200 },
	{ name = "A Golden Bauble", glyph = "🎊", gilt = 1400, xp = 0 },
	{ name = "Northern Christmas", glyph = "🌌", gilt = 800, xp = 0, item = "aura_northernxmas" },
	{ name = "The Christmas Star", glyph = "⭐", gilt = 2500, xp = 300, item = "look_christmasstar" },
} :: { Gift }

-- A piece already had (a second Christmas): this much Gilt more in its place.
Advent.OWNED_INSTEAD = 1000

-- Whether the Christmas Calendar is up (December, and the first six days of January), unless the
-- house has turned it off (Config.Advent.enabled = false).
function Advent.active(now: number?): boolean
	local cfg = (Config.data :: any).Advent
	if type(cfg) == "table" and cfg.enabled == false then
		return false
	end
	local d = os.date("!*t", now or os.time()) :: any
	return d.month == 12 or (d.month == 1 and d.day <= 6)
end

-- Which Christmas it is (the year of its December), so each year's calendar starts afresh.
function Advent.season(now: number?): number
	local d = os.date("!*t", now or os.time()) :: any
	return if d.month == 1 then d.year - 1 else d.year
end

-- A gift's Gilt at the house's scale: what a screen shows, and what the server pays.
function Advent.giltOf(g: Gift): number
	return Fortune.scaled(g.gilt) * Fortune.eventBoost("calendar")
end

-- (Build 138) Each gift's Gilt is never less than this many hours of the guest's own (shared/Income),
-- the last day's more: as the Evening Calendar's presents.
Advent.HOURS = 0.75
Advent.LAST_HOURS = 3

-- A gift's Gilt for a guest who earns `hourly` Gilt an hour (nil or 0: the figure alone).
function Advent.giltFor(g: Gift, hourly: number?): number
	local figure = Advent.giltOf(g)
	if not hourly or hourly <= 0 then
		return figure
	end
	local last = Advent.Gifts[Advent.DAYS] == g
	return Rules.hours(hourly, if last then Advent.LAST_HOURS else Advent.HOURS, figure)
end

-- A gift in words: "3,000 Gilt + 60 XP", "+ the Candy Cane Trail" (for a guest earning `hourly`).
function Advent.words(g: Gift, hourly: number?): string
	local function commas(n: number): string
		local s = tostring(math.floor(n))
		local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return if out:sub(1, 1) == "," then out:sub(2) else out
	end
	local parts = { commas(Advent.giltFor(g, hourly)) .. " Gilt" }
	if g.xp > 0 then
		table.insert(parts, tostring(g.xp) .. " XP")
	end
	if g.item then
		table.insert(parts, "a Christmas piece for your wardrobe")
	end
	return table.concat(parts, " + ")
end

return Advent
