--!strict
-- The brainrots: the meme set of curios (Curios, family "meme") as characters with powers of their
-- own. Every guest has a squad of them (three places, three more in the Brainrot Penthouse):
--   * each one in the squad earns Gilt every hour, into a tip jar that holds eight hours of it;
--     while you're away from the game it keeps earning, a fifth as fast, for up to twelve hours
--     (AFK mode: collect it when you're back);
--   * the one you choose walks beside you through the house, as big as its rarity, and adds its
--     bonus to the Gilt of every run you bank;
--   * more copies of the same one give it stars (★1 to ★5), each star half again as much;
--   * found at the tables, one can turn up Gold, Diamond or Rainbow: two, three or five times
--     as much. Found at the tables, or in a Luxe Lucky Box (shared/LuckyBoxes: its odds always
--     shown, never sold where Roblox's policy for the player restricts paid random items).
-- None of it touches a score: the boards stay fair.

local Curios = require(script.Parent.Curios)
local Advent = require(script.Parent.Advent)
local Fortune = require(script.Parent.Fortune)
local Config = require(script.Parent.Config)

local Brainrots = {}

export type Mutation = "gold" | "diamond" | "rainbow"
export type MutationInfo = { name: string, mult: number, chance: number, colour: Color3, rank: number, bonus: number, season: boolean?, abuse: boolean? }

local rgb = Color3.fromRGB

Brainrots.SLOTS = 3 -- places in everyone's squad
Brainrots.WING_SLOTS = 3 -- more with the Brainrot Penthouse
Brainrots.JAR_HOURS = 8 -- the tip jar holds this many hours of what the squad earns
-- AFK mode: while the guest is out of the game the squad earns this share of its rate, for at
-- most this many hours away (in the game it earns its full rate, idle or not).
Brainrots.OFFLINE_SHARE = 0.2
Brainrots.OFFLINE_HOURS = 12

-- Gilt an hour for one at ★1, by rarity (base figures: Brainrots.rate pays them at the house's
-- Gilt scale, shared/Fortune, like every other reward: x10 as it ships, so a Legendary earns
-- 10,000 Gilt an hour at ★1).
-- (Build 116: twice what it was, the owner's call: a squad, and AFK time with it, pays double.)
Brainrots.Rate = {
	Common = 80,
	Uncommon = 180,
	Rare = 400,
	Epic = 900,
	Legendary = 2000,
	Mythic = 4400,
	Secret = 8000,
	Limited = 2500, -- (Build 116) the festive seasons' brainrots (shared/Fests); (Build 118: 2,500 an hour, the owner's call) above Legendary, below Mythic
} :: { [string]: number }

-- The walking one's bonus on every banked run's Gilt, by rarity (and +2% a star above the first).
Brainrots.RunBonus = {
	Common = 0.05,
	Uncommon = 0.08,
	Rare = 0.12,
	Epic = 0.18,
	Legendary = 0.25,
	Mythic = 0.4,
	Secret = 0.6,
	Limited = 0.2, -- (Build 116) the festive seasons' own
} :: { [string]: number }

-- How tall it stands when it walks beside you (studs), by rarity.
Brainrots.Height = {
	Common = 3.4,
	Uncommon = 4,
	Rare = 4.8,
	Epic = 5.8,
	Legendary = 7,
	Mythic = 8.4,
	Secret = 9.5,
	Limited = 6.4, -- (Build 116) the festive seasons' own
} :: { [string]: number }

-- Copies held for each star: one for ★1, three for ★2, and so on.
Brainrots.StarAt = { 1, 3, 6, 12, 25 }
Brainrots.STAR_FACTOR = 1.5
Brainrots.STAR_BONUS = 0.02

Brainrots.Mutations = {
	gold = { name = "Gold", mult = 2, chance = 1 / 12, colour = rgb(255, 204, 70), rank = 1, bonus = 0.05 },
	diamond = { name = "Diamond", mult = 3, chance = 1 / 50, colour = rgb(150, 232, 255), rank = 2, bonus = 0.1 },
	rainbow = { name = "Rainbow", mult = 5, chance = 1 / 200, colour = rgb(255, 120, 210), rank = 3, bonus = 0.2 },
	-- (Build 112) Christmas mutations: only while the Christmas Calendar is up (shared/Advent),
	-- found the same way as any other, by playing. Each makes a brainrot earn more, and worth more.
	frost = { name = "Frosted", mult = 2.5, chance = 1 / 30, colour = rgb(190, 232, 255), rank = 1.5, bonus = 0.07, season = true },
	candycane = { name = "Candy Cane", mult = 4, chance = 1 / 100, colour = rgb(255, 90, 100), rank = 2.5, bonus = 0.15, season = true },
	christmasstar = { name = "Christmas Star", mult = 7, chance = 1 / 400, colour = rgb(255, 222, 120), rank = 3.5, bonus = 0.25, season = true },
	-- (Build 112) Admin Abuse mutations: caught by the brainrots walking with a guest while an
	-- Admin Abuse effect is playing (server/Brainrots), never rolled otherwise.
	bubbly = { name = "Bubblegum", mult = 2.5, chance = 0, colour = rgb(255, 150, 215), rank = 1.6, bonus = 0.08, abuse = true },
	frozen = { name = "Frozen", mult = 3, chance = 0, colour = rgb(200, 236, 255), rank = 2.1, bonus = 0.12, abuse = true },
	electric = { name = "Electrified", mult = 3, chance = 0, colour = rgb(255, 245, 110), rank = 2.15, bonus = 0.12, abuse = true },
	glitched = { name = "Glitched", mult = 3, chance = 0, colour = rgb(120, 255, 200), rank = 2.2, bonus = 0.12, abuse = true },
	molten = { name = "Molten", mult = 3.5, chance = 0, colour = rgb(255, 120, 40), rank = 2.4, bonus = 0.14, abuse = true },
	prism = { name = "Prismatic", mult = 3.5, chance = 0, colour = rgb(170, 255, 255), rank = 2.45, bonus = 0.14, abuse = true },
	cosmic = { name = "Cosmic", mult = 4.5, chance = 0, colour = rgb(160, 110, 255), rank = 2.8, bonus = 0.18, abuse = true },
} :: { [string]: MutationInfo }
-- Rarest first (the roll checks them in this order; a Christmas one only in its season).
Brainrots.MutationOrder = { "christmasstar", "rainbow", "candycane", "diamond", "frost", "gold" } :: { string }

-- (Build 112) Which Admin Abuse effect brings which mutation (the effect's id, as the owner
-- console plays it), and the chance each walking brainrot catches it on each turn of the clock.
Brainrots.AbuseMutation = {
	blackHole = { "cosmic" },
	galaxy = { "cosmic" },
	ufo = { "cosmic", "glitched" },
	meteor = { "molten" },
	fireIce = { "molten", "frozen" },
	blizzard = { "frozen" },
	storm = { "electric" },
	earthquake = { "glitched" },
	blackout = { "glitched", "electric" },
	memeRain = { "glitched" },
	rainbow = { "prism" },
	aurora = { "prism" },
	confetti = { "prism", "bubbly" },
	bubbles = { "bubbly" },
	goldWave = { "gold" },
} :: { [string]: { string } }
-- Each turn of the clock (ABUSE_EVERY seconds) while Admin Abuse is on, each brainrot walking with
-- a guest has this chance to catch a mutation: from an effect playing (ABUSE_CHANCE), or, with
-- none, from the night itself (ABUSE_QUIET, any of the Admin Abuse ones). Mega Abuse doubles both.
Brainrots.ABUSE_EVERY = 15
Brainrots.ABUSE_CHANCE = 0.04
Brainrots.ABUSE_QUIET = 0.015
Brainrots.AbuseAny = { "bubbly", "frozen", "electric", "glitched", "molten", "prism", "cosmic" } :: { string }

-- Whether a curio is a brainrot (the meme set).
function Brainrots.is(id: string): boolean
	local c = Curios.byId[id]
	return c ~= nil and c.family == "meme"
end

-- Every brainrot there is, rarest first.
function Brainrots.all(): { string }
	local ids = {}
	for _, c in Curios.List do
		if c.family == "meme" then
			table.insert(ids, c.id)
		end
	end
	table.sort(ids, Curios.compare)
	return ids
end

-- Stars for `count` copies held (0 if none).
function Brainrots.stars(count: number): number
	local s = 0
	for i, need in Brainrots.StarAt do
		if count >= need then
			s = i
		end
	end
	return s
end

-- Copies needed for the next star, or nil at ★5.
function Brainrots.nextStar(count: number): number?
	for _, need in Brainrots.StarAt do
		if count < need then
			return need
		end
	end
	return nil
end

local function mutMult(mut: string?): number
	local m = if mut then Brainrots.Mutations[mut] else nil
	return if m then m.mult else 1
end

-- Gilt an hour from one in the squad with `count` copies held (and its best mutation).
function Brainrots.rate(id: string, count: number, mut: string?): number
	local c = Curios.byId[id]
	if not c or c.family ~= "meme" or count <= 0 then
		return 0
	end
	local base = Brainrots.Rate[c.rarity] or 0
	local stars = math.max(1, Brainrots.stars(count))
	-- (Build 105) At the house's Gilt scale. (Build 128) And the squad's own scale.
	return Fortune.scaled(math.floor(base * Brainrots.STAR_FACTOR ^ (stars - 1) * mutMult(mut) + 0.5)) * Brainrots.rateScale()
end

-- (Build 128) How many times its base figure every brainrot earns (Config Brainrots.rateScale).
function Brainrots.rateScale(): number
	local b = (Config.data :: any).Brainrots
	local v = if type(b) == "table" then tonumber(b.rateScale) else nil
	return if v and v >= 1 then math.floor(v) else 1
end

-- (Build 128) Places bought with Gilt (Config Brainrots.placePrices): the price of the next one
-- after `bought`, or nil when all are bought.
function Brainrots.placePrices(): { number }
	local b = (Config.data :: any).Brainrots
	local list = if type(b) == "table" and type(b.placePrices) == "table" then b.placePrices else {}
	local out = {}
	for _, v in list do
		local n = tonumber(v)
		if n and n > 0 then
			table.insert(out, math.floor(n))
		end
	end
	return out
end

function Brainrots.nextPlacePrice(bought: number): number?
	return Brainrots.placePrices()[bought + 1]
end

-- (Build 88) Boosters: every brainrot has one ability, and once a day each one in your squad can
-- be called on for a quarter of an hour of it. The rarer, the stronger. Three kinds, and only one
-- of each kind at a time (a stronger one takes over; a weaker one waits):
--   Quick Study  more XP from everything you do;
--   Light Feet   faster walking round the house (never in the attractions, where everyone moves
--                at one pace, and never past the house's top speed);
--   Full Jar     the squad's tip jar fills faster (a Meme Frenzy, double, is stronger).
-- Nothing here touches a score, the Wealthiest boards or anything bought.
Brainrots.BOOST_SECONDS = 15 * 60
Brainrots.BoostPct = {
	Common = 10,
	Uncommon = 15,
	Rare = 20,
	Epic = 30,
	Legendary = 40,
	Mythic = 50,
	Secret = 60,
} :: { [string]: number }
Brainrots.ABILITY_ORDER = { "study", "feet", "jar" }
Brainrots.Abilities = {
	study = { name = "Quick Study", line = "+%d%% XP from everything you do", glyph = "📚", colour = rgb(150, 200, 255) },
	feet = { name = "Light Feet", line = "+%d%% walking speed round the house", glyph = "👟", colour = rgb(140, 240, 170) },
	jar = { name = "Full Jar", line = "Your squad's tip jar fills %d%% faster", glyph = "🍯", colour = rgb(255, 204, 90) },
} :: { [string]: { name: string, line: string, glyph: string, colour: Color3 } }

-- A brainrot's ability (always the same for the same brainrot) and how strong (percent).
function Brainrots.ability(id: string): (string, number)
	local c = Curios.byId[id]
	local sum = 0
	for i = 1, #id do
		sum += string.byte(id, i) * i
	end
	local kind = Brainrots.ABILITY_ORDER[sum % #Brainrots.ABILITY_ORDER + 1]
	local pct = if c then Brainrots.BoostPct[c.rarity] or 10 else 10
	-- (Light Feet at half strength: walking is felt more than a figure is.)
	if kind == "feet" then
		pct = math.floor(pct / 2 + 0.5)
	end
	return kind, pct
end

-- Its ability in words: "Quick Study: +20% XP from everything you do".
function Brainrots.abilityText(id: string): string
	local kind, pct = Brainrots.ability(id)
	local a = Brainrots.Abilities[kind]
	return a.name .. ": " .. string.format(a.line, pct)
end

-- The walking one's bonus on a banked run's Gilt (0.25 is +25%).
function Brainrots.runBonus(id: string, count: number, mut: string?): number
	local c = Curios.byId[id]
	if not c or c.family ~= "meme" or count <= 0 then
		return 0
	end
	local stars = math.max(1, Brainrots.stars(count))
	local m = if mut then Brainrots.Mutations[mut] else nil
	return (Brainrots.RunBonus[c.rarity] or 0) + Brainrots.STAR_BONUS * (stars - 1) + (if m then m.bonus else 0)
end

-- A find's mutation from a number in [0, 1) (the server rolls it), or nil for a plain one.
-- (Build 112: the Christmas mutations only while the Christmas Calendar is up.)
function Brainrots.roll(x: number, now: number?): string?
	local edge = 0
	local christmas = Advent.active(now)
	for _, key in Brainrots.MutationOrder do
		local m = Brainrots.Mutations[key]
		if m.season and not christmas then
			continue
		end
		edge += m.chance
		if x < edge then
			return key
		end
	end
	return nil
end

-- Whether mutation `a` is better than `b` (nil is plain).
function Brainrots.better(a: string?, b: string?): boolean
	local ra = if a and Brainrots.Mutations[a] then Brainrots.Mutations[a].rank else 0
	local rb = if b and Brainrots.Mutations[b] then Brainrots.Mutations[b].rank else 0
	return ra > rb
end

-- The jar's Gilt at `now`: what was in it at `at`, plus `rate` an hour since, up to its size.
-- (While a Meme Frenzy lasts, until `boostUntil`, the squad earns `boostMult` times as much.)
function Brainrots.jar(held: number, rate: number, at: number, now: number, boostUntil: number?, boostMult: number?): number
	local cap = math.max(held, rate * Brainrots.JAR_HOURS)
	local gained = 0
	local from = at
	if boostUntil and boostMult and boostUntil > from then
		local stop = math.min(now, boostUntil)
		gained += rate * boostMult * math.max(0, stop - from) / 3600
		from = math.max(from, stop)
	end
	gained += rate * math.max(0, now - from) / 3600
	return math.min(cap, held + gained)
end

-- The jar after `seconds` out of the game: the squad's offline share, for at most OFFLINE_HOURS,
-- and never past the jar's size.
function Brainrots.offline(held: number, rate: number, seconds: number): number
	local cap = math.max(held, rate * Brainrots.JAR_HOURS)
	local away = math.clamp(seconds, 0, Brainrots.OFFLINE_HOURS * 3600)
	return math.min(cap, held + rate * Brainrots.OFFLINE_SHARE * away / 3600)
end

-- What `rate` an hour earns offline, an hour (rounded).
function Brainrots.offlineRate(rate: number): number
	return math.floor(rate * Brainrots.OFFLINE_SHARE + 0.5)
end

-- The Meme Frenzy: after a Meme Takeover plays, the squad earns this many times as much for this long.
Brainrots.FRENZY_MULT = 2
Brainrots.FRENZY_SECONDS = 15 * 60

-- 1234 -> "1.2K", 2500000 -> "2.5M".
function Brainrots.short(n: number): string
	if n >= 1e6 then
		return (string.gsub(string.format("%.1fM", n / 1e6), "%.0M", "M"))
	elseif n >= 1e4 then
		return string.format("%dK", math.floor(n / 1e3))
	elseif n >= 1e3 then
		return (string.gsub(string.format("%.1fK", n / 1e3), "%.0K", "K"))
	end
	return tostring(math.floor(n))
end

-- "★★★☆☆" for `stars` of five.
function Brainrots.starText(stars: number): string
	return string.rep("★", stars) .. string.rep("☆", 5 - stars)
end

return Brainrots
