--!strict
-- The drawn pictures: every icon, weapon, cocoon and pet, and what trails and auras are made of, each
-- drawn once in 3D from the game's own models (tools/art/scenes/sheets.py) and packed into a few big
-- pictures. A picture is smooth at any size on any phone; the little 3D views they replace are not.
--
-- The five sheets are in tools/art/publish. Upload each to Roblox and put its number here. At 0 the
-- little 3D views are used instead, so nothing is ever missing.

local Art = {}

export type Sheet = { id: number, across: number, names: { string }, wide: { [string]: { number } }? }

Art.sheets = {
	Icons = {
		id = 0,
		across = 6,
		names = {
			"icon Paw", "icon Target", "icon Boost", "icon Hat", "icon Gem", "icon Cog",
			"icon Star", "icon Coin", "icon Home", "icon Friends", "icon Crown", "icon Butterfly",
			"icon Bag", "icon Gift", "icon Lift", "icon Grab", "icon Skull", "icon Heart",
			"icon Dust", "icon Bloom", "icon Time", "icon Hatch", "icon Lock", "icon Mighty",
			"icon Dash", "icon Repel", "icon Magnet", "icon Heal", "icon Shield", "icon Decoy",
			"icon Grip", "icon Helper", "icon Guard", "icon Glitch", "icon Freeze", "icon Shove",
		},
	},
	Gear = {
		id = 0,
		across = 4,
		names = {
			"weapon Bat", "weapon Squeaker", "weapon Slap", "weapon Glove",
			"weapon Pan", "weapon Moon", "weapon Storm", "cocoon Common",
			"cocoon Uncommon", "cocoon Rare", "cocoon Epic", "cocoon Legendary",
			"cocoon Mythic", "cocoon Celestial", "cocoon Dusk", "cocoon Frostlight",
		},
	},
	PetsA = {
		id = 0,
		across = 5,
		names = {
			"pet pup", "pet bunny", "pet tabby", "pet bear", "pet duck",
			"pet fox", "pet owl", "pet axolotl", "pet panda", "pet panther",
			"pet stag", "pet griffin", "pet lion", "pet dragon", "pet phoenix",
			"pet unicorn", "pet eclipse", "pet duskmoth", "pet lunamoth", "pet monarch",
			"pet peacock", "pet leopard", "pet lovebird", "pet hare", "pet fawn",
		},
	},
	PetsB = {
		id = 0,
		across = 5,
		names = {
			"pet ram", "pet turtle", "pet toucan", "pet wolf", "pet squirrel",
			"pet bat", "pet moose", "pet reindeer", "cocoon Gala", "cocoon Glacier",
			"cocoon Sweetheart", "cocoon Clover", "cocoon Blossom", "cocoon Storm", "cocoon Tidal",
			"cocoon Solar", "cocoon Meteor", "cocoon Harvest", "cocoon Haunted", "cocoon Amber",
		},
	},
	-- What trails and auras are drawn with, over a picture of the player (client/UI/Dress). The ribbon,
	-- the ring, the spark, the glow and the motes are white, to be given a style's own colours. (The top
	-- row holds the wide ones: `wide`.)
	Style = {
		id = 0,
		across = 5,
		names = {
			"", "", "", "", "",
			"piece Snowfall", "piece Emerald", "piece Lucky", "piece Petalfall", "piece Windfall",
			"piece Sunbeams", "piece Spirits", "piece Starburst", "piece Heartbeat", "piece Tempest",
			"piece Lagoon", "piece Stardust", "piece Bonfire", "piece Orbit", "piece Motes",
			"piece Halo", "piece Crowned", "piece VesperaCrown", "piece MonarchWings", "style Glow",
		},
		wide = { ["style Ribbon"] = { 0, 0, 512, 204 }, ["style Ring"] = { 512, 0, 308, 204 }, ["style Spark"] = { 820, 0, 204, 204 } },
	},
} :: { [string]: Sheet }

local SIZE = 1024
local where: { [string]: { sheet: Sheet, at: Vector2, size: Vector2 } } = {}
for _, sheet in Art.sheets do
	local size = SIZE // sheet.across
	for k, name in sheet.names do
		if name ~= "" then
			where[name] = { sheet = sheet, at = Vector2.new((k - 1) % sheet.across * size, (k - 1) // sheet.across * size), size = Vector2.new(size, size) }
		end
	end
	for name, r in (sheet.wide or {}) :: { [string]: { number } } do
		where[name] = { sheet = sheet, at = Vector2.new(r[1], r[2]), size = Vector2.new(r[3], r[4]) }
	end
end

-- Whether there's a picture of it to show yet.
function Art.has(name: string): boolean
	local w = where[name]
	return w ~= nil and w.sheet.id > 0
end

-- A picture of it, filling what it's put in. nil: not uploaded yet, or there isn't one.
function Art.put(parent: Instance, name: string, kind: string): ImageLabel?
	local w = where[kind]
	if not w or w.sheet.id <= 0 then
		return nil
	end
	local i = Instance.new("ImageLabel")
	i.Name = name
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromScale(1, 1)
	i.ScaleType = Enum.ScaleType.Fit
	i.Image = "rbxassetid://" .. string.format("%d", w.sheet.id)
	i.ImageRectOffset = w.at
	i.ImageRectSize = w.size
	i.Parent = parent
	return i
end

-- A whole picture of its own, by its number: what's sold for Robux (Shared/Products).
function Art.whole(parent: Instance, name: string, id: number): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = name
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromScale(1, 1)
	i.ScaleType = Enum.ScaleType.Crop
	i.Image = "rbxassetid://" .. string.format("%d", id)
	i.Parent = parent
	return i
end

return Art
