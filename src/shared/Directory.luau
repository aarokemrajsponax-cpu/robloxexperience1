--!strict
-- The Maison Directory: every game in the house on one card each (UI/DirectoryPanel draws them),
-- and the short "how it works" a guest is shown the first time they go into one (UI/FirstVisit).
-- Every line here is the house's real rule (server/Attractions and its games, server/Auction), and
-- each figure in braces is filled from the server's own numbers when the card is drawn, never
-- written down twice. Nothing here opens, prices or pays anything: the server does all of that.

local Config = require(script.Parent.Config)
local Fortune = require(script.Parent.Fortune)
local GalaRules = require(script.Parent.Gala)

local Directory = {}

export type Entry = {
	id: string,
	attraction: string?, -- its attraction (shared/Attractions), or nil (the Grand Auction, in the Library)
	place: string, -- where Travel takes a guest and the Concierge's arrows lead: the room its way in is in
	room: string, -- that room, as the house calls it
	name: string,
	tagline: string,
	short: string, -- the tagline in a few words, for a small card
	piece: string, -- the treasure drawn on its card (shared/PieceArt)
	glyph: string,
	accent: Color3,
	deep: Color3, -- the colour its card's picture falls away to
	mood: string, -- the light of its card's closer look (UI/Theme moods)
	steps: { string }, -- how it plays, in three lines
	rewards: string, -- what it pays
	unlock: string?, -- how a guest opens it, where it's closed to them (one sentence, for a card)
	waysLead: string?, -- what opens it, plainly (the line before its ways)
	ways: { string }?, -- each way to open it, numbered on its closer look and in How to play
	waysAfter: string?, -- what comes after it's open
	intro: { string }, -- the first time inside: three short lines
	-- (Build 137) Its card as a picture: how it goes in three beats (an icon and a few words each),
	-- three facts at a glance (an icon, a word and a figure), and what it pays in a few words.
	beats: { { icon: string, words: string } },
	facts: { { icon: string, label: string, value: string } },
	prize: string,
}

local rgb = Color3.fromRGB

Directory.List = {
	{
		id = "luxe",
		attraction = "luxe",
		place = "velvet",
		room = "the Luxe Lounge",
		name = "Steal a Luxe",
		tagline = "Slip into a great residence, carry out what you can, and bank it at the getaway car.",
		short = "Carry out a fortune and bank it at the car.",
		piece = "looseDiamond",
		glyph = "💎",
		accent = rgb(232, 74, 104),
		deep = rgb(46, 10, 20),
		mood = "ruby",
		beats = { { icon = "🎒", words = "Grab the treasure" }, { icon = "👁️", words = "Dodge guards" }, { icon = "🚗", words = "Bank it at the car" } },
		facts = { { icon = "⏰", label = "When", value = "Any time" }, { icon = "👥", label = "Who", value = "Solo or friends" }, { icon = "💰", label = "Pays", value = "⅕ of each haul" } },
		prize = "⅕ of every haul as Gilt",
		steps = {
			"Walk round the residence and pick up the treasures you can carry. The fuller your bag, the slower you walk.",
			"Keep out of the guards' sight. If one catches you, you lose what's in your bag.",
			"Carry it out to the getaway car to bank it: banked loot is yours for good. Then go back for more.",
		},
		rewards = "Every haul grows your Estate, and a fifth of it comes to your purse as Gilt.",
		intro = {
			"Pick up what you can carry. The fuller the bag, the slower you go.",
			"Keep out of the guards' sight. Caught, the bag is lost, but what's banked is safe.",
			"Bank it at the getaway car. Upgrades and Speed training are at the Luxe Lounge.",
		},
	},
	{
		id = "basement",
		attraction = "basement",
		place = "obsidian",
		room = "the Basement Stair",
		name = "The Maison Basement",
		tagline = "Thirty-two stages under the house, chamber by chamber, down to the Treasury.",
		short = "Thirty-two stages down to the Treasury.",
		piece = "goldBar",
		glyph = "🏁",
		accent = rgb(244, 182, 66),
		deep = rgb(44, 26, 6),
		mood = "thanksgiving",
		beats = { { icon = "🦘", words = "Jump and climb" }, { icon = "🚩", words = "Hit checkpoints" }, { icon = "🏆", words = "Find the Treasury" } },
		facts = { { icon = "🏁", label = "Stages", value = "32" }, { icon = "🚪", label = "Chambers", value = "8, each pays" }, { icon = "💰", label = "Top prize", value = "Treasury chest" } },
		prize = "The Treasury's chest",
		steps = {
			"Jump, climb and dodge down thirty-two stages, one after another.",
			"Step on each stage's checkpoint pad. If you fall, you go back to the last pad you reached.",
			"Each of the eight chambers pays when you reach its way out, and the Treasury at the bottom pays the most.",
		},
		rewards = "A little Gilt at each new checkpoint, a purse to your Estate at the end of each chamber, the Treasury's chest of Gilt.",
		intro = {
			"Stand on each checkpoint's pad. Fall, and you go back to the last one.",
			"Each chamber's way out pays its purse to your Estate. Leave by a lift any time and keep it.",
			"Stuck? A skip costs Gems, more on deeper stages, and a skipped run isn't timed.",
		},
	},
	{
		id = "executive",
		attraction = "executive",
		place = "midnight",
		room = "the Executive's Anteroom",
		name = "The Executive Suite",
		tagline = "The hourly heist: down the private lift, through a laser maze of seven clues, into his treasury, and face to face with the Executive.",
		short = "An hourly heist for up to 20 guests.",
		piece = "keyCard",
		glyph = "🕴️",
		accent = rgb(124, 196, 255),
		deep = rgb(8, 20, 40),
		mood = "midnight",
		beats = { { icon = "⏰", words = "Join by the hour" }, { icon = "🔎", words = "Find 7 clues" }, { icon = "🏦", words = "Crack the vault" } },
		facts = { { icon = "⏰", label = "When", value = "Every hour" }, { icon = "👥", label = "Guests", value = "Up to 20" }, { icon = "💰", label = "Pays up to", value = "2,000,000" } },
		prize = "Up to 2,000,000 Gilt",
		steps = {
			"Join in the Executive's Anteroom in the five minutes before the hour, then ride the private lift down with everyone else.",
			"In the laser maze, find the seven clues (each room's is different) for the vault's ten-digit code. Stay out of the cameras' red light and away from the guards.",
			"Type the code at the vault door, then take what you can from his treasury before he arrives. Beat him at his own game, and the lift takes you home.",
		},
		rewards = "Up to 2,000,000 Gilt a heist: clues and the maze, up to 900,000 from his treasury (yours alone), the showdown, and the way out. Paid as you earn it.",
		unlock = "The Suite opens to everyone at the top of every hour. Joining opens five minutes before, in the Executive's Anteroom, for up to twenty guests.",
		intro = {
			"Every hour, on the hour: join in the five minutes before.",
			"Seven clues, one ten-digit code. Cameras and guards only send you back to the Grand Hall.",
			"His treasury is yours alone: nobody can take what you find.",
		},
	},
	{
		id = "gala",
		attraction = "gala",
		place = "ballroom",
		room = "the Grand Ballroom",
		name = "The Grand Ballroom",
		tagline = "The Flex Studio, the dance floor, Luxury Trivia, the Runway, the Daily Arena and the Hall of Fame.",
		short = "Flex reels, trivia, the Runway, the Arena.",
		piece = "pearlNecklace",
		glyph = "💃",
		accent = rgb(255, 196, 120),
		deep = rgb(40, 22, 30),
		mood = "amethyst",
		beats = { { icon = "🎬", words = "Shoot a flex reel" }, { icon = "❓", words = "Play trivia" }, { icon = "👠", words = "Walk the Runway" } },
		facts = { { icon = "⏰", label = "Open", value = "Always" }, { icon = "💰", label = "Pays a day", value = "Up to {galaGilt}" }, { icon = "🏆", label = "Boards", value = "Hall of Fame" } },
		prize = "Up to {galaGilt} Gilt a day",
		steps = {
			"Through its doors in the Club hall, up the Grand Stair.",
			"Shoot a flex reel in the Flex Studio, play Luxury Trivia, walk the Runway or join the Daily Arena.",
			"Dance to the jukebox, pose on the photo sets, and trade at the Exchange.",
		},
		rewards = "A little Gilt for all of it, up to {galaGilt} a day, and a place on the Hall of Fame's boards.",
		intro = {
			"The Flex Studio is in the middle: stand on the gold mark to shoot a reel of something you own.",
			"Luxury Trivia, the Runway and the Daily Arena each have their own part of the hall.",
			"The Exchange's stands are for trading: nothing moves until you both confirm.",
		},
	},
	{
		id = "auction",
		attraction = nil,
		place = "library",
		room = "the Library",
		name = "The Grand Auction",
		tagline = "The week's rare lots, bid for by guests in every server at once.",
		short = "Rare lots, bid for in every server.",
		piece = "objetEgg",
		glyph = "🔨",
		accent = rgb(110, 214, 160),
		deep = rgb(6, 32, 22),
		mood = "emerald",
		beats = { { icon = "👀", words = "See the lots" }, { icon = "✋", words = "Place a bid" }, { icon = "🏆", words = "Top bid wins" } },
		facts = { { icon = "📅", label = "Lots", value = "New each week" }, { icon = "💎", label = "Bid in", value = "Gilt or Gems" }, { icon = "🌍", label = "Against", value = "Every server" } },
		prize = "Rare curios",
		steps = {
			"See the week's lots at the rostrum in the Library.",
			"Bid in Gilt or Gems, at least the least next bid. It's held from your purse.",
			"Outbid? It comes straight back. The highest bid when the week closes wins.",
		},
		rewards = "Rare curios for your collection, delivered to you wherever you are.",
		intro = {
			"A bid is held from your purse while it stands. Outbid, it comes straight back.",
			"Every lot shows the least the next bid may be, and when it closes.",
			"The highest bid when the week closes wins, in any server.",
		},
	},
	{
		id = "island",
		attraction = "island",
		place = "terrace",
		room = "the Jet Lounge, on the Terrace",
		name = "Luxury Island",
		tagline = "The private jet to the house's own island: villas, a lagoon and the Sunset Lookout.",
		short = "The private jet, pearls and sunsets.",
		piece = "blueMoonPearl",
		glyph = "🏝️",
		accent = rgb(96, 214, 232),
		deep = rgb(4, 30, 40),
		mood = "sea",
		beats = { { icon = "✈️", words = "Fly the jet" }, { icon = "🐚", words = "Find 5 pearls" }, { icon = "🌅", words = "Toast the sunset" } },
		facts = { { icon = "🔑", label = "Needs", value = "The Island Key" }, { icon = "🐚", label = "Pearls", value = "5 a day" }, { icon = "💰", label = "Pays", value = "Gilt per pearl" } },
		prize = "Gilt for every pearl",
		steps = {
			"Board the private jet in the Jet Lounge, on the Terrace.",
			"Bring up the day's five pearls from the lagoon, and toast the sunset at the Lookout.",
			"Choose your jet's livery and the island's light.",
		},
		rewards = "Gilt for each pearl and for the day's toast (more with friends), and more Gilt for all five pearls.",
		unlock = "You need the Island Key: reach the rank of {keyRank} ({keyRankAt} Fortune), then buy it at the Jet Lounge for {keyGilt} Gilt or {keyGems} Gems.",
		waysLead = "You need the Island Key, once. It's yours for good:",
		ways = {
			"Grow your Fortune to {keyRankAt}: that's the rank of {keyRank}.",
			"Then buy the Island Key at the Jet Lounge's desk, on the Terrace: {keyGilt} Gilt or {keyGems} Gems.",
		},
		waysAfter = "After that, the private jet in the Jet Lounge flies you there whenever you like.",
		intro = {
			"Five pearls lie on the lagoon's floor today. Go close to one to bring it up.",
			"The sunset toast at the Lookout pays once a day, and more for each friend who toasts with you.",
			"Your jet waits on the airstrip to fly you home.",
		},
	},
} :: { Entry }

Directory.byId = {} :: { [string]: Entry }
Directory.byAttraction = {} :: { [string]: Entry }
Directory.byPlace = {} :: { [string]: Entry }
for _, e in Directory.List do
	Directory.byId[e.id] = e
	Directory.byPlace[e.place] = e
	if e.attraction then
		Directory.byAttraction[e.attraction] = e
	end
end

-- The first-time cards for places that aren't attractions (the Vault: how a collection is kept).
Directory.Rooms = {
	vault = {
		name = "The Vault",
		glyph = "🏛️",
		lines = {
			"The console under the eight domes keeps every curio you own.",
			"Set four under the domes, and arrange the rest by rarity, family, newest or starred.",
			"Choose who may look round: everyone, your friends, or only you.",
		},
	},
} :: { [string]: { name: string, glyph: string, lines: { string } } }

-- A line with its {figures} filled in (any figure not given is left out, words and all, never
-- shown as braces).
function Directory.fill(text: string, figures: { [string]: string }?): string
	local f = figures or {}
	local out = string.gsub(text, "{(%w+)}", function(k: string): string
		return f[k] or "\0"
	end)
	if string.find(out, "\0", 1, true) then
		-- (A sentence with a figure the house didn't give is dropped rather than shown half-said.)
		local kept = {}
		for sentence in string.gmatch(out .. " ", "(.-%.)%s") do
			if not string.find(sentence, "\0", 1, true) then
				table.insert(kept, sentence)
			end
		end
		out = table.concat(kept, " ")
	end
	return out
end

-- The figures the words quote: the server's own (a Directory answer's cards, where there is one),
-- else the house's settings (shared/Config), so a line is never shown with a figure missing.
local function formatted(v: any): string?
	return if type(v) == "number" then Fortune.format(v) else nil
end
function Directory.figures(cards: { [string]: any }?): { [string]: string }
	local a = (Config.data :: any).Attractions or {}
	local ex, isl = a.executive or {}, a.island or {}
	local rank = Fortune.Ranks[tonumber(isl.keyRank) or 6] or Fortune.Ranks[#Fortune.Ranks]
	local f: { [string]: string } = {
		inviteHaul = Fortune.format(tonumber(ex.inviteHaul) or 8000),
		invitePrice = Fortune.format(tonumber(ex.invitePrice) or 25000),
		galaGilt = Fortune.format(Fortune.scaled(tonumber((a.gala or {}).dailyGilt) or tonumber((GalaRules.REWARDS :: any).dailyGilt) or 2500)),
		keyRank = rank.name,
		keyRankAt = Fortune.format(rank.at),
		keyGilt = Fortune.format(Fortune.raise(tonumber(isl.keyGilt) or 25000)),
		keyGems = tostring(math.floor(tonumber(isl.keyGems) or 250)),
		most = tostring(math.floor(tonumber(ex.maxInvites) or 5)),
	}
	local c: { [string]: any } = cards or {}
	local e, g, i = c.executive, c.gala, c.island
	if type(e) == "table" then
		f.inviteHaul = formatted(e.inviteHaul) or f.inviteHaul
		f.invitePrice = formatted(e.invitePrice) or f.invitePrice
		f.most = if type(e.most) == "number" then tostring(math.floor(e.most)) else f.most
	end
	if type(g) == "table" then
		f.galaGilt = formatted(g.galaGilt) or f.galaGilt
	end
	if type(i) == "table" then
		f.keyRank = if type(i.keyRank) == "string" then i.keyRank else f.keyRank
		f.keyRankAt = formatted(i.keyRankAt) or f.keyRankAt
		f.keyGilt = formatted(i.keyGilt) or f.keyGilt
		f.keyGems = if type(i.keyGems) == "number" then tostring(math.floor(i.keyGems)) else f.keyGems
	end
	return f
end

-- The guide cards the server keeps a note of (shown once, ever): the attractions and the rooms.
-- (Build 87) The guiding hand's notes, each shown until the guest has done it once.
Directory.Hints = { hint_collection = true, hint_fortune = true, hint_play = true, hint_level = true, hint_boost = true } -- (Build 90: the rest)

function Directory.isGuide(id: string): boolean
	return Directory.byAttraction[id] ~= nil or Directory.Rooms[id] ~= nil or id == "auction" or Directory.Hints[id] == true
end

return Directory
