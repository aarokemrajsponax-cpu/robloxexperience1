--!strict
-- (Build 139) The house's weeks: what changes each week, in one place. The weeks come in turn, one
-- row a week (Monday 00:00 UTC to the next), and when the last row has had its week the first comes
-- round again. Nothing here is code: to add a week, copy a row, change it and put it at the end.
-- tests/living.luau checks every row (the brainrot, the prize, the rules) so a typo fails a test,
-- not the live game.
--
-- A row:
--   id         a short name, never changed once it's live (a guest's record keeps it)
--   name       "Velvet Week": shown on the TODAY card
--   line       one sentence, what the week is about
--   glyph      one emoji for the week
--   hunt       the daily hunt's pieces this week: their name (one and many), their colour, their
--              shape ("ball", "coin", "gem" or "key") and a glyph
--   spotlight  a brainrot (shared/Curios, family "meme", found through play): in a squad it earns
--              Config Living.spotlightBoost times as much this week, and finishing the daily hunt
--              brings a copy
--   prize      the week's card prize: a shared/Wardrobe piece with source = "weekly" and week = this
--              row's id. Earned with Config Living.stampsNeeded stamps that week; never sold.
--   rules      the House Rules the week's days draw from (shared/HouseEvents ids: gentle ones only)
--
-- The House Rules a week may use: events the house already runs (server/AdminService.startEvent),
-- each changing how the house plays for a few minutes an hour, never a score.

local WeeklyContent = {}

export type Hunt = { one: string, many: string, colour: Color3, shape: string, glyph: string }
export type Week = {
	id: string,
	name: string,
	line: string,
	glyph: string,
	hunt: Hunt,
	spotlight: string,
	prize: string,
	rules: { string },
}

local rgb = Color3.fromRGB

-- The House Rules a week can draw from, and the words the TODAY card says for each.
WeeklyContent.Rules = {
	featherlight = { name = "Featherlight", line = "Gravity is gentle: jump higher than the chandeliers.", glyph = "🍃" },
	quickstep = { name = "The Quickstep", line = "Everyone runs faster through the house.", glyph = "👟" },
	giants = { name = "A Night of Giants", line = "Every guest walks tall.", glyph = "🦒" },
	tiny = { name = "A Night of Small Things", line = "Every guest shrinks to half size.", glyph = "🐜" },
	goldRain = { name = "Gold Rain", line = "Gold coins fall through the house: walk over them for Gilt.", glyph = "💰" },
	treasure = { name = "The Treasure Hunt", line = "Golden keys hidden round the house, Gilt for each.", glyph = "🗝️" },
	parade = { name = "The Brainrot Parade", line = "Brainrots loose in the house: catch them for Gilt.", glyph = "🎈" },
	luckyHour = { name = "Lucky Hour", line = "Mythics ten times as likely in the four rooms.", glyph = "🍀" },
	curioHour = { name = "A Night of Curios", line = "Curios turn up twice as often.", glyph = "🏺" },
	discoHouse = { name = "The House Party", line = "Every lamp in the house turns disco.", glyph = "🕺" },
} :: { [string]: { name: string, line: string, glyph: string } }

WeeklyContent.Weeks = {
	{
		id = "velvet",
		name = "Velvet Week",
		line = "Deep red and old gold: the house dresses for a late night.",
		glyph = "🌹",
		hunt = { one = "velvet cufflink", many = "velvet cufflinks", colour = rgb(170, 24, 48), shape = "coin", glyph = "🎗️" },
		spotlight = "chatCouture",
		prize = "aura_week_velvet",
		rules = { "featherlight", "goldRain", "quickstep", "luckyHour", "discoHouse", "treasure", "parade" },
	},
	{
		id = "pearl",
		name = "Pearl Week",
		line = "Lost pearls all over the house, and a string of them for whoever finds enough.",
		glyph = "⚪",
		hunt = { one = "lost pearl", many = "lost pearls", colour = rgb(244, 238, 228), shape = "ball", glyph = "⚪" },
		spotlight = "macaronMaestro",
		prize = "trail_week_pearl",
		rules = { "giants", "treasure", "curioHour", "featherlight", "goldRain", "quickstep", "parade" },
	},
	{
		id = "neon",
		name = "Neon Week",
		line = "Pink and ice-blue light in every room, and tokens hidden in the glow.",
		glyph = "🌃",
		hunt = { one = "neon token", many = "neon tokens", colour = rgb(255, 60, 170), shape = "coin", glyph = "💗" },
		spotlight = "pizzaVolante",
		prize = "look_week_neon",
		rules = { "discoHouse", "quickstep", "parade", "tiny", "goldRain", "luckyHour", "featherlight" },
	},
	{
		id = "goldrush",
		name = "Gold Rush Week",
		line = "Nuggets in the corners of every room. Bring a friend and dig faster.",
		glyph = "⛏️",
		hunt = { one = "gold nugget", many = "gold nuggets", colour = rgb(255, 196, 60), shape = "gem", glyph = "⭐" },
		spotlight = "lobsterLuxe",
		prize = "aura_week_goldrush",
		rules = { "goldRain", "treasure", "quickstep", "giants", "curioHour", "featherlight", "luckyHour" },
	},
	{
		id = "midnight",
		name = "Midnight Week",
		line = "Silver keys left where nobody looks after dark.",
		glyph = "🌙",
		hunt = { one = "silver key", many = "silver keys", colour = rgb(206, 216, 236), shape = "key", glyph = "🗝️" },
		spotlight = "pianoPanda",
		prize = "trail_week_midnight",
		rules = { "luckyHour", "featherlight", "treasure", "tiny", "discoHouse", "parade", "quickstep" },
	},
	{
		id = "garden",
		name = "Garden Week",
		line = "Glass roses in bloom from the Foyer to the Library.",
		glyph = "🌷",
		hunt = { one = "glass rose", many = "glass roses", colour = rgb(240, 110, 150), shape = "gem", glyph = "🌹" },
		spotlight = "snailExpress",
		prize = "aura_week_garden",
		rules = { "featherlight", "parade", "curioHour", "giants", "goldRain", "quickstep", "treasure" },
	},
	{
		id = "diamond",
		name = "Diamond Week",
		line = "Loose diamonds under the furniture. Every one of them is real.",
		glyph = "💎",
		hunt = { one = "loose diamond", many = "loose diamonds", colour = rgb(170, 230, 255), shape = "gem", glyph = "💎" },
		spotlight = "fenicottero",
		prize = "look_week_diamond",
		rules = { "luckyHour", "goldRain", "discoHouse", "quickstep", "featherlight", "treasure", "curioHour" },
	},
	{
		id = "carnival",
		name = "Carnival Week",
		line = "Tickets hidden round the house and a parade every day.",
		glyph = "🎪",
		hunt = { one = "carnival ticket", many = "carnival tickets", colour = rgb(120, 220, 120), shape = "coin", glyph = "🎟️" },
		spotlight = "gattinoGalattico",
		prize = "trail_week_carnival",
		rules = { "parade", "giants", "tiny", "quickstep", "discoHouse", "goldRain", "featherlight" },
	},
	-- (Build 143) Five more weeks, so a regular's first season never repeats (thirteen weeks).
	{
		id = "emerald",
		name = "Emerald Week",
		line = "Green fire in the lamps, and emeralds wherever the light falls.",
		glyph = "💚",
		hunt = { one = "emerald", many = "emeralds", colour = rgb(60, 200, 120), shape = "gem", glyph = "💚" },
		spotlight = "coccodrillo",
		prize = "aura_week_emerald",
		rules = { "curioHour", "featherlight", "goldRain", "quickstep", "treasure", "tiny", "luckyHour" },
	},
	{
		id = "masquerade",
		name = "Masquerade Week",
		line = "Masks on: lost invitations in every room, and nobody knows who dropped them.",
		glyph = "🎭",
		hunt = { one = "lost invitation", many = "lost invitations", colour = rgb(214, 190, 255), shape = "coin", glyph = "🎭" },
		spotlight = "polpoPostino",
		prize = "look_week_masquerade",
		rules = { "discoHouse", "parade", "featherlight", "treasure", "giants", "goldRain", "curioHour" },
	},
	{
		id = "teaparty",
		name = "Tea Party Week",
		line = "Silver teaspoons gone missing all over the house, and the Imperial Teacup holding court.",
		glyph = "☕",
		hunt = { one = "silver teaspoon", many = "silver teaspoons", colour = rgb(226, 230, 240), shape = "key", glyph = "☕" },
		spotlight = "tazzaImperiale",
		prize = "trail_week_tea",
		rules = { "tiny", "quickstep", "luckyHour", "parade", "featherlight", "curioHour", "goldRain" },
	},
	{
		id = "starlight",
		name = "Starlight Week",
		line = "The roof opens at night: fallen stars in every corner of the house.",
		glyph = "🌟",
		hunt = { one = "fallen star", many = "fallen stars", colour = rgb(255, 238, 160), shape = "ball", glyph = "🌟" },
		spotlight = "giraffa",
		prize = "aura_week_starlight",
		rules = { "featherlight", "luckyHour", "giants", "discoHouse", "treasure", "quickstep", "parade" },
	},
	{
		id = "heist",
		name = "Heist Week",
		line = "Somebody's hidden the loot round the house. Find it before they come back for it.",
		glyph = "💰",
		hunt = { one = "stolen ruby", many = "stolen rubies", colour = rgb(230, 40, 70), shape = "gem", glyph = "🔴" },
		spotlight = "ladroLussuoso",
		prize = "look_week_heist",
		rules = { "treasure", "goldRain", "quickstep", "curioHour", "tiny", "luckyHour", "discoHouse" },
	},
} :: { Week }

WeeklyContent.byId = {} :: { [string]: Week }
for _, w in WeeklyContent.Weeks do
	WeeklyContent.byId[w.id] = w
end

-- The rooms the daily hunt hides pieces in (shared/Layout's rooms, every one open to every guest:
-- never the Midnight Room, which is earned, or anyone's Suite), and what the TODAY card calls them.
WeeklyContent.HuntRooms = {
	{ id = "foyer", layout = "Foyer", name = "the Foyer" },
	{ id = "salon", layout = "Salon", name = "the Salon" },
	{ id = "velvet", layout = "Velvet", name = "the Velvet Room" },
	{ id = "obsidian", layout = "Obsidian", name = "the Obsidian Room" },
	{ id = "club", layout = "Club", name = "the Club Floor" },
	{ id = "library", layout = "Library", name = "the Library" },
	{ id = "ballroom", layout = "Ballroom", name = "the Grand Ballroom" },
	{ id = "boutique", layout = "Boutique", name = "the Boutique" },
	{ id = "vault", layout = "Vault", name = "the Vault" },
}

return WeeklyContent
