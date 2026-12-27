--!strict
-- The pets: plain animals at first, and grander creatures the rarer the cocoon. Only the ones that
-- should fly have wings. Five to a rarity: `share` is how often it's the one inside, out of a
-- hundred, and `worth` what it earns against a plain pet of its rarity.

local Config = require(script.Parent.Config)
local Palette = require(script.Parent.Palette)

local rgb = Color3.fromRGB

local Pets = {}

export type Look = {
	fur: Color3,
	belly: Color3,
	ears: string, -- cat, tuft, bunny, round, koala, flop, fin, none
	inner: Color3?,
	snout: string, -- cat, bill, beak, toucan, wolf, big, pig, koala, none
	muzzle: Color3?, -- its colour, if not the belly's
	tail: string, -- cat, puff, bush, fin, tuft, dragon, streamer, fan, squirrel, comet, curl, ringed, kitsune, fluke, none
	tails: number?, -- how many, for a kitsune
	marks: string, -- spots, rosettes, stripes, mask, patches, none
	mark: Color3?,
	horns: string?, -- antlers, small, crown, twin, unicorn, ram, lights, leaves, plume, spout
	mane: { Color3 }?,
	accent: Color3, -- fins, spines
	wings: { Color3 }?, -- two tones, for the ones that have them
	wing: string?, -- feather (unless said), bat, butterfly, flipper
	-- What the finer ones wear.
	iris: Color3?, -- lit eyes
	gem: Color3?, -- on the forehead, set in gold
	collar: Color3?, -- a gold collar, with a stone of this colour
	scarf: { Color3 }?,
	ruff: Color3?, -- thick fur on the chest and cheeks
	plates: Color3?, -- lit plates down the back
	bolts: Color3?, -- lit marks on the flanks
	claws: Color3?,
	nose: Color3?, -- lit
	wool: Color3?,
	shell: { Color3 }?,
	crest: { Color3 }?, -- a flowing mane down the neck
	top: string?, -- on the head: clover, flowers, pumpkin, sprig
	cloud: Color3?, -- little clouds under its feet
	sky: boolean?, -- stars all over it
	glow: boolean?,
	bright: boolean?, -- the mane itself is lit
	float: boolean?, -- it never touches the ground
}
export type Pet = { id: string, name: string, rarity: string, share: number, worth: number, look: Look }

local LIST: { Pet } = {
	-- Common
	{ id = "pup", name = "Biscuit Pup", rarity = "Common", share = 30, worth = 1, look = { fur = rgb(206, 154, 98), belly = rgb(244, 226, 196), ears = "flop", snout = "big", tail = "cat", marks = "none", accent = rgb(150, 104, 62) } },
	{ id = "bunny", name = "Clover Bunny", rarity = "Common", share = 26, worth = 1.2, look = { fur = rgb(190, 184, 176), belly = rgb(246, 243, 236), ears = "bunny", inner = rgb(224, 170, 160), snout = "cat", tail = "puff", marks = "none", accent = Palette.Lilac } },
	{ id = "tabby", name = "Alley Tabby", rarity = "Common", share = 20, worth = 1.5, look = { fur = rgb(236, 150, 74), belly = rgb(252, 234, 208), ears = "cat", inner = rgb(226, 160, 140), snout = "cat", tail = "cat", marks = "stripes", mark = rgb(190, 102, 42), accent = Palette.Orange } },
	{ id = "piglet", name = "Peachy Piglet", rarity = "Common", share = 14, worth = 1.9, look = { fur = rgb(248, 172, 164), belly = rgb(255, 222, 212), ears = "flop", snout = "pig", muzzle = rgb(240, 138, 138), tail = "curl", marks = "none", accent = rgb(240, 138, 138) } },
	{ id = "hamster", name = "Nugget Hamster", rarity = "Common", share = 10, worth = 2.3, look = { fur = rgb(232, 172, 98), belly = rgb(255, 246, 230), ears = "round", inner = rgb(246, 178, 164), snout = "cat", tail = "puff", marks = "mask", mark = rgb(255, 246, 230), accent = rgb(190, 126, 60) } },
	-- Uncommon
	{ id = "bear", name = "Honey Bear", rarity = "Uncommon", share = 34, worth = 1, look = { fur = rgb(140, 92, 56), belly = rgb(214, 172, 120), ears = "round", inner = rgb(196, 146, 100), snout = "big", tail = "puff", marks = "none", accent = Palette.Yellow } },
	{ id = "duck", name = "Puddle Duck", rarity = "Uncommon", share = 26, worth = 1.25, look = { fur = rgb(250, 208, 72), belly = rgb(255, 236, 160), ears = "none", snout = "bill", tail = "tuft", marks = "none", accent = Palette.Orange } },
	{ id = "fox", name = "Ember Fox", rarity = "Uncommon", share = 18, worth = 1.6, look = { fur = rgb(226, 98, 40), belly = rgb(250, 238, 220), ears = "cat", inner = Palette.Ink, snout = "cat", tail = "bush", marks = "mask", mark = rgb(250, 238, 220), accent = Palette.Red } },
	{ id = "penguin", name = "Pebble Penguin", rarity = "Uncommon", share = 13, worth = 2, look = { fur = rgb(56, 74, 112), belly = rgb(250, 252, 255), ears = "none", snout = "beak", tail = "tuft", marks = "mask", mark = rgb(250, 252, 255), accent = Palette.Orange, wings = { rgb(56, 74, 112), rgb(84, 106, 152) }, wing = "flipper", scarf = { rgb(226, 66, 58), rgb(255, 240, 226) } } },
	{ id = "raccoon", name = "Bandit Raccoon", rarity = "Uncommon", share = 9, worth = 2.5, look = { fur = rgb(140, 150, 168), belly = rgb(232, 236, 244), ears = "round", inner = rgb(232, 236, 244), snout = "cat", tail = "ringed", marks = "patches", mark = rgb(58, 62, 78), accent = rgb(58, 62, 78), iris = rgb(255, 206, 110) } },
	-- Rare
	{ id = "owl", name = "Frost Owl", rarity = "Rare", share = 36, worth = 1, look = { fur = rgb(92, 132, 186), belly = rgb(226, 236, 246), ears = "cat", inner = rgb(200, 220, 240), snout = "beak", tail = "fin", marks = "mask", mark = rgb(226, 236, 246), accent = rgb(150, 190, 232), wings = { rgb(66, 100, 150), rgb(206, 224, 242) } } },
	{ id = "axolotl", name = "Reef Axolotl", rarity = "Rare", share = 25, worth = 1.3, look = { fur = rgb(74, 178, 190), belly = rgb(206, 240, 238), ears = "fin", inner = rgb(240, 120, 84), snout = "none", tail = "fin", marks = "spots", mark = rgb(44, 136, 152), accent = rgb(240, 120, 84) } },
	{ id = "panda", name = "Bamboo Panda", rarity = "Rare", share = 17, worth = 1.7, look = { fur = rgb(246, 246, 244), belly = Palette.White, ears = "round", inner = Palette.Ink, snout = "big", tail = "puff", marks = "patches", mark = rgb(40, 42, 50), accent = rgb(40, 42, 50) } },
	{ id = "koala", name = "Misty Koala", rarity = "Rare", share = 13, worth = 2.1, look = { fur = rgb(146, 164, 196), belly = rgb(236, 242, 250), ears = "koala", inner = rgb(236, 242, 250), snout = "koala", tail = "none", marks = "none", accent = rgb(110, 176, 120), top = "sprig", ruff = rgb(236, 242, 250), iris = rgb(150, 210, 255) } },
	{ id = "redpanda", name = "Cinder Red Panda", rarity = "Rare", share = 9, worth = 2.7, look = { fur = rgb(206, 80, 40), belly = rgb(84, 46, 42), ears = "cat", inner = rgb(255, 240, 222), snout = "cat", muzzle = rgb(255, 240, 222), tail = "ringed", marks = "mask", mark = rgb(255, 240, 222), accent = rgb(255, 178, 96), iris = rgb(255, 190, 90), ruff = rgb(255, 240, 222), collar = rgb(255, 178, 96) } },
	-- Epic
	{ id = "panther", name = "Night Panther", rarity = "Epic", share = 46, worth = 1, look = { fur = rgb(56, 48, 84), belly = rgb(96, 82, 140), ears = "cat", inner = rgb(150, 110, 230), snout = "cat", tail = "cat", marks = "stripes", mark = rgb(150, 96, 246), accent = rgb(150, 96, 246), glow = true, iris = rgb(206, 160, 255), collar = rgb(186, 130, 255), claws = rgb(206, 190, 240) } },
	{ id = "stag", name = "Dusk Stag", rarity = "Epic", share = 28, worth = 1.5, look = { fur = rgb(112, 82, 150), belly = rgb(222, 212, 238), ears = "flop", inner = rgb(200, 180, 226), snout = "big", tail = "puff", marks = "spots", mark = rgb(196, 176, 232), horns = "antlers", accent = rgb(186, 140, 255), glow = true, iris = rgb(214, 180, 255), gem = rgb(196, 150, 255), ruff = rgb(222, 212, 238) } },
	{ id = "lynx", name = "Aurora Lynx", rarity = "Epic", share = 16, worth = 2, look = { fur = rgb(58, 84, 128), belly = rgb(212, 238, 240), ears = "tuft", inner = rgb(120, 240, 214), snout = "cat", tail = "puff", marks = "rosettes", mark = rgb(38, 58, 100), accent = rgb(110, 246, 210), glow = true, iris = rgb(130, 255, 220), bolts = rgb(110, 246, 210), ruff = rgb(212, 238, 240), gem = rgb(130, 250, 220), claws = rgb(190, 240, 236) } },
	{ id = "kitsune", name = "Moonfire Kitsune", rarity = "Epic", share = 10, worth = 2.7, look = { fur = rgb(242, 238, 252), belly = Palette.White, ears = "cat", inner = rgb(190, 130, 255), snout = "cat", tail = "kitsune", tails = 5, marks = "none", accent = rgb(180, 108, 255), glow = true, iris = rgb(196, 140, 255), gem = rgb(190, 130, 255), collar = rgb(190, 130, 255), ruff = Palette.White, claws = rgb(216, 200, 250) } },
	-- Legendary
	{ id = "griffin", name = "Golden Griffin", rarity = "Legendary", share = 48, worth = 1, look = { fur = rgb(206, 146, 52), belly = rgb(252, 236, 196), ears = "cat", inner = rgb(252, 236, 196), snout = "beak", tail = "tuft", marks = "mask", mark = rgb(252, 240, 214), accent = Palette.Gold, wings = { rgb(158, 102, 36), rgb(250, 206, 100) }, iris = rgb(255, 214, 110), gem = rgb(255, 238, 180), ruff = rgb(252, 236, 196), claws = Palette.Gold, collar = rgb(120, 190, 255) } },
	{ id = "lion", name = "Sun Lion", rarity = "Legendary", share = 27, worth = 1.6, look = { fur = rgb(240, 184, 82), belly = rgb(255, 236, 192), ears = "round", inner = rgb(200, 120, 50), snout = "big", tail = "tuft", marks = "none", horns = "crown", mane = { rgb(196, 92, 28), rgb(224, 122, 36) }, accent = Palette.Gold, glow = true, iris = rgb(255, 200, 90), collar = rgb(255, 120, 60), claws = rgb(255, 236, 192) } },
	{ id = "tiger", name = "Jade Tiger", rarity = "Legendary", share = 15, worth = 2.1, look = { fur = rgb(238, 246, 240), belly = Palette.White, ears = "round", inner = rgb(110, 214, 168), snout = "cat", tail = "cat", marks = "stripes", mark = rgb(16, 128, 92), accent = rgb(90, 240, 176), glow = true, iris = rgb(100, 255, 186), gem = rgb(80, 240, 170), collar = rgb(80, 240, 170), ruff = Palette.White, bolts = rgb(90, 240, 176), claws = Palette.Gold } },
	{ id = "pegasus", name = "Sunrise Pegasus", rarity = "Legendary", share = 10, worth = 2.8, look = { fur = rgb(255, 238, 220), belly = rgb(255, 250, 242), ears = "cat", inner = rgb(255, 190, 160), snout = "big", tail = "streamer", marks = "none", accent = rgb(255, 214, 120), wings = { rgb(255, 156, 118), rgb(255, 244, 224) }, crest = { rgb(255, 126, 96), rgb(255, 196, 110) }, glow = true, iris = rgb(255, 176, 100), gem = rgb(255, 160, 90), collar = rgb(255, 150, 110), claws = Palette.Gold, cloud = rgb(255, 246, 238), float = true } },
	-- Mythic
	{ id = "dragon", name = "Ember Dragon", rarity = "Mythic", share = 48, worth = 1, look = { fur = rgb(66, 48, 62), belly = rgb(168, 44, 42), ears = "none", snout = "big", tail = "dragon", marks = "none", horns = "twin", accent = rgb(255, 96, 44), wings = { rgb(40, 34, 44), rgb(186, 38, 36) }, wing = "bat", glow = true, iris = rgb(255, 150, 50), plates = rgb(255, 96, 44), claws = rgb(230, 214, 200), gem = rgb(255, 120, 50) } },
	{ id = "phoenix", name = "Dawn Phoenix", rarity = "Mythic", share = 27, worth = 1.7, look = { fur = rgb(206, 58, 34), belly = rgb(255, 190, 92), ears = "none", snout = "beak", tail = "streamer", marks = "mask", mark = rgb(255, 176, 74), accent = rgb(255, 208, 96), wings = { rgb(178, 38, 30), rgb(255, 156, 52) }, glow = true, iris = rgb(255, 226, 130), crest = { rgb(255, 150, 50), rgb(255, 214, 110) }, bright = true, gem = rgb(255, 232, 160), ruff = rgb(255, 176, 74), claws = Palette.Gold } },
	{ id = "glacier", name = "Glacier Dragon", rarity = "Mythic", share = 15, worth = 2.3, look = { fur = rgb(48, 104, 178), belly = rgb(210, 240, 255), ears = "fin", inner = rgb(130, 226, 255), snout = "big", tail = "dragon", marks = "none", horns = "twin", accent = rgb(130, 230, 255), wings = { rgb(30, 62, 130), rgb(112, 200, 246) }, wing = "bat", glow = true, iris = rgb(150, 240, 255), plates = rgb(150, 236, 255), claws = rgb(226, 246, 255), gem = rgb(150, 236, 255), collar = rgb(150, 236, 255) } },
	{ id = "qilin", name = "Emerald Qilin", rarity = "Mythic", share = 10, worth = 3, look = { fur = rgb(18, 116, 96), belly = rgb(250, 224, 150), ears = "flop", snout = "big", tail = "streamer", marks = "none", horns = "antlers", accent = rgb(255, 206, 96), crest = { rgb(255, 146, 56), rgb(255, 222, 120) }, bright = true, glow = true, iris = rgb(255, 214, 110), plates = rgb(255, 214, 120), gem = rgb(120, 255, 200), ruff = rgb(250, 224, 150), claws = Palette.Gold, cloud = rgb(255, 214, 140), float = true } },
	-- Celestial
	{ id = "unicorn", name = "Moonlit Unicorn", rarity = "Celestial", share = 50, worth = 1, look = { fur = rgb(232, 236, 250), belly = Palette.White, ears = "cat", inner = rgb(176, 190, 236), snout = "big", tail = "streamer", marks = "none", horns = "unicorn", accent = rgb(150, 178, 255), wings = { rgb(206, 216, 246), rgb(250, 252, 255) }, glow = true, iris = rgb(120, 170, 255), crest = { rgb(132, 158, 240), rgb(196, 212, 255) }, gem = rgb(150, 190, 255), collar = rgb(150, 190, 255), claws = Palette.Gold, float = true } },
	{ id = "eclipse", name = "Eclipse Wolf", rarity = "Celestial", share = 26, worth = 1.8, look = { fur = rgb(46, 52, 96), belly = rgb(120, 126, 180), ears = "cat", inner = rgb(255, 226, 150), snout = "wolf", tail = "comet", marks = "none", accent = rgb(255, 222, 140), mane = { rgb(255, 214, 120), rgb(255, 244, 214) }, bright = true, glow = true, iris = rgb(255, 226, 150), plates = rgb(255, 222, 140), gem = rgb(255, 250, 230), claws = rgb(255, 236, 190), float = true } },
	{ id = "whale", name = "Stardust Whale", rarity = "Celestial", share = 15, worth = 2.5, look = { fur = rgb(44, 60, 150), belly = rgb(204, 220, 255), ears = "none", snout = "none", tail = "fluke", marks = "none", horns = "spout", accent = rgb(140, 214, 255), wings = { rgb(36, 48, 126), rgb(96, 140, 236) }, wing = "flipper", glow = true, iris = rgb(150, 224, 255), gem = rgb(150, 224, 255), cloud = rgb(222, 232, 255), sky = true, float = true } },
	{ id = "nova", name = "Nova Kitsune", rarity = "Celestial", share = 9, worth = 3.4, look = { fur = rgb(40, 28, 84), belly = rgb(122, 92, 200), ears = "cat", inner = rgb(255, 130, 220), snout = "cat", tail = "kitsune", tails = 9, marks = "none", accent = rgb(255, 122, 216), glow = true, iris = rgb(255, 150, 226), gem = rgb(255, 150, 226), collar = rgb(255, 150, 226), ruff = rgb(122, 92, 200), bolts = rgb(255, 122, 216), claws = rgb(255, 210, 244), sky = true, float = true } },
	-- Secret
	{ id = "raven", name = "Masked Raven", rarity = "Secret", share = 65, worth = 1, look = { fur = rgb(30, 26, 44), belly = rgb(70, 58, 104), ears = "none", snout = "beak", tail = "fin", marks = "none", accent = rgb(188, 132, 255), wings = { rgb(24, 20, 36), rgb(86, 66, 140) }, glow = true, iris = rgb(206, 160, 255), gem = rgb(188, 132, 255), float = true } },
	{ id = "kraken", name = "Inkwell Kraken", rarity = "Secret", share = 35, worth = 1.8, look = { fur = rgb(44, 34, 74), belly = rgb(104, 80, 164), ears = "none", snout = "none", tail = "none", marks = "spots", mark = rgb(188, 132, 255), accent = rgb(188, 132, 255), glow = true, iris = rgb(216, 176, 255), float = true } },
	-- Ethereal
	{ id = "manta", name = "Ghostlight Manta", rarity = "Ethereal", share = 65, worth = 1, look = { fur = rgb(150, 224, 228), belly = rgb(236, 255, 252), ears = "none", snout = "none", tail = "streamer", marks = "none", accent = rgb(150, 250, 240), wings = { rgb(98, 186, 204), rgb(206, 250, 248) }, wing = "flipper", glow = true, iris = rgb(170, 255, 246), float = true } },
	{ id = "jelly", name = "Veil Jellyfish", rarity = "Ethereal", share = 35, worth = 1.8, look = { fur = rgb(176, 226, 240), belly = rgb(240, 252, 255), ears = "none", snout = "none", tail = "streamer", marks = "none", accent = rgb(170, 246, 255), glow = true, iris = rgb(180, 250, 255), float = true } },
	-- Blessed
	{ id = "lamb", name = "Halo Lamb", rarity = "Blessed", share = 65, worth = 1, look = { fur = rgb(255, 250, 240), belly = Palette.White, ears = "flop", inner = rgb(255, 214, 196), snout = "big", tail = "puff", marks = "none", accent = Palette.Gold, wool = rgb(255, 252, 246), wings = { rgb(250, 226, 160), rgb(255, 254, 248) }, glow = true, iris = rgb(255, 224, 140), collar = rgb(255, 224, 140), float = true } },
	{ id = "swan", name = "First Light Swan", rarity = "Blessed", share = 35, worth = 1.8, look = { fur = rgb(255, 254, 250), belly = Palette.White, ears = "none", snout = "bill", tail = "tuft", marks = "none", accent = Palette.Gold, wings = { rgb(255, 236, 184), rgb(255, 255, 255) }, horns = "crown", glow = true, iris = rgb(255, 230, 150), gem = rgb(255, 240, 190), float = true } },

	-- Vespera's: from her cocoon only, for beating her (Config.Vespera).
	{ id = "duskmoth", name = "Dusk Moth", rarity = "Dusk", share = 62, worth = 1, look = { fur = rgb(92, 78, 128), belly = rgb(206, 196, 226), ears = "none", snout = "none", tail = "none", marks = "none", horns = "feelers", accent = rgb(214, 176, 106), wings = { rgb(70, 58, 104), rgb(150, 132, 190) }, wing = "butterfly", ruff = rgb(206, 196, 226), iris = rgb(230, 200, 140), float = true } },
	{ id = "lunamoth", name = "Luna Moth", rarity = "Dusk", share = 30, worth = 1.6, look = { fur = rgb(122, 196, 186), belly = rgb(236, 248, 240), ears = "none", snout = "none", tail = "none", marks = "none", horns = "feelers", accent = rgb(110, 226, 214), wings = { rgb(74, 158, 156), rgb(176, 236, 216) }, wing = "butterfly", ruff = rgb(236, 248, 240), iris = rgb(150, 250, 236), gem = rgb(170, 250, 236), glow = true, float = true } },
	{ id = "monarch", name = "Monarch Butterfly", rarity = "Dusk", share = 8, worth = 6, look = { fur = rgb(52, 34, 92), belly = rgb(150, 108, 220), ears = "none", snout = "none", tail = "streamer", marks = "none", horns = "feelers", accent = rgb(74, 214, 224), wings = { rgb(146, 66, 206), rgb(64, 194, 216) }, wing = "butterfly", ruff = rgb(176, 140, 240), iris = rgb(120, 240, 244), gem = rgb(236, 204, 116), collar = rgb(74, 214, 224), glow = true, bright = true, float = true } },

	-- One to a season, from that season's cocoon only (Shared/SeasonList).
	{ id = "peacock", name = "Midnight Peacock", rarity = "Gala", share = 100, worth = 1, look = { fur = rgb(44, 62, 134), belly = rgb(84, 126, 206), ears = "none", snout = "beak", tail = "fan", marks = "mask", mark = rgb(222, 230, 250), horns = "plume", accent = Palette.Gold, wings = { rgb(34, 48, 108), rgb(92, 132, 214) }, iris = rgb(255, 224, 140), collar = rgb(255, 224, 140), claws = Palette.Gold } },
	{ id = "leopard", name = "Snow Leopard", rarity = "Glacier", share = 100, worth = 1, look = { fur = rgb(222, 232, 244), belly = Palette.White, ears = "round", inner = rgb(150, 190, 226), snout = "cat", tail = "bush", marks = "rosettes", mark = rgb(84, 118, 164), accent = rgb(150, 220, 255), iris = rgb(110, 214, 255), ruff = Palette.White, plates = rgb(170, 232, 255), claws = rgb(150, 210, 244) } },
	{ id = "lovebird", name = "Rosy Lovebird", rarity = "Sweetheart", share = 100, worth = 1, look = { fur = rgb(206, 76, 106), belly = rgb(252, 222, 220), ears = "none", snout = "beak", tail = "tuft", marks = "mask", mark = rgb(250, 206, 206), accent = rgb(255, 170, 180), mane = nil, wings = { rgb(162, 46, 80), rgb(244, 164, 176) }, horns = "plume", collar = rgb(255, 130, 150), ruff = rgb(252, 222, 220) } },
	{ id = "hare", name = "Lucky Hare", rarity = "Clover", share = 100, worth = 1, look = { fur = rgb(88, 154, 84), belly = rgb(238, 246, 214), ears = "bunny", inner = rgb(196, 226, 150), snout = "cat", tail = "puff", marks = "none", accent = Palette.Gold, top = "clover", collar = rgb(150, 236, 120), ruff = rgb(238, 246, 214), iris = rgb(200, 240, 110) } },
	{ id = "fawn", name = "Blossom Fawn", rarity = "Blossom", share = 100, worth = 1, look = { fur = rgb(208, 158, 120), belly = rgb(252, 240, 226), ears = "flop", inner = rgb(240, 200, 196), snout = "big", tail = "puff", marks = "spots", mark = rgb(252, 240, 226), horns = "antlers", accent = rgb(244, 178, 196), top = "flowers", scarf = { rgb(238, 166, 186), rgb(250, 214, 220) }, ruff = rgb(252, 240, 226) } },
	{ id = "ram", name = "Thunder Ram", rarity = "Storm", share = 100, worth = 1, look = { fur = rgb(70, 78, 108), belly = rgb(150, 160, 192), ears = "flop", snout = "big", tail = "puff", marks = "none", horns = "ram", accent = rgb(255, 226, 96), wool = rgb(112, 122, 158), bolts = rgb(255, 230, 100), iris = rgb(255, 232, 110), gem = rgb(255, 236, 130) } },
	{ id = "turtle", name = "Coral Turtle", rarity = "Tidal", share = 100, worth = 1, look = { fur = rgb(94, 186, 162), belly = rgb(236, 240, 208), ears = "none", snout = "none", tail = "none", marks = "spots", mark = rgb(58, 146, 134), accent = rgb(244, 128, 100), shell = { rgb(30, 98, 122), rgb(66, 156, 168) }, iris = rgb(160, 250, 230), collar = rgb(255, 150, 120) } },
	{ id = "toucan", name = "Sunny Toucan", rarity = "Solar", share = 100, worth = 1, look = { fur = rgb(44, 42, 54), belly = rgb(255, 222, 120), ears = "none", snout = "toucan", tail = "fin", marks = "mask", mark = rgb(255, 238, 190), accent = rgb(240, 134, 44), wings = { rgb(38, 36, 48), rgb(74, 82, 122) }, horns = "plume", iris = rgb(110, 200, 255) } },
	{ id = "wolf", name = "Comet Wolf", rarity = "Meteor", share = 100, worth = 1, look = { fur = rgb(50, 62, 116), belly = rgb(168, 186, 232), ears = "cat", inner = rgb(140, 180, 250), snout = "wolf", tail = "comet", marks = "none", accent = rgb(150, 216, 255), iris = rgb(150, 224, 255), ruff = rgb(168, 186, 232), bolts = rgb(150, 216, 255), gem = rgb(190, 234, 255), claws = rgb(200, 216, 250) } },
	{ id = "squirrel", name = "Acorn Squirrel", rarity = "Harvest", share = 100, worth = 1, look = { fur = rgb(172, 94, 44), belly = rgb(250, 230, 200), ears = "cat", inner = rgb(232, 176, 130), snout = "cat", tail = "squirrel", marks = "none", accent = rgb(238, 182, 96), top = "acorn", ruff = rgb(250, 230, 200), scarf = { rgb(168, 60, 40), rgb(226, 170, 80) } } },
	{ id = "bat", name = "Pumpkin Bat", rarity = "Haunted", share = 100, worth = 1, look = { fur = rgb(66, 50, 88), belly = rgb(112, 88, 142), ears = "cat", inner = rgb(232, 124, 40), snout = "cat", tail = "none", marks = "none", accent = rgb(255, 140, 44), wings = { rgb(48, 36, 66), rgb(222, 112, 34) }, wing = "bat", iris = rgb(255, 160, 60), top = "pumpkin", claws = rgb(240, 220, 200), ruff = rgb(112, 88, 142) } },
	{ id = "moose", name = "Maple Moose", rarity = "Amber", share = 100, worth = 1, look = { fur = rgb(116, 72, 46), belly = rgb(214, 176, 136), ears = "flop", snout = "big", tail = "puff", marks = "none", horns = "leaves", accent = rgb(230, 110, 40), scarf = { rgb(226, 160, 60), rgb(178, 66, 34) }, ruff = rgb(150, 100, 66) } },
	{ id = "reindeer", name = "Lantern Reindeer", rarity = "Frostlight", share = 100, worth = 1, look = { fur = rgb(142, 100, 74), belly = rgb(246, 240, 232), ears = "flop", inner = rgb(226, 196, 176), snout = "big", tail = "puff", marks = "spots", mark = rgb(246, 240, 232), horns = "lights", accent = rgb(255, 214, 130), nose = rgb(255, 70, 60), scarf = { rgb(38, 112, 98), rgb(236, 232, 220) }, ruff = rgb(246, 240, 232) } },
}

Pets.list = LIST
Pets.byId = {} :: { [string]: Pet }
Pets.byRarity = {} :: { [string]: { Pet } }
for _, pet in LIST do
	Pets.byId[pet.id] = pet
	Pets.byRarity[pet.rarity] = Pets.byRarity[pet.rarity] or {}
	table.insert(Pets.byRarity[pet.rarity], pet)
end

-- Which pet is inside a cocoon, from a number from 0 to 1.
function Pets.inside(rarity: string, roll: number): Pet
	local list = Pets.byRarity[rarity] or Pets.byRarity.Common
	local total = 0
	for _, pet in list do
		total += pet.share
	end
	local at = roll * total
	for _, pet in list do
		at -= pet.share
		if at < 0 then
			return pet
		end
	end
	return list[#list]
end

-- Money a second.
function Pets.income(id: string): number
	local pet = Pets.byId[id]
	return if pet then Config.Rarities[pet.rarity].income * pet.worth else 0
end

-- The finish a pet hatches in, from a number from 0 to 1: nearly always none. `luck`: times as
-- likely (an event can double it).
function Pets.finish(roll: number, luck: number?): string?
	local at = roll * 100
	for _, name in { "Starlit", "Gold" } do
		at -= Config.Finishes[name].chance * (luck or 1)
		if at < 0 then
			return name
		end
	end
	return nil
end

-- "Ember Fox", "Golden Ember Fox".
function Pets.title(id: string, finish: string?): string
	local pet = Pets.byId[id]
	local f = if finish then Config.Finishes[finish] else nil
	local name = if pet then pet.name else "Pet"
	-- (Never "Golden Golden Griffin".)
	return if f then f.name .. " " .. (string.gsub(name, "^Golden ", "")) else name
end

-- "Legendary", for a season's own pets "Limited", for Vespera's "Event".
function Pets.tier(rarity: string): string
	local r = Config.Rarities[rarity]
	return if r and r.season then "Limited" elseif r and r.event then "Event" else rarity
end

-- Secret, Ethereal and Blessed: the ones over Celestial, that most days nobody sees.
function Pets.finest(rarity: string?): boolean
	local r = Config.Rarities[rarity or ""]
	return r ~= nil and not r.season and not r.event and r.order >= Config.Rarities.Secret.order
end

-- One in how many cocoons is of this rarity.
function Pets.cocoonIn(rarity: string): number
	local all = 0
	for _, r in Config.Rarities do
		all += r.chance
	end
	return all / math.max(1e-9, Config.Rarities[rarity].chance)
end

-- One in how many cocoons that turn up in the arena has this inside, in this finish. (A season's
-- own cocoon isn't in that draw: nil.)
function Pets.oneIn(id: string, finish: string?): number?
	local pet = Pets.byId[id]
	local r = if pet then Config.Rarities[pet.rarity] else nil
	if not pet or not r or r.chance <= 0 then
		return nil
	end
	local total, all = 0, 0
	for _, other in Pets.byRarity[pet.rarity] do
		total += other.share
	end
	for _, other in Config.Rarities do
		all += other.chance
	end
	local f = if finish then Config.Finishes[finish] else nil
	return 1 / (r.chance / all * pet.share / total * (if f then f.chance / 100 else 1))
end

-- How much of a fuss is made of it, 0 to 4 (Config.Rarities): a finish counts for something too.
function Pets.show(id: string, finish: string?): number
	local pet = Pets.byId[id]
	local base = if pet then Config.Rarities[pet.rarity].show else 0
	return math.max(base, if finish == "Starlit" then 3 elseif finish == "Gold" then 1 else 0)
end

return Pets
