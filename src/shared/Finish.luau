--!strict
-- What everything in the world is made of. The builders say what a part is ("Grass", "Trunk", "Tower");
-- this says what that's like to touch: real grass, stone, timber, marble, brass. Roblox's own materials
-- carry all of it (grain, bumps, how light slides off them), so there's nothing to load.
--
-- It goes over a place once, when it's been built. Cocoons, pets, weapons and what's on a counter are
-- left as they are: smooth and bright, they're what you're meant to look at.

local Finish = {}

local M = Enum.Material
type Feel = { material: Enum.Material, shine: number?, tone: ((Color3) -> Color3)? }

local function light(c: Color3): number
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end
-- The same light or dark, in another colour. `keep`: how much of its own it keeps.
local function towards(to: Color3, keep: number, bright: number): (Color3) -> Color3
	local base = light(to)
	return function(c: Color3): Color3
		local l = light(c) * bright / base
		return Color3.new(math.min(1, to.R * l), math.min(1, to.G * l), math.min(1, to.B * l)):Lerp(c, keep)
	end
end
-- (Pale lilac stone, everywhere, is what made it look like a toy: warm stone instead.)
local STONE = towards(Color3.fromRGB(226, 214, 194), 0.12, 0.93)
local GREY = towards(Color3.fromRGB(196, 190, 180), 0.12, 0.84)
local MOSSY = towards(Color3.fromRGB(176, 180, 156), 0.1, 0.8)
local SANDY = towards(Color3.fromRGB(220, 192, 152), 0.35, 0.95)
local NIGHT = towards(Color3.fromRGB(110, 118, 160), 0.45, 0.9)

local function set(into: { [string]: Feel }, material: Enum.Material, names: string, shine: number?, tone: ((Color3) -> Color3)?)
	for name in string.gmatch(names, "%a+") do
		into[name] = { material = material, shine = shine, tone = tone }
	end
end

-- Everywhere, unless a place says otherwise.
local ALL: { [string]: Feel } = {}
set(ALL, M.Grass, "Grass Isle Ledge Secret SecretTop")
set(ALL, M.LeafyGrass, "Hedge HedgeTop Leaves LeavesTop Bush Border Topiary TopiaryTop Vine")
set(ALL, M.Ground, "Ground Earth Soil TreeSoil")
set(ALL, M.Rock, "Rock IsleUnder LedgeUnder StepRock TerraceRock", nil, GREY)
set(ALL, M.Cobblestone, "Road Way Path Paving Slab", nil, GREY)
set(ALL, M.Limestone, "Kerb BorderKerb Wall Keep Cap Pier Deck Parapet Fence Pillar BridgeWall Stair Step StepEdge Channel BedKerb Trough Eave UpperEave Gate GateCap Cheek Bay Tower TowerLip Hall House HouseCap WallPanel Top RampEdge Low LowTop PierTop PierHead Arch ArchFrame ArchTop Column ColumnTop Flute Baluster WindowFrame WindowSill WindowBar WindowEdge Gallery Band Alcove SkyRim HutEave SignTrough Pelmet PierCap Lip KerbLine Balcony BalconyPost GateFoot TopEave SideRim StairSide Neck Keystone Pediment Cornice Rib Bed BedRim Planter PlanterRim Trim DoorPost Fin UpperPost Aisle", nil, STONE)
set(ALL, M.Slate, "Under Foot Plinth FenceFoot FenceCap PierFoot PillarFoot PillarCap HedgeFoot HallFoot TowerFoot HouseFoot CoreFoot PostFoot PlazaEdge TreeSeat WayLine PathLine", nil, GREY)
set(ALL, M.Marble, "Round Plaza PlazaStar PadBase Nest NestTop Bowl Basin Tub Pedestal StandTop", 0.06)
set(ALL, M.RoofShingles, "Roof RoofStep HallRoof KeepDome Tier Spire SpireCap TurretCap HutRoof")
set(ALL, M.Wood, "Trunk Branch Root Beam Shelves Table TableLeg Leg Bench Seat Crate CratePost CrateLine CrateBrace Crates Box Counter CounterPanel SignPost SignBack DoorPost Post HutPost Barrel")
set(ALL, M.WoodPlanks, "Bridge Planks HutFloor")
set(ALL, M.Fabric, "Awning Cloth Banner Curtain Cushion Sofa Rug RugMark StandRunner Carpet Canopy Flag")
set(ALL, M.Metal, "LampPost LampCap LampFoot LampCollar LanternCap LanternFoot LanternRoof LanternCage Rail RailPost RailTop Chain Pole Rod Barbell Bar", 0.05)

local PLACES: { [string]: { [string]: Feel } } = { Lobby = {}, Base = {}, Garden = {}, Observatory = {}, Oasis = {}, Realm = {} }

-- The island: ivory stone, dark polished marble underfoot in the square, oak shops.
do
	local p = PLACES.Lobby
	set(p, M.Marble, "Plaza PlazaStar", 0.2)
	set(p, M.Marble, "PlazaEdge", 0.1)
	set(p, M.Marble, "Floor", 0.14)
	set(p, M.Marble, "Stand PetStand NestStep NestFloor", 0.08)
	set(p, M.Slate, "Header Upper Core Shaft")
	set(p, M.Limestone, "Post", nil, STONE)
	set(p, M.WoodPlanks, "ShopBack Side")
	set(p, M.Wood, "Cabinet CabinetTop CabinetDoor Counter CounterTop CounterPanel", 0.04)
	set(p, M.Grass, "Rim")
end
-- The bases: a dark, cool hall, so what's lit in it is what you see: the pets and the cocoons.
do
	local p = PLACES.Base
	set(p, M.Marble, "Floor Stand PetStand NestStep NestFloor", 0.2, towards(Color3.fromRGB(70, 78, 108), 0.06, 0.44))
	set(p, M.Concrete, "Lining Ceiling Niche", nil, towards(Color3.fromRGB(62, 72, 104), 0.08, 0.42))
	set(p, M.Slate, "Wall Header Upper", nil, towards(Color3.fromRGB(80, 84, 116), 0.1, 0.8))
	set(p, M.Metal, "Beam Mullion UpperPost Terrace TerracePost Aisle", 0.05, towards(Color3.fromRGB(120, 128, 150), 0.1, 0.55))
	set(p, M.Fabric, "Back Sofa Cushion")
end
-- The Garden: old stone with moss on it, and earth trodden bare.
do
	local p = PLACES.Garden
	set(p, M.Brick, "Tower Keep Hall House", nil, GREY)
	set(p, M.Limestone, "Wall Deck Pier Cap BorderKerb Kerb HedgeFoot Channel Stair WallPanel", nil, MOSSY)
	set(p, M.Cobblestone, "Tile Paving Round Top Stone", nil, MOSSY)
end
-- The Observatory: cold stone under the stars, and a floor that shows them.
do
	local p = PLACES.Observatory
	set(p, M.Slate, "Under Foot TowerFoot LowFoot KeepDome Dome WallPanel Wall IsleUnder", nil, NIGHT)
	set(p, M.Marble, "Tile Round", 0.14, towards(Color3.fromRGB(74, 78, 100), 0.12, 0.7))
	set(p, M.Limestone, "Deck Keep Tower Pier Stair Top Low LowTop Baluster", nil, NIGHT)
end
-- The Oasis: sandstone, sand and glazed blue tile.
do
	local p = PLACES.Oasis
	set(p, M.Sandstone, "Tile Wall Tower Keep House HouseCap Deck Cap Pier Top Stair Kerb BedKerb Drum Tooth Channel ArchFrame Paving Round Under Foot TowerFoot Step PadBase IsleUnder LedgeUnder", nil, SANDY)
	set(p, M.Sand, "Ground Isle Ledge Bed", nil, SANDY)
	set(p, M.CeramicTiles, "TileLine Dome TowerTile PoolEdge", 0.08)
end
-- Vespera's: wet black rock, violet marble, silver-pale stone.
do
	local p = PLACES.Realm
	set(p, M.Basalt, "Rock StepRock TerraceRock Under IsleUnder Bed")
	set(p, M.Marble, "Court Slab Floor Terrace Path", 0.16, towards(Color3.fromRGB(78, 68, 104), 0.3, 1.15))
	set(p, M.Limestone, "CourtEdge TerraceEdge HallBand Kerb RoofEdge")
	set(p, M.Slate, "Tower Hall Wall Stair Step")
end

-- Gold is polished, whatever it's on, and shows the sky. (Not in a flower. Roblox's own metal comes out brown
-- with nothing bright to reflect.)
local PLANTS = { Flower = true, FlowerMid = true, Petal = true, Leaf = true, Leaves = true, LeavesTop = true, Bloom = true, Bead = true, Bulb = true, Cloud = true }
local function gilded(c: Color3): boolean
	return c.R > 0.78 and c.G > 0.58 and c.G < 0.8 and c.B < 0.42 and c.R - c.G > 0.12
end
local function green(c: Color3): boolean
	return c.G > c.R * 1.12 and c.G > c.B * 1.12
end
-- What's sold, hatched, fought for or read isn't scenery.
local function apart(d: Instance): boolean
	return string.sub(d.Name, 1, 5) == "Goods" or d.Name == "Cocoon" or d:GetAttribute("Pet") ~= nil
end

local function finish(p: BasePart, own: { [string]: Feel }): boolean
	if p.Material ~= M.SmoothPlastic or p.Transparency > 0.6 then
		return false
	end
	local c, name = p.Color, p.Name
	if gilded(c) and not PLANTS[name] then
		p.Reflectance = 0.2
		return true
	end
	local feel = own[name] or ALL[name]
	if not feel then
		return false
	end
	-- (Lawn and paving are both "Tile": the green ones are the lawn.)
	if name == "Tile" and green(c) then
		feel = ALL.Grass
	end
	p.Material = feel.material
	if feel.shine then
		p.Reflectance = math.max(p.Reflectance, feel.shine)
	end
	if feel.tone then
		p.Color = feel.tone(c)
	end
	return true
end

-- All of `place`, built of what it should be. `name`: which place it is.
function Finish.on(place: Instance, name: string): number
	local own = PLACES[name] or {}
	local count = 0
	local function walk(from: Instance)
		for _, d in from:GetChildren() do
			if d:IsA("BasePart") then
				if finish(d, own) then
					count += 1
					-- (The plastic studs were for when it was plastic.)
					for _, t in d:GetChildren() do
						if t:IsA("Texture") and t.Name == "Studs" then
							t:Destroy()
						end
					end
				end
			end
			if not apart(d) then
				walk(d)
			end
		end
	end
	walk(place)
	return count
end

return Finish
