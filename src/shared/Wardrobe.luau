--!strict
-- Everything the house can dress you in (§12, Appendix I3): table styles, lamp styles, chimes,
-- guide trails, nameplate frames, round-card backs, victory flourishes, gestures, house looks and
-- Suite pieces. All of it is style, never score. Robux prices here only choose a price tier: the
-- price a guest sees is always read live from Roblox. Items that need an uploaded asset (a look's
-- clothing, a chime's sound, a gesture's animation) are only offered once Config has the asset.

local Config = require(script.Parent.Config)
local Seasons = require(script.Parent.Seasons)
local SoundSheet = require(script.Parent.SoundSheet)

local Wardrobe = {}

export type Kind = "look" | "aura" | "table" | "lamp" | "chime" | "trail" | "gesture" | "flourish" | "nameplate" | "card" | "suite"
export type Source = "blackCard" | "boutique" | "gilt" | "goldKey" | "introduction" | "ledger" | "season" | "standing" | "island" | "prestige" | "trophy" | "advent" | "rank" | "tour" | "level" | "weekly" | "regulars"

export type Item = {
	id: string,
	name: string,
	kind: Kind,
	line: string,
	source: Source,
	robux: number?, -- the Boutique price tier (Appendix I3)
	gilt: number?, -- a Gilt price
	standing: string?, -- the House Standing needed to buy it
	season: string?, -- a season collection piece: sold only in its season
	always: boolean?, -- always on the Boutique's shelves ("Always in the house"), not in the rotation
	rarity: string?, -- (Build 110) Common, Uncommon, Rare, Epic, Legendary or Mythic: said on its card
	rank: number?, -- (Build 119) the wealth rank that unlocks it (source "rank")
	level: number?, -- (Build 122) the level that unlocks it (source "level")
	week: string?, -- (Build 139) the week whose card wins it (source "weekly": shared/WeeklyContent)
	weeks: number?, -- (Build 143) the regular weeks that win it (source "regulars": shared/Regulars)
	style: { [string]: any },
}

-- (Build 110) What the Boutique dresses a guest in: outfits, auras and trails (everyone sees all
-- three). The older kinds stay listed for whoever owns a piece of them.
Wardrobe.Kinds = { "look", "aura", "trail", "table", "lamp", "chime", "nameplate", "card", "flourish", "gesture", "suite" } :: { Kind }
Wardrobe.KindNames = {
	look = "Outfits",
	aura = "Auras",
	table = "Table styles",
	lamp = "Lamp styles",
	chime = "Chimes",
	trail = "Trails",
	gesture = "Emotes",
	flourish = "Victory flourishes",
	nameplate = "Nameplate frames",
	card = "Round-card backs",
	suite = "Suite pieces",
}

-- The price tiers the Boutique sells at (one developer product each).
Wardrobe.Tiers = { 49, 79, 99, 149, 199, 249, 299, 399, 499, 599 }

-- (Build 96) The sorting tables' own pieces (felts, lamps, round-card backs and chimes) are no
-- longer sold anywhere: the house is played in its attractions now. Whoever has one keeps it and
-- can still wear it; nothing is taken away.
-- (Build 110) The Boutique sells outfits, auras and trails only: nameplate frames, victory
-- flourishes and emotes join the retired kinds (kept, and wearable, by whoever has one).
Wardrobe.Retired = { table = true, lamp = true, card = true, chime = true, nameplate = true, flourish = true, gesture = true } :: { [string]: boolean }

-- Whether an item is one of the retired kinds (not sold).
function Wardrobe.retired(item: Item): boolean
	return Wardrobe.Retired[item.kind] == true
end

local rgb = Color3.fromRGB
local GOLD = rgb(198, 160, 82)
local SILVER = rgb(186, 190, 198)

local items: { Item } = {
	-- Table styles: the felt and the case rims of whichever table you sit at.
	{ id = "table_oxblood", name = "Oxblood Felt", kind = "table", source = "boutique", robux = 249, always = true, line = "Deep red felt, gold rims.", style = { felt = rgb(74, 18, 26), rim = GOLD } },
	{ id = "table_sapphire", name = "Sapphire Silk", kind = "table", source = "boutique", robux = 299, line = "Blue silk, silver rims.", style = { felt = rgb(20, 40, 90), rim = SILVER } },
	{ id = "table_rose", name = "Rose Velvet", kind = "table", source = "boutique", robux = 349, line = "Dusky rose, gold rims.", style = { felt = rgb(112, 46, 60), rim = GOLD } },
	{ id = "table_gilded", name = "Gilded Baize", kind = "table", source = "boutique", robux = 599, line = "Bronze baize, rims of pale gold. The finest table in the house.", style = { felt = rgb(64, 50, 22), rim = rgb(250, 222, 150) } },
	{ id = "table_ivory", name = "Ivory Felt", kind = "table", source = "boutique", robux = 349, line = "Pale felt that makes every piece read.", style = { felt = rgb(214, 204, 186), rim = GOLD } },
	{ id = "table_midnight", name = "Midnight Baize", kind = "table", source = "boutique", robux = 449, line = "Ink-blue baize and silver rims.", style = { felt = rgb(18, 24, 52), rim = SILVER } },
	{ id = "table_emerald", name = "Emerald Club", kind = "table", source = "gilt", gilt = 2000, line = "The old club green.", style = { felt = rgb(16, 52, 36), rim = GOLD } },
	{ id = "table_smoke", name = "Smoke and Brass", kind = "table", source = "gilt", gilt = 3500, line = "Grey felt, dark brass.", style = { felt = rgb(42, 42, 46), rim = rgb(111, 87, 34) } },
	{ id = "table_noir", name = "Black Lacquer", kind = "table", source = "gilt", gilt = 6000, line = "Black on black, the rims in pale gold.", style = { felt = rgb(12, 12, 14), rim = rgb(236, 216, 166) } },
	{ id = "table_goldkey", name = "The Gold Key Trim", kind = "table", source = "goldKey", line = "Gold Key holders only.", style = { felt = rgb(22, 18, 12), rim = rgb(236, 196, 98) } },

	-- Lamp styles: the colour of your table's lamp (Ballroom lamp styles, Appendix I3).
	{ id = "lamp_rose", name = "Rose Glass", kind = "lamp", source = "boutique", robux = 149, line = "A lamp with a blush in it.", style = { colour = rgb(255, 196, 196) } },
	{ id = "lamp_moon", name = "Moonlight", kind = "lamp", source = "boutique", robux = 149, line = "Cool and silver.", style = { colour = rgb(206, 222, 255) } },
	{ id = "lamp_emerald", name = "Emerald Glass", kind = "lamp", source = "boutique", robux = 149, line = "The green of an old club.", style = { colour = rgb(170, 240, 200) } },
	{ id = "lamp_amber", name = "Amber", kind = "lamp", source = "boutique", robux = 149, line = "Honey-coloured, low and warm.", style = { colour = rgb(255, 170, 90) } },
	{ id = "lamp_candle", name = "Candlelight", kind = "lamp", source = "boutique", robux = 149, always = true, line = "Warm as a candle.", style = { colour = rgb(255, 188, 120) } },
	{ id = "lamp_absinthe", name = "Absinthe", kind = "lamp", source = "boutique", robux = 149, line = "A faint green, very late.", style = { colour = rgb(212, 246, 196) } },

	-- Chimes: the sound of a correct filing (need an uploaded sound in Config.Assets.Sounds.chimes).
	{ id = "chime_harp", name = "The Harp", kind = "chime", source = "boutique", robux = 99, line = "A plucked string for every piece.", style = { sound = "harp" } },
	{ id = "chime_musicbox", name = "The Music Box", kind = "chime", source = "boutique", robux = 99, line = "A small comb of steel.", style = { sound = "musicBox" } },
	{ id = "chime_celesta", name = "The Celesta", kind = "chime", source = "introduction", robux = 99, line = "Little bells, struck softly.", style = { sound = "celesta" } },
	{ id = "chime_glass", name = "The Glass Harmonica", kind = "chime", source = "boutique", robux = 99, line = "A wet finger on crystal.", style = { sound = "glass" } },

	-- Guide trails: the colour of the thread that shows the way.
	{ id = "trail_onyx", name = "Onyx Smoke", kind = "trail", source = "boutique", robux = 79, line = "A ribbon of grey smoke behind you as you walk.", rarity = "Common", style = { colour = rgb(120, 120, 132) } },
	{ id = "trail_ruby", name = "Ruby", kind = "trail", source = "boutique", robux = 99, line = "A ruby-red streak behind every step.", rarity = "Uncommon", style = { colour = rgb(224, 64, 84) } },
	{ id = "trail_aurora", name = "Aurora", kind = "trail", source = "boutique", robux = 149, line = "Green-white light trailing behind you, like the northern lights.", rarity = "Rare", style = { colour = rgb(150, 255, 214) } },
	{ id = "trail_champagne", name = "Champagne", kind = "trail", source = "boutique", robux = 79, always = true, line = "Pale gold, fizzing behind you wherever you go.", rarity = "Common", style = { colour = rgb(246, 226, 170) } },
	{ id = "trail_sapphire", name = "Sapphire", kind = "trail", source = "boutique", robux = 99, line = "A deep blue streak behind every step.", rarity = "Uncommon", style = { colour = rgb(96, 136, 232) } },
	{ id = "trail_pearl", name = "Pearl", kind = "trail", source = "boutique", robux = 149, line = "White light with a sheen of every colour, behind you.", rarity = "Rare", style = { colour = rgb(244, 240, 232) } },
	{ id = "trail_rosegold", name = "Rose Gold", kind = "trail", source = "gilt", gilt = 800, line = "Copper warmed with pink, trailing behind you.", rarity = "Uncommon", style = { colour = rgb(232, 170, 146) } },
	{ id = "trail_jade", name = "Jade", kind = "trail", source = "gilt", gilt = 800, line = "Polished green light, trailing behind you.", rarity = "Uncommon", style = { colour = rgb(126, 196, 160) } },
	{ id = "trail_ember", name = "Ember", kind = "trail", source = "gilt", gilt = 800, line = "The last of the fire, streaking behind you.", rarity = "Uncommon", style = { colour = rgb(236, 128, 76) } },

	-- Nameplate frames: the plate over your head.
	{ id = "plate_filigree", name = "Gold Filigree", kind = "nameplate", source = "boutique", robux = 149, line = "Fine gold wire on black.", style = { frame = GOLD, fill = rgb(26, 20, 12), line = rgb(250, 230, 170) } },
	{ id = "plate_enamel", name = "Midnight Enamel", kind = "nameplate", source = "boutique", robux = 99, line = "Blue enamel, a silver edge.", style = { frame = SILVER, fill = rgb(14, 20, 44) } },
	{ id = "plate_silver", name = "Engraved Silver", kind = "nameplate", source = "boutique", robux = 99, always = true, line = "A plate of hand-engraved silver.", style = { frame = SILVER, fill = rgb(20, 22, 26) } },
	{ id = "plate_onyx", name = "Onyx Rim", kind = "nameplate", source = "boutique", robux = 99, line = "Black stone, a hairline of gold.", style = { frame = rgb(24, 24, 26), fill = rgb(10, 10, 12), line = GOLD } },
	{ id = "plate_pearl", name = "Pearl Inlay", kind = "nameplate", source = "boutique", robux = 99, line = "Mother of pearl, set in brass.", style = { frame = rgb(232, 226, 214), fill = rgb(30, 28, 26) } },
	{ id = "plate_blackcard", name = "The Black Lacquer Nameplate", kind = "nameplate", source = "blackCard", line = "While you hold the Black Card.", style = { frame = rgb(58, 54, 60), fill = rgb(4, 4, 6), line = rgb(232, 226, 214) } },
	{ id = "plate_goldkey", name = "The Gold Key Nameplate", kind = "nameplate", source = "goldKey", line = "Gold-edged, for Gold Key holders.", style = { frame = rgb(236, 196, 98), fill = rgb(16, 14, 10), line = rgb(236, 196, 98) } },

	-- Round-card backs: the card that lands on the felt between rounds.
	{ id = "card_damask", name = "Damask", kind = "card", source = "boutique", robux = 99, line = "A woven pattern in burgundy.", style = { back = rgb(62, 18, 28), pattern = "damask" } },
	{ id = "card_pinstripe", name = "Pinstripe", kind = "card", source = "boutique", robux = 99, line = "Charcoal with a fine chalk stripe.", style = { back = rgb(34, 34, 38), pattern = "pinstripe" } },
	{ id = "card_deco", name = "Art Deco", kind = "card", source = "boutique", robux = 99, line = "Teal and gold, in fine stripes.", style = { back = rgb(16, 40, 44), pattern = "pinstripe" } },
	{ id = "card_marble", name = "White Marble", kind = "card", source = "boutique", robux = 99, line = "Pale stone, veined.", style = { back = rgb(226, 220, 208), pattern = "damask" } },
	{ id = "card_monogram", name = "Monogram", kind = "card", source = "boutique", robux = 99, always = true, line = "The house initials, repeated.", style = { back = rgb(20, 18, 14), pattern = "monogram" } },

	-- Victory flourishes: a Library win, and the last lamp in the Ballroom.
	{ id = "flourish_stardust", name = "Stardust", kind = "flourish", source = "boutique", robux = 199, line = "A drift of cold silver light.", style = { colour = rgb(200, 220, 255), kind = "leaf" } },
	{ id = "flourish_petals", name = "Rose Petals", kind = "flourish", source = "boutique", robux = 199, line = "Petals falling on the felt.", style = { colour = rgb(240, 150, 170), kind = "leaf" } },
	{ id = "flourish_leaf", name = "Gold Leaf", kind = "flourish", source = "boutique", robux = 149, always = true, line = "Flakes of gold leaf, drifting.", style = { colour = rgb(236, 206, 120), kind = "leaf" } },
	{ id = "flourish_snuff", name = "Candle Snuff", kind = "flourish", source = "boutique", robux = 199, line = "A curl of smoke and a spark.", style = { colour = rgb(220, 214, 206), kind = "snuff" } },
	{ id = "flourish_spray", name = "Champagne", kind = "flourish", source = "boutique", robux = 249, line = "A spray of pale gold.", style = { colour = rgb(250, 232, 176), kind = "spray" } },

	-- The Drop (Build 78): the house's street-luxury line. Graphite, chrome and neon, the stud
	-- texture showing. Style only, as everything here; two of them always on the shelf.
	{ id = "trail_pinkneon", name = "Pink Neon", kind = "trail", source = "boutique", robux = 99, always = true, line = "A hot-pink neon streak behind you.", rarity = "Uncommon", style = { colour = rgb(255, 60, 170) } },
	{ id = "trail_iceneon", name = "Ice Neon", kind = "trail", source = "boutique", robux = 99, line = "Cold blue neon behind every step.", rarity = "Uncommon", style = { colour = rgb(70, 220, 255) } },
	{ id = "trail_chrome", name = "Liquid Chrome", kind = "trail", source = "boutique", robux = 149, line = "A ribbon of polished chrome behind you.", rarity = "Rare", style = { colour = rgb(214, 218, 226) } },
	{ id = "plate_blackchrome", name = "Black Chrome", kind = "nameplate", source = "boutique", robux = 149, always = true, line = "Black chrome with a hot-pink hairline.", style = { frame = rgb(30, 30, 34), fill = rgb(8, 8, 10), line = rgb(255, 60, 170) } },
	{ id = "plate_dropday", name = "Drop Day", kind = "nameplate", source = "boutique", robux = 199, line = "Pink neon round black, a line of ice blue.", style = { frame = rgb(255, 60, 170), fill = rgb(10, 10, 12), line = rgb(70, 220, 255) } },
	{ id = "table_concrete", name = "Concrete and Chrome", kind = "table", source = "boutique", robux = 299, line = "Poured-concrete grey, chrome rims.", style = { felt = rgb(58, 60, 64), rim = rgb(214, 218, 226) } },
	{ id = "table_graphiteneon", name = "Graphite Neon", kind = "table", source = "boutique", robux = 399, line = "Graphite felt, the rims in pink neon.", style = { felt = rgb(24, 24, 28), rim = rgb(255, 60, 170) } },
	{ id = "lamp_pinkneon", name = "Pink Neon", kind = "lamp", source = "boutique", robux = 149, line = "Your table lit like the Drop Room.", style = { colour = rgb(255, 120, 200) } },
	{ id = "lamp_iceneon", name = "Ice Neon", kind = "lamp", source = "boutique", robux = 149, line = "Your table lit like the Garage.", style = { colour = rgb(140, 225, 255) } },
	{ id = "flourish_chrome", name = "Chrome Confetti", kind = "flourish", source = "boutique", robux = 249, line = "A spray of chrome confetti.", style = { colour = rgb(214, 218, 226), kind = "spray" } },
	{ id = "flourish_neonrain", name = "Neon Rain", kind = "flourish", source = "boutique", robux = 249, line = "Pink neon, falling slow.", style = { colour = rgb(255, 90, 190), kind = "leaf" } },
	{ id = "card_graphite", name = "Graphite Grid", kind = "card", source = "boutique", robux = 99, line = "Graphite, a fine chrome stripe.", style = { back = rgb(30, 30, 34), pattern = "pinstripe" } },
	-- (And two to earn with Gilt, by playing.)
	{ id = "trail_streetgold", name = "Street Gold", kind = "trail", source = "gilt", gilt = 2500, line = "Gold on concrete, streaking behind you. Earned, not bought.", rarity = "Rare", style = { colour = rgb(255, 196, 60) } },
	{ id = "plate_concrete", name = "Poured Concrete", kind = "nameplate", source = "gilt", gilt = 3000, line = "Concrete grey, a lime-green line.", style = { frame = rgb(64, 66, 70), fill = rgb(18, 18, 20), line = rgb(190, 255, 70) } },

	-- Gestures (need an uploaded animation in Config.Assets.Animations).
	{ id = "gesture_tiphat", name = "Tip of the Hat", kind = "gesture", source = "boutique", robux = 49, line = "A small courtesy.", style = { animation = "tipHat" } },
	{ id = "gesture_clap", name = "Slow Applause", kind = "gesture", source = "boutique", robux = 79, line = "Three slow claps.", style = { animation = "applause" } },
	{ id = "gesture_bow", name = "The Bow", kind = "gesture", source = "boutique", robux = 99, line = "Unhurried, from the waist.", style = { animation = "bow" } },

	-- (Build 96) Money moves: emotes everyone in the house sees. Each is one of Roblox's own R15
	-- emotes (`base`, Config.Assets.OwnerEmotes: free to every avatar with /e) with the house's own
	-- effect over it (`fx`, drawn on every screen near you): the effect is what's sold, and the
	-- card says so.
	{ id = "emote_makeitrain", name = "Make It Rain", kind = "gesture", source = "boutique", robux = 149, always = true, line = "Roblox's cheer, with a storm of cash raining round you that everyone near sees.", style = { base = "cheer", fx = "cash", colour = rgb(110, 220, 120), seconds = 4 } },
	{ id = "emote_goldflex", name = "Gold Flex", kind = "gesture", source = "boutique", robux = 99, line = "Roblox's point, with a burst of gold and a shower of coins over your head.", style = { base = "point", fx = "gold", colour = rgb(255, 206, 80), seconds = 3 } },
	{ id = "emote_dripcheck", name = "Drip Check", kind = "gesture", source = "boutique", robux = 199, line = "Roblox's dance, inside a spinning ring of chrome sparkle and a camera-flash finish.", style = { base = "dance2", fx = "drip", colour = rgb(214, 226, 255), seconds = 5 } },
	{ id = "emote_bigbag", name = "Big Bag", kind = "gesture", source = "boutique", robux = 249, line = "Roblox's laugh, as a gold bag bursts over your head and coins pour down.", style = { base = "laugh", fx = "bag", colour = rgb(255, 190, 60), seconds = 4 } },
	{ id = "emote_diamondrain", name = "Diamond Rain", kind = "gesture", source = "boutique", robux = 299, line = "Roblox's dance, under a fall of diamonds and a blue-white glow.", style = { base = "dance3", fx = "diamond", colour = rgb(170, 230, 255), seconds = 5 } },

	-- (Build 96) Showpiece nameplates: a wider plate, a thick frame, and a sheen that sweeps
	-- across it on every screen (`sweep`, the frame's colours; `shine`, the light that runs over it).
	{ id = "plate_molten", name = "Molten Gold", kind = "nameplate", source = "boutique", robux = 199, always = true, line = "A thick frame of molten gold with light running round it. Seen from across the room.", style = { frame = rgb(255, 196, 60), fill = rgb(28, 18, 4), line = rgb(255, 236, 170), sweep = { rgb(255, 170, 30), rgb(255, 246, 200), rgb(220, 140, 20) }, shine = true } },
	{ id = "plate_money", name = "Money Green", kind = "nameplate", source = "boutique", robux = 149, always = true, line = "Banknote green and gold, a sheen sweeping over it.", style = { frame = rgb(80, 210, 110), fill = rgb(6, 26, 12), line = rgb(200, 255, 190), sweep = { rgb(60, 190, 90), rgb(255, 220, 110), rgb(40, 150, 70) }, shine = true } },
	{ id = "plate_diamond", name = "Diamond Ice", kind = "nameplate", source = "boutique", robux = 249, line = "Ice-white and blue, glittering as the light runs over it.", style = { frame = rgb(190, 236, 255), fill = rgb(8, 18, 34), line = rgb(230, 248, 255), sweep = { rgb(140, 210, 255), rgb(255, 255, 255), rgb(90, 160, 240) }, shine = true } },
	{ id = "plate_royal", name = "Royal Velvet", kind = "nameplate", source = "boutique", robux = 199, line = "Deep purple velvet framed in gold, the gold always moving.", style = { frame = rgb(170, 90, 255), fill = rgb(24, 8, 40), line = rgb(255, 220, 140), sweep = { rgb(150, 70, 240), rgb(255, 210, 100), rgb(110, 40, 200) }, shine = true } },
	{ id = "plate_inferno", name = "Inferno", kind = "nameplate", source = "boutique", robux = 249, line = "Red into orange into gold, like a frame on fire.", style = { frame = rgb(255, 110, 40), fill = rgb(30, 6, 4), line = rgb(255, 210, 150), sweep = { rgb(230, 40, 30), rgb(255, 170, 40), rgb(255, 240, 160) }, shine = true } },
	{ id = "plate_prism", name = "Prism", kind = "nameplate", source = "boutique", robux = 299, line = "Every colour at once, turning round your name. The loudest plate in the house.", style = { frame = rgb(255, 120, 200), fill = rgb(12, 10, 18), line = rgb(255, 255, 255), sweep = { rgb(255, 70, 120), rgb(255, 210, 60), rgb(90, 240, 140), rgb(80, 170, 255), rgb(190, 100, 255) }, shine = true } },

	-- House looks: clothing from Config.Assets.Looks when the owner uploads it; until then (Build 127)
	-- the house draws them (`drawn`), so every one bought can be worn.
	{ id = "look_velvet", name = "Velvet Evening Jacket", kind = "look", source = "introduction", robux = 199, line = "Black velvet, satin lapels.", style = { outfit = "velvet", drawn = "jacket", colour = rgb(18, 16, 20), accent = rgb(60, 56, 66) } },
	{ id = "look_gown", name = "Silk Evening Gown", kind = "look", source = "boutique", robux = 299, line = "Midnight silk to the floor.", style = { outfit = "gown", drawn = "gown", colour = rgb(20, 22, 52), accent = rgb(120, 130, 220) } },
	{ id = "look_tux", name = "Midnight Tuxedo", kind = "look", source = "boutique", robux = 399, line = "Ink blue, cut close.", style = { outfit = "tux", drawn = "jacket", colour = rgb(22, 30, 64), accent = rgb(14, 14, 18) } },
	{ id = "look_cape", name = "Opera Cape", kind = "look", source = "boutique", robux = 499, line = "For leaving the house at 3 am.", style = { outfit = "cape", drawn = "cape", colour = rgb(14, 14, 18), accent = rgb(150, 20, 34) } },
	{ id = "look_gk1", name = "Gold Key Smoking Jacket", kind = "look", source = "goldKey", line = "Gold Key holders only.", style = { outfit = "goldKey1", drawn = "jacket", colour = rgb(120, 22, 34), accent = GOLD } },
	{ id = "look_gk2", name = "Gold Key Gown", kind = "look", source = "goldKey", line = "Gold Key holders only.", style = { outfit = "goldKey2", drawn = "gown", colour = rgb(214, 172, 80), accent = rgb(255, 240, 200) } },
	{ id = "look_gk3", name = "Gold Key Tails", kind = "look", source = "goldKey", line = "Gold Key holders only.", style = { outfit = "goldKey3", drawn = "tails", colour = rgb(16, 16, 20), accent = GOLD } },
	-- The Black Card's cardholder looks: one each month, kept for good.
	{ id = "look_card1", name = "The Cardholder's Dinner Jacket", kind = "look", source = "blackCard", line = "A Black Card month's look.", style = { outfit = "card1", drawn = "jacket", colour = rgb(236, 230, 216), accent = rgb(16, 16, 20) } },
	{ id = "look_card2", name = "The Cardholder's Column Gown", kind = "look", source = "blackCard", line = "A Black Card month's look.", style = { outfit = "card2", drawn = "gown", colour = rgb(14, 14, 18), accent = rgb(200, 200, 210) } },
	{ id = "look_card3", name = "The Cardholder's Velvet Tails", kind = "look", source = "blackCard", line = "A Black Card month's look.", style = { outfit = "card3", drawn = "tails", colour = rgb(70, 16, 36), accent = rgb(16, 16, 20) } },
	{ id = "look_card4", name = "The Cardholder's Satin Wrap", kind = "look", source = "blackCard", line = "A Black Card month's look.", style = { outfit = "card4", drawn = "gown", colour = rgb(150, 30, 60), accent = rgb(255, 200, 210) } },
	{ id = "look_card5", name = "The Cardholder's Midnight Suit", kind = "look", source = "blackCard", line = "A Black Card month's look.", style = { outfit = "card5", drawn = "jacket", colour = rgb(16, 22, 44), accent = SILVER } },
	{ id = "look_card6", name = "The Cardholder's Opera Coat", kind = "look", source = "blackCard", line = "A Black Card month's look.", style = { outfit = "card6", drawn = "tails", colour = rgb(26, 26, 30), accent = rgb(160, 20, 40) } },
	{ id = "look_patron", name = "The Patron's Waistcoat", kind = "look", source = "standing", gilt = 4000, standing = "Patron", line = "For Patrons of the house.", style = { outfit = "patron", drawn = "jacket", colour = rgb(60, 40, 90), accent = GOLD } },
	{ id = "look_connoisseur", name = "The Connoisseur's Coat", kind = "look", source = "standing", gilt = 4000, standing = "Connoisseur", line = "For Connoisseurs.", style = { outfit = "connoisseur", drawn = "tails", colour = rgb(40, 60, 46), accent = GOLD } },
	{ id = "look_custodian", name = "The Custodian's Dress Coat", kind = "look", source = "standing", gilt = 4000, standing = "Custodian", line = "For Custodians.", style = { outfit = "custodian", drawn = "tails", colour = rgb(30, 36, 70), accent = SILVER } },
	{ id = "look_keeper", name = "The Keeper's Robe", kind = "look", source = "standing", gilt = 4000, standing = "Keeper of the House", line = "For the Keepers of the House.", style = { outfit = "keeper", drawn = "gown", colour = rgb(70, 14, 24), accent = GOLD } },

	-- Suite pieces (Suite.luau says where each goes).
	-- The Suite's furniture (Appendix I: Gilt 300–3,000; the Boutique 49–299). `colour` is the
	-- main fabric or wood, `accent` the trim.
}

-- (Build 110) The Boutique's wardrobe: outfits, auras and trails, all worn where everyone sees them.
-- Outfits are drawn by the house on the guest's own avatar (`accessory`: a crown, a chain, shades,
-- a top hat, a cape, wings, a halo, a stole), so none needs an upload. Auras are lights round the
-- guest (`aurora`: curtains of light like the northern lights; `particle`: sparkles, smoke or
-- fire). Trails stream behind the guest as they move. Rarer pieces cost more; every price is shown.
local CHAMPAGNE = rgb(242, 226, 184)
for _, it in {
	-- Outfits
	{ id = "look_goldaviators", name = "Gold Aviators", rarity = "Uncommon", robux = 99, line = "Gold-rimmed aviators, smoke-tinted.", style = { accessory = "shades", colour = rgb(40, 34, 28), accent = GOLD } },
	{ id = "look_cubanchain", name = "Cuban Link Chain", rarity = "Rare", robux = 149, always = true, line = "A heavy gold chain at your collar.", style = { accessory = "chain", colour = rgb(236, 190, 80) } },
	{ id = "look_silktophat", name = "Silk Top Hat", rarity = "Rare", robux = 199, line = "Black silk, a band of gold.", style = { accessory = "tophat", colour = rgb(16, 16, 20), accent = GOLD } },
	{ id = "look_furstole", name = "Ivory Stole", rarity = "Rare", robux = 199, line = "A soft ivory stole round your shoulders (faux, of course).", style = { accessory = "stole", colour = rgb(240, 232, 218) } },
	{ id = "look_diamondhalo", name = "Diamond Halo", rarity = "Epic", robux = 249, line = "A ring of diamonds floating over your head.", style = { accessory = "halo", colour = rgb(220, 240, 255), accent = rgb(170, 210, 255) } },
	{ id = "look_operacape", name = "Velvet Opera Cape", rarity = "Epic", robux = 299, line = "Oxblood velvet to the floor, lined in gold.", style = { accessory = "cape", colour = rgb(92, 20, 30), accent = GOLD } },
	{ id = "look_tennischain", name = "Diamond Tennis Chain", rarity = "Epic", robux = 299, line = "A line of diamonds that catches every light.", style = { accessory = "chain", colour = rgb(226, 240, 255), accent = rgb(170, 210, 255) } },
	{ id = "look_giltcrown", name = "The Gilded Crown", rarity = "Legendary", robux = 399, line = "Gold, set with rubies. Heavy is the head.", style = { accessory = "crown", colour = rgb(240, 196, 90), accent = rgb(200, 30, 50) } },
	{ id = "look_seraphwings", name = "Seraph Wings", rarity = "Mythic", robux = 599, line = "White-gold wings that open behind you.", style = { accessory = "wings", colour = rgb(250, 246, 236), accent = GOLD } },
	{ id = "look_obsidiancrown", name = "The Obsidian Crown", rarity = "Mythic", robux = 599, line = "Black glass and champagne gold. Only the richest wear it.", style = { accessory = "crown", colour = rgb(22, 20, 26), accent = CHAMPAGNE } },
	{ id = "look_noirshades", name = "Noir Shades", rarity = "Uncommon", source = "gilt", gilt = 3000, line = "Black lenses, black frames.", style = { accessory = "shades", colour = rgb(12, 12, 14), accent = rgb(60, 60, 66) } },
	{ id = "look_onyxtophat", name = "Onyx Top Hat", rarity = "Rare", source = "gilt", gilt = 6000, line = "Black on black, a hairline of silver.", style = { accessory = "tophat", colour = rgb(10, 10, 12), accent = SILVER } },
	{ id = "look_laurel", name = "Golden Laurel", rarity = "Epic", source = "gilt", gilt = 12000, line = "A wreath of gold leaves, for a winner.", style = { accessory = "laurel", colour = rgb(236, 196, 96) } },
	{ id = "look_erminecape", name = "Ermine Cape", rarity = "Legendary", source = "gilt", gilt = 40000, line = "White and spotted black, for royalty. Earned by playing.", style = { accessory = "cape", colour = rgb(246, 242, 234), accent = rgb(20, 20, 22) } },
	-- (Build 121) The Street Drop: what's trending, in the house's own cut. Glitter sweatsuits,
	-- fitted caps, fat Cuban links, earrings, grillz, headphones worn round the neck, and money.
	{ id = "look_glittersweats", name = "Glitter Sweatsuit", rarity = "Epic", robux = 249, always = true, line = "Head-to-toe glitter. Comfortable and loud.", style = { accessory = "sweatsuit", colour = rgb(236, 120, 190), accent = rgb(255, 230, 245) } },
	{ id = "look_goldsweats", name = "Gold Glitter Tracksuit", rarity = "Legendary", robux = 399, line = "Gold glitter, white stripes. Main character.", style = { accessory = "sweatsuit", colour = rgb(226, 182, 80), accent = rgb(255, 255, 255) } },
	{ id = "look_blacksweats", name = "Onyx Glitter Sweats", rarity = "Rare", source = "gilt", gilt = 9000, line = "Black glitter with silver stripes.", style = { accessory = "sweatsuit", colour = rgb(26, 26, 30), accent = SILVER } },
	{ id = "look_fittedcap", name = "Fitted Cap", rarity = "Rare", robux = 149, always = true, line = "Black fitted, gold logo, flat brim.", style = { accessory = "cap", colour = rgb(16, 16, 20), accent = GOLD } },
	{ id = "look_icedcap", name = "Iced-Out Snapback", rarity = "Epic", source = "gilt", gilt = 24000, line = "White snapback, a diamond logo that catches every light.", style = { accessory = "cap", colour = rgb(244, 244, 248), accent = rgb(170, 220, 255) } },
	{ id = "look_fatcuban", name = "Fat Cuban Link", rarity = "Legendary", robux = 399, always = true, line = "A heavy gold Cuban link with a medallion. You'll hear it.", style = { accessory = "fatchain", colour = rgb(240, 196, 80), accent = rgb(255, 236, 170) } },
	{ id = "look_icedcuban", name = "Iced Cuban Link", rarity = "Mythic", robux = 599, line = "Every link set with diamonds.", style = { accessory = "fatchain", colour = rgb(226, 240, 255), accent = rgb(140, 200, 255) } },
	{ id = "look_diamondstuds", name = "Diamond Studs", rarity = "Rare", source = "gilt", gilt = 8000, line = "A diamond in each ear.", style = { accessory = "earrings", colour = rgb(226, 242, 255), accent = rgb(226, 242, 255) } },
	{ id = "look_goldhoops", name = "Gold Hoops", rarity = "Uncommon", source = "gilt", gilt = 4000, line = "Studs with gold hoops below.", style = { accessory = "earrings", colour = GOLD, accent = rgb(240, 200, 90) } },
	{ id = "look_goldgrillz", name = "Gold Grillz", rarity = "Epic", robux = 199, line = "Solid gold, a row of tiny gems.", style = { accessory = "grillz", colour = rgb(240, 196, 80), accent = rgb(255, 70, 90) } },
	{ id = "look_icedgrillz", name = "Iced Window Grillz", rarity = "Legendary", source = "gilt", gilt = 42000, line = "White gold, diamond-dusted. Smile.", style = { accessory = "grillz", colour = rgb(226, 236, 248), accent = rgb(170, 220, 255) } },
	{ id = "look_neckphones", name = "Chrome Neck Headphones", rarity = "Rare", source = "gilt", gilt = 7000, line = "Worn round the neck, never on the ears.", style = { accessory = "headphones", colour = rgb(200, 206, 216), accent = rgb(110, 220, 255) } },
	-- Auras
	{ id = "aura_champagnefizz", name = "Champagne Fizz", rarity = "Rare", robux = 149, always = true, line = "Bubbles of pale gold rising round you.", style = { particle = "sparkles", colours = { rgb(255, 232, 170), rgb(255, 250, 230) }, rate = 18 } },
	{ id = "aura_rosegoldglow", name = "Rose Gold Glow", rarity = "Rare", robux = 199, line = "A warm pink-gold light all round you.", style = { particle = "sparkles", colours = { rgb(240, 170, 160), rgb(255, 220, 200) }, rate = 16, mist = rgb(240, 170, 160) } },
	{ id = "aura_giltflame", name = "Gilded Flame", rarity = "Epic", robux = 249, line = "Gold fire licking round your feet.", style = { particle = "fire", colours = { rgb(255, 200, 80), rgb(255, 120, 40) }, rate = 14 } },
	{ id = "aura_midnightsilk", name = "Midnight Silk", rarity = "Epic", robux = 299, line = "Curtains of deep blue and violet light round you.", style = { aurora = { rgb(60, 90, 255), rgb(170, 90, 255) }, particle = "sparkles", colours = { rgb(120, 140, 255), rgb(200, 170, 255) }, rate = 10 } },
	{ id = "aura_diamonddust", name = "Diamond Dust", rarity = "Legendary", robux = 399, line = "Ice-white light and diamond dust, glittering as you move.", style = { aurora = { rgb(200, 240, 255), rgb(140, 200, 255) }, particle = "sparkles", colours = { rgb(255, 255, 255), rgb(170, 220, 255) }, rate = 22 } },
	{ id = "aura_borealis", name = "Aurora Borealis", rarity = "Mythic", robux = 599, line = "The northern lights, all round you: green into violet, swaying.", style = { aurora = { rgb(70, 255, 170), rgb(170, 80, 255) }, particle = "sparkles", colours = { rgb(120, 255, 200), rgb(200, 150, 255) }, rate = 14 } },
	{ id = "aura_emberglow", name = "Ember Glow", rarity = "Uncommon", source = "gilt", gilt = 4000, line = "A soft orange glow, like coals.", style = { particle = "sparkles", colours = { rgb(255, 140, 60), rgb(255, 200, 120) }, rate = 12 } },
	{ id = "aura_moonlight", name = "Moonlight", rarity = "Rare", source = "gilt", gilt = 9000, line = "Cool silver light round you, like the moon on water.", style = { aurora = { rgb(200, 214, 255), rgb(236, 240, 255) }, particle = "sparkles", colours = { rgb(220, 230, 255), rgb(255, 255, 255) }, rate = 10 } },
	-- (Build 121) Money, as an aura: notes circling you in green and gold.
	{ id = "aura_cashrain", name = "Cash Rain", rarity = "Legendary", robux = 399, always = true, line = "Hundred-dollar notes circling you in green and gold light.", style = { glyph = "💵", orbit = 6, aurora = { rgb(60, 200, 110), rgb(240, 200, 90) }, particle = "sparkles", colours = { rgb(110, 230, 140), rgb(255, 220, 120) }, rate = 12 } },
	{ id = "aura_goldbars", name = "Gold Bar Orbit", rarity = "Epic", source = "gilt", gilt = 30000, line = "Gold bars and money bags in orbit.", style = { glyph = "💰", orbit = 4, particle = "sparkles", colours = { rgb(255, 214, 90), rgb(255, 255, 220) }, rate = 10 } },
	-- Trails
	{ id = "trail_goldrush", name = "Gold Rush", rarity = "Legendary", robux = 399, line = "A wide streak of molten gold behind you.", style = { colour = rgb(255, 200, 70), colour2 = rgb(255, 248, 220), width = 1.6 } },
	{ id = "trail_diamond", name = "Diamond Streak", rarity = "Epic", robux = 299, line = "Ice-white and blue, glittering behind you.", style = { colour = rgb(230, 246, 255), colour2 = rgb(140, 200, 255), width = 1.3 } },
	{ id = "trail_borealis", name = "Borealis Ribbon", rarity = "Mythic", robux = 599, line = "Every colour of the northern lights, streaming behind you.", style = { rainbow = true, width = 1.8 } },
	-- (Build 121) Money trails.
	{ id = "trail_moneytrail", name = "Money Trail", rarity = "Epic", robux = 299, always = true, line = "Green and gold behind you, like a stack falling.", style = { colour = rgb(70, 200, 110), colour2 = rgb(255, 214, 90), width = 1.5 } },
	{ id = "trail_bands", name = "Hundred Bands", rarity = "Legendary", source = "gilt", gilt = 48000, line = "Deep green and crisp white: the colour of a fresh band.", style = { colour = rgb(30, 120, 70), colour2 = rgb(240, 250, 240), width = 1.7 } },
	-- (Build 111) The Christmas Calendar's own pieces (shared/Advent): never sold, only unwrapped.
	{ id = "trail_candycane", name = "Candy Cane Trail", rarity = "Limited", source = "advent", line = "Red and white, twisting behind you. A Christmas Calendar gift.", style = { colour = rgb(230, 40, 50), colour2 = rgb(255, 255, 255), width = 1.3 } },
	{ id = "aura_snowfall", name = "Snowfall", rarity = "Limited", source = "advent", line = "Soft snow falling all round you. A Christmas Calendar gift.", style = { particle = "sparkles", colours = { rgb(255, 255, 255), rgb(200, 230, 255) }, rate = 22, aurora = { rgb(220, 240, 255), rgb(180, 220, 255) } } },
	{ id = "look_tinselchain", name = "Tinsel Chain", rarity = "Limited", source = "advent", line = "Gold and green tinsel at your collar. A Christmas Calendar gift.", style = { accessory = "chain", colour = rgb(240, 200, 80), accent = rgb(40, 170, 80) } },
	{ id = "look_santacape", name = "Velvet Santa Cape", rarity = "Limited", source = "advent", line = "Red velvet trimmed in white. A Christmas Calendar gift.", style = { accessory = "cape", colour = rgb(190, 20, 30), accent = rgb(250, 250, 250) } },
	{ id = "aura_northernxmas", name = "Northern Christmas", rarity = "Limited", source = "advent", line = "Curtains of Christmas green and red round you. A Christmas Eve gift.", style = { aurora = { rgb(60, 220, 110), rgb(230, 40, 60) }, particle = "sparkles", colours = { rgb(140, 255, 170), rgb(255, 150, 150) }, rate = 14 } },
	{ id = "look_christmasstar", name = "The Christmas Star", rarity = "Limited", source = "advent", line = "A ring of golden stars over your head. The Christmas Day gift.", style = { accessory = "halo", colour = rgb(255, 220, 120), accent = rgb(255, 255, 255) } },
	-- (Build 121) The house tour's gift: had for finishing the tour, once (server/TourGift).
	{ id = "aura_tour_gilded", name = "Gilded Tour", rarity = "Epic", source = "tour", line = "A ring of gold light and drifting gilt. For finishing the house tour.", style = { aurora = { rgb(255, 210, 110), rgb(255, 244, 210) }, particle = "sparkles", colours = { rgb(255, 220, 130), rgb(255, 255, 255) }, rate = 14 } },
	-- (Build 119) The wealth ranks' own pieces: never sold, never given away. Each is had for good
	-- the moment a guest's Fortune first reaches its rank (Dressing.canWear reads the highest rank
	-- reached, so a Fortune that dips keeps them).
	{ id = "trail_rank_climber", name = "Bronze Ribbon", rarity = "Uncommon", source = "rank", rank = 2, line = "A ribbon of warm bronze behind you. For reaching Climber.", style = { colour = rgb(205, 140, 90), colour2 = rgb(255, 210, 170), width = 1.1 } },
	{ id = "aura_rank_affluent", name = "Silver Haze", rarity = "Rare", source = "rank", rank = 3, line = "A cool silver shimmer round you. For reaching Affluent.", style = { particle = "sparkles", colours = { rgb(214, 222, 232), rgb(255, 255, 255) }, rate = 10 } },
	{ id = "look_rank_wealthy", name = "Gold Rope Chain", rarity = "Rare", source = "rank", rank = 4, line = "A heavy gold rope at your collar. For reaching Wealthy.", style = { accessory = "chain", colour = rgb(240, 200, 90), accent = rgb(255, 240, 190) } },
	{ id = "trail_rank_magnate", name = "Emerald Wake", rarity = "Epic", source = "rank", rank = 5, line = "Deep emerald light streaming behind you. For reaching Magnate.", style = { colour = rgb(80, 220, 150), colour2 = rgb(200, 255, 225), width = 1.4 } },
	{ id = "aura_rank_tycoon", name = "Sapphire Curtain", rarity = "Epic", source = "rank", rank = 6, line = "Curtains of sapphire light round you. For reaching Tycoon.", style = { aurora = { rgb(60, 120, 255), rgb(140, 200, 255) }, particle = "sparkles", colours = { rgb(150, 200, 255), rgb(255, 255, 255) }, rate = 12 } },
	{ id = "look_rank_baron", name = "Baron's Velvet Stole", rarity = "Legendary", source = "rank", rank = 7, line = "Amethyst velvet across your shoulders. For reaching Baron.", style = { accessory = "stole", colour = rgb(120, 60, 190), accent = rgb(240, 200, 110) } },
	{ id = "trail_rank_mogul", name = "Ruby Comet", rarity = "Legendary", source = "rank", rank = 8, line = "A blazing ruby tail behind you. For reaching Mogul.", style = { colour = rgb(255, 60, 100), colour2 = rgb(255, 210, 120), width = 1.7 } },
	{ id = "look_rank_billionaire", name = "Platinum Wings", rarity = "Mythic", source = "rank", rank = 9, line = "Wings of platinum and ice-white light. For reaching Billionaire.", style = { accessory = "wings", colour = rgb(220, 236, 250), accent = rgb(255, 255, 255) } },
	-- (Build 122) The levels' pieces: every few levels a look, an aura or a trail, had for good the
	-- moment the level is reached (with that level's Gilt).
	{ id = "trail_level_5", name = "First Steps in Gold", rarity = "Uncommon", source = "level", level = 5, line = "A thin gold thread behind you. For reaching level 5.", style = { colour = rgb(240, 200, 90), colour2 = rgb(255, 240, 200), width = 0.9 } },
	{ id = "aura_level_10", name = "Champagne Fizz", rarity = "Rare", source = "level", level = 10, line = "Tiny bubbles of light rising round you. For reaching level 10.", style = { particle = "sparkles", colours = { rgb(255, 236, 190), rgb(255, 255, 255) }, rate = 9 } },
	{ id = "look_level_15", name = "Gold Studs", rarity = "Rare", source = "level", level = 15, line = "A pair of gold studs. For reaching level 15.", style = { accessory = "earrings", colour = rgb(240, 200, 90), accent = rgb(255, 240, 200) } },
	{ id = "trail_level_20", name = "Rose Gold Ribbon", rarity = "Epic", source = "level", level = 20, line = "Rose gold streaming behind you. For reaching level 20.", style = { colour = rgb(236, 160, 150), colour2 = rgb(255, 222, 210), width = 1.2 } },
	{ id = "look_level_25", name = "Gold Fitted Cap", rarity = "Epic", source = "level", level = 25, line = "A black cap with a gold crest. For reaching level 25.", style = { accessory = "cap", colour = rgb(24, 22, 26), accent = rgb(240, 200, 90) } },
	{ id = "aura_level_30", name = "Gilded Orbit", rarity = "Epic", source = "level", level = 30, line = "Money bags circling you. For reaching level 30.", style = { glyph = "💰", orbit = 5, particle = "sparkles", colours = { rgb(255, 214, 90), rgb(255, 245, 200) }, rate = 10 } },
	{ id = "look_level_40", name = "Gold Cuban Link", rarity = "Legendary", source = "level", level = 40, line = "A heavy gold Cuban chain. For reaching level 40.", style = { accessory = "fatchain", colour = rgb(240, 196, 80), accent = rgb(255, 236, 170) } },
	{ id = "trail_level_50", name = "Diamond Wake", rarity = "Legendary", source = "level", level = 50, line = "Ice-white light and diamond glints behind you. For reaching level 50.", style = { colour = rgb(210, 236, 255), colour2 = rgb(255, 255, 255), width = 1.6 } },
	{ id = "look_level_60", name = "Gold Glitter Sweatsuit", rarity = "Legendary", source = "level", level = 60, line = "Head-to-toe gold glitter. For reaching level 60.", style = { accessory = "sweatsuit", colour = rgb(226, 182, 70), accent = rgb(255, 240, 190) } },
	{ id = "aura_level_75", name = "Money Storm", rarity = "Mythic", source = "level", level = 75, line = "Notes and gold light whirling round you. For reaching level 75.", style = { glyph = "💸", orbit = 7, aurora = { rgb(60, 200, 110), rgb(255, 214, 90) }, particle = "sparkles", colours = { rgb(120, 240, 150), rgb(255, 230, 140) }, rate = 14 } },
	{ id = "look_level_90", name = "Iced Grillz", rarity = "Mythic", source = "level", level = 90, line = "A full set of diamonds. For reaching level 90.", style = { accessory = "grillz", colour = rgb(226, 240, 255), accent = rgb(140, 200, 255) } },
	{ id = "trail_level_100", name = "The Hundredth Comet", rarity = "Mythic", source = "level", level = 100, line = "A blazing gold comet behind you. For reaching level 100, the top.", style = { colour = rgb(255, 200, 60), colour2 = rgb(255, 120, 200), width = 2 } },
	-- (Build 139) The weeks' prizes (shared/WeeklyContent): each won with a full card in its week,
	-- never sold. A week comes round again after the last, and its prize with it.
	{ id = "aura_week_velvet", name = "Velvet Hour", rarity = "Epic", source = "weekly", week = "velvet", line = "Deep red light and gold sparks round you. Velvet Week's prize.", style = { aurora = { rgb(150, 20, 44), rgb(236, 190, 90) }, particle = "sparkles", colours = { rgb(255, 120, 140), rgb(255, 220, 150) }, rate = 10 } },
	{ id = "trail_week_pearl", name = "String of Pearls", rarity = "Epic", source = "weekly", week = "pearl", line = "Pearl-white light behind you, with a sheen of every colour. Pearl Week's prize.", style = { colour = rgb(246, 240, 230), colour2 = rgb(214, 232, 255), width = 1.3 } },
	{ id = "look_week_neon", name = "Neon Chain", rarity = "Epic", source = "weekly", week = "neon", line = "A chain lit pink and ice-blue. Neon Week's prize.", style = { accessory = "chain", colour = rgb(255, 60, 170), accent = rgb(70, 220, 255) } },
	{ id = "aura_week_goldrush", name = "Gold Rush", rarity = "Epic", source = "weekly", week = "goldrush", line = "Gold nuggets circling you. Gold Rush Week's prize.", style = { glyph = "⭐", orbit = 5, particle = "sparkles", colours = { rgb(255, 210, 80), rgb(255, 244, 200) }, rate = 8 } },
	{ id = "trail_week_midnight", name = "Midnight Comet", rarity = "Epic", source = "weekly", week = "midnight", line = "Silver-blue light streaming behind you. Midnight Week's prize.", style = { colour = rgb(170, 190, 240), colour2 = rgb(240, 244, 255), width = 1.4 } },
	{ id = "aura_week_garden", name = "Glasshouse", rarity = "Epic", source = "weekly", week = "garden", line = "Rose-pink petals of light drifting round you. Garden Week's prize.", style = { aurora = { rgb(240, 110, 150), rgb(130, 210, 150) }, particle = "sparkles", colours = { rgb(255, 170, 200), rgb(200, 255, 210) }, rate = 12 } },
	{ id = "look_week_diamond", name = "Diamond Studs", rarity = "Epic", source = "weekly", week = "diamond", line = "A pair of ice-white diamond studs. Diamond Week's prize.", style = { accessory = "earrings", colour = rgb(226, 240, 255), accent = rgb(140, 200, 255) } },
	{ id = "trail_week_carnival", name = "Carnival Ribbon", rarity = "Epic", source = "weekly", week = "carnival", line = "Green and gold ribbon twisting behind you. Carnival Week's prize.", style = { colour = rgb(120, 220, 120), colour2 = rgb(255, 214, 90), width = 1.3 } },
	-- (Build 143) The five new weeks' prizes.
	{ id = "aura_week_emerald", name = "Green Fire", rarity = "Epic", source = "weekly", week = "emerald", line = "Emerald light flickering round you. Emerald Week's prize.", style = { aurora = { rgb(20, 120, 70), rgb(140, 255, 190) }, particle = "sparkles", colours = { rgb(90, 230, 150), rgb(210, 255, 225) }, rate = 10 } },
	{ id = "look_week_masquerade", name = "Masquerade Shades", rarity = "Epic", source = "weekly", week = "masquerade", line = "Lilac lenses in a gold frame. Masquerade Week's prize.", style = { accessory = "shades", colour = rgb(190, 160, 255), accent = rgb(236, 190, 90) } },
	{ id = "trail_week_tea", name = "Afternoon Tea", rarity = "Epic", source = "weekly", week = "teaparty", line = "Rose and cream light behind you. Tea Party Week's prize.", style = { colour = rgb(255, 196, 206), colour2 = rgb(255, 246, 228), width = 1.2 } },
	{ id = "aura_week_starlight", name = "Fallen Stars", rarity = "Epic", source = "weekly", week = "starlight", line = "Little stars circling you. Starlight Week's prize.", style = { glyph = "🌟", orbit = 5, particle = "sparkles", colours = { rgb(255, 238, 160), rgb(255, 255, 240) }, rate = 9 } },
	{ id = "look_week_heist", name = "The Getaway Cap", rarity = "Epic", source = "weekly", week = "heist", line = "A black cap with a ruby-red band. Heist Week's prize.", style = { accessory = "cap", colour = rgb(26, 24, 28), accent = rgb(230, 40, 70) } },
	-- (Build 143) The House Regulars' ladder (shared/Regulars): never sold, only kept by coming back.
	{ id = "aura_regular_key", name = "The Brass Key", rarity = "Rare", source = "regulars", weeks = 4, line = "A brass key turning slowly round you. For four regular weeks.", style = { glyph = "🔑", orbit = 3, particle = "sparkles", colours = { rgb(214, 170, 90), rgb(255, 232, 170) }, rate = 6 } },
	{ id = "trail_regular_lamplighter", name = "Lamplighter", rarity = "Epic", source = "regulars", weeks = 8, line = "Warm lamplight left behind you. For eight regular weeks.", style = { colour = rgb(255, 196, 110), colour2 = rgb(255, 240, 200), width = 1.2 } },
	{ id = "look_regular_tophat", name = "The Regular's Top Hat", rarity = "Epic", source = "regulars", weeks = 13, line = "Black silk, a brass band. For a season of regular weeks.", style = { accessory = "tophat", colour = rgb(24, 22, 26), accent = rgb(214, 170, 90) } },
	{ id = "aura_regular_keeper", name = "Keeper of the Keys", rarity = "Legendary", source = "regulars", weeks = 26, line = "The house's keys circling you in gold. For half a year of regular weeks.", style = { glyph = "🔑", orbit = 6, aurora = { rgb(120, 80, 20), rgb(255, 214, 120) }, particle = "sparkles", colours = { rgb(255, 214, 120), rgb(255, 250, 230) }, rate = 10 } },
	{ id = "look_regular_cape", name = "Heart of the House", rarity = "Legendary", source = "regulars", weeks = 52, line = "Deep red velvet lined in gold. For a year of regular weeks.", style = { accessory = "cape", colour = rgb(120, 14, 30), accent = rgb(236, 190, 90) } },
	{ id = "look_rank_sovereign", name = "The Sovereign's Crown", rarity = "Mythic", source = "rank", rank = 10, line = "The crown of the wealthiest there is. For reaching Sovereign of the Maison.", style = { accessory = "crown", colour = rgb(255, 214, 90), accent = rgb(255, 60, 90) } },
} :: { any } do
	it.kind = if string.sub(it.id, 1, 5) == "look_" then "look" elseif string.sub(it.id, 1, 5) == "aura_" then "aura" else "trail"
	it.source = it.source or "boutique"
	table.insert(items, it)
end

-- The Suite's pieces (SuiteCatalog), every one for its own spot.
for _, item in require(script.Parent.SuiteCatalog) :: { any } do
	table.insert(items, item)
end

-- Season collections: a look, a nameplate and a trail for each season, sold only in it (each
-- season's felt from before Build 96 stays registered for whoever has it, and isn't sold).
for _, season in Seasons.List do
	local key = season.key
	table.insert(items, { id = "season_" .. season.id .. "_table", name = season.name .. " Felt", kind = "table", source = "season", season = season.id, line = "Only in " .. season.name .. ".", style = { felt = key:Lerp(rgb(12, 12, 14), 0.55), rim = GOLD } })
	-- (Build 96) The season's nameplate, in the felt's place (the felt is kept for its owners).
	table.insert(items, { id = "season_" .. season.id .. "_plate", name = season.name .. " Nameplate", kind = "nameplate", source = "season", season = season.id, line = "Only in " .. season.name .. ".", style = { frame = key, fill = key:Lerp(rgb(8, 8, 10), 0.85), line = key:Lerp(rgb(255, 255, 255), 0.6), sweep = { key, key:Lerp(rgb(255, 255, 255), 0.7), key }, shine = true } })
	table.insert(items, { id = "season_" .. season.id .. "_trail", name = season.name .. " Trail", rarity = "Limited", kind = "trail", source = "season", season = season.id, line = "Only in " .. season.name .. ".", style = { colour = key } })
	-- (Build 110) The season's outfit: a cape in its colours, drawn by the house (no upload needed).
	table.insert(items, { id = "season_" .. season.id .. "_look", name = season.name .. " Cape", rarity = "Limited", kind = "look", source = "season", season = season.id, line = "A cape in the colours of " .. season.name .. ". Only in its season.", style = { accessory = "cape", colour = key, accent = rgb(236, 210, 140) } })
end

Wardrobe.all = items
local byId: { [string]: Item } = {}
for _, item in items do
	byId[item.id] = item
end

-- The Ledger's pages carry their own editions (see Ledger); they register here as they're made.
function Wardrobe.register(item: Item)
	byId[item.id] = item
end

function Wardrobe.get(id: string): Item?
	return byId[id]
end

-- The Soirée Medal for a weekend: a dated nameplate frame, earned only, never sold.
function Wardrobe.soireeMedal(key: string): Item
	local id = "soiree:" .. key .. ":medal"
	local existing = byId[id]
	if existing then
		return existing
	end
	local item: Item = {
		id = id,
		name = "The Soirée Medal · " .. key,
		kind = "nameplate",
		line = "Top 1% at the Soirée of " .. key .. ". Never sold.",
		source = "ledger",
		style = { frame = Color3.fromRGB(236, 196, 98), fill = Color3.fromRGB(40, 12, 20), line = Color3.fromRGB(236, 216, 166) },
	}
	byId[id] = item
	return item
end

-- Whether the house can actually deliver an item: looks need clothing, chimes a sound and
-- gestures an animation uploaded and named in Config.
-- The cardholder look for the month containing `time` (UTC): the six take turns.
function Wardrobe.cardholderLook(time: number?): Item?
	local d = os.date("!*t", time or os.time())
	local index = ((d.year * 12 + d.month - 1) % 6) + 1
	return Wardrobe.get("look_card" .. index)
end

-- The month a cardholder look is claimed for ("2026-10").
function Wardrobe.cardMonth(time: number?): string
	return os.date("!%Y-%m", time or os.time()) :: string
end

-- (Build 127) Outfits are worn in layers, one piece per part of the body: a cap and a chain and
-- a cape at once. Which part a piece is worn on, from how the house draws it.
Wardrobe.Slots = { "head", "face", "ears", "neck", "body", "back" } :: { string }
Wardrobe.SlotNames = { head = "Head", face = "Face", ears = "Ears", neck = "Neck", body = "Body", back = "Back" } :: { [string]: string }
local SLOT_OF: { [string]: string } = {
	crown = "head", halo = "head", laurel = "head", tophat = "head", cap = "head",
	shades = "face", grillz = "face",
	earrings = "ears",
	chain = "neck", fatchain = "neck", headphones = "neck",
	sweatsuit = "body", jacket = "body", gown = "body", tails = "body",
	cape = "back", wings = "back", stole = "back",
}

-- How the house draws an outfit piece: its own accessory, or (an uploaded look with nothing
-- uploaded yet) its drawn stand-in. Nil: nothing to draw.
function Wardrobe.drawnOf(item: Item): string?
	if item.kind ~= "look" then
		return nil
	end
	local style = item.style :: any
	if type(style.accessory) == "string" then
		return style.accessory
	end
	if type(style.drawn) == "string" then
		local looks = (Config.data.Assets :: any).Looks
		local look = looks and looks[style.outfit]
		local uploaded = type(look) == "table" and ((look.shirt or 0) ~= 0 or (look.pants or 0) ~= 0 or (look.accessories or "") ~= "")
		if not uploaded then
			return style.drawn
		end
	end
	return nil
end

-- The part of the body an outfit piece is worn on ("body" for a whole look).
function Wardrobe.slotOf(item: Item): string
	local drawn = Wardrobe.drawnOf(item)
	return (drawn and SLOT_OF[drawn]) or "body"
end

function Wardrobe.deliverable(item: Item): boolean
	local assets = Config.data.Assets :: any
	if item.kind == "look" then
		if Wardrobe.drawnOf(item) ~= nil then
			return true -- (Build 110) drawn by the house: nothing to upload
		end
		local look = assets.Looks and assets.Looks[item.style.outfit]
		return type(look) == "table" and ((look.shirt or 0) ~= 0 or (look.pants or 0) ~= 0 or (look.accessories or "") ~= "")
	elseif item.kind == "chime" then
		local chimes = assets.Sounds and assets.Sounds.chimes
		local own = type(chimes) == "table" and (chimes[item.style.sound] or "") ~= ""
		-- Or the house's sound sheet, which carries every chime the Boutique sells.
		local sheet = (assets.SoundSheet or "") ~= "" and SoundSheet.cues["chime_" .. tostring(item.style.sound)] ~= nil
		return own or sheet
	elseif item.kind == "gesture" then
		if type(item.style.base) == "string" then
			-- (A money move: one of Roblox's own emotes, with the house's effect.)
			return ((assets.OwnerEmotes and assets.OwnerEmotes[item.style.base]) or "") ~= ""
		end
		return ((assets.Animations and assets.Animations[item.style.animation]) or "") ~= ""
	elseif item.kind == "suite" then
		return true -- kept for the Suite
	end
	return true
end

-- "Always in the house": the Boutique's permanent shelf, never out of stock.
function Wardrobe.alwaysPool(): { Item }
	local out = {}
	for _, item in items do
		if item.kind == "suite" then
			continue -- sold at the Suite's bell
		end
		if item.source == "boutique" and item.robux and item.always and not Wardrobe.retired(item) and Wardrobe.deliverable(item) then
			table.insert(out, item)
		end
	end
	return out
end

-- The Boutique's pool: everything sold for Robux in the rotation that can be delivered now.
function Wardrobe.boutiquePool(): { Item }
	local out = {}
	for _, item in items do
		if item.kind == "suite" then
			continue -- sold at the Suite's bell
		end
		if item.source == "boutique" and item.robux and not item.always and not Wardrobe.retired(item) and Wardrobe.deliverable(item) then
			table.insert(out, item)
		end
	end
	table.sort(out, function(a, b)
		return a.id < b.id
	end)
	return out
end

-- (Build 119) The wealth ranks' pieces, lowest rank first.
function Wardrobe.rankPieces(): { Item }
	local out = {}
	for _, item in items do
		if item.source == "rank" then
			table.insert(out, item)
		end
	end
	table.sort(out, function(a, b)
		return (a.rank or 0) < (b.rank or 0)
	end)
	return out
end

-- (Build 122) The piece level `n` unlocks, if any.
function Wardrobe.forLevel(n: number): Item?
	for _, item in items do
		if item.source == "level" and item.level == n then
			return item
		end
	end
	return nil
end

-- The piece wealth rank `n` unlocks, if any.
function Wardrobe.forRank(n: number): Item?
	for _, item in items do
		if item.source == "rank" and item.rank == n then
			return item
		end
	end
	return nil
end

function Wardrobe.giltPool(): { Item }
	local out = {}
	for _, item in items do
		if item.kind == "suite" then
			continue -- sold at the Suite's bell
		end
		if (item.source == "gilt" or item.source == "standing") and item.gilt and not Wardrobe.retired(item) and Wardrobe.deliverable(item) then
			table.insert(out, item)
		end
	end
	table.sort(out, function(a, b)
		return (a.gilt or 0) < (b.gilt or 0)
	end)
	return out
end

function Wardrobe.seasonPieces(seasonId: string): { Item }
	local out = {}
	for _, item in items do
		if item.source == "season" and item.season == seasonId and not Wardrobe.retired(item) then
			table.insert(out, item)
		end
	end
	return out
end

-- (Build 124) The kinds a guest dresses in today (the Boutique's own): the Wardrobe shows every
-- piece of these, the ones still to find with how each is had.
Wardrobe.Wearable = { "look", "aura", "trail" } :: { Kind }

local function thousands(n: number): string
	local text = tostring(math.floor(n))
	local out = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if out:sub(1, 1) == "," then out:sub(2) else out
end

-- (Build 124) How a piece is had, in a few words ("Reach level 10", "In the Boutique for 2,000
-- Gilt"...), for the Wardrobe's "Still to find". Never a promise of a date: a season's piece says
-- it's sold in its season, the rotation's that it comes and goes.
function Wardrobe.howToGet(item: Item): string
	local s = item.source
	if s == "level" then
		return "Reach level " .. tostring(item.level or 1)
	elseif s == "rank" then
		return "Reach the wealth rank that unlocks it"
	elseif s == "gilt" then
		return "In the Boutique for " .. thousands(item.gilt or 0) .. " Gilt"
	elseif s == "standing" then
		return "In the Boutique for " .. thousands(item.gilt or 0) .. " Gilt, as a " .. tostring(item.standing or "regular")
	elseif s == "boutique" then
		return if item.always then "In the Boutique" else "In the Boutique, when it's on the shelves"
	elseif s == "season" then
		return "In the Boutique during its season"
	elseif s == "blackCard" then
		return "While you hold the Black Card"
	elseif s == "goldKey" then
		return "With the Gold Key"
	elseif s == "ledger" then
		return "From the Ledger"
	elseif s == "island" then
		return "Found on Luxury Island"
	elseif s == "prestige" then
		return "A Prestige reward"
	elseif s == "trophy" then
		return "Won as a trophy"
	elseif s == "advent" then
		return "From the Evening Calendar"
	elseif s == "weekly" then
		return "Fill the week's card in its week (TODAY)"
	elseif s == "regulars" then
		return string.format("Be a regular for %d weeks (TODAY → Regulars)", tonumber(item.weeks) or 1)
	elseif s == "tour" then
		return "Take the House Tour"
	elseif s == "introduction" then
		return "In a new guest's welcome offer"
	end
	return "Somewhere in the house"
end

-- The order "Still to find" lists pieces in: what play brings first (levels, then Gilt), then the
-- Boutique's, then the rest; within each, nearest first.
local FIND_ORDER: { [string]: number } = { level = 1, gilt = 2, standing = 3, season = 4, boutique = 5 }
function Wardrobe.findOrder(a: Item, b: Item): boolean
	local ra, rb = FIND_ORDER[a.source] or 9, FIND_ORDER[b.source] or 9
	if ra ~= rb then
		return ra < rb
	end
	local va, vb = a.level or a.gilt or 0, b.level or b.gilt or 0
	if va ~= vb then
		return va < vb
	end
	return a.name < b.name
end

-- The tier product a Robux price maps to (the nearest tier at or above it).
function Wardrobe.tierFor(robux: number): number
	for _, t in Wardrobe.Tiers do
		if robux <= t then
			return t
		end
	end
	return Wardrobe.Tiers[#Wardrobe.Tiers]
end

return Wardrobe
