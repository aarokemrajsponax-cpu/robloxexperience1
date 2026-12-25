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

Base.COLOUR = { speed = Palette.Glow, strength = Palette.Yellow, power = Palette.Red, grip = Palette.Lime } :: { [string]: Color3 }
Base.TITLE = { speed = "Speed", strength = "Strength", power = "Power", grip = "Grip" } :: { [string]: string }

-- What you train on, standing at `c` and facing +X (into the room).
local EQUIPMENT: { [string]: (m: Instance, c: CFrame) -> () } = {}
function EQUIPMENT.speed(m, c) -- a treadmill
	Kit.block(m, "Deck", V(7, 0.7, 3.4), c * CF(0, 0.6, 0), Palette.Ink, { shadow = false })
	Kit.block(m, "Belt", V(6.4, 0.12, 2.5), c * CF(0, 1, 0), Palette.StoneDark, { shadow = false })
	for _, z in { -1.5, 1.5 } do
		Kit.block(m, "Rail", V(6.6, 0.2, 0.3), c * CF(0, 1, z), Palette.Glow, { material = Neon, shadow = false })
		Kit.block(m, "Post", V(0.4, 4.4, 0.4), c * CF(3.1, 2.8, z) * A(0, 0, math.rad(-8)), Palette.SlateLight, { shadow = false })
		Kit.block(m, "Grip", V(2, 0.36, 0.36), c * CF(2.5, 4.2, z), Palette.Ink, { shadow = false })
	end
	Kit.block(m, "Screen", V(0.3, 1.5, 3), c * CF(3.4, 5.3, 0) * A(0, 0, math.rad(-14)), Palette.Glow, { material = Neon, shadow = false })
end
function EQUIPMENT.strength(m, c) -- a pull-up bar
	for _, z in { -2.4, 2.4 } do
		Kit.block(m, "Foot", V(4, 0.5, 0.8), c * CF(0, 0.5, z), Palette.Ink, { shadow = false })
		Kit.block(m, "Post", V(0.6, 8, 0.6), c * CF(0, 4.4, z), Palette.Slate, { shadow = false })
	end
	Kit.block(m, "Bar", V(0.4, 0.4, 5.6), c * CF(0, 8.2, 0), Palette.Yellow, { shadow = false, shine = 0.15 })
	Kit.block(m, "Brace", V(0.4, 0.4, 4.6), c * CF(0, 1.6, 0), Palette.SlateLight, { shadow = false })
end
function EQUIPMENT.power(m, c) -- a punching bag
	Kit.cylinder(m, "Foot", 3.4, 0.6, c * CF(-1, 0.5, 0), Palette.Ink, { shadow = false })
	Kit.block(m, "Post", V(0.5, 8.6, 0.5), c * CF(-2.2, 4.6, 0), Palette.Slate, { shadow = false })
	Kit.block(m, "Arm", V(3.4, 0.4, 0.4), c * CF(-0.8, 8.7, 0), Palette.Slate, { shadow = false })
	Kit.block(m, "Chain", V(0.16, 1, 0.16), c * CF(0.6, 8, 0), Palette.Lilac, { shadow = false })
	local bag = Kit.cylinder(m, "Bag", 2.1, 4.8, c * CF(0.6, 5, 0), Palette.Red, { shine = 0.05, shadow = false })
	bag:SetAttribute("Bag", true)
	for _, y in { 3.4, 6.6 } do
		Kit.cylinder(m, "Band", 2.2, 0.5, c * CF(0.6, y, 0), Palette.Ink, { shadow = false })
	end
end
function EQUIPMENT.grip(m, c) -- a giant hand gripper
	Kit.block(m, "Foot", V(3.4, 0.7, 3.4), c * CF(0, 0.6, 0), Palette.Ink, { shadow = false })
	Kit.cylinder(m, "Coil", 1.7, 0.9, c * CF(0, 1.9, 0) * A(0, 0, math.rad(90)), Palette.Lilac, { shine = 0.2, shadow = false })
	for _, s in { -1, 1 } do
		Kit.block(m, "Handle", V(0.8, 4, 0.8), c * CF(0, 3.9, s * 1.1) * A(s * math.rad(16), 0, 0), Palette.Lime, { shadow = false })
		Kit.block(m, "End", V(0.95, 0.5, 0.95), c * CF(0, 5.9, s * 1.68) * A(s * math.rad(16), 0, 0), Palette.Ink, { shadow = false })
	end
end

local function station(parent: Instance, c: CFrame, kind: string, k: number)
	local colour = Base.COLOUR[kind]
	local m = Kit.model(parent, "Station" .. k)
	m:SetAttribute("Station", kind)
	Kit.block(m, "Stand", V(9.4, 0.4, 9), c * CF(0, 0.2, 0), Palette.Slate, { solid = true, shadow = false })
	for _, z in { -4.4, 4.4 } do
		Kit.block(m, "Edge", V(9.6, 0.5, 0.3), c * CF(0, 0.24, z), colour, { material = Neon, shadow = false })
	end
	Kit.block(m, "Edge", V(0.3, 0.5, 9), c * CF(4.7, 0.24, 0), colour, { material = Neon, shadow = false })
	-- The panel behind it, and its name.
	local back = c * CF(-5.6, 0, 0)
	Kit.block(m, "Panel", V(0.5, 13, 8), back * CF(0, 6.5, 0), colour, { shadow = false, fade = 0.35, material = Glass })
	for _, z in { -4.2, 4.2 } do
		Kit.block(m, "PanelEdge", V(0.7, 13.2, 0.35), back * CF(0, 6.6, z), colour, { material = Neon, shadow = false })
	end
	Kit.block(m, "PanelTop", V(0.7, 0.35, 8.7), back * CF(0, 13.2, 0), colour, { material = Neon, shadow = false })
	-- (A sign's words are on its -Z side: turned to face into the room.)
	local face = back * CF(0.7, 10.6, 0) * A(0, math.rad(-90), 0)
	Scenery.sign(m, "Board", V(7, 3.6, 0.3), face, {
		{ name = "Name", text = Base.TITLE[kind], size = 56, y = 0.04, high = 0.5 },
		{ name = "Level", text = "Level 0", size = 42, colour = shade(colour, 0.35), y = 0.52, high = 0.4 },
	}, colour)
	EQUIPMENT[kind](m, c * CF(0.6, 0.2, 0))
	-- (Where whoever is training stands, and what the "train" prompt hangs on.)
	local spot = Kit.block(m, "Spot", V(1, 1, 1), c * CF(1, 3, 0), Palette.White, { fade = 1, shadow = false })
	spot:SetAttribute("Prompt", "train")
	spot:SetAttribute("What", kind)
end

local function nest(parent: Instance, c: CFrame, k: number)
	local m = Kit.model(parent, "Nest" .. k)
	Kit.cylinder(m, "Foot", 6.4, 0.7, c * CF(0, 0.35, 0), Palette.Slate, { shadow = false })
	Kit.cylinder(m, "FootGlow", 6.7, 0.3, c * CF(0, 0.2, 0), Palette.Violet, { material = Neon, shadow = false })
	Kit.cylinder(m, "Stand", 4.6, 2.2, c * CF(0, 1.5, 0), Palette.Trim, { solid = true, shadow = false })
	Kit.cylinder(m, "Cushion", 4, 0.3, c * CF(0, 2.7, 0), Palette.Ink, { shadow = false })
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
	-- Parts are placed from the front edge: `at(x, y, z)`.
	local function at(x: number, y: number, z: number): CFrame
		return frame * CF(x, y, z)
	end
	local function block(name: string, x: { number }, y: { number }, z: { number }, colour: Color3, look: Kit.Look?): Part
		return Kit.block(m, name, V(x[2] - x[1], y[2] - y[1], z[2] - z[1]), at((x[1] + x[2]) / 2, (y[1] + y[2]) / 2, (z[1] + z[2]) / 2), colour, look)
	end
	local wall: Kit.Look = { solid = true, shadow = false }
	local strip: Kit.Look = { material = Neon, shadow = false }
	local pane: Kit.Look = { material = Glass, fade = 0.55, solid = true, shadow = false }
	local top = F + H.high

	-- The yard: a low wall with rails, a path, planters and trees.
	block("Path", { -7, 7 }, { 0, 0.3 }, { -14, 0 }, Palette.PathLight, { studs = "T", solid = true, shadow = false })
	for _, s in { -1, 1 } do
		block("Paving", { math.min(s * 7, s * 26), math.max(s * 7, s * 26) }, { 0, 0.24 }, { -17, -2 }, Palette.Path, { studs = "T", solid = true, shadow = false })
	end
	for _, s in { -1, 1 } do
		block("Pillar", { s * 8 - 1, s * 8 + 1 }, { 0, 4 }, { -1, 1 }, Palette.Trim, wall)
		block("PillarCap", { s * 8 - 1.3, s * 8 + 1.3 }, { 4, 4.4 }, { -1.3, 1.3 }, Palette.Slate, { shadow = false })
		block("Pillar", { s * 36 - 1, s * 36 + 1 }, { 0, 4 }, { -1, 1 }, Palette.Trim, wall)
		block("Fence", { math.min(s * 9, s * 35), math.max(s * 9, s * 35) }, { 0.5, 2.1 }, { -0.7, 0.7 }, Palette.Trim, wall)
		block("FenceFoot", { math.min(s * 9, s * 35), math.max(s * 9, s * 35) }, { 0, 0.5 }, { -0.8, 0.8 }, Palette.Slate, { shadow = false })
		block("FenceRail", { math.min(s * 9, s * 35), math.max(s * 9, s * 35) }, { 3, 3.4 }, { -0.25, 0.25 }, Palette.Ink, wall)
		Scenery.plant(m, at(s * 11, 0, -17), 1.1)
		Scenery.tree(m, at(s * 33.5, 0, -10) * A(0, s, 0), 0.9)
		Scenery.bush(m, at(s * 30, 0, -4) * A(0, k, 0), 0.9)
	end
	-- Four wide steps, their edges lit.
	for n = 1, 4 do
		block("Step", { -9 + n * 0.4, 9 - n * 0.4 }, { 0, n * F / 4 }, { H.front, -13 - n * 1.5 }, Palette.Trim, { solid = true, shadow = false })
		block("StepGlow", { -9 + n * 0.4, 9 - n * 0.4 }, { n * F / 4 - 0.16, n * F / 4 + 0.02 }, { -13.1 - n * 1.5, -12.95 - n * 1.5 }, Palette.Violet, strip)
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
		block("Wall", { x - 0.5, x + 0.5 }, { F, top }, { H.back, H.front }, Palette.Slate, wall)
		block("Lining", { math.min(s * 33.6, s * 34), math.max(s * 33.6, s * 34) }, { F, top }, { H.back, H.front }, Palette.Lining, { shadow = false })
		-- A gallery along each side, with a rail and a line of light under it.
		local inner, outer = s * 29, s * 34
		block("Gallery", { math.min(inner, outer), math.max(inner, outer) }, { F + 14, F + 15 }, { H.back, H.front - 1 }, Palette.Trim, wall)
		block("GalleryGlow", { inner - 0.15, inner + 0.15 }, { F + 13.8, F + 14.1 }, { H.back, H.front - 1 }, if s < 0 then Palette.Glow else Palette.Violet, strip)
		block("GalleryRail", { inner - 0.15, inner + 0.15 }, { F + 17, F + 17.4 }, { H.back, H.front - 1 }, Palette.Ink, { shadow = false })
		for n = 0, 4 do
			block("RailPost", { inner - 0.2, inner + 0.2 }, { F + 15, F + 17 }, { H.back + 4 + n * 12, H.back + 4.4 + n * 12 }, Palette.Ink, { shadow = false })
			block("Column", { s * 33.4 - 0.5, s * 33.4 + 0.5 }, { F + 1, F + 13 }, { -26.4 - n * 10, -25.6 - n * 10 }, Palette.Warm, strip)
		end
		Scenery.plant(m, at(s * 31.5, F + 15, -30), 0.8)
	end
	block("Wall", { -35, 35 }, { F, top }, { H.back - 1, H.back }, Palette.Slate, wall)
	-- Outside: a plinth, a pale band under the roof, and tall lit windows between ribs.
	local dim: Kit.Look = { material = Neon, fade = 0.35, shadow = false }
	for _, s in { -1, 1 } do
		local function side(name: string, out: number, y: { number }, z: { number }, colour: Color3, look: Kit.Look)
			block(name, { math.min(s * 34.9, s * (35 + out)), math.max(s * 34.9, s * (35 + out)) }, y, z, colour, look)
		end
		side("Plinth", 0.7, { 0, F + 2 }, { H.back - 1, H.front - 0.6 }, Palette.SlateLight, { shadow = false })
		side("Band", 0.8, { top - 1.6, top - 0.4 }, { H.back - 1, H.front - 0.8 }, Palette.Trim, { shadow = false })
		for n = 0, 3 do
			local z = H.front - 3 - n * (H.front - 4 - H.back) / 3
			side("Rib", 0.6, { F + 2, top - 1.6 }, { z - 0.7, z + 0.7 }, Palette.SlateLight, { shadow = false })
			if n < 3 then
				local mid = z - (H.front - 4 - H.back) / 6
				side("SideWindow", 0.2, { F + 5, top - 5 }, { mid - 3, mid + 3 }, Palette.Warm, dim)
				side("SideBar", 0.4, { (F + top) / 2 - 0.25, (F + top) / 2 + 0.25 }, { mid - 3, mid + 3 }, Palette.Trim, { shadow = false })
			end
		end
	end
	block("Plinth", { -35.7, 35.7 }, { 0, F + 2 }, { H.back - 1.7, H.back - 0.9 }, Palette.SlateLight, { shadow = false })
	block("Band", { -35.8, 35.8 }, { top - 1.6, top - 0.4 }, { H.back - 1.8, H.back - 0.9 }, Palette.Trim, { shadow = false })
	for n = -1, 1 do
		block("BackWindow", { n * 20 - 4, n * 20 + 4 }, { F + 5, top - 5 }, { H.back - 1.2, H.back - 0.9 }, Palette.Warm, dim)
		block("BackBar", { n * 20 - 4, n * 20 + 4 }, { (F + top) / 2 - 0.25, (F + top) / 2 + 0.25 }, { H.back - 1.4, H.back - 0.9 }, Palette.Trim, { shadow = false })
	end
	block("Lining", { -34, 34 }, { F, top }, { H.back, H.back + 0.3 }, Palette.Lining, { shadow = false })

	-- The front: a lit gateway, tall windows to the left of it and a wide one to the right.
	for _, s in { -1, 1 } do
		local near, far = s * 9.5, s * 35
		local lo, hi = math.min(near, far), math.max(near, far)
		block("Sill", { lo - 0.06, hi + 0.06 }, { 0, F + 2 }, { H.front - 0.6, H.front + 0.6 }, Palette.Slate, { studs = "K", solid = true, shadow = false })
		block("Header", { lo, hi }, { top - 4, top + 1 }, { H.front - 0.8, H.front + 0.8 }, Palette.Slate, wall)
		block("Window", { lo, hi }, { F + 2, top - 4 }, { H.front - 0.2, H.front + 0.2 }, Palette.Violet, pane)
		for n = 0, 2 do
			local x = near + (far - near) * n / 2
			block("Mullion", { x - 0.6, x + 0.6 }, { F + 2, top - 4 }, { H.front - 0.7, H.front + 0.7 }, Palette.Slate, { shadow = false })
		end
		local lit = if s < 0 then Palette.Violet else Palette.Warm
		block("WindowGlow", { lo + 1, hi - 1 }, { F + 1.9, F + 2.2 }, { H.front + 0.5, H.front + 0.9 }, lit, strip)
		block("WindowGlow", { lo + 1, hi - 1 }, { top - 4.2, top - 3.9 }, { H.front + 0.7, H.front + 1.1 }, lit, strip)
		block("Eave", { lo - 0.6, hi + 0.6 }, { top + 1, top + 1.8 }, { H.front - 1.6, H.front + 2 }, Palette.Trim, { shadow = false })
		block("EaveGlow", { lo - 0.4, hi + 0.4 }, { top + 0.7, top + 1 }, { H.front + 1.4, H.front + 1.8 }, Palette.Violet, strip)
		-- The gateway's sides: a white frame, a violet line inside it, a warm lamp outside.
		block("Gate", { s * 8.5 - 1, s * 8.5 + 1 }, { F, F + 15 }, { H.front - 1.4, H.front + 1.8 }, Palette.Trim, wall)
		block("GateGlow", { s * 7.3 - 0.2, s * 7.3 + 0.2 }, { F, F + 13 }, { H.front - 0.4, H.front + 0.6 }, Palette.Violet, strip)
		block("GateLamp", { s * 10.6 - 0.4, s * 10.6 + 0.4 }, { F + 2, F + 11 }, { H.front + 1, H.front + 1.6 }, Palette.Warm, strip)
		Kit.block(m, "GateCorner", V(5.4, 2, 3.2), at(s * 7.2, F + 14.6, H.front + 0.2) * A(0, 0, -s * math.rad(45)), Palette.Trim, { shadow = false })
	end
	block("GateTop", { -7, 7 }, { F + 14.4, F + 16.6 }, { H.front - 1.4, H.front + 1.8 }, Palette.Trim, wall)
	block("GateGlow", { -5, 5 }, { F + 13.9, F + 14.3 }, { H.front - 0.4, H.front + 0.6 }, Palette.Violet, strip)
	block("GateBar", { -5, 5 }, { F + 17.4, F + 18.8 }, { H.front + 1, H.front + 1.8 }, Palette.Warm, strip)
	block("Header", { -9.5, 9.5 }, { F + 16, top + 1 }, { H.front - 0.8, H.front + 0.8 }, Palette.Slate, wall)

	-- The roof: slab round a glass middle, and a storey over the door with the crown on it.
	block("Roof", { -35, 35 }, { top, top + 1 }, { -36, H.front }, Palette.Slate, wall)
	block("Roof", { -35, 35 }, { top, top + 1 }, { -77, -60 }, Palette.Slate, wall)
	for _, s in { -1, 1 } do
		block("Roof", { math.min(s * 16, s * 35), math.max(s * 16, s * 35) }, { top, top + 1 }, { -60, -36 }, Palette.Slate, wall)
		block("RoofGlow", { s * 16 - 0.2, s * 16 + 0.2 }, { top - 0.3, top }, { -60, -36 }, Palette.Glow, strip)
	end
	for _, z in { -60, -36 } do
		block("RoofGlow", { -16, 16 }, { top - 0.3, top }, { z - 0.2, z + 0.2 }, Palette.Glow, strip)
	end
	block("Skylight", { -16, 16 }, { top + 0.3, top + 0.6 }, { -60, -36 }, Palette.Cloud, { material = Glass, fade = 0.8, shadow = false }).CanQuery = false
	block("Upper", { -17, 17 }, { top + 1, top + 13 }, { -36, -24 }, Palette.Slate, wall)
	block("UpperWindow", { -14.6, 14.6 }, { top + 2.4, top + 11.4 }, { -24, -23.7 }, Palette.Violet, { material = Glass, fade = 0.25, shadow = false })
	for _, x in { -15.8, -7.4, 7.4, 15.8 } do
		block("UpperPost", { x - 0.8, x + 0.8 }, { top + 1, top + 13 }, { -24, -23 }, Palette.SlateLight, { shadow = false })
	end
	block("UpperEave", { -19, 19 }, { top + 13, top + 14 }, { -37.6, -21.4 }, Palette.Trim, { shadow = false })
	block("UpperGlow", { -18.6, 18.6 }, { top + 12.6, top + 13 }, { -22, -21.6 }, Palette.Violet, strip)
	Scenery.crown(m, at(0, top + 6.6, -22.9) * A(0, math.pi, 0), 9)
	Scenery.tree(m, at(9, top + 14, -31), 0.62, nil, false)
	for _, s in { -1, 1 } do
		block("Terrace", { math.min(s * 19, s * 34), math.max(s * 19, s * 34) }, { top + 3.4, top + 3.8 }, { -22.2, -21.8 }, Palette.Ink, { shadow = false })
		for n = 0, 2 do
			block("TerracePost", { s * (19.5 + n * 7) - 0.2, s * (19.5 + n * 7) + 0.2 }, { top + 1, top + 3.6 }, { -22.2, -21.8 }, Palette.Ink, { shadow = false })
		end
		Scenery.tree(m, at(s * 27, top + 1, -31) * A(0, s * 2, 0), 0.8, shade(Palette.Leaf, 0.06), false)
		Scenery.bush(m, at(s * 21, top + 1, -25), 0.9)
	end

	-- Inside: the crown in the floor, and another in its ring of light above.
	Kit.cylinder(m, "RugEdge", 21, 0.12, at(0, F + 0.06, -43), Palette.Violet, { material = Neon, shadow = false })
	Kit.cylinder(m, "Rug", 20, 0.2, at(0, F + 0.08, -43), Palette.Deep, { shadow = false })
	Scenery.crown(m, at(0, F + 0.16, -43.4) * A(math.rad(90), 0, 0) * A(0, 0, math.pi), 8, false)
	Kit.ring(m, "Ring", 15, 0.6, 0.8, at(0, top - 2.4, -44), { Palette.Warm }, 20, { material = Neon, shadow = false })
	Scenery.crown(m, at(0, top - 2.2, -44) * A(0, math.pi, 0), 5)
	local lamp = block("Lamp", { -0.5, 0.5 }, { top - 1, top }, { -44.5, -43.5 }, Palette.Trim, { shadow = false })
	Kit.light(lamp, Palette.shade(Palette.Violet, 0.7), 1.3, 50)

	-- A sofa and a low table by the door.
	for _, b in { { x = { -27, -15 }, y = { 0, 1.6 }, z = { -27.4, -23.4 } }, { x = { -27, -15 }, y = { 1.2, 3.6 }, z = { -24, -22.8 } }, { x = { -15.4, -14 }, y = { 0, 2.6 }, z = { -27.6, -22.8 } }, { x = { -28, -26.6 }, y = { 0, 2.6 }, z = { -27.6, -22.8 } } } do
		block("Sofa", b.x, { F + b.y[1], F + b.y[2] }, b.z, Palette.Trim, { solid = true, shadow = false })
	end
	Scenery.plant(m, at(31, F, -23), 1)

	-- The collection: three steps of stands, a lit wall behind them.
	for n, row in Plot.Rows do
		local z = row.z
		local wide = (row.count * 6.6 + 3) / 2
		block("Tier", { -wide, wide }, { F, F + row.high }, { math.max(z - 2.8, H.back), z + 2.8 }, if n % 2 == 1 then Palette.Slate else Palette.SlateLight, { solid = true, shadow = false })
		block("TierGlow", { -wide, wide }, { F + row.high - 0.35, F + row.high - 0.05 }, { z + 2.7, z + 2.95 }, Palette.Glow, strip)
	end
	block("Shelves", { -20, 20 }, { F, F + 14 }, { H.back, H.back + 0.4 }, Palette.Violet, { material = Glass, fade = 0.3, shadow = false })
	for n, spot in Plot.Spots do
		local c = at(spot.X, spot.Y, spot.Z)
		local p = Kit.cylinder(m, "PetStand", 4.4, 0.6, c * CF(0, -0.25, 0), Palette.Trim, { shadow = false })
		p:SetAttribute("Spot", n)
		Kit.cylinder(m, "PetGlow", 4.7, 0.24, c * CF(0, -0.38, 0), Palette.Glow, { material = Neon, shadow = false })
	end
	local function inside(x: number, y: number, z: number, turn: number): CFrame
		return at(x, y, z) * A(0, math.rad(turn), 0)
	end
	Scenery.sign(m, "Collection", V(15, 2.8, 0.4), inside(0, F + 16.2, H.back + 1.2, 180), { { name = "Title", text = "My Collection", size = 66, y = 0, high = 1 } }, Palette.Violet)
	Scenery.sign(m, "Training", V(15, 2.6, 0.4), inside(-28.6, F + 16.4, -46, -90), { { name = "Title", text = "Training", size = 64, y = 0, high = 1 } }, Palette.Glow)
	Scenery.sign(m, "Incubator", V(18, 3, 0.4), inside(28.6, F + 16.4, -46, 90), {
		{ name = "Title", text = "Cocoon Incubator", size = 56, y = 0.02, high = 0.58 },
		{ name = "Sub", text = "Open several at once!", size = 32, colour = Palette.Warm, y = 0.58, high = 0.38 },
	}, Palette.Warm)
	block("NestFloor", { 21, 34 }, { F, F + 0.6 }, { -67, -25 }, Palette.SlateLight, { solid = true, shadow = false })
	block("NestGlow", { 20.7, 21 }, { F, F + 0.65 }, { -67, -25 }, Palette.Violet, strip)
	for n, s in Plot.Stations do
		station(m, at(s.at.X, s.at.Y, s.at.Z), s.kind, n)
	end
	for n, spot in Plot.Nests do
		nest(m, at(spot.X, spot.Y, spot.Z), n)
	end

	-- Out front: whose it is, and the pad where the money is.
	Kit.block(m, "SignPost", V(9, 2, 1.6), at(Plot.Sign.X, 1, Plot.Sign.Z) * A(0, math.rad(-12), 0), Palette.Trim, { solid = true, shadow = false })
	local sign = at(Plot.Sign.X, 5.8, Plot.Sign.Z) * A(0, math.rad(180 - 12), 0)
	Scenery.sign(m, "Owner", V(14, 6.8, 0.6), sign, {
		{ name = "Name", text = "Free base", size = 62, y = 0.3, high = 0.34 },
		{ name = "Money", text = "", size = 48, colour = Palette.Lime, y = 0.64, high = 0.28 },
	})
	Scenery.crown(m, sign * CF(0, 2.1, -0.5), 2.6)
	local pad = at(Plot.Pad.X, 0, Plot.Pad.Z)
	Kit.cylinder(m, "PadBase", 11.4, 0.4, pad * CF(0, 0.2, 0), Palette.Slate, { shadow = false })
	Kit.cylinder(m, "PadGlow", 10.4, 0.5, pad * CF(0, 0.24, 0), Palette.Lime, { material = Neon, shadow = false })
	local plate = Kit.cylinder(m, "Pad", 9.2, 0.6, pad * CF(0, 0.3, 0), Palette.Ink, { shadow = false })
	plate:SetAttribute("Pad", true)
	return m
end

return Base
