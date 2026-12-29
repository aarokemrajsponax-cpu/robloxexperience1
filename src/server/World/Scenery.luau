--!strict
-- What the world is furnished with: trees, flowers, hedges, lamps, benches, planters, signs, crowns.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)

local Scenery = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local shade = Palette.shade
local Neon = Enum.Material.Neon

-- Leaves in three tones: what's underneath, the most of it, and where the sun lands.
local SUN = Color3.fromRGB(255, 248, 176)
local function tones(leaf: Color3): { Color3 }
	-- (Blossom goes pale at the top; green goes gold.)
	local pink = leaf.R > leaf.G
	return if pink then { shade(leaf, 0.02), shade(leaf, 0.22), shade(leaf, 0.5) } else { leaf:Lerp(SUN, 0.03), leaf:Lerp(SUN, 0.17), leaf:Lerp(SUN, 0.36) }
end

-- Puffs of leaves: balls overlapping, each { x, y, z, across, tone }. (The palest have a name of their
-- own: in winter they're where the snow lies. And each knows which tree it's on, so a season can turn
-- a whole tree one colour.)
local function puffs(parent: Instance, name: string, at: CFrame, size: number, leaf: Color3, list: { { number } }, shadows: number)
	local tone = tones(leaf)
	local which = math.floor(math.abs(at.Position.X * 7 + at.Position.Z * 3)) % 97
	for k, b in list do
		local p = Kit.ball(parent, if b[5] == 3 and name == "Leaves" then "LeavesTop" else name, b[4] * size, at * CF(V(b[1], b[2], b[3]) * size), tone[b[5]], { shadow = k <= shadows })
		p:SetAttribute("Tree", which)
	end
end

local CANOPY = {
	{ 0, 11, 0, 8, 2 }, { 0.3, 13.9, -0.2, 4.6, 3 },
	{ 3.3, 9.9, 0.9, 4.7, 1 }, { 1.2, 9.4, -3.2, 4.4, 2 }, { -2.5, 9.7, -2.2, 4.6, 1 }, { -2.8, 9.4, 2, 4.3, 2 }, { 0.6, 9.3, 3.3, 4.5, 1 },
	{ 2.7, 12.3, -1.5, 3.8, 3 }, { -0.9, 12.2, -2.7, 3.5, 2 }, { -2.7, 12.4, 0.5, 4, 3 }, { 1, 12, 2.6, 3.7, 2 },
}
-- A tree: a trunk with a bend in it, and a round head of leaves.
function Scenery.tree(parent: Instance, at: CFrame, size: number, colour: Color3?, solid: boolean?)
	local leaf = colour or Palette.Leaf
	Kit.cylinder(parent, "Root", 2.7 * size, 0.7 * size, at * CF(0, 0.3 * size, 0), Palette.WoodDark, { shadow = false })
	Kit.cylinder(parent, "Trunk", 1.7 * size, 9 * size, at * CF(0, 4.5 * size, 0) * A(0, 0, 0.03), Palette.WoodDark, { solid = solid ~= false })
	Kit.cylinder(parent, "Branch", 0.8 * size, 4.4 * size, at * CF(1.3 * size, 7.4 * size, 0.4 * size) * A(0.2, 0, -0.75), Palette.WoodDark, { shadow = false })
	puffs(parent, "Leaves", at, size, leaf, CANOPY, 2)
end

-- A small tree, for roofs and for far off: half the parts.
function Scenery.sapling(parent: Instance, at: CFrame, size: number, colour: Color3?)
	Kit.cylinder(parent, "Trunk", 1.3 * size, 7 * size, at * CF(0, 3.5 * size, 0), Palette.WoodDark, { shadow = false })
	puffs(parent, "Leaves", at, size, colour or Palette.Leaf, { { 0, 8.4, 0, 5.8, 2 }, { 0.3, 10.6, -0.2, 3.8, 3 }, { -2.1, 7.8, 1.1, 3.6, 1 }, { 2.1, 7.9, 0.6, 3.5, 2 }, { 0.1, 7.7, -2.2, 3.5, 1 } }, 1)
end

-- A fir: soft skirts of green, each smaller and paler than the one below.
function Scenery.pine(parent: Instance, at: CFrame, size: number)
	Kit.cylinder(parent, "Trunk", 1.4 * size, 4 * size, at * CF(0, 2 * size, 0), Palette.WoodDark, { solid = true, shadow = false })
	for k, b in { { 4, 7.6, 3.6 }, { 6.2, 6, 3.4 }, { 8.2, 4.4, 3.2 }, { 10.2, 2.7, 3.4 } } do
		local p = Kit.egg(parent, if k >= 3 then "LeavesTop" else "Leaves", V(b[2], b[3], b[2]) * size, at * CF(0, b[1] * size, 0), Palette.Leaf:Lerp(Palette.Mint, 0.3):Lerp(SUN, k * 0.07 - 0.04), { shadow = k == 1 })
		p:SetAttribute("Tree", 1)
	end
end

function Scenery.bush(parent: Instance, at: CFrame, size: number, colour: Color3?)
	puffs(parent, "Bush", at, size, colour or Palette.Leaf, { { 0, 1.1, 0, 3.2, 2 }, { 1.6, 0.8, 0.5, 2.4, 1 }, { -1.5, 0.8, -0.4, 2.4, 1 }, { 0.5, 1.8, -0.5, 2, 3 }, { -0.7, 1.7, 0.5, 1.8, 3 } }, 0)
end

-- A flower: an open face of petals and its middle, `size` across, looking up (its Y) and a little out.
function Scenery.flower(parent: Instance, at: CFrame, size: number, colour: Color3, middle: Color3?)
	Kit.egg(parent, "Flower", V(size, size * 0.42, size * 0.62), at, colour, { shadow = false })
	Kit.egg(parent, "Flower", V(size * 0.62, size * 0.42, size), at, colour, { shadow = false })
	Kit.ball(parent, "FlowerMid", size * 0.34, at * CF(0, size * 0.14, 0), middle or Palette.Yellow, { shadow = false })
end

-- A clipped hedge with a rounded top, and flowers along it if it's given a colour. (`small`: where the
-- flowers go, if that's not with the hedge.)
function Scenery.hedge(parent: Instance, at: CFrame, long: number, high: number, deep: number, flowers: Color3?, small: Instance?)
	Kit.block(parent, "Hedge", V(long, high - deep / 2, deep), at * CF(0, (high - deep / 2) / 2, 0), Palette.Leaf:Lerp(SUN, 0.06), { solid = true, shadow = false })
	Kit.cylinder(parent, "Hedge", deep + 0.1, long + 0.1, at * CF(0, high - deep / 2, 0) * A(0, 0, math.rad(90)), Palette.Leaf:Lerp(SUN, 0.2), { solid = true, shadow = false })
	if flowers then
		local n = math.max(2, math.floor(long / 3.6))
		for k = 1, n do
			local x, turn = (k - (n + 1) / 2) * long / n, ((k * 7) % 5 - 2) * 0.42
			Kit.ball(small or parent, "Flower", if k % 2 == 0 then 0.9 else 0.7, at * CF(x, high - deep / 2, 0) * A(turn, 0, 0) * CF(0, deep / 2 + 0.05, 0), if k % 3 == 0 then Palette.White else flowers, { shadow = false })
		end
	end
end

-- A potted plant: a white pot with a gold line round it, and broad leaves arching out of it.
function Scenery.plant(parent: Instance, at: CFrame, size: number)
	Kit.cylinder(parent, "Planter", 2.1 * size, 2 * size, at * CF(0, 1 * size, 0), Palette.Trim, { solid = true, shadow = false })
	Kit.cylinder(parent, "PlanterBand", 2.2 * size, 0.24 * size, at * CF(0, 1.35 * size, 0), Palette.Gold, { shine = 0.1, shadow = false })
	Kit.cylinder(parent, "PlanterRim", 2.5 * size, 0.4 * size, at * CF(0, 2 * size, 0), Palette.White, { shadow = false })
	Kit.cylinder(parent, "Soil", 2 * size, 0.1 * size, at * CF(0, 2.2 * size, 0), Palette.Earth, { shadow = false })
	for k = 1, 8 do
		local low = k <= 5
		local turn = if low then k / 5 * math.pi * 2 else k / 3 * math.pi * 2 + 0.5
		local lean = if low then -56 else -24
		local long = if low then 2.7 else 3.3
		Kit.egg(parent, "Frond", V(1.15, long, 0.24) * size, at * CF(0, 2.1 * size, 0) * A(0, turn, 0) * A(math.rad(lean), 0, 0) * CF(0, long / 2 * size, 0), if low then Palette.Leaf:Lerp(SUN, 0.06) else Palette.Leaf:Lerp(SUN, 0.28), { shadow = false })
	end
end

-- A street lamp: a stepped foot, a slim post with a gold collar, and a globe under a little hat.
function Scenery.lamp(parent: Instance, at: CFrame, lit: boolean?)
	Kit.cylinder(parent, "LampFoot", 2, 0.5, at * CF(0, 0.25, 0), Palette.Slate, { shadow = false })
	Kit.cylinder(parent, "LampFoot", 1.3, 0.9, at * CF(0, 0.9, 0), Palette.SlateLight, { shadow = false })
	Kit.cylinder(parent, "LampPost", 0.46, 8.4, at * CF(0, 5.2, 0), Palette.Slate, { solid = true, shadow = false })
	Kit.cylinder(parent, "LampCollar", 1.1, 0.34, at * CF(0, 9.3, 0), Palette.Gold, { shine = 0.12, shadow = false })
	local bulb = Kit.ball(parent, "Bulb", 1.9, at * CF(0, 10.35, 0), Palette.Warm, { material = Neon, shadow = false })
	Kit.cylinder(parent, "LampCap", 2.2, 0.28, at * CF(0, 11.2, 0), Palette.Slate, { shadow = false })
	Kit.cylinder(parent, "LampCap", 1.2, 0.4, at * CF(0, 11.5, 0), Palette.Slate, { shadow = false })
	Kit.ball(parent, "LampTip", 0.6, at * CF(0, 11.9, 0), Palette.Gold, { shine = 0.12, shadow = false })
	if lit then
		Kit.light(bulb, Palette.Warm, 1.2, 18)
	end
end

function Scenery.bench(parent: Instance, at: CFrame)
	for k = 0, 2 do
		Kit.block(parent, "Seat", V(6, 0.3, 0.56), at * CF(0, 1.55, -0.62 + k * 0.62), if k == 1 then shade(Palette.Wood, 0.1) else Palette.Wood, { solid = k == 1, shadow = false })
	end
	for k = 0, 1 do
		Kit.block(parent, "Back", V(6, 0.62, 0.28), at * CF(0, 2.3 + k * 0.74, 0.92 + k * 0.13) * A(math.rad(10), 0, 0), if k == 0 then shade(Palette.Wood, 0.1) else Palette.Wood, { shadow = false })
	end
	for _, x in { -2.6, 2.6 } do
		Kit.block(parent, "Leg", V(0.4, 1.4, 1.9), at * CF(x, 0.7, 0), Palette.Slate, { shadow = false })
		Kit.block(parent, "Arm", V(0.4, 0.3, 2.1), at * CF(x, 2.5, 0), Palette.Slate, { shadow = false })
		Kit.ball(parent, "ArmTip", 0.6, at * CF(x, 2.5, -1.05), Palette.Gold, { shine = 0.12, shadow = false })
	end
end

-- The game's mark: a crown of blocks, standing upright and facing -Z. `wide` is how wide it is.
function Scenery.crown(parent: Instance, at: CFrame, wide: number, lit: boolean?)
	local s = wide / 4
	local look: Kit.Look = { material = if lit == false then nil else Neon, shadow = false, shine = if lit == false then 0.15 else 0 }
	Kit.block(parent, "Crown", V(4, 0.9, 0.7) * s, at * CF(0, -0.9 * s, 0), Palette.Gold, look)
	Kit.block(parent, "CrownRim", V(4.4, 0.3, 0.9) * s, at * CF(0, -1.4 * s, 0), shade(Palette.Gold, 0.3), look)
	for _, x in { -1, 0, 1 } do
		local high = if x == 0 then 2.4 else 1.9
		local foot = at * CF(x * 1.5 * s, -0.5 * s, 0) * A(0, 0, -x * math.rad(12))
		for _, side in { -1, 1 } do
			Kit.wedge(parent, "Crown", V(0.66, high, 0.72) * s, foot * CF(side * 0.36 * s, high / 2 * s, 0) * A(0, side * math.rad(-90), 0), Palette.Gold, look)
		end
		Kit.ball(parent, "CrownTip", 0.62 * s, foot * CF(0, (high + 0.15) * s, 0), shade(Palette.Gold, 0.3), look)
	end
end

-- The same crown laid flat in a floor, like an inlay: `at` is the floor, and it's read by somebody
-- looking the way -Z goes.
function Scenery.emblem(parent: Instance, at: CFrame, wide: number, colour: Color3?)
	local s = wide / 8
	local gold = colour or Palette.Gold
	local look: Kit.Look = { shine = 0.12, shadow = false }
	local function p(x: number, z: number): Vector3
		return (at * CF(x * s, 0.05, z * s)).Position
	end
	Kit.block(parent, "Inlay", V(7 * s, 0.1, 1.5 * s), at * CF(0, 0.05, 2.3 * s), gold, look)
	Kit.block(parent, "Inlay", V(7.6 * s, 0.1, 0.4 * s), at * CF(0, 0.05, 3.5 * s), gold, look)
	for _, t in { { -3.5, 0.5, -4, -1.6 }, { -1.9, 1.9, 0, -3 }, { -0.5, 3.5, 4, -1.6 } } do
		Kit.triangle(parent, "Inlay", p(t[1], 1.6), p(t[2], 1.6), p(t[3], t[4]), 0.1, gold, look)
		Kit.cylinder(parent, "Inlay", 1.1 * s, 0.1, at * CF(t[3] * s, 0.05, (t[4] - 0.5) * s), gold, look)
	end
	for x = -1, 1 do
		Kit.cylinder(parent, "InlayGem", 0.9 * s, 0.1, at * CF(x * 2.1 * s, 0.08, 2.3 * s), if x == 0 then Palette.White else Palette.Violet, { shadow = false })
	end
end

-- Leaves spilling over an edge: `at` is the edge's middle, `long` how far along X it goes.
function Scenery.ivy(parent: Instance, at: CFrame, long: number, size: number?, name: string?)
	local s = size or 1
	local n = math.max(3, math.floor(long / (1.75 * s) + 0.5))
	local step = long / n
	-- (Low cushions of leaves along the edge, and strands hanging from under them, long and short.)
	for k = 1, n do
		local x = (k - (n + 1) / 2) * step
		local colour = Palette.Leaf:Lerp(SUN, if k % 3 == 0 then 0.3 elseif k % 3 == 1 then 0.08 else 0.2)
		if k % 2 == 1 then
			Kit.egg(parent, name or "Bush", V(step * 2.5, (1.15 + (k * 3 % 4) * 0.12) * s, 1.5 * s), at * CF(x, 0.15 * s, 0) * A(0, 0, ((k % 4) - 2) * 0.06), colour, { shadow = false })
		end
		local drop = (1.7 + (k * 7 % 5) * 0.62) * s
		Kit.egg(parent, name or "Bush", V(1.7 * s, drop, 0.9 * s), at * CF(x, -drop * 0.42, -0.12 * (k % 2)) * A(0, 0, ((k % 3) - 1) * 0.12), Palette.Leaf:Lerp(SUN, (k * 2 % 5) * 0.055), { shadow = false })
	end
end

-- Somewhere to put the little things near `at`, in a place that has a lot of them (Kit.group).
function Scenery.small(place: Instance, at: Vector3, near: number): Model
	local all = place:FindFirstChild("Small")
	if not all then
		local new = Instance.new("Folder")
		new.Name = "Small"
		new.Parent = place
		all = new
	end
	return Kit.group(all :: Instance, "Small", at, near)
end

-- A lit window with a round head, `at` the middle of its foot, facing -Z: a pale frame, a cross of
-- bars, and a sill.
function Scenery.window(parent: Instance, at: CFrame, wide: number, high: number, small: Instance?)
	local r = wide / 2
	local edge, near = Palette.Trim, small or parent
	local glass: Kit.Look = { material = Neon, fade = 0.12, shadow = false }
	local colour = shade(Palette.Warm, 0.12)
	local flat = A(math.rad(90), 0, 0)
	Kit.block(parent, "WindowFrame", V(wide + 1, high - r + 0.5, 0.3), at * CF(0, (high - r) / 2 - 0.25, 0), edge, { shadow = false })
	Kit.cylinder(parent, "WindowFrame", wide + 1, 0.3, at * CF(0, high - r, 0) * flat, edge, { shadow = false })
	Kit.block(parent, "WindowLight", V(wide, high - r, 0.3), at * CF(0, (high - r) / 2, -0.1), colour, glass)
	Kit.cylinder(parent, "WindowLight", wide, 0.28, at * CF(0, high - r, -0.08) * flat, colour, glass)
	Kit.block(near, "WindowBar", V(0.24, high, 0.3), at * CF(0, high / 2, -0.2), edge, { shadow = false })
	Kit.block(near, "WindowBar", V(wide, 0.24, 0.3), at * CF(0, high - r, -0.19), edge, { shadow = false })
	Kit.block(near, "WindowSill", V(wide + 1.6, 0.5, 1), at * CF(0, -0.45, -0.3), edge, { shadow = false })
end

-- A round-headed niche in a wall, with a line of light round it: `at` the middle of its foot, facing -Z.
function Scenery.niche(parent: Instance, at: CFrame, wide: number, high: number, light: Color3, back: Color3)
	local r = wide / 2
	local flat = A(math.rad(90), 0, 0)
	local lit: Kit.Look = { material = Neon, shadow = false }
	Kit.block(parent, "NicheGlow", V(wide + 0.7, high - r, 0.2), at * CF(0, (high - r) / 2, 0), light, lit)
	Kit.cylinder(parent, "NicheGlow", wide + 0.7, 0.2, at * CF(0, high - r, 0) * flat, light, lit)
	Kit.block(parent, "Niche", V(wide, high - r, 0.24), at * CF(0, (high - r) / 2, -0.1), back, { shadow = false })
	Kit.cylinder(parent, "Niche", wide, 0.22, at * CF(0, high - r, -0.09) * flat, back, { shadow = false })
end

-- A lantern to stand on a pillar: a warm light in a slate cage, with a gold tip.
function Scenery.lantern(parent: Instance, at: CFrame, size: number)
	Kit.block(parent, "LanternFoot", V(1.9, 0.3, 1.9) * size, at * CF(0, 0.15 * size, 0), Palette.Slate, { shadow = false })
	Kit.block(parent, "LanternLight", V(1.2, 1.5, 1.2) * size, at * CF(0, 1.05 * size, 0), Palette.Warm, { material = Neon, shadow = false })
	for turn = 0, 1 do
		Kit.block(parent, "LanternCage", V(1.36, 1.5, 0.2) * size, at * CF(0, 1.05 * size, 0) * A(0, math.rad(45 + turn * 90), 0), Palette.Slate, { shadow = false })
	end
	Kit.block(parent, "LanternRoof", V(2, 0.3, 2) * size, at * CF(0, 1.95 * size, 0), Palette.Slate, { shadow = false })
	Kit.block(parent, "LanternRoof", V(1.2, 0.35, 1.2) * size, at * CF(0, 2.25 * size, 0), Palette.Slate, { shadow = false })
	Kit.ball(parent, "LanternTip", 0.55 * size, at * CF(0, 2.6 * size, 0), Palette.Gold, { shine = 0.12, shadow = false })
end

-- Something built round the middle of nowhere, facing -Z: sized to be `size` across at most, and stood
-- on `at`, facing the way it does.
function Scenery.fit(m: Instance, at: CFrame, size: number)
	local low, high = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
	local parts: { BasePart } = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			local r = p.Size.Magnitude * 0.3
			low = V(math.min(low.X, p.CFrame.X - r), math.min(low.Y, p.CFrame.Y - r), math.min(low.Z, p.CFrame.Z - r))
			high = V(math.max(high.X, p.CFrame.X + r), math.max(high.Y, p.CFrame.Y + r), math.max(high.Z, p.CFrame.Z + r))
		end
	end
	local across, mid = high - low, (low + high) / 2
	local k = size / math.max(across.X, across.Y, 0.1)
	local stood = at * CF(0, across.Y * k / 2, 0)
	for _, p in parts do
		p.Size *= k
		p.CFrame = stood * CF((p.CFrame.Position - mid) * k) * p.CFrame.Rotation
		p.CanCollide = false
	end
end

export type Words = { name: string, text: string, size: number, colour: Color3?, y: number, high: number }

-- A sign: a slate board in a lit frame, with words on its front (-Z) side. Each line of words has a
-- name, so whoever keeps the sign can find it and change it.
function Scenery.sign(parent: Instance, name: string, size: Vector3, at: CFrame, words: { Words }, frame: Color3?, face: Color3?, both: boolean?): Part
	local edge = frame or Palette.Warm
	local thick = size.Z
	Kit.block(parent, "SignFrame", V(size.X + 0.7, size.Y + 0.7, thick * 0.8), at, edge, { material = Neon, shadow = false })
	-- (A little label does without the rim round the outside.)
	if size.X >= 4 then
		Kit.block(parent, "SignBack", V(size.X + 1.3, size.Y + 1.3, thick * 0.6), at, Palette.Trim, { shadow = false })
	end
	local board = Kit.block(parent, name, size + V(0, 0, 0.2), at, face or Palette.Ink, { shadow = false })
	-- (A gold pin at each corner of the bigger ones.)
	if size.X >= 6 then
		for _, x in { -1, 1 } do
			for _, y in { -1, 1 } do
				Kit.block(parent, "SignPin", V(1, 1, thick + 0.1), at * CF(x * (size.X / 2 + 0.35), y * (size.Y / 2 + 0.35), 0), Palette.Gold, { shine = 0.12, shadow = false })
			end
		end
	end
	-- (Roblox draws no letter taller than 100: for bigger ones, the board has fewer, larger dots.)
	local tallest = 100
	for _, w in words do
		tallest = math.max(tallest, w.size)
	end
	local dots = 100 / tallest
	local sides: { Enum.NormalId } = if both then { Enum.NormalId.Front, Enum.NormalId.Back } else { Enum.NormalId.Front }
	for _, side in sides do
		local gui = Instance.new("SurfaceGui")
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Name = "Words"
		gui.Face = side
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 36 * dots
		gui.LightInfluence = 0
		gui.Brightness = 1
		gui.MaxDistance = 220
		gui.Parent = board
		-- (Slate at the top going to ink, with a thin line of the frame's colour just inside the edge.)
		if not face then
			local plate = Instance.new("Frame")
			plate.Name = "Plate"
			plate.BorderSizePixel = 0
			plate.BackgroundColor3 = Palette.White
			plate.Size = UDim2.fromScale(1, 1)
			local fall = Instance.new("UIGradient")
			fall.Color = ColorSequence.new(shade(Palette.Slate, -0.3), Palette.Ink)
			fall.Rotation = 90
			fall.Parent = plate
			plate.Parent = gui
			local line = Instance.new("Frame")
			line.Name = "Line"
			line.BackgroundTransparency = 1
			line.Position = UDim2.fromOffset(6, 6)
			line.Size = UDim2.new(1, -12, 1, -12)
			local stroke = Instance.new("UIStroke")
			stroke.Color = edge
			stroke.Transparency = 0.55
			stroke.Thickness = 2
			stroke.Parent = line
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0, 8)
			round.Parent = line
			line.Parent = gui
		end
		for _, w in words do
			local t = Instance.new("TextLabel")
			t.Name = w.name
			t.BackgroundTransparency = 1
			t.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
			t.Text = w.text
			t.TextSize = math.floor(w.size * dots)
			t.TextColor3 = w.colour or Palette.White
			t.Size = UDim2.new(1, -12, w.high, 0)
			t.Position = UDim2.new(0, 6, w.y, 0)
			t.TextTruncate = Enum.TextTruncate.AtEnd
			t.Parent = gui
		end
	end
	return board
end

function Scenery.rock(parent: Instance, at: CFrame, size: Vector3, colour: Color3?)
	Kit.block(parent, "Rock", size, at, colour or Palette.StoneDark, { solid = true, shadow = false })
end

-- A boulder: three stones grown together, with moss on top.
function Scenery.boulder(parent: Instance, at: CFrame, size: number, colour: Color3?)
	local stone = colour or Palette.StoneDark
	Kit.block(parent, "Rock", V(3.2, 2.4, 2.8) * size, at * CF(0, 0.9 * size, 0) * A(0.12, 0.4, 0.1), stone, { solid = true, shadow = false })
	Kit.block(parent, "Rock", V(2.2, 1.7, 2) * size, at * CF(1.7 * size, 0.6 * size, 0.7 * size) * A(-0.1, 1.1, 0.16), shade(stone, 0.1), { shadow = false })
	Kit.block(parent, "Rock", V(1.6, 2.3, 1.7) * size, at * CF(-0.9 * size, 1.3 * size, -0.6 * size) * A(0.1, 0.9, -0.22), shade(stone, 0.16), { shadow = false })
	Kit.egg(parent, "Bush", V(2.4, 0.7, 2) * size, at * CF(0.3 * size, 2.1 * size, 0.2 * size) * A(0.12, 0.4, 0.1), Palette.Leaf:Lerp(SUN, 0.14), { shadow = false })
end

-- A cloud: a long flat foot, and soft heads piled up on it, whiter towards the top.
function Scenery.cloud(parent: Instance, at: Vector3, size: number, tint: Color3)
	local turn = A(0, at.X * 0.013 + at.Z * 0.007, 0)
	for _, c in { { 0, -0.04, 0, 2.7, 0.34, 1.1, 0 }, { -0.1, 0.14, 0, 1.15, 0.72, 0.95, 0.3 }, { 0.62, 0.08, 0.08, 0.95, 0.52, 0.8, 0.16 }, { -0.76, 0.06, -0.06, 0.9, 0.46, 0.76, 0.16 }, { 0.26, 0.3, -0.04, 0.78, 0.56, 0.7, 0.5 }, { -0.42, 0.26, 0.1, 0.62, 0.44, 0.6, 0.5 } } do
		Kit.egg(parent, "Cloud", V(c[4], c[5], c[6]) * size, CF(at) * turn * CF(V(c[1], c[2], c[3]) * size), shade(tint, c[7]), { shadow = false })
	end
end

return Scenery
