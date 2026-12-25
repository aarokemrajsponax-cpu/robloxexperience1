--!strict
-- The pets: every one an animal that came out of a cocoon, so every one has feelers and a butterfly's
-- wings. Three (or two, or one) to a rarity: `share` is how often it's the one inside, out of a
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
	horns: string?, -- one, antlers, small, crown
	mane: { Color3 }?,
	wings: { Color3 }, -- from the edge in
	glow: boolean?,
}
export type Pet = { id: string, name: string, rarity: string, share: number, worth: number, look: Look }

local LIST: { Pet } = {
	-- Common
	{ id = "mothkit", name = "Mothkit", rarity = "Common", share = 40, worth = 1, look = { fur = rgb(255, 206, 158), belly = Palette.Cream, ears = "cat", inner = Palette.Pink, snout = "cat", tail = "cat", marks = "stripes", mark = rgb(236, 160, 104), wings = { rgb(236, 190, 140), rgb(255, 232, 190), rgb(214, 140, 96) } } },
	{ id = "bunnifly", name = "Bunnifly", rarity = "Common", share = 35, worth = 1.2, look = { fur = rgb(244, 240, 255), belly = Palette.White, ears = "bunny", inner = rgb(255, 176, 204), snout = "cat", tail = "puff", marks = "none", wings = { rgb(176, 208, 255), rgb(226, 238, 255), rgb(255, 186, 214) } } },
	{ id = "ladypug", name = "Ladypug", rarity = "Common", share = 25, worth = 1.5, look = { fur = rgb(255, 104, 104), belly = rgb(255, 226, 206), ears = "flop", inner = Palette.Ink, snout = "big", tail = "cat", marks = "spots", mark = Palette.Ink, wings = { rgb(255, 92, 104), rgb(255, 150, 140), Palette.Ink } } },
	-- Uncommon
	{ id = "bumblebear", name = "Bumblebear", rarity = "Uncommon", share = 45, worth = 1, look = { fur = rgb(255, 205, 74), belly = rgb(255, 236, 176), ears = "round", inner = rgb(120, 84, 60), snout = "big", tail = "puff", marks = "stripes", mark = rgb(92, 64, 70), wings = { rgb(196, 236, 255), rgb(236, 250, 255), rgb(255, 224, 130) } } },
	{ id = "puddlewing", name = "Puddlewing", rarity = "Uncommon", share = 33, worth = 1.25, look = { fur = rgb(255, 232, 110), belly = Palette.Cream, ears = "none", snout = "bill", tail = "tuft", marks = "none", wings = { rgb(74, 206, 214), rgb(150, 240, 224), rgb(255, 170, 80) } } },
	{ id = "foxglow", name = "Foxglow", rarity = "Uncommon", share = 22, worth = 1.6, look = { fur = rgb(255, 140, 72), belly = Palette.Cream, ears = "cat", inner = Palette.Ink, snout = "cat", tail = "bush", marks = "mask", mark = Palette.Cream, wings = { rgb(255, 120, 90), rgb(255, 208, 110), rgb(196, 255, 120) } } },
	-- Rare
	{ id = "crystowl", name = "Crystowl", rarity = "Rare", share = 48, worth = 1, look = { fur = rgb(120, 170, 255), belly = rgb(222, 240, 255), ears = "cat", inner = rgb(200, 230, 255), snout = "beak", tail = "fin", marks = "mask", mark = rgb(226, 242, 255), wings = { rgb(70, 130, 255), rgb(130, 220, 255), rgb(236, 252, 255) } } },
	{ id = "axoflutter", name = "Axoflutter", rarity = "Rare", share = 32, worth = 1.3, look = { fur = rgb(255, 172, 206), belly = rgb(255, 226, 238), ears = "fin", inner = rgb(255, 96, 160), snout = "none", tail = "fin", marks = "none", wings = { rgb(255, 110, 176), rgb(255, 186, 226), rgb(120, 220, 255) } } },
	{ id = "pandamoth", name = "Pandamoth", rarity = "Rare", share = 20, worth = 1.7, look = { fur = rgb(250, 250, 255), belly = Palette.White, ears = "round", inner = Palette.Ink, snout = "big", tail = "puff", marks = "mask", mark = rgb(56, 48, 86), wings = { rgb(56, 48, 86), rgb(150, 224, 160), rgb(240, 255, 236) } } },
	-- Epic
	{ id = "moonmoth", name = "Moonmoth", rarity = "Epic", share = 62, worth = 1, look = { fur = rgb(150, 116, 240), belly = rgb(222, 206, 255), ears = "cat", inner = rgb(255, 170, 236), snout = "cat", tail = "bush", marks = "none", horns = "small", wings = { rgb(120, 84, 230), rgb(180, 240, 214), rgb(255, 240, 160) }, glow = true } },
	{ id = "stagling", name = "Stagling", rarity = "Epic", share = 38, worth = 1.5, look = { fur = rgb(226, 104, 196), belly = rgb(255, 220, 240), ears = "flop", inner = rgb(255, 190, 220), snout = "big", tail = "puff", marks = "spots", mark = rgb(255, 214, 238), horns = "antlers", wings = { rgb(150, 70, 220), rgb(240, 110, 220), rgb(255, 224, 120) }, glow = true } },
	-- Legendary
	{ id = "dragonfry", name = "Dragonfry", rarity = "Legendary", share = 65, worth = 1, look = { fur = rgb(90, 214, 150), belly = rgb(255, 240, 180), ears = "fin", inner = rgb(255, 170, 60), snout = "big", tail = "dragon", marks = "none", horns = "small", wings = { rgb(255, 140, 50), rgb(255, 206, 80), rgb(255, 92, 104) }, glow = true } },
	{ id = "prismhorn", name = "Prismhorn", rarity = "Legendary", share = 35, worth = 1.6, look = { fur = rgb(255, 250, 255), belly = Palette.White, ears = "cat", inner = rgb(255, 190, 220), snout = "big", tail = "bush", marks = "none", horns = "one", mane = { Palette.Pink, Palette.Purple, Palette.Sky, Palette.Mint }, wings = { rgb(255, 118, 186), rgb(255, 211, 78), rgb(82, 190, 255) }, glow = true } },
	-- Mythic
	{ id = "monarch", name = "The Monarch", rarity = "Mythic", share = 100, worth = 1, look = { fur = rgb(255, 190, 80), belly = rgb(255, 240, 200), ears = "round", inner = rgb(255, 120, 90), snout = "big", tail = "tuft", marks = "none", horns = "crown", mane = { Palette.Red, Palette.Orange, Palette.Yellow, Palette.Pink, Palette.Purple }, wings = { rgb(60, 40, 90), rgb(255, 140, 40), rgb(255, 230, 120) }, glow = true } },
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
