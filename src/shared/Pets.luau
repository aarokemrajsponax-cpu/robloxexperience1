--!strict
-- The pets: plain animals at first, and grander creatures the rarer the cocoon. Only the ones that
-- should fly have wings. Three (or two, or one) to a rarity: `share` is how often it's the one inside, out of a
-- hundred, and `worth` what it earns against a plain pet of its rarity.

local Config = require(script.Parent.Config)
local Palette = require(script.Parent.Palette)

local rgb = Color3.fromRGB

local Pets = {}

export type Look = {
	fur: Color3,
	belly: Color3,
	ears: string, -- cat, bunny, round, flop, fin, none
	inner: Color3?,
	snout: string, -- cat, bill, beak, big, none
	tail: string, -- cat, puff, bush, fin, tuft, dragon, none
	marks: string, -- spots, stripes, mask, none
	mark: Color3?,
	horns: string?, -- antlers, small, crown
	mane: { Color3 }?,
	accent: Color3, -- fins, spines
	wings: { Color3 }?, -- two tones, for the ones that have them
	glow: boolean?,
}
export type Pet = { id: string, name: string, rarity: string, share: number, worth: number, look: Look }

local LIST: { Pet } = {
	-- Common
	{ id = "pup", name = "Biscuit Pup", rarity = "Common", share = 40, worth = 1, look = { fur = rgb(206, 154, 98), belly = rgb(244, 226, 196), ears = "flop", snout = "big", tail = "cat", marks = "none", accent = rgb(150, 104, 62) } },
	{ id = "bunny", name = "Clover Bunny", rarity = "Common", share = 35, worth = 1.2, look = { fur = rgb(190, 184, 176), belly = rgb(246, 243, 236), ears = "bunny", inner = rgb(224, 170, 160), snout = "cat", tail = "puff", marks = "none", accent = Palette.Lilac } },
	{ id = "tabby", name = "Alley Tabby", rarity = "Common", share = 25, worth = 1.5, look = { fur = rgb(236, 150, 74), belly = rgb(252, 234, 208), ears = "cat", inner = rgb(226, 160, 140), snout = "cat", tail = "cat", marks = "stripes", mark = rgb(190, 102, 42), accent = Palette.Orange } },
	-- Uncommon
	{ id = "bear", name = "Honey Bear", rarity = "Uncommon", share = 45, worth = 1, look = { fur = rgb(140, 92, 56), belly = rgb(214, 172, 120), ears = "round", inner = rgb(196, 146, 100), snout = "big", tail = "puff", marks = "none", accent = Palette.Yellow } },
	{ id = "duck", name = "Puddle Duck", rarity = "Uncommon", share = 33, worth = 1.25, look = { fur = rgb(250, 208, 72), belly = rgb(255, 236, 160), ears = "none", snout = "bill", tail = "tuft", marks = "none", accent = Palette.Orange } },
	{ id = "fox", name = "Ember Fox", rarity = "Uncommon", share = 22, worth = 1.6, look = { fur = rgb(226, 98, 40), belly = rgb(250, 238, 220), ears = "cat", inner = Palette.Ink, snout = "cat", tail = "bush", marks = "mask", mark = rgb(250, 238, 220), accent = Palette.Red } },
	-- Rare
	{ id = "owl", name = "Frost Owl", rarity = "Rare", share = 48, worth = 1, look = { fur = rgb(92, 132, 186), belly = rgb(226, 236, 246), ears = "cat", inner = rgb(200, 220, 240), snout = "beak", tail = "fin", marks = "mask", mark = rgb(226, 236, 246), accent = rgb(150, 190, 232), wings = { rgb(66, 100, 150), rgb(206, 224, 242) } } },
	{ id = "axolotl", name = "Reef Axolotl", rarity = "Rare", share = 32, worth = 1.3, look = { fur = rgb(74, 178, 190), belly = rgb(206, 240, 238), ears = "fin", inner = rgb(240, 120, 84), snout = "none", tail = "fin", marks = "spots", mark = rgb(44, 136, 152), accent = rgb(240, 120, 84) } },
	{ id = "panda", name = "Bamboo Panda", rarity = "Rare", share = 20, worth = 1.7, look = { fur = rgb(246, 246, 244), belly = Palette.White, ears = "round", inner = Palette.Ink, snout = "big", tail = "puff", marks = "mask", mark = rgb(40, 42, 50), accent = rgb(40, 42, 50) } },
	-- Epic
	{ id = "panther", name = "Night Panther", rarity = "Epic", share = 62, worth = 1, look = { fur = rgb(56, 48, 84), belly = rgb(96, 82, 140), ears = "cat", inner = rgb(150, 110, 230), snout = "cat", tail = "cat", marks = "stripes", mark = rgb(150, 96, 246), accent = rgb(150, 96, 246), glow = true } },
	{ id = "stag", name = "Dusk Stag", rarity = "Epic", share = 38, worth = 1.5, look = { fur = rgb(112, 82, 150), belly = rgb(222, 212, 238), ears = "flop", inner = rgb(200, 180, 226), snout = "big", tail = "puff", marks = "spots", mark = rgb(196, 176, 232), horns = "antlers", accent = rgb(186, 140, 255), glow = true } },
	-- Legendary
	{ id = "griffin", name = "Golden Griffin", rarity = "Legendary", share = 65, worth = 1, look = { fur = rgb(206, 146, 52), belly = rgb(252, 236, 196), ears = "cat", inner = rgb(252, 236, 196), snout = "beak", tail = "tuft", marks = "mask", mark = rgb(252, 240, 214), accent = Palette.Gold, wings = { rgb(158, 102, 36), rgb(250, 206, 100) } } },
	{ id = "lion", name = "Sun Lion", rarity = "Legendary", share = 35, worth = 1.6, look = { fur = rgb(240, 184, 82), belly = rgb(255, 236, 192), ears = "round", inner = rgb(200, 120, 50), snout = "big", tail = "tuft", marks = "none", horns = "crown", mane = { rgb(196, 92, 28), rgb(224, 122, 36) }, accent = Palette.Gold, glow = true } },
	-- Mythic
	{ id = "dragon", name = "Ember Dragon", rarity = "Mythic", share = 100, worth = 1, look = { fur = rgb(50, 44, 56), belly = rgb(150, 32, 36), ears = "none", snout = "big", tail = "dragon", marks = "none", horns = "small", accent = rgb(232, 66, 40), wings = { rgb(40, 34, 44), rgb(214, 46, 40) }, glow = true } },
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

return Pets
