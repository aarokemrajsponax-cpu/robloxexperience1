--!strict
-- The pets: plain animals at first, and grander creatures the rarer the cocoon. Only the ones that
-- should fly have wings. Five to a rarity: `share` is how often it's the one inside, out of a
-- hundred, and `worth` what it earns against a plain pet of its rarity.

local Config = require(script.Parent.Config)
local Luck = require(script.Parent.Luck)
local Palette = require(script.Parent.Palette)

local rgb = Color3.fromRGB

local Pets = {}

-- What it's coloured, and what's on its face. Its body goes by its id: every pet has one of its own
-- (Models/PetBody, and Models/PetFinest for the three finest kinds).
export type Look = {
	fur: Color3,
	belly: Color3,
	accent: Color3, -- what's lit on it, and the odd fin or feather
	ears: string, -- cat, point, tuft, lop, hare, round, flop, pig, koala, deer, horse, lamb, bat, feather, frill, fin, none
	inner: Color3?,
	snout: string, -- cat, big, fox, wolf, deer, horse, moose, dragon, pig, koala, bill, beak, hook, swan, toucan, lamb, smile, mask (its own), none
	muzzle: Color3?, -- its colour, if not the belly's
	marks: string?, -- spots, rosettes, stripes, mask, patches, patch
	mark: Color3?,
	horns: string?, -- antlers, swept, lights, leaves, crown, twin, ice, unicorn, ram, feelers, combs, spout, plume, flames
	mane: { Color3 }?,
	crest: { Color3 }?, -- a long mane and tail
	wings: { Color3 }?, -- two tones, for the ones that have them
	sock: Color3?, -- its legs, if they're not the fur's colour
	hoof: Color3?,
	claws: Color3?,
	iris: Color3?, -- lit eyes
	gem: Color3?, -- on the forehead, set in gold
	collar: Color3?, -- a gold collar, with a stone of this colour
	band: Color3?, -- a plain one
	scarf: { Color3 }?,
	ruff: Color3?, -- thick fur on the chest and cheeks
	plates: Color3?, -- lit plates down the back
	bolts: Color3?, -- lit marks on the flanks
	nose: Color3?, -- lit
	wool: Color3?,
	shell: { Color3 }?,
	top: string?, -- on the head: flowers, pumpkin, sprig
	tuft: boolean?, -- a tuft of hair over the brow
	cloud: Color3?, -- little clouds under its feet
	sky: boolean?, -- stars all over it
	blush: boolean?, -- (not, if false)
	float: boolean?, -- it never touches the ground
	size: number?, -- times as big
}
export type Pet = { id: string, name: string, rarity: string, share: number, worth: number, look: Look }

local LIST: { Pet } = {
	-- Common
	{ id = "pup", name = "Biscuit Pup", rarity = "Common", share = 30, worth = 1, look = { fur = rgb(206, 154, 98), belly = rgb(250, 236, 212), ears = "flop", snout = "big", marks = "patch", mark = rgb(150, 100, 58), accent = rgb(150, 104, 62), band = rgb(206, 72, 62) } },
	{ id = "bunny", name = "Clover Bunny", rarity = "Common", share = 26, worth = 1.2, look = { fur = rgb(196, 186, 176), belly = rgb(250, 247, 240), ears = "lop", inner = rgb(232, 176, 168), snout = "cat", accent = rgb(232, 176, 168) } },
	{ id = "tabby", name = "Alley Tabby", rarity = "Common", share = 20, worth = 1.5, look = { fur = rgb(236, 150, 74), belly = rgb(252, 234, 208), ears = "cat", inner = rgb(226, 160, 140), snout = "cat", marks = "stripes", mark = rgb(190, 102, 42), accent = Palette.Orange } },
	{ id = "piglet", name = "Peachy Piglet", rarity = "Common", share = 14, worth = 1.9, look = { fur = rgb(248, 172, 164), belly = rgb(255, 222, 212), ears = "pig", inner = rgb(240, 138, 138), snout = "pig", muzzle = rgb(240, 138, 138), sock = rgb(238, 150, 146), accent = rgb(240, 138, 138), tuft = true } },
	{ id = "hamster", name = "Nugget Hamster", rarity = "Common", share = 10, worth = 2.3, look = { fur = rgb(232, 172, 98), belly = rgb(255, 246, 230), ears = "round", inner = rgb(246, 178, 164), snout = "cat", accent = rgb(190, 126, 60), sock = rgb(244, 172, 160) } },
	-- Uncommon
	{ id = "bear", name = "Honey Bear", rarity = "Uncommon", share = 34, worth = 1, look = { fur = rgb(140, 92, 56), belly = rgb(214, 172, 120), ears = "round", inner = rgb(196, 146, 100), snout = "big", accent = Palette.Yellow } },
	{ id = "duck", name = "Puddle Duck", rarity = "Uncommon", share = 26, worth = 1.25, look = { fur = rgb(250, 208, 72), belly = rgb(255, 240, 176), ears = "none", snout = "bill", accent = Palette.Orange, wings = { rgb(240, 184, 48), rgb(255, 226, 120) } } },
	{ id = "fox", name = "Ember Fox", rarity = "Uncommon", share = 18, worth = 1.6, look = { fur = rgb(226, 98, 40), belly = rgb(250, 238, 220), ears = "point", inner = Palette.Ink, snout = "fox", marks = "mask", mark = rgb(250, 238, 220), accent = Palette.Red, sock = rgb(54, 40, 44), ruff = rgb(250, 238, 220) } },
	{ id = "penguin", name = "Pebble Penguin", rarity = "Uncommon", share = 13, worth = 2, look = { fur = rgb(56, 74, 112), belly = rgb(250, 252, 255), ears = "none", snout = "beak", marks = "mask", mark = rgb(250, 252, 255), accent = Palette.Orange, scarf = { rgb(226, 66, 58), rgb(255, 240, 226) } } },
	{ id = "raccoon", name = "Bandit Raccoon", rarity = "Uncommon", share = 9, worth = 2.5, look = { fur = rgb(140, 150, 168), belly = rgb(232, 236, 244), ears = "round", inner = rgb(232, 236, 244), snout = "cat", marks = "patches", mark = rgb(58, 62, 78), accent = rgb(58, 62, 78), iris = rgb(255, 206, 110), sock = rgb(84, 90, 108) } },
	-- Rare
	{ id = "owl", name = "Frost Owl", rarity = "Rare", share = 36, worth = 1, look = { fur = rgb(92, 132, 186), belly = rgb(232, 240, 248), ears = "feather", inner = rgb(200, 222, 244), snout = "beak", marks = "mask", mark = rgb(232, 240, 248), accent = rgb(150, 190, 232), wings = { rgb(66, 100, 150), rgb(176, 204, 234) } } },
	{ id = "axolotl", name = "Reef Axolotl", rarity = "Rare", share = 25, worth = 1.3, look = { fur = rgb(74, 178, 190), belly = rgb(206, 240, 238), ears = "frill", inner = rgb(240, 120, 84), snout = "smile", mark = rgb(44, 136, 152), accent = rgb(240, 120, 84) } },
	{ id = "panda", name = "Bamboo Panda", rarity = "Rare", share = 17, worth = 1.7, look = { fur = rgb(246, 246, 244), belly = Palette.White, ears = "round", inner = Palette.Ink, snout = "big", marks = "patches", mark = rgb(40, 42, 50), accent = rgb(40, 42, 50), sock = rgb(40, 42, 50) } },
	{ id = "koala", name = "Misty Koala", rarity = "Rare", share = 13, worth = 2.1, look = { fur = rgb(146, 164, 196), belly = rgb(236, 242, 250), ears = "koala", inner = rgb(236, 242, 250), snout = "koala", accent = rgb(110, 176, 120), top = "sprig", ruff = rgb(236, 242, 250), iris = rgb(150, 210, 255) } },
	{ id = "redpanda", name = "Cinder Red Panda", rarity = "Rare", share = 9, worth = 2.7, look = { fur = rgb(206, 80, 40), belly = rgb(84, 46, 42), ears = "cat", inner = rgb(255, 240, 222), snout = "cat", muzzle = rgb(255, 240, 222), marks = "mask", mark = rgb(255, 240, 222), accent = rgb(255, 178, 96), iris = rgb(255, 190, 90), ruff = rgb(255, 240, 222), collar = rgb(255, 178, 96), sock = rgb(84, 46, 42) } },
	-- Epic
	{ id = "panther", name = "Night Panther", rarity = "Epic", share = 46, worth = 1, look = { fur = rgb(56, 48, 84), belly = rgb(96, 82, 140), ears = "cat", inner = rgb(150, 110, 230), snout = "cat", marks = "stripes", mark = rgb(150, 96, 246), accent = rgb(168, 110, 255), iris = rgb(206, 160, 255), collar = rgb(186, 130, 255), claws = rgb(206, 190, 240) } },
	{ id = "stag", name = "Dusk Stag", rarity = "Epic", share = 28, worth = 1.5, look = { fur = rgb(112, 82, 150), belly = rgb(222, 212, 238), ears = "deer", inner = rgb(200, 180, 226), snout = "deer", marks = "spots", mark = rgb(196, 176, 232), horns = "antlers", accent = rgb(186, 140, 255), iris = rgb(214, 180, 255), gem = rgb(196, 150, 255), ruff = rgb(222, 212, 238), sock = rgb(78, 56, 110) } },
	{ id = "lynx", name = "Aurora Lynx", rarity = "Epic", share = 16, worth = 2, look = { fur = rgb(58, 84, 128), belly = rgb(212, 238, 240), ears = "tuft", inner = rgb(120, 240, 214), snout = "cat", mark = rgb(38, 58, 100), accent = rgb(110, 246, 210), iris = rgb(130, 255, 220), ruff = rgb(212, 238, 240), gem = rgb(130, 250, 220), claws = rgb(190, 240, 236) } },
	{ id = "kitsune", name = "Moonfire Kitsune", rarity = "Epic", share = 10, worth = 2.7, look = { fur = rgb(242, 238, 252), belly = Palette.White, ears = "point", inner = rgb(190, 130, 255), snout = "fox", accent = rgb(180, 108, 255), iris = rgb(196, 140, 255), gem = rgb(190, 130, 255), collar = rgb(190, 130, 255), sock = rgb(170, 120, 236) } },
	-- Legendary
	{ id = "griffin", name = "Golden Griffin", rarity = "Legendary", share = 48, worth = 1, look = { fur = rgb(206, 146, 52), belly = rgb(252, 240, 214), ears = "feather", inner = rgb(252, 236, 196), snout = "hook", marks = "mask", mark = rgb(252, 240, 214), accent = Palette.Gold, wings = { rgb(158, 102, 36), rgb(250, 214, 120) }, iris = rgb(255, 214, 110), gem = rgb(120, 190, 255) } },
	{ id = "lion", name = "Sun Lion", rarity = "Legendary", share = 27, worth = 1.6, look = { fur = rgb(240, 184, 82), belly = rgb(255, 236, 192), ears = "round", inner = rgb(200, 120, 50), snout = "big", horns = "crown", mane = { rgb(196, 92, 28), rgb(224, 122, 36) }, accent = Palette.Gold, iris = rgb(255, 200, 90), claws = rgb(255, 236, 192) } },
	{ id = "tiger", name = "Jade Tiger", rarity = "Legendary", share = 15, worth = 2.1, look = { fur = rgb(238, 246, 240), belly = Palette.White, ears = "round", inner = rgb(110, 214, 168), snout = "cat", marks = "stripes", mark = rgb(16, 128, 92), accent = rgb(90, 240, 176), iris = rgb(100, 255, 186), collar = rgb(80, 240, 170), ruff = Palette.White, claws = Palette.Gold } },
	{ id = "pegasus", name = "Sunrise Pegasus", rarity = "Legendary", share = 10, worth = 2.8, look = { fur = rgb(255, 238, 220), belly = rgb(255, 250, 242), ears = "horse", inner = rgb(255, 190, 160), snout = "horse", accent = rgb(255, 214, 120), wings = { rgb(255, 156, 118), rgb(255, 244, 224) }, crest = { rgb(255, 126, 96), rgb(255, 206, 120) }, iris = rgb(255, 176, 100), gem = rgb(255, 160, 90), hoof = Palette.Gold, cloud = rgb(255, 246, 238), float = true } },
	-- Mythic
	{ id = "dragon", name = "Ember Dragon", rarity = "Mythic", share = 48, worth = 1, look = { fur = rgb(66, 48, 62), belly = rgb(186, 48, 42), ears = "none", snout = "dragon", horns = "twin", accent = rgb(255, 96, 44), wings = { rgb(40, 34, 44), rgb(186, 38, 36) }, iris = rgb(255, 150, 50), claws = rgb(230, 214, 200), gem = rgb(255, 120, 50), size = 1.08 } },
	{ id = "phoenix", name = "Dawn Phoenix", rarity = "Mythic", share = 27, worth = 1.7, look = { fur = rgb(206, 58, 34), belly = rgb(255, 190, 92), ears = "none", snout = "hook", marks = "mask", mark = rgb(255, 176, 74), horns = "flames", accent = rgb(255, 208, 96), wings = { rgb(178, 38, 30), rgb(255, 156, 52) }, iris = rgb(255, 226, 130), crest = { rgb(255, 128, 44), rgb(255, 214, 110) }, float = true, size = 1.08 } },
	{ id = "glacier", name = "Glacier Dragon", rarity = "Mythic", share = 15, worth = 2.3, look = { fur = rgb(48, 104, 178), belly = rgb(210, 240, 255), ears = "fin", inner = rgb(130, 226, 255), snout = "dragon", horns = "ice", accent = rgb(130, 220, 255), iris = rgb(150, 240, 255), claws = rgb(226, 246, 255), size = 1.08 } },
	{ id = "qilin", name = "Emerald Qilin", rarity = "Mythic", share = 10, worth = 3, look = { fur = rgb(18, 116, 96), belly = rgb(250, 224, 150), ears = "deer", inner = rgb(250, 224, 150), snout = "dragon", horns = "swept", accent = rgb(255, 206, 96), crest = { rgb(24, 160, 120), rgb(255, 222, 120) }, iris = rgb(255, 214, 110), plates = rgb(255, 214, 120), gem = rgb(120, 255, 200), hoof = Palette.Gold, cloud = rgb(222, 250, 226), float = true, size = 1.08 } },
	-- Celestial
	{ id = "unicorn", name = "Moonlit Unicorn", rarity = "Celestial", share = 50, worth = 1, look = { fur = rgb(222, 227, 244), belly = rgb(236, 240, 252), ears = "horse", inner = rgb(176, 190, 236), snout = "horse", horns = "unicorn", accent = rgb(150, 178, 255), iris = rgb(120, 170, 255), crest = { rgb(118, 142, 236), rgb(206, 220, 255) }, hoof = rgb(150, 170, 244), float = true, size = 1.1 } },
	{ id = "eclipse", name = "Eclipse Wolf", rarity = "Celestial", share = 26, worth = 1.8, look = { fur = rgb(46, 52, 96), belly = rgb(120, 126, 180), ears = "point", inner = rgb(255, 226, 150), snout = "wolf", accent = rgb(255, 214, 120), mane = { rgb(255, 196, 96), rgb(255, 236, 180) }, iris = rgb(255, 226, 150), gem = rgb(255, 236, 180), claws = rgb(255, 236, 190), float = true, size = 1.1 } },
	{ id = "whale", name = "Stardust Whale", rarity = "Celestial", share = 15, worth = 2.5, look = { fur = rgb(44, 60, 150), belly = rgb(204, 220, 255), ears = "none", snout = "none", horns = "spout", accent = rgb(140, 214, 255), wings = { rgb(36, 48, 126), rgb(96, 140, 236) }, iris = rgb(150, 224, 255), sky = true, float = true, size = 1.1 } },
	{ id = "nova", name = "Nova Kitsune", rarity = "Celestial", share = 9, worth = 3.4, look = { fur = rgb(40, 28, 84), belly = rgb(122, 92, 200), ears = "point", inner = rgb(255, 130, 220), snout = "fox", accent = rgb(255, 122, 216), iris = rgb(255, 150, 226), gem = rgb(255, 150, 226), ruff = rgb(122, 92, 200), float = true, size = 1.1 } },
	-- Secret
	{ id = "raven", name = "Masked Raven", rarity = "Secret", share = 65, worth = 1, look = { fur = rgb(34, 28, 50), belly = rgb(70, 58, 104), ears = "none", snout = "mask", accent = rgb(178, 110, 255), wings = { rgb(30, 24, 46), rgb(82, 58, 142) }, iris = rgb(206, 160, 255), blush = false, float = true, size = 1.12 } },
	{ id = "kraken", name = "Inkwell Kraken", rarity = "Secret", share = 35, worth = 1.8, look = { fur = rgb(44, 32, 72), belly = rgb(110, 78, 178), ears = "none", snout = "none", accent = rgb(178, 110, 255), iris = rgb(216, 176, 255), float = true, size = 1.12 } },
	-- Ethereal
	{ id = "manta", name = "Ghostlight Manta", rarity = "Ethereal", share = 65, worth = 1, look = { fur = rgb(96, 188, 204), belly = rgb(212, 242, 240), ears = "none", snout = "none", accent = rgb(120, 246, 232), wings = { rgb(76, 176, 200), rgb(170, 240, 236) }, iris = rgb(170, 255, 246), float = true, size = 1.12 } },
	{ id = "jelly", name = "Veil Jellyfish", rarity = "Ethereal", share = 35, worth = 1.8, look = { fur = rgb(134, 206, 230), belly = rgb(238, 252, 255), ears = "none", snout = "none", accent = rgb(130, 240, 246), iris = rgb(180, 250, 255), float = true, size = 1.12 } },
	-- Blessed
	{ id = "lamb", name = "Halo Lamb", rarity = "Blessed", share = 65, worth = 1, look = { fur = rgb(255, 226, 206), belly = rgb(255, 244, 234), ears = "lamb", inner = rgb(250, 190, 178), snout = "lamb", accent = rgb(255, 222, 130), wool = rgb(244, 235, 228), wings = { rgb(250, 222, 160), rgb(244, 236, 226) }, iris = rgb(255, 214, 120), float = true } },
	{ id = "swan", name = "First Light Swan", rarity = "Blessed", share = 35, worth = 1.8, look = { fur = rgb(240, 230, 220), belly = rgb(250, 242, 232), ears = "none", snout = "swan", horns = "crown", accent = rgb(255, 226, 140), iris = rgb(255, 214, 120), float = true, size = 1.12 } },

	-- Vespera's: from her cocoon only, for beating her (Config.Vespera).
	{ id = "duskmoth", name = "Dusk Moth", rarity = "Dusk", share = 62, worth = 1, look = { fur = rgb(112, 94, 150), belly = rgb(206, 196, 226), ears = "none", snout = "none", horns = "combs", accent = rgb(226, 190, 120), wings = { rgb(86, 68, 128), rgb(168, 146, 206) }, ruff = rgb(222, 212, 238), iris = rgb(230, 200, 140), float = true } },
	{ id = "lunamoth", name = "Luna Moth", rarity = "Dusk", share = 30, worth = 1.6, look = { fur = rgb(236, 246, 236), belly = rgb(200, 236, 220), ears = "none", snout = "none", horns = "combs", accent = rgb(150, 232, 214), wings = { rgb(74, 172, 158), rgb(168, 234, 208) }, ruff = Palette.White, iris = rgb(150, 250, 236), gem = rgb(255, 236, 170), float = true } },
	{ id = "monarch", name = "Monarch Butterfly", rarity = "Dusk", share = 8, worth = 6, look = { fur = rgb(74, 48, 128), belly = rgb(150, 108, 220), ears = "none", snout = "none", horns = "feelers", accent = rgb(74, 214, 224), wings = { rgb(146, 66, 206), rgb(64, 194, 216) }, ruff = rgb(196, 164, 250), iris = rgb(120, 240, 244), gem = rgb(236, 204, 116), collar = rgb(74, 214, 224), float = true } },

	-- One to a season, from that season's cocoon only (Shared/SeasonList).
	{ id = "peacock", name = "Midnight Peacock", rarity = "Gala", share = 100, worth = 1, look = { fur = rgb(44, 62, 134), belly = rgb(84, 126, 206), ears = "none", snout = "beak", marks = "mask", mark = rgb(222, 230, 250), horns = "plume", accent = Palette.Gold, wings = { rgb(34, 48, 108), rgb(92, 132, 214) }, iris = rgb(255, 224, 140) } },
	{ id = "leopard", name = "Snow Leopard", rarity = "Glacier", share = 100, worth = 1, look = { fur = rgb(222, 232, 244), belly = Palette.White, ears = "round", inner = rgb(150, 190, 226), snout = "cat", marks = "rosettes", mark = rgb(84, 118, 164), accent = rgb(150, 220, 255), iris = rgb(110, 214, 255), ruff = Palette.White } },
	{ id = "lovebird", name = "Rosy Lovebird", rarity = "Sweetheart", share = 100, worth = 1, look = { fur = rgb(222, 84, 112), belly = rgb(252, 222, 220), ears = "none", snout = "hook", marks = "mask", mark = rgb(250, 206, 206), accent = rgb(255, 170, 180), wings = { rgb(176, 46, 80), rgb(250, 170, 182) }, horns = "plume" } },
	{ id = "hare", name = "Lucky Hare", rarity = "Clover", share = 100, worth = 1, look = { fur = rgb(150, 118, 84), belly = rgb(246, 238, 214), ears = "hare", inner = rgb(226, 186, 156), snout = "cat", accent = Palette.Gold, ruff = rgb(246, 238, 214), iris = rgb(150, 220, 110) } },
	{ id = "fawn", name = "Blossom Fawn", rarity = "Blossom", share = 100, worth = 1, look = { fur = rgb(208, 158, 120), belly = rgb(252, 240, 226), ears = "deer", inner = rgb(240, 200, 196), snout = "deer", marks = "spots", mark = rgb(252, 240, 226), accent = rgb(244, 178, 196), top = "flowers", hoof = rgb(120, 82, 66) } },
	{ id = "ram", name = "Thunder Ram", rarity = "Storm", share = 100, worth = 1, look = { fur = rgb(70, 78, 108), belly = rgb(150, 160, 192), ears = "flop", snout = "deer", muzzle = rgb(110, 120, 156), horns = "ram", accent = rgb(255, 226, 96), wool = rgb(122, 132, 170), bolts = rgb(255, 230, 100), iris = rgb(255, 232, 110) } },
	{ id = "turtle", name = "Coral Turtle", rarity = "Tidal", share = 100, worth = 1, look = { fur = rgb(94, 186, 162), belly = rgb(236, 240, 208), ears = "none", snout = "smile", marks = "spots", mark = rgb(58, 146, 134), accent = rgb(244, 128, 100), shell = { rgb(30, 98, 122), rgb(66, 156, 168) }, iris = rgb(160, 250, 230) } },
	{ id = "toucan", name = "Sunny Toucan", rarity = "Solar", share = 100, worth = 1, look = { fur = rgb(44, 42, 54), belly = rgb(255, 222, 120), ears = "none", snout = "toucan", marks = "mask", mark = rgb(255, 238, 190), accent = rgb(240, 134, 44), wings = { rgb(38, 36, 48), rgb(74, 82, 122) }, iris = rgb(110, 200, 255), blush = false } },
	{ id = "wolf", name = "Comet Wolf", rarity = "Meteor", share = 100, worth = 1, look = { fur = rgb(50, 62, 116), belly = rgb(168, 186, 232), ears = "point", inner = rgb(140, 180, 250), snout = "wolf", accent = rgb(150, 216, 255), iris = rgb(150, 224, 255), ruff = rgb(168, 186, 232), bolts = rgb(150, 216, 255), sock = rgb(120, 140, 200) } },
	{ id = "squirrel", name = "Acorn Squirrel", rarity = "Harvest", share = 100, worth = 1, look = { fur = rgb(172, 94, 44), belly = rgb(250, 230, 200), ears = "point", inner = rgb(232, 176, 130), snout = "cat", accent = rgb(238, 182, 96), ruff = rgb(250, 230, 200), scarf = { rgb(168, 60, 40), rgb(226, 170, 80) } } },
	{ id = "bat", name = "Pumpkin Bat", rarity = "Haunted", share = 100, worth = 1, look = { fur = rgb(92, 68, 122), belly = rgb(150, 122, 184), ears = "bat", inner = rgb(232, 124, 40), snout = "cat", accent = rgb(255, 140, 44), wings = { rgb(56, 42, 78), rgb(222, 112, 34) }, iris = rgb(255, 160, 60), top = "pumpkin", claws = rgb(240, 220, 200), float = true } },
	{ id = "moose", name = "Maple Moose", rarity = "Amber", share = 100, worth = 1, look = { fur = rgb(116, 72, 46), belly = rgb(214, 176, 136), ears = "deer", inner = rgb(196, 152, 116), snout = "moose", horns = "leaves", accent = rgb(230, 110, 40), scarf = { rgb(226, 160, 60), rgb(178, 66, 34) }, ruff = rgb(84, 52, 36), sock = rgb(196, 160, 124) } },
	{ id = "reindeer", name = "Lantern Reindeer", rarity = "Frostlight", share = 100, worth = 1, look = { fur = rgb(142, 100, 74), belly = rgb(246, 240, 232), ears = "deer", inner = rgb(226, 196, 176), snout = "deer", horns = "lights", accent = rgb(255, 214, 130), nose = rgb(255, 70, 60), scarf = { rgb(38, 112, 98), rgb(226, 190, 96) }, ruff = rgb(246, 240, 232), sock = rgb(104, 70, 54) } },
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

-- What a pet has on, in one word: its finish, its mutation and its size ("Gold", "+Molten", "Gold+Molten@Titanic",
-- "@Huge"), or nil. It's what everything that draws or names a pet is given; and the three of them, out of that word
-- again.
function Pets.coat(pet: { finish: string?, mutation: string?, size: string? }): string?
	local coat = if pet.mutation then (pet.finish or "") .. "+" .. pet.mutation else pet.finish
	return if pet.size then (coat or "") .. "@" .. pet.size else coat
end
function Pets.split(coat: string?): (string?, string?, string?)
	if not coat or coat == "" then
		return nil, nil, nil
	end
	local finish, mutation, size = string.match(coat, "^(%a*)%+?(%a*)@?(%a*)$")
	return if finish and Config.Finishes[finish] then finish else nil, if mutation and Config.Mutations[mutation] then mutation else nil, if size and Config.Sizes[size] then size else nil
end
-- The same word without the size: what it looks like, however big it is.
function Pets.bare(coat: string?): string?
	local bare = if coat then string.match(coat, "^[^@]*") else nil
	return if bare ~= "" then bare else nil
end
-- How many times as big as the rest of its kind it is: as a giant, or (`home`) on its stand and walking with its owner,
-- where there has to be room for the others.
function Pets.scale(coat: string?, home: boolean?): number
	local _, _, size = Pets.split(coat)
	local more = if size then Config.Sizes[size].scale - 1 else 0
	return 1 + more * (if home then Config.Luck.home else 1)
end

-- "Ember Fox", "Golden Ember Fox", "Titanic Molten Golden Ember Fox".
function Pets.title(id: string, coat: string?): string
	local pet = Pets.byId[id]
	local finish, mutation, size = Pets.split(coat)
	local f = if finish then Config.Finishes[finish] else nil
	local name = if pet then pet.name else "Pet"
	-- (Never "Golden Golden Griffin".)
	local full = if f then f.name .. " " .. (string.gsub(name, "^Golden ", "")) else name
	full = if mutation then mutation .. " " .. full else full
	return if size then size .. " " .. full else full
end

-- "Legendary", for a season's own pets "Limited", for Vespera's "Event".
function Pets.tier(rarity: string): string
	local r = Config.Rarities[rarity]
	return if r and r.season then "Limited" elseif r and r.event then "Event" else rarity
end

-- Fine enough to have its own number in the world (Services/Numbers).
function Pets.numbered(rarity: string?): boolean
	local r = Config.Rarities[rarity or ""]
	return r ~= nil and r.order >= Config.Rarities[Config.Numbers.from].order
end

-- Secret, Ethereal and Blessed: the ones over Celestial, that most days nobody sees.
function Pets.finest(rarity: string?): boolean
	local r = Config.Rarities[rarity or ""]
	return r ~= nil and not r.season and not r.event and r.order >= Config.Rarities.Secret.order
end

-- How many of the cocoons there are in arenas are of this rarity, from 0 to 1: one in each round is the
-- prize, and the rest are ordinary ones. (As many as there are in a round between the emptiest and the
-- fullest; and a Cocoon Storm's share of the hour counts for what it adds.)
function Pets.often(rarity: string): number
	local R = Config.Round
	local storm = Config.Storm.lasts / Config.Storm.every
	local count = (R.least + R.most) / 2 * R.cocoonsPerFighter + Config.Storm.extra * storm
	local good = 1 + (Config.Storm.prizes - 1) * storm
	local all, prizes = 0, 0
	for _, r in Config.Rarities do
		all += r.chance
		prizes += r.prize or 0
	end
	local r = Config.Rarities[rarity]
	return (r.chance / all * (count - good) + (r.prize or 0) / prizes * good) / count
end

-- One in how many cocoons is of this rarity.
function Pets.cocoonIn(rarity: string): number
	return 1 / math.max(1e-9, Pets.often(rarity))
end

-- One in how many cocoons that turn up in the arena has this inside, in this finish and this size. (A season's
-- own cocoon isn't in that draw: nil.) `boost`: with a Luck Booster that's so many times used on every one of them.
function Pets.oneIn(id: string, coat: string?, boost: number?): number?
	local finish, _, size = Pets.split(coat)
	local pet = Pets.byId[id]
	local r = if pet then Config.Rarities[pet.rarity] else nil
	if not pet or not r or r.chance <= 0 then
		return nil
	end
	local total = 0
	for _, other in Pets.byRarity[pet.rarity] do
		total += other.share
	end
	local f = if finish then Config.Finishes[finish] else nil
	local big = if size then Luck.odds(pet.rarity, boost)[size] else 1
	return 1 / math.max(1e-18, Pets.often(pet.rarity) * pet.share / total * (if f then f.chance / 100 else 1) * big)
end

-- What sort of animal each is, for anybody who's fond of one sort (Shared/Mind): only ever for which of them
-- is mentioned. What's in a cocoon goes by its share, and that's the same for everybody.
local KIN: { [string]: { string } } = {
	dog = { "pup", "fox", "kitsune", "eclipse", "nova", "wolf" },
	cat = { "tabby", "panther", "lynx", "lion", "tiger", "leopard" },
	bear = { "bear", "panda", "koala", "redpanda" },
	small = { "bunny", "hamster", "piglet", "raccoon", "hare", "squirrel" },
	bird = { "duck", "penguin", "owl", "griffin", "phoenix", "raven", "swan", "peacock", "lovebird", "toucan" },
	horse = { "stag", "pegasus", "unicorn", "fawn", "moose", "reindeer", "lamb", "ram" },
	dragon = { "dragon", "glacier", "qilin" },
	sea = { "axolotl", "whale", "kraken", "manta", "jelly", "turtle" },
	night = { "duskmoth", "lunamoth", "monarch", "bat" },
}
Pets.kin = {} :: { [string]: string }
for kin, list in KIN do
	for _, id in list do
		Pets.kin[id] = kin
	end
end
-- The next of that sort they haven't found, out of the cocoons that are always about, commonest first.
function Pets.unmet(kin: string, found: { [string]: any }): Pet?
	for _, pet in LIST do
		local r = Config.Rarities[pet.rarity]
		if Pets.kin[pet.id] == kin and not found[pet.id] and r and not r.season and not r.event then
			return pet
		end
	end
	return nil
end

-- How much of a fuss is made of it, 0 to 4 (Config.Rarities): what it has on counts for something too.
function Pets.show(id: string, coat: string?): number
	local pet = Pets.byId[id]
	local finish, mutation, size = Pets.split(coat)
	local base = if pet then Config.Rarities[pet.rarity].show else 0
	return math.max(base, if finish == "Starlit" then 3 elseif finish == "Gold" then 1 else 0, if mutation then 1 else 0, if size then Config.Sizes[size].show else 0)
end

return Pets
