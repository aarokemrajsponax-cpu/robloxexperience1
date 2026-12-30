--!strict
-- Builds one base: a slate-and-glass house lit in violet, with training down the left, the pet
-- collection at the back, cocoons hatching down the right, and a pad out front where money waits.
-- Everything is placed from Shared/Plot. Words that change are found by name (Services/Bases).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Scenery = require(script.Parent.Scenery)

local Base = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local shade = Palette.shade
local Neon = Enum.Material.Neon
local Glass = Enum.Material.Glass
local F = Plot.FLOOR
local H = Plot.HALL
local WALL = shade(Palette.SlateLight, -0.08) -- (the big faces outside)

Base.COLOUR = { speed = Palette.Glow, strength = Palette.Yellow, power = Palette.Red, grip = Palette.Lime } :: { [string]: Color3 }
Base.TITLE = { speed = "Speed", strength = "Strength", power = "Power", grip = "Grip" } :: { [string]: string }

-- What you train on, standing at `c` and facing +X (into the room).
local EQUIPMENT: { [string]: (m: Instance, c: CFrame) -> () } = {}
function EQUIPMENT.speed(m, c) -- a treadmill
	Kit.block(m, "Deck", V(6.4, 0.7, 3.4), c * CF(0, 0.6, 0), Palette.Slate, { shadow = false })
	for _, x in { -3.2, 3.2 } do
		Kit.cylinder(m, "Roller", 0.7, 3.4, c * CF(x, 0.6, 0) * A(math.rad(90), 0, 0), Palette.Slate, { shadow = false })
	end
	Kit.block(m, "Belt", V(6.6, 0.12, 2.5), c * CF(0, 1, 0), Palette.Ink, { shadow = false })
	for k = -1, 1 do
		Kit.block(m, "Tread", V(0.16, 0.14, 2.5), c * CF(k * 2, 1.01, 0), Palette.Glow, { material = Neon, shadow = false })
	end
	for _, z in { -1.5, 1.5 } do
		Kit.block(m, "Rail", V(6.6, 0.2, 0.3), c * CF(0, 1, z), Palette.Trim, { shadow = false })
		Kit.cylinder(m, "Post", 0.42, 4.4, c * CF(3.1, 2.8, z) * A(0, 0, math.rad(-8)), Palette.Trim, { shadow = false })
		Kit.cylinder(m, "Grip", 0.4, 2.4, c * CF(2.3, 4.2, z) * A(0, 0, math.rad(90)), Palette.Ink, { shadow = false })
	end
	Kit.block(m, "Console", V(0.4, 1.9, 3.6), c * CF(3.45, 5.3, 0) * A(0, 0, math.rad(-14)), Palette.Trim, { shadow = false })
	Kit.block(m, "Screen", V(0.3, 1.4, 3), c * CF(3.35, 5.3, 0) * A(0, 0, math.rad(-14)), Palette.Glow, { material = Neon, shadow = false })
end
function EQUIPMENT.strength(m, c) -- a rack with a bar to pull up on, and a loaded barbell waiting
	for _, z in { -2.4, 2.4 } do
		Kit.block(m, "Foot", V(4, 0.5, 0.8), c * CF(0, 0.5, z), Palette.Ink, { shadow = false })
		Kit.block(m, "Post", V(0.6, 8, 0.6), c * CF(0, 4.4, z), Palette.Slate, { shadow = false })
		Kit.block(m, "PostCap", V(0.8, 0.3, 0.8), c * CF(0, 8.5, z), Palette.Gold, { shine = 0.12, shadow = false })
		-- (The barbell's on the floor behind.)
		Kit.cylinder(m, "Plate", 2.6, 0.5, c * CF(-2.6, 1.6, z * 0.9) * A(math.rad(90), 0, 0), Palette.Ink, { shadow = false })
		Kit.cylinder(m, "Plate", 1.9, 0.4, c * CF(-2.6, 1.6, z * 0.9 + (if z > 0 then 0.4 else -0.4)) * A(math.rad(90), 0, 0), Palette.Yellow, { shadow = false })
	end
	Kit.cylinder(m, "Barbell", 0.3, 6.4, c * CF(-2.6, 1.6, 0) * A(math.rad(90), 0, 0), Palette.Lilac, { shine = 0.2, shadow = false })
	Kit.cylinder(m, "Bar", 0.42, 5.6, c * CF(0, 8.2, 0) * A(math.rad(90), 0, 0), Palette.Yellow, { shadow = false, shine = 0.15 })
	Kit.block(m, "Brace", V(0.4, 0.4, 4.6), c * CF(0, 1.6, 0), Palette.SlateLight, { shadow = false })
end
function EQUIPMENT.power(m, c) -- a punching bag
	Kit.cylinder(m, "Foot", 3.4, 0.6, c * CF(-1, 0.5, 0), Palette.Ink, { shadow = false })
	Kit.cylinder(m, "FootRim", 3.7, 0.3, c * CF(-1, 0.4, 0), Palette.Red, { material = Neon, shadow = false })
	Kit.cylinder(m, "Post", 0.6, 8.6, c * CF(-2.2, 4.6, 0), Palette.Slate, { shadow = false })
	Kit.block(m, "Arm", V(3.4, 0.4, 0.4), c * CF(-0.8, 8.7, 0), Palette.Slate, { shadow = false })
	Kit.block(m, "ArmBrace", V(2.4, 0.3, 0.3), c * CF(-1.5, 7.9, 0) * A(0, 0, math.rad(42)), Palette.Slate, { shadow = false })
	Kit.block(m, "Chain", V(0.16, 1, 0.16), c * CF(0.6, 8, 0), Palette.Lilac, { shadow = false })
	Kit.cylinder(m, "Bag", 2.1, 4.8, c * CF(0.6, 5, 0), Palette.Red, { shine = 0.05, shadow = false })
	for _, y in { 3.4, 6.6 } do
		Kit.cylinder(m, "Band", 2.2, 0.5, c * CF(0.6, y, 0), Palette.Ink, { shadow = false })
	end
	-- (A pair of gloves, hung on the post.)
	for _, z in { -0.55, 0.55 } do
		Kit.ball(m, "Glove", 1.05, c * CF(-1.7, 5.4, z), Palette.Red, { shadow = false })
		Kit.cylinder(m, "Cuff", 0.7, 0.5, c * CF(-1.75, 6, z), Palette.White, { shadow = false })
	end
end
function EQUIPMENT.grip(m, c) -- a giant hand gripper
	Kit.cylinder(m, "Foot", 4, 0.6, c * CF(0, 0.5, 0), Palette.Ink, { shadow = false })
	Kit.cylinder(m, "FootRim", 4.3, 0.3, c * CF(0, 0.4, 0), Palette.Lime, { material = Neon, shadow = false })
	for _, x in { -0.5, 0, 0.5 } do
		Kit.cylinder(m, "Coil", if x == 0 then 1.9 else 1.6, 0.42, c * CF(x, 1.9, 0) * A(0, 0, math.rad(90)), Palette.Lilac, { shine = 0.2, shadow = false })
	end
	for _, s in { -1, 1 } do
		local arm = c * CF(0, 3.9, s * 1.1) * A(s * math.rad(16), 0, 0)
		Kit.cylinder(m, "Handle", 0.85, 4, arm, Palette.Lime, { shadow = false })
		for _, y in { -0.6, 0.5, 1.6 } do
			Kit.cylinder(m, "Ridge", 1, 0.3, arm * CF(0, y, 0), shade(Palette.Lime, -0.25), { shadow = false })
		end
		Kit.ball(m, "End", 1.15, arm * CF(0, 2.2, 0), Palette.Ink, { shadow = false })
	end
end

local function station(parent: Instance, inside: Instance, c: CFrame, kind: string, k: number)
	local colour = Base.COLOUR[kind]
	local m = Kit.model(parent, "Station" .. k)
	m:SetAttribute("Station", kind)
	Kit.block(m, "Stand", V(9.4, 0.4, 9), c * CF(0, 0.2, 0), Palette.Slate, { solid = true, shadow = false })
	for _, z in { -4.4, 4.4 } do
		Kit.block(m, "Edge", V(9.6, 0.5, 0.3), c * CF(0, 0.24, z), colour, { material = Neon, shadow = false })
	end
	Kit.block(m, "Edge", V(0.3, 0.5, 9), c * CF(4.7, 0.24, 0), colour, { material = Neon, shadow = false })
	-- The lit niche behind it, and its name.
	local back = c * CF(-5.6, 0, 0)
	Scenery.niche(inside, back * A(0, math.rad(-90), 0), 7.6, 13, colour, shade(Palette.Slate:Lerp(colour, 0.34), -0.12))
	-- (The name's on the front of a canopy, so the machine under it never hides the level. A sign's
	-- words are on its -Z side: turned to face into the room.)
	Kit.block(inside, "Canopy", V(4.2, 0.5, 8.4), back * CF(2.2, 13.4, 0), Palette.Slate, { shadow = false })
	local face = back * CF(4.3, 11.7, 0) * A(0, math.rad(-90), 0)
	Scenery.sign(m, "Board", V(7, 3.6, 0.3), face, {
		{ name = "Name", text = Base.TITLE[kind], size = 56, y = 0.04, high = 0.5 },
		{ name = "Level", text = "Level 0", size = 42, colour = shade(colour, 0.35), y = 0.52, high = 0.4 },
	}, colour)
	EQUIPMENT[kind](inside, c * CF(0.6, 0.2, 0))
	-- (Where whoever is training stands, and what the "train" prompt hangs on.)
	local spot = Kit.block(m, "Spot", V(1, 1, 1), c * CF(1, 3, 0), Palette.White, { fade = 1, shadow = false })
	spot:SetAttribute("Prompt", "train")
	spot:SetAttribute("What", kind)
end

local function nest(parent: Instance, inside: Instance, c: CFrame, k: number)
	local m = Kit.model(parent, "Nest" .. k)
	-- (Ten of them in eight houses: as few pieces as look right, and only the stand itself is there from afar.)
	Kit.cylinder(inside, "Foot", 6.4, 0.7, c * CF(0, 0.35, 0), Palette.Slate, { shadow = false })
	Kit.cylinder(m, "Stand", 4.2, 2.2, c * CF(0, 1.5, 0), Palette.Trim, { solid = true, shadow = false })
	Kit.cylinder(inside, "StandRim", 4.9, 0.36, c * CF(0, 2.45, 0), Palette.Gold, { shine = 0.12, shadow = false })
	Kit.cylinder(inside, "Cushion", 4.4, 0.34, c * CF(0, 2.72, 0), shade(Palette.Violet, -0.5), { shadow = false })
	if Plot.raised(k) then
		-- (The wall behind each is a lit niche.)
		Scenery.niche(inside, c * CF(3.6, -0.6, 0) * A(0, math.rad(90), 0), 5.6, 9.4, Palette.Violet, shade(Palette.Violet, -0.55))
	end
	local spot = Kit.block(m, "Spot", V(1, 1, 1), c * CF(0, 5.4, 0), Palette.White, { fade = 1, shadow = false })
	spot:SetAttribute("Prompt", "open")
	spot:SetAttribute("What", k)
	Scenery.sign(m, "Timer", V(3.8, 1.3, 0.3), c * CF(-2.6, 1.6, 0) * A(0, math.rad(90), 0), {
		{ name = "Time", text = "Empty", size = 34, colour = Palette.Lilac, y = 0, high = 1 },
	}, Palette.Violet)
end

function Base.build(parent: Instance, frame: CFrame, k: number): Model
	local m = Kit.model(parent, "Base" .. k)
	m:SetAttribute("Base", k)
	-- What's only there to be looked at from indoors is kept apart: a screen puts it away while its player
	-- is too far off to see it (Views/Near). `small` is the same, for the little things outside.
	local inside = Kit.group(m, "Inside", frame * V(0, 6, -40), 105)
	local small = Kit.group(m, "Small", frame * V(0, 6, -20), 130)
	-- Parts are placed from the front edge: `at(x, y, z)`.
	local function at(x: number, y: number, z: number): CFrame
		return frame * CF(x, y, z)
	end
	local function block(name: string, x: { number }, y: { number }, z: { number }, colour: Color3, look: Kit.Look?): Part
		return Kit.block(m, name, V(x[2] - x[1], y[2] - y[1], z[2] - z[1]), at((x[1] + x[2]) / 2, (y[1] + y[2]) / 2, (z[1] + z[2]) / 2), colour, look)
	end
	local function indoors(name: string, x: { number }, y: { number }, z: { number }, colour: Color3, look: Kit.Look?): Part
		local p = block(name, x, y, z, colour, look)
		p.Parent = inside
		return p
	end
	local wall: Kit.Look = { solid = true, shadow = false }
	local strip: Kit.Look = { material = Neon, shadow = false }
	local pane: Kit.Look = { material = Glass, fade = 0.55, solid = true, shadow = false }
	local top = F + H.high

	-- The yard: a low wall with rails, a path, planters and trees.
	block("Path", { -7, 7 }, { 0, 0.3 }, { -14, 0 }, Palette.PathLight, { studs = "T", solid = true, shadow = false })
	for n = 0, 2 do
		block("PathLine", { -6.4, 6.4 }, { 0.22, 0.33 }, { -2.7 - n * 4.4, -2.4 - n * 4.4 }, Palette.Slate, { shadow = false })
	end
	for _, s in { -1, 1 } do
		block("Paving", { math.min(s * 7, s * 26), math.max(s * 7, s * 26) }, { 0, 0.24 }, { -17, -2 }, Palette.Path, { studs = "T", solid = true, shadow = false })
		block("Kerb", { s * 6.8 - 0.4, s * 6.8 + 0.4 }, { 0, 0.5 }, { -14.6, -1 }, Palette.Trim, { shadow = false })
		block("Kerb", { s * 26 - 0.4, s * 26 + 0.4 }, { 0, 0.5 }, { -17, -2.4 }, Palette.Trim, { shadow = false })
		-- The wall along the front: pale stone between capped piers, a clipped hedge in flower behind it.
		block("Fence", { math.min(s * 9, s * 35), math.max(s * 9, s * 35) }, { 0.5, 1.9 }, { -0.6, 0.6 }, Palette.Trim, wall)
		block("FenceFoot", { math.min(s * 9, s * 35), math.max(s * 9, s * 35) }, { 0, 0.5 }, { -0.8, 0.8 }, Palette.Slate, { shadow = false })
		block("FenceCap", { math.min(s * 9, s * 35), math.max(s * 9, s * 35) }, { 1.9, 2.25 }, { -0.85, 0.85 }, Palette.Slate, { shadow = false })
		Scenery.hedge(m, at(s * 22, 0, -1.7), 25.6, 3.2, 1.7, Palette.Blossom, small)
		for n, x in { 8, 17.4, 26.7, 36 } do
			local gate = n == 1
			block("Pillar", { s * x - 1.1, s * x + 1.1 }, { 0, if gate then 4.4 else 3 }, { -1.1, 1.1 }, Palette.Trim, wall)
			block("PillarCap", { s * x - 1.4, s * x + 1.4 }, { if gate then 4.4 else 3, if gate then 4.8 else 3.4 }, { -1.4, 1.4 }, Palette.Slate, { shadow = false })
			if gate then
				block("PillarBand", { s * x - 1.2, s * x + 1.2 }, { 3.5, 3.8 }, { -1.2, 1.2 }, Palette.Gold, { shine = 0.12, shadow = false })
				Scenery.lantern(m, at(s * x, 4.8, 0), 1.05)
			else
				Kit.ball(m, "PillarBall", 1.7, at(s * x, 4, 0), Palette.Trim, { shadow = false })
			end
		end
		Scenery.plant(small, at(s * 12.8, 0, -16.6), 1.15)
		-- (The plot's own hedge, down each side to the back.)
		Scenery.hedge(m, at(s * 37, 0, -43) * A(0, math.rad(90), 0), 82, 3.4, 2)
		-- A tree in a round bed of flowers.
		local bed = at(s * 31.4, 0, -10)
		Kit.cylinder(m, "BedRim", 8.6, 0.7, bed * CF(0, 0.35, 0), Palette.Trim, { shadow = false })
		Kit.cylinder(m, "Hedge", 7.8, 0.4, bed * CF(0, 0.6, 0), shade(Palette.Leaf, 0.08), { shadow = false })
		Scenery.tree(m, bed * CF(0, 0.4, 0) * A(0, s + k, 0), 0.92, if s > 0 then Palette.Blossom else nil)
		for n = 1, 5 do
			local a = n / 5 * math.pi * 2 + k
			Kit.ball(small, "Flower", 1 + (n % 2) * 0.2, bed * CF(math.sin(a) * 2.9, 1, math.cos(a) * 2.9), if n % 2 == 0 then Palette.White elseif s > 0 then Palette.Violet else Palette.Blossom, { shadow = false })
		end
	end
	-- Four wide steps, their edges lit.
	for n = 1, 4 do
		block("Step", { -9 + n * 0.4, 9 - n * 0.4 }, { 0, n * F / 4 }, { H.front, -13 - n * 1.5 }, Palette.Trim, { solid = true, shadow = false })
		block("StepGlow", { -9 + n * 0.4, 9 - n * 0.4 }, { n * F / 4 - 0.14, n * F / 4 + 0.05 }, { -13.1 - n * 1.5, -12.95 - n * 1.5 }, Palette.Violet, strip)
	end

	-- (And a stepped wall up either side, with a warm light along it.)
	for _, s in { -1, 1 } do
		for n = 0, 1 do
			local far, near, high = H.front + n * 3.1, H.front + (n + 1) * 3.1, 3 - n * 1.3
			block("Cheek", { s * 9.7 - 0.9, s * 9.7 + 0.9 }, { 0, high }, { far, near }, Palette.Trim, wall)
			block("CheekGlow", { s * 9.7 - 0.95, s * 9.7 + 0.95 }, { high - 0.75, high - 0.3 }, { near - 0.3, near + 0.05 }, Palette.Warm, strip)
		end
	end

	-- The floor and the hall's walls.
	block("Under", { -35, 35 }, { 0, F - 0.54 }, { -77, -19 }, Palette.Slate, wall)
	for i = -2, 1 do
		for n = 0, 3 do
			block("Floor", { i * 17, i * 17 + 17 }, { F - 0.5, F }, { -76 + n * 14, -62 + n * 14 }, if (i + n) % 2 == 0 then Palette.Floor else Palette.FloorLight, { studs = "T", solid = true, shadow = false })
		end
	end
	for _, s in { -1, 1 } do
		local x = s * 34.5
		block("Wall", { x - 0.5, x + 0.5 }, { F, top }, { H.back, H.front }, WALL, wall)
		block("Lining", { math.min(s * 33.6, s * 34), math.max(s * 33.6, s * 34) }, { F, top }, { H.back, H.front }, Palette.Lining, { shadow = false })
		-- A gallery along each side, with a rail and a line of light under it.
		local inner, outer = s * 29, s * 34
		block("Gallery", { math.min(inner, outer), math.max(inner, outer) }, { F + 14, F + 15 }, { H.back, H.front - 1 }, Palette.Trim, wall)
		indoors("GalleryGlow", { inner - 0.15, inner + 0.15 }, { F + 13.8, F + 14.1 }, { H.back, H.front - 1 }, if s < 0 then Palette.Glow else Palette.Violet, strip)
		indoors("GalleryRail", { inner - 0.2, inner + 0.2 }, { F + 17, F + 17.4 }, { H.back, H.front - 1 }, Palette.Gold, { shine = 0.12, shadow = false })
		indoors("GalleryPane", { inner - 0.06, inner + 0.06 }, { F + 15, F + 17 }, { H.back, H.front - 1 }, Palette.Cloud, { material = Glass, fade = 0.7, shadow = false }).CanQuery = false
		for n = 0, 4 do
			if n < 4 then
				indoors("RailPost", { inner - 0.2, inner + 0.2 }, { F + 15, F + 17 }, { H.back + 6 + n * 14, H.back + 6.4 + n * 14 }, Palette.Slate, { shadow = false })
				Scenery.window(inside, at(s * 33.4, F + 15.5, -28.5 - n * 11.4) * A(0, math.rad(s * 90), 0), 3.6, 3.7)
			end
			indoors("Column", { s * 33.4 - 0.5, s * 33.4 + 0.5 }, { F + 1, F + 13 }, { -26.4 - n * 10, -25.6 - n * 10 }, Palette.Warm, strip)
		end
		-- (Green, spilling over the rail at either end of it.)
		for _, z in { -23.6, -70.6 } do
			Scenery.ivy(inside, at(s * 28.8, F + 15.2, z) * A(0, math.rad(90), 0), 6, 1, "Vine")
		end
	end
	block("Wall", { -35, 35 }, { F, top }, { H.back - 1, H.back }, WALL, wall)
	-- Outside: a plinth, a pale band under the roof, and lit windows between ribs.
	for _, s in { -1, 1 } do
		local function side(name: string, out: number, y: { number }, z: { number }, colour: Color3, look: Kit.Look)
			block(name, { math.min(s * 34.9, s * (35 + out)), math.max(s * 34.9, s * (35 + out)) }, y, z, colour, look)
		end
		side("Plinth", 0.7, { 0, F + 2 }, { H.back - 1, H.front - 0.6 }, Palette.Slate, { shadow = false })
		side("Band", 0.8, { top - 1.6, top - 0.4 }, { H.back - 1, H.front - 0.8 }, Palette.Trim, { shadow = false })
		for n = 0, 3 do
			local z = H.front - 3 - n * (H.front - 4 - H.back) / 3
			side("Rib", 0.6, { F + 2, top - 1.6 }, { z - 0.7, z + 0.7 }, Palette.Trim, { shadow = false })
			if n < 3 then
				local mid = z - (H.front - 4 - H.back) / 6
				Scenery.window(m, at(s * 35.15, F + 4.4, mid) * A(0, math.rad(-s * 90), 0), 6.6, 12.4, small)
			end
		end
	end
	block("Plinth", { -35.7, 35.7 }, { 0, F + 2 }, { H.back - 1.7, H.back - 0.9 }, Palette.Slate, { shadow = false })
	block("Band", { -35.8, 35.8 }, { top - 1.6, top - 0.4 }, { H.back - 1.8, H.back - 0.9 }, Palette.Trim, { shadow = false })
	for n = -1, 1 do
		Scenery.window(m, at(n * 20, F + 4.4, H.back - 1.15), 8, 12.6, small)
	end
	for _, x in { -33.6, -10, 10, 33.6 } do
		block("Rib", { x - 0.8, x + 0.8 }, { F + 2, top - 1.6 }, { H.back - 1.6, H.back - 0.9 }, Palette.Trim, { shadow = false })
	end
	block("Lining", { -34, 34 }, { F, top }, { H.back, H.back + 0.3 }, Palette.Lining, { shadow = false })

	-- The front: a lit gateway, and a wide window either side of it with a line of light all round.
	for _, s in { -1, 1 } do
		local near, far = s * 9.5, s * 35
		local lo, hi = math.min(near, far), math.max(near, far)
		local function front(name: string, x: { number }, y: { number }, z: { number }, colour: Color3, look: Kit.Look)
			block(name, { math.min(s * x[1], s * x[2]), math.max(s * x[1], s * x[2]) }, y, { H.front + z[1], H.front + z[2] }, colour, look)
		end
		front("Sill", { 9.5, 35 }, { 0, F + 2 }, { -0.6, 0.6 }, Palette.Slate, wall)
		front("Header", { 9.5, 35 }, { top - 4, top + 1 }, { -0.8, 0.8 }, WALL, wall)
		front("Window", { 9.5, 35 }, { F + 2, top - 4 }, { -0.2, 0.2 }, Palette.Violet, pane)
		front("Pier", { 9.4, 11.9 }, { F + 2, top - 4 }, { -0.95, 1 }, Palette.Slate, { shadow = false })
		front("Pier", { 33.7, 35.4 }, { 0, top + 1 }, { -0.9, 1.3 }, Palette.Trim, { shadow = false })
		for n = 0, 2 do
			front("Mullion", { 17 + n * 5.3, 17.4 + n * 5.3 }, { F + 2, top - 4 }, { -0.45, 0.45 }, Palette.Slate, { shadow = false })
		end
		front("Mullion", { 12, 33.5 }, { F + 11.6, F + 12 }, { -0.4, 0.4 }, Palette.Slate, { shadow = false })
		front("Cornice", { 9.6, 33.6 }, { top - 3.9, top - 3.5 }, { 0.8, 1.2 }, Palette.Gold, { shine = 0.12, shadow = false })
		-- (Curtains, drawn back.)
		front("Curtain", { 12.2, 14.6 }, { F + 2.4, top - 4 }, { -1.3, -0.8 }, shade(Palette.Violet, -0.3), { shadow = false })
		front("Curtain", { 30.8, 33.2 }, { F + 2.4, top - 4 }, { -1.3, -0.8 }, shade(Palette.Violet, -0.3), { shadow = false })
		front("Pelmet", { 11.8, 33.6 }, { top - 5, top - 3.8 }, { -1.5, -0.7 }, Palette.Trim, { shadow = false })
		local lit = if s < 0 then Palette.Violet else Palette.Warm
		front("WindowGlow", { 12, 33.5 }, { F + 2, F + 2.35 }, { 0.4, 0.9 }, lit, strip)
		front("WindowGlow", { 12, 33.5 }, { top - 4.35, top - 4 }, { 0.4, 0.9 }, lit, strip)
		front("WindowGlow", { 12, 12.35 }, { F + 2.35, top - 4.35 }, { 0.4, 0.9 }, lit, strip)
		front("WindowGlow", { 33.15, 33.5 }, { F + 2.35, top - 4.35 }, { 0.4, 0.9 }, lit, strip)
		block("Eave", { lo - 0.6, hi + 0.6 }, { top + 1, top + 1.8 }, { H.front - 1.6, H.front + 2 }, Palette.Trim, { shadow = false })
		block("EaveGlow", { lo - 0.4, hi + 0.4 }, { top + 0.7, top + 1 }, { H.front + 1.4, H.front + 1.8 }, Palette.Violet, strip)
		-- A trough of flowers under the window, and green coming down from the roof's corner.
		front("Trough", { 13, 33 }, { 0, 2.3 }, { 0.6, 2.8 }, Palette.Trim, wall)
		front("TroughBand", { 12.8, 33.2 }, { 1.9, 2.4 }, { 0.6, 3 }, Palette.Slate, { shadow = false })
		for n = 0, 4 do
			local x = s * (15 + n * 4)
			Kit.egg(m, "Bush", V(5, 2.7, 2.3), at(x, 2.6, H.front + 1.7), if n % 2 == 0 then shade(Palette.Leaf, 0.04) else shade(Palette.Leaf, 0.16), { shadow = false })
			Kit.ball(small, "Flower", 1, at(x - s * 0.8, 3.7, H.front + 2.1), if n % 2 == 0 then Palette.Blossom else Palette.White, { shadow = false })
			Kit.ball(small, "Flower", 0.8, at(x + s * 1, 3.5, H.front + 2.4), if n % 2 == 0 then Palette.White else Palette.Violet, { shadow = false })
		end
		Scenery.ivy(m, at(s * 29.8, top + 1.9, H.front + 1.9), 10, 1.2)
		-- The gateway's sides: a white post, a violet line inside it, a warm lamp outside.
		front("Gate", { 7.5, 9.5 }, { F, F + 9 }, { -1.4, 1.8 }, Palette.Trim, wall)
		front("GateFoot", { 7.3, 9.8 }, { F, F + 1.2 }, { -1.6, 2 }, Palette.Slate, { shadow = false })
		front("GateBand", { 7.4, 9.7 }, { F + 8.7, F + 9.2 }, { -1.5, 1.9 }, Palette.Gold, { shine = 0.12, shadow = false })
		front("GateGlow", { 7.1, 7.5 }, { F, F + 9 }, { -0.4, 0.6 }, Palette.Violet, strip)
		front("GateLamp", { 10.3, 11 }, { F + 3, F + 11 }, { 1, 1.4 }, Palette.Warm, strip)
	end
	-- ...and its round head. (The wall round it is made up of pieces that reach as far as the corners.)
	local spring = at(0, F + 9, H.front + 0.2)
	Kit.arch(m, "Gate", 17, 2, 3.2, spring, Palette.Trim, 13, { shadow = false })
	Kit.arch(m, "GateGlow", 14.6, 0.4, 1, spring * CF(0, 0, -0.1), Palette.Violet, 13, strip)
	for n = 1, 9 do
		local a = (n - 0.5) / 9 * math.pi
		local far = 9.5 / math.max(math.abs(math.cos(a)), math.sin(a)) + 1
		Kit.block(m, "Header", V(far - 9, 4.6, 1.6), at(0, F + 9, H.front) * A(0, 0, a) * CF((far + 9) / 2, 0, 0), WALL, { shadow = false })
	end
	Kit.block(m, "Keystone", V(2.2, 3, 3.8), at(0, F + 17.9, H.front + 0.2), Palette.Gold, { shine = 0.12, shadow = false })
	block("Eave", { -9, 9 }, { top + 1, top + 1.8 }, { H.front - 1.6, H.front + 2 }, Palette.Trim, { shadow = false })
	block("EaveGlow", { -9, 9 }, { top + 0.7, top + 1 }, { H.front + 1.4, H.front + 1.8 }, Palette.Violet, strip)
	-- A balcony over it.
	block("Balcony", { -17, 17 }, { top + 4.2, top + 4.6 }, { H.front + 1, H.front + 1.5 }, Palette.Trim, { shadow = false })
	for n = 0, 8 do
		block("Baluster", { -16.3 + n * 4, -15.7 + n * 4 }, { top + 1.8, top + 4.2 }, { H.front + 1, H.front + 1.5 }, Palette.Trim, { shadow = false })
	end
	for _, s in { -1, 1 } do
		block("BalconyPost", { s * 17.6 - 0.7, s * 17.6 + 0.7 }, { top + 1.8, top + 5.2 }, { H.front + 0.6, H.front + 1.9 }, Palette.Trim, { shadow = false })
		Kit.ball(m, "BalconyBall", 1.4, at(s * 17.6, top + 5.8, H.front + 1.25), Palette.Gold, { shine = 0.12, shadow = false })
	end
	block("Header", { -9.5, 9.5 }, { F + 18.3, top + 1 }, { H.front - 0.8, H.front + 0.8 }, WALL, wall)

	-- The roof: gardens round a glass middle, and a storey over the door with the crown on it.
	local ceiling = shade(Palette.Lining, -0.12)
	local function roof(x: { number }, z: { number })
		block("Roof", x, { top, top + 1 }, z, Palette.SlateLight, wall)
		block("Ceiling", { math.max(x[1], -34.2), math.min(x[2], 34.2) }, { top - 0.2, top }, { math.max(z[1], H.back - 0.2), z[2] }, ceiling, { shadow = false })
	end
	roof({ -35, 35 }, { -36, H.front - 0.8 })
	roof({ -35, 35 }, { -77, -60 })
	local lawn: Kit.Look = { shadow = false }
	block("Grass", { -33.4, 33.4 }, { top + 1, top + 1.4 }, { -75.6, -62 }, Palette.GrassLight, lawn)
	block("SkyRim", { -17, 17 }, { top + 1, top + 1.9 }, { -61, -60 }, Palette.Trim, { shadow = false })
	block("Parapet", { -35.6, 35.6 }, { top + 0.8, top + 2.2 }, { -77.8, -76.4 }, Palette.Trim, { shadow = false })
	for _, s in { -1, 1 } do
		roof({ math.min(s * 16, s * 35), math.max(s * 16, s * 35) }, { -60, -36 })
		block("Grass", { math.min(s * 18, s * 33.4), math.max(s * 18, s * 33.4) }, { top + 1, top + 1.3 }, { -62, -38 }, Palette.Grass, lawn)
		block("SkyRim", { s * 16.5 - 0.5, s * 16.5 + 0.5 }, { top + 1, top + 1.9 }, { -61, -36 }, Palette.Trim, { shadow = false })
		block("Parapet", { s * 35 - 0.6, s * 35 + 0.6 }, { top + 0.8, top + 2.2 }, { -77, H.front - 1.6 }, Palette.Trim, { shadow = false })
		block("SkyBar", { s * 5.4 - 0.25, s * 5.4 + 0.25 }, { top + 0.6, top + 1 }, { -60, -36 }, Palette.Trim, { shadow = false })
		block("RoofGlow", { s * 16 - 0.2, s * 16 + 0.2 }, { top - 0.5, top - 0.2 }, { -60, -36 }, Palette.Glow, strip)
		Scenery.bush(m, at(s * 25, top + 1.2, -69) * A(0, s, 0), 1.3)
	end
	for _, z in { -60, -36 } do
		block("RoofGlow", { -16, 16 }, { top - 0.5, top - 0.2 }, { z - 0.2, z + 0.2 }, Palette.Glow, strip)
	end
	block("Skylight", { -16, 16 }, { top + 0.3, top + 0.6 }, { -60, -36 }, Palette.Cloud, { material = Glass, fade = 0.8, shadow = false }).CanQuery = false
	block("Upper", { -17, 17 }, { top + 1, top + 13 }, { -36, -24 }, WALL, wall)
	block("UpperWindow", { -14.6, 14.6 }, { top + 2.4, top + 11.4 }, { -24, -23.7 }, Palette.Violet, { material = Glass, fade = 0.25, shadow = false })
	block("UpperWindow", { -12, 12 }, { top + 3.6, top + 10.6 }, { -36.2, -36 }, Palette.Warm, { material = Neon, fade = 0.35, shadow = false })
	for _, s in { -1, 1 } do
		Scenery.window(m, at(s * 17.15, top + 3, -30) * A(0, math.rad(-s * 90), 0), 5.4, 8, small)
		block("UpperPost", { s * 15.9 - 1.3, s * 15.9 + 1.3 }, { top + 1, top + 13 }, { -24, -22.8 }, Palette.Trim, { shadow = false })
		block("UpperPost", { s * 7.4 - 0.6, s * 7.4 + 0.6 }, { top + 1, top + 13 }, { -24, -23.2 }, Palette.Slate, { shadow = false })
	end
	block("UpperEave", { -19, 19 }, { top + 13, top + 14 }, { -37.6, -21.4 }, Palette.Trim, { shadow = false })
	block("Grass", { -17.6, 17.6 }, { top + 14, top + 14.3 }, { -36.4, -22.8 }, Palette.GrassLight, lawn)
	block("UpperCornice", { -17.2, 17.2 }, { top + 11.7, top + 12.1 }, { -23.9, -23.5 }, Palette.Gold, { shine = 0.12, shadow = false })
	Scenery.ivy(m, at(-15, top + 13.9, -21.4), 7, 1.1)
	block("UpperGlow", { -18.6, 18.6 }, { top + 12.6, top + 13 }, { -22, -21.6 }, Palette.Violet, strip)
	Scenery.crown(m, at(0, top + 6.6, -22.9) * A(0, math.pi, 0), 9)
	Scenery.sapling(m, at(9, top + 14, -31), 0.62)
	for _, s in { -1, 1 } do
		block("Terrace", { math.min(s * 19, s * 34), math.max(s * 19, s * 34) }, { top + 3.4, top + 3.8 }, { -22.2, -21.8 }, Palette.Slate, { shadow = false })
		for n = 0, 2 do
			block("TerracePost", { s * (19.5 + n * 7) - 0.2, s * (19.5 + n * 7) + 0.2 }, { top + 1, top + 3.6 }, { -22.2, -21.8 }, Palette.Slate, { shadow = false })
		end
		Scenery.sapling(m, at(s * 27, top + 1, -29) * A(0, s * 2, 0), 0.85, shade(Palette.Leaf, 0.06))
		Scenery.bush(m, at(s * 21, top + 1, -25), 0.9)
	end

	-- Inside: the crown in the floor, and another in its rings of light above.
	Kit.cylinder(inside, "RugEdge", 21, 0.12, at(0, F + 0.06, -43), Palette.Violet, { material = Neon, shadow = false })
	Kit.cylinder(inside, "Rug", 20, 0.2, at(0, F + 0.06, -43), Palette.Deep, { shadow = false })
	Kit.cylinder(inside, "RugLine", 18.4, 0.2, at(0, F + 0.09, -43), Palette.Gold, { shadow = false })
	Kit.cylinder(inside, "Rug", 17.8, 0.2, at(0, F + 0.12, -43), shade(Palette.Violet, -0.62), { shadow = false })
	Scenery.emblem(inside, at(0, F + 0.19, -43), 9.6)
	Kit.ring(inside, "Ring", 15, 0.6, 0.8, at(0, top - 2.4, -44), { Palette.Warm }, 20, { material = Neon, shadow = false })
	Kit.ring(inside, "RingRim", 16, 0.4, 0.5, at(0, top - 2.4, -44), { Palette.Gold }, 20, { shine = 0.12, shadow = false })
	for n = 1, 10 do
		local a = n / 10 * math.pi * 2
		Kit.egg(inside, "Crystal", V(0.5, 1.2, 0.5), at(math.sin(a) * 7.5, top - 3.5 - (n % 2) * 0.5, -44 + math.cos(a) * 7.5), Palette.Cloud, { material = Neon, fade = 0.15, shadow = false })
		if n % 5 == 1 or n % 5 == 3 then
			indoors("Hanger", { math.sin(a) * 7.5 - 0.06, math.sin(a) * 7.5 + 0.06 }, { top - 2, top + 0.6 }, { -44 + math.cos(a) * 7.5 - 0.06, -44 + math.cos(a) * 7.5 + 0.06 }, Palette.Gold, { shadow = false })
		end
	end
	Scenery.crown(inside, at(0, top - 2.2, -44) * A(0, math.pi, 0), 5)
	-- The ceiling: beams across it, and small lights let in between them.
	local beam = shade(Palette.Lining, 0.34)
	for _, z in { -25.4, -31 } do
		indoors("Beam", { -33.4, 33.4 }, { top - 0.8, top - 0.2 }, { z - 0.45, z + 0.45 }, beam, { shadow = false })
	end
	for _, z in { -35.6, -60.4 } do
		indoors("Beam", { -33.4, 33.4 }, { top - 0.9, top - 0.2 }, { z - 0.4, z + 0.4 }, Palette.Trim, { shadow = false })
	end
	for _, s in { -1, 1 } do
		indoors("Beam", { s * 16.4 - 0.4, s * 16.4 + 0.4 }, { top - 0.9, top - 0.2 }, { -60, -36 }, Palette.Trim, { shadow = false })
		for _, z in { -44, -52 } do
			indoors("Beam", { math.min(s * 16.8, s * 33.4), math.max(s * 16.8, s * 33.4) }, { top - 0.8, top - 0.2 }, { z - 0.45, z + 0.45 }, beam, { shadow = false })
		end
		for _, p in { { 24, -40 }, { 24, -48 }, { 24, -56 }, { 9, -28.2 }, { 24, -28.2 } } do
			Kit.cylinder(inside, "Downlight", 1.7, 0.2, at(s * p[1], top - 0.25, p[2]), Palette.Warm, { material = Neon, shadow = false })
		end
	end
	-- (Two lamps: one over the way in, one over the collection.)
	for n, z in { -34, -57 } do
		local lamp = block("Lamp", { -0.5, 0.5 }, { top - 1.2, top - 0.2 }, { z - 0.5, z + 0.5 }, Palette.Trim, { shadow = false })
		Kit.light(lamp, if n == 1 then shade(Palette.Warm, 0.6) else shade(Palette.Violet, 0.75), 1.1, 46)
	end
	-- Lines of light where the walls meet the ceiling and the floor, and up either side of the way in.
	indoors("Cove", { -33.4, 33.4 }, { top - 0.8, top - 0.45 }, { H.back + 0.3, H.back + 0.7 }, Palette.Violet, strip)
	indoors("Cove", { -33.4, 33.4 }, { top - 0.8, top - 0.45 }, { H.front - 1.2, H.front - 0.8 }, Palette.Violet, strip)
	indoors("Aisle", { -4.4, 4.4 }, { F, F + 0.05 }, { -32.9, H.front - 0.5 }, Palette.Slate, { shadow = false })
	for _, s in { -1, 1 } do
		indoors("Cove", { s * 33.4 - 0.2, s * 33.4 + 0.2 }, { top - 0.8, top - 0.45 }, { H.back + 0.7, H.front - 1.2 }, Palette.Violet, strip)
		indoors("Skirt", { s * 33.5 - 0.12, s * 33.5 + 0.12 }, { F + 0.62, F + 0.9 }, { H.back + 0.7, H.front - 1.2 }, if s < 0 then Palette.Glow else Palette.Violet, strip)
		indoors("Skirt", { math.min(s * 9.6, s * 33.4), math.max(s * 9.6, s * 33.4) }, { F + 0.1, F + 0.38 }, { H.front - 0.9, H.front - 0.6 }, Palette.Violet, strip)
		indoors("AisleGlow", { s * 4.55 - 0.15, s * 4.55 + 0.15 }, { F, F + 0.09 }, { -33.2, H.front - 0.5 }, Palette.Violet, strip)
	end

	-- By the door: a sofa and a little table of flowers one side, a cabinet of trophies the other.
	for _, b in { { x = { -27, -15 }, y = { 0.4, 1.5 }, z = { -26, -22 } }, { x = { -27, -15 }, y = { 1.2, 3.7 }, z = { -22.8, -21.7 } } } do
		indoors("Sofa", b.x, { F + b.y[1], F + b.y[2] }, b.z, Palette.Trim, { solid = true, shadow = false })
	end
	indoors("SofaFoot", { -26.6, -15.4 }, { F, F + 0.4 }, { -25.6, -22 }, Palette.WoodDark, { shadow = false })
	Kit.cylinder(inside, "Sofa", 1.1, 12, at(-21, F + 3.7, -22.25) * A(0, 0, math.rad(90)), Palette.Trim, { shadow = false })
	for _, x in { -27.4, -14.6 } do
		indoors("Sofa", { x - 0.6, x + 0.6 }, { F, F + 2.5 }, { -26.2, -21.7 }, Palette.Trim, { solid = true, shadow = false })
		Kit.cylinder(inside, "Sofa", 1.4, 4.5, at(x, F + 2.6, -23.95) * A(math.rad(90), 0, 0), Palette.Trim, { shadow = false })
	end
	for n = -1, 1 do
		indoors("Seat", { -21 + n * 4 - 1.92, -21 + n * 4 + 1.92 }, { F + 1.5, F + 2.1 }, { -26.2, -22.8 }, Palette.White, { shadow = false })
		if n ~= 0 then
			Kit.block(inside, "Cushion", V(2, 2, 0.7), at(-21 + n * 4.4, F + 3, -23.4) * A(math.rad(14), 0, math.rad(45)), if n < 0 then Palette.Violet else Palette.Gold, { shadow = false })
		end
	end
	Kit.cylinder(inside, "Table", 3.4, 0.36, at(-11.4, F + 2, -24), Palette.Wood, { solid = true, shadow = false })
	Kit.cylinder(inside, "TableLeg", 0.6, 1.8, at(-11.4, F + 0.9, -24), Palette.Gold, { shadow = false })
	Kit.cylinder(inside, "TableFoot", 2, 0.2, at(-11.4, F + 0.12, -24), Palette.Gold, { shadow = false })
	Kit.cylinder(inside, "Vase", 0.8, 1, at(-11.4, F + 2.7, -24), Palette.Violet, { shadow = false })
	for n = 1, 4 do
		Kit.ball(inside, "Flower", 0.85, at(-11.4 + math.sin(n * 1.7) * 0.5, F + 3.5 + (n % 2) * 0.35, -24 + math.cos(n * 1.7) * 0.5), if n % 2 == 0 then Palette.White else Palette.Blossom, { shadow = false })
	end
	indoors("Cabinet", { 13, 29 }, { F + 0.3, F + 3 }, { -23.4, -21.2 }, Palette.Trim, { solid = true, shadow = false })
	indoors("CabinetTop", { 12.7, 29.3 }, { F + 3, F + 3.35 }, { -23.7, -20.9 }, Palette.Wood, { shadow = false })
	for n = 0, 3 do
		indoors("CabinetDoor", { 13.4 + n * 3.9, 16.9 + n * 3.9 }, { F + 0.7, F + 2.7 }, { -23.55, -23.35 }, Palette.Lining, { shadow = false })
		Kit.ball(inside, "Knob", 0.36, at(if n % 2 == 0 then 16.4 + n * 3.9 else 13.9 + n * 3.9, F + 1.7, -23.65), Palette.Gold, { shadow = false })
	end
	for n = 0, 5 do
		local high = 1.5 + ((n * 3) % 4) * 0.16
		indoors("Book", { 14 + n * 0.46, 14.4 + n * 0.46 }, { F + 3.35, F + 3.35 + high }, { -23, -21.8 }, ({ Palette.Violet, Palette.Gold, Palette.Glow, Palette.Slate, Palette.Red, Palette.Mint })[n + 1], { shadow = false })
	end
	-- (A cup.)
	Kit.cylinder(inside, "Trophy", 1.3, 0.4, at(21, F + 3.55, -22.3), Palette.Slate, { shadow = false })
	Kit.cylinder(inside, "Trophy", 0.3, 0.9, at(21, F + 4.1, -22.3), Palette.Gold, { shine = 0.15, shadow = false })
	Kit.egg(inside, "Trophy", V(1.4, 1.5, 1.4), at(21, F + 5, -22.3), Palette.Gold, { shine = 0.15, shadow = false })
	Kit.cylinder(inside, "Trophy", 1.5, 0.3, at(21, F + 5.4, -22.3), Palette.Gold, { shine = 0.15, shadow = false })
	Scenery.plant(inside, at(26.6, F + 3.35, -22.3), 0.62)

	-- The collection: three steps of stands, a lit wall behind them.
	for n, row in Plot.Rows do
		local z = row.z
		local wide = (row.count * Plot.APART + 2) / 2
		block("Tier", { -wide, wide }, { F, F + row.high }, { math.max(z - 2.8, H.back), z + 2.8 }, if n % 2 == 1 then Palette.Slate else Palette.SlateLight, { solid = true, shadow = false })
		block("TierGlow", { -wide + 0.05, wide - 0.05 }, { F + row.high - 0.35, F + row.high - 0.05 }, { z + 2.7, z + 2.95 }, Palette.Glow, strip)
	end
	-- (Lit from behind, in a white frame.)
	block("Shelves", { -25.6, 25.6 }, { F, F + 14 }, { H.back + 0.3, H.back + 0.6 }, shade(Palette.Violet, -0.35), { shadow = false })
	block("Alcove", { -25.6, 25.6 }, { F + 14, F + 15.2 }, { H.back + 0.3, H.back + 1.7 }, Palette.Trim, { shadow = false })
	block("AlcoveGlow", { -23.6, 23.6 }, { F + 13.6, F + 14 }, { H.back + 0.6, H.back + 1.3 }, Palette.Violet, strip)
	for _, s in { -1, 1 } do
		Kit.cylinder(inside, "Alcove", 2.2, 13, at(s * 24.6, F + 7.5, H.back + 1.2), Palette.Trim, { shadow = false })
		for _, y in { 0.6, 13.6 } do
			indoors("AlcoveBand", { s * 24.6 - 1.4, s * 24.6 + 1.4 }, { F + y - 0.6, F + y + 0.4 }, { H.back + 0.3, H.back + 2.6 }, Palette.Gold, { shine = 0.12, shadow = false })
		end
		-- (Curtains drawn back from it, and a tall plant beside.)
		for n = 0, 2 do
			Kit.cylinder(inside, "Curtain", 1.3, 13.4, at(s * (22.6 - n * 0.9), F + 6.9, H.back + 0.9), shade(Palette.Violet, -0.12 - (n % 2) * 0.16), { shadow = false })
		end
		Scenery.plant(inside, at(s * 29.4, F, -72.6), 1.5)
		block("AlcoveGlow", { s * 23.4 - 0.2, s * 23.4 + 0.2 }, { F, F + 13.6 }, { H.back + 0.6, H.back + 1.3 }, Palette.Violet, strip)
	end
	-- (Small stars on the wall behind.)
	for n = 1, 14 do
		Kit.ball(inside, "Star", 0.24 + (n % 3) * 0.1, at(-16 + ((n * 7) % 15) * 2.25, F + 9.4 + ((n * 5) % 9) * 0.46, H.back + 0.66), if n % 4 == 0 then Palette.Gold else Palette.Cloud, { material = Neon, shadow = false })
	end
	for n, spot in Plot.Spots do
		local c = at(spot.X, spot.Y, spot.Z)
		local p = Kit.cylinder(m, "PetStand", 4.4, 0.6, c * CF(0, -0.25, 0), shade(Palette.Violet, -0.5), { shadow = false })
		p:SetAttribute("Spot", n)
		Kit.cylinder(inside, "PetRim", 4.55, 0.16, c * CF(0, -0.08, 0), Palette.Gold, { shine = 0.12, shadow = false })
		if n <= Plot.Rows[1].count then
			Kit.cylinder(m, "PetGlow", 4.7, 0.24, c * CF(0, -0.38, 0), Palette.Glow, { material = Neon, shadow = false })
		end
	end
	local function facing(x: number, y: number, z: number, turn: number): CFrame
		return at(x, y, z) * A(0, math.rad(turn), 0)
	end
	Scenery.sign(m, "Collection", V(15, 2.8, 0.4), facing(0, F + 16.5, H.back + 2, 180), { { name = "Title", text = "My Collection", size = 66, y = 0, high = 1 } }, Palette.Violet)
	Scenery.sign(m, "Training", V(15, 2.6, 0.4), facing(-28.6, F + 16.4, -46, -90), { { name = "Title", text = "Training", size = 64, y = 0, high = 1 } }, Palette.Glow)
	Scenery.sign(m, "Incubator", V(18, 3, 0.4), facing(28.6, F + 16.4, -46, 90), {
		{ name = "Title", text = "Cocoon Incubator", size = 56, y = 0.02, high = 0.58 },
		{ name = "Sub", text = "Ten at once!", size = 32, colour = Palette.Warm, y = 0.58, high = 0.38 },
	}, Palette.Warm)
	block("NestFloor", { 18.9, 34 }, { F, F + 0.6 }, { -66.4, -24.6 }, Palette.SlateLight, { solid = true, shadow = false })
	block("NestGlow", { 18.6, 18.9 }, { F, F + 0.65 }, { -66.4, -24.6 }, Palette.Violet, strip)
	block("NestStep", { 26.2, 34 }, { F + 0.6, F + 0.6 + Plot.STEP }, { -66.4, -24.6 }, Palette.Slate, { solid = true, shadow = false })
	block("NestGlow", { 26, 26.2 }, { F + 0.3 + Plot.STEP, F + 0.65 + Plot.STEP }, { -66.4, -24.6 }, Palette.Violet, strip)
	for n, s in Plot.Stations do
		station(m, inside, at(s.at.X, s.at.Y, s.at.Z), s.kind, n)
	end
	for n, spot in Plot.Nests do
		nest(m, inside, at(spot.X, spot.Y, spot.Z), n)
	end

	-- Out front: whose it is, and the pad where the money is.
	local stood = at(Plot.Sign.X, 0, Plot.Sign.Z) * A(0, math.rad(180 - 12), 0)
	Kit.block(m, "SignTrough", V(13, 1.5, 2.6), stood * CF(0, 0.75, 0), Palette.Trim, { solid = true, shadow = false })
	Kit.block(m, "SignTrough", V(13.4, 0.4, 3), stood * CF(0, 1.4, 0), Palette.Slate, { shadow = false })
	for n = -3, 3 do
		Kit.ball(m, "Bush", 1.9 + (n % 2) * 0.3, stood * CF(n * 1.75, 1.9, -0.3), if n % 2 == 0 then shade(Palette.Leaf, 0.04) else shade(Palette.Leaf, 0.16), { shadow = false })
		if n % 2 == 0 then
			Kit.ball(small, "Flower", 0.9, stood * CF(n * 1.75 + 0.8, 2.7, -0.9), if n == 0 then Palette.White else Palette.Blossom, { shadow = false })
		end
	end
	for _, x in { -7.9, 7.9 } do
		Kit.cylinder(m, "SignPost", 0.8, 9.6, stood * CF(x, 4.8, 0.2), Palette.Slate, { solid = true, shadow = false })
		Kit.ball(m, "SignTip", 1.3, stood * CF(x, 10, 0.2), Palette.Gold, { shine = 0.12, shadow = false })
	end
	local sign = stood * CF(0, 6.2, 0)
	Scenery.sign(m, "Owner", V(14, 5.6, 0.6), sign, {
		{ name = "Name", text = "Free base", size = 62, y = 0.12, high = 0.42 },
		{ name = "Money", text = "", size = 48, colour = Palette.Lime, y = 0.56, high = 0.34 },
	})
	Scenery.crown(m, sign * CF(0, 5, 0), 3.6)
	local pad = at(Plot.Pad.X, 0, Plot.Pad.Z)
	Kit.cylinder(m, "PadBase", 12.2, 0.4, pad * CF(0, 0.2, 0), Palette.Slate, { shadow = false })
	Kit.cylinder(m, "PadRim", 11.2, 0.46, pad * CF(0, 0.22, 0), Palette.Gold, { shine = 0.12, shadow = false })
	Kit.cylinder(m, "PadGlow", 10.4, 0.5, pad * CF(0, 0.24, 0), Palette.Lime, { material = Neon, shadow = false })
	local plate = Kit.cylinder(m, "Pad", 9.2, 0.6, pad * CF(0, 0.3, 0), Palette.Ink, { shadow = false })
	plate:SetAttribute("Pad", true)
	return m
end

return Base
