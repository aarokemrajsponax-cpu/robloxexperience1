--!strict
-- What the world is furnished with: blocky trees, lamps, benches, planters, signs, crowns.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)

local Scenery = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local shade = Palette.shade
local Neon = Enum.Material.Neon

-- A blocky tree: a heavy middle with lobes round it and a paler top, each a little turned. (The top
-- has a name of its own: in winter it's where the snow lies.)
function Scenery.tree(parent: Instance, at: CFrame, size: number, colour: Color3?, solid: boolean?)
	local leaf = colour or Palette.Leaf
	Kit.block(parent, "Trunk", V(1.7, 9, 1.7) * size, at * CF(0, 4.5 * size, 0), Palette.WoodDark, { solid = solid ~= false })
	for k, b in { { 0, 10.4, 0, 6.4, 4.2, 0.03 }, { 0.5, 13.3, -0.3, 4.6, 2.6, 0.16 }, { 3.1, 9.7, 1.3, 4, 3, 0.09 }, { -3.1, 10.3, -1.1, 4, 3.2, 0.06 }, { -0.7, 9.1, 3, 3.8, 2.6, 0.11 } } do
		Kit.block(parent, "Leaves", V(b[4], b[5], b[4]) * size, at * CF(V(b[1], b[2], b[3]) * size) * A(0, k * 0.34, 0), shade(leaf, b[6]), { shadow = k <= 2 }).Name = if k == 2 then "LeavesTop" else "Leaves"
	end
end

-- A small tree, for roofs and for far off: half the parts.
function Scenery.sapling(parent: Instance, at: CFrame, size: number, colour: Color3?)
	local leaf = colour or Palette.Leaf
	Kit.block(parent, "Trunk", V(1.6, 7, 1.6) * size, at * CF(0, 3.5 * size, 0), Palette.WoodDark, { shadow = false })
	for k, b in { { 0, 8, 0, 7.4, 2.8 }, { 0.6, 10.4, -0.3, 5.6, 2.2 }, { -2.2, 9.4, 1.4, 4, 2.2 } } do
		Kit.block(parent, "Leaves", V(b[4], b[5], b[4] * 0.94) * size, at * CF(V(b[1], b[2], b[3]) * size) * A(0, k * 0.35, 0), shade(leaf, 0.02 + (k % 3) * 0.06), { shadow = k == 1 }).Name = if k == 2 then "LeavesTop" else "Leaves"
	end
end

-- A fir: three skirts of green, each a turn from the last.
function Scenery.pine(parent: Instance, at: CFrame, size: number)
	Kit.block(parent, "Trunk", V(1.5, 4, 1.5) * size, at * CF(0, 2 * size, 0), Palette.WoodDark, { solid = true, shadow = false })
	for k, b in { { 4.4, 7, 3 }, { 7.2, 5.2, 2.8 }, { 9.8, 3.2, 2.8 } } do
		Kit.block(parent, "Leaves", V(b[2], b[3], b[2]) * size, at * CF(0, b[1] * size, 0) * A(0, k * 0.55, 0), shade(Palette.Leaf, k * 0.07 - 0.1), { shadow = k == 1 }).Name = if k == 3 then "LeavesTop" else "Leaves"
	end
end

function Scenery.bush(parent: Instance, at: CFrame, size: number, colour: Color3?)
	local leaf = colour or Palette.Leaf
	for k, b in { { 0, 1.2, 0, 3 }, { 1.7, 0.9, 0.5, 2.1 }, { -1.5, 0.8, -0.4, 2 } } do
		Kit.block(parent, "Bush", V(b[4], b[4] * 0.8, b[4]) * size, at * CF(V(b[1], b[2], b[3]) * size) * A(0, k * 0.5, 0), shade(leaf, k * 0.06), { shadow = false })
	end
end

-- A potted plant: white planter, broad leaves.
function Scenery.plant(parent: Instance, at: CFrame, size: number)
	Kit.block(parent, "Planter", V(2.6, 2.2, 2.6) * size, at * CF(0, 1.1 * size, 0), Palette.Trim, { solid = true, shadow = false })
	Kit.block(parent, "Soil", V(2.2, 0.2, 2.2) * size, at * CF(0, 2.2 * size, 0), Palette.Earth, { shadow = false })
	for k = 1, 5 do
		Kit.block(parent, "Frond", V(1, 2.6, 0.3) * size, at * CF(0, 2.2 * size, 0) * A(0, k / 5 * math.pi * 2, 0) * A(math.rad(-32), 0, 0) * CF(0, 1.3 * size, 0), shade(Palette.Leaf, 0.08 + (k % 2) * 0.1), { shadow = false })
	end
	Kit.block(parent, "Frond", V(0.9, 3, 0.9) * size, at * CF(0, 3.4 * size, 0) * A(0, 0.6, 0), shade(Palette.Leaf, 0.1), { shadow = false })
end

function Scenery.lamp(parent: Instance, at: CFrame, lit: boolean?)
	Kit.cylinder(parent, "LampFoot", 1.7, 0.9, at * CF(0, 0.45, 0), Palette.SlateLight, { shadow = false })
	Kit.cylinder(parent, "LampPost", 0.5, 9, at * CF(0, 5, 0), Palette.Slate, { solid = true, shadow = false })
	Kit.cylinder(parent, "LampCage", 1.2, 0.4, at * CF(0, 9.4, 0), Palette.Slate, { shadow = false })
	local bulb = Kit.ball(parent, "Bulb", 1.9, at * CF(0, 10.4, 0), Palette.Warm, { material = Neon, shadow = false })
	Kit.cylinder(parent, "LampCap", 1, 0.4, at * CF(0, 11.4, 0), Palette.Slate, { shadow = false })
	if lit then
		Kit.light(bulb, Palette.Warm, 1.2, 18)
	end
end

function Scenery.bench(parent: Instance, at: CFrame)
	Kit.block(parent, "Seat", V(6, 0.4, 1.8), at * CF(0, 1.5, 0), Palette.Wood, { solid = true, shadow = false })
	Kit.block(parent, "Back", V(6, 1.6, 0.4), at * CF(0, 2.6, 0.9) * A(math.rad(10), 0, 0), Palette.Wood, { shadow = false })
	for _, x in { -2.4, 2.4 } do
		Kit.block(parent, "Leg", V(0.5, 1.4, 1.8), at * CF(x, 0.7, 0), Palette.Slate, { shadow = false })
	end
end

-- The game's mark: a crown of blocks, standing upright and facing -Z. `wide` is how wide it is.
function Scenery.crown(parent: Instance, at: CFrame, wide: number, lit: boolean?)
	local s = wide / 4
	local look: Kit.Look = { material = if lit == false then nil else Neon, shadow = false, shine = if lit == false then 0.15 else 0 }
	Kit.block(parent, "Crown", V(4, 0.9, 0.7) * s, at * CF(0, -0.9 * s, 0), Palette.Gold, look)
	for _, x in { -1, 0, 1 } do
		local high = if x == 0 then 2.4 else 1.9
		local foot = at * CF(x * 1.5 * s, -0.5 * s, 0) * A(0, 0, -x * math.rad(12))
		for _, side in { -1, 1 } do
			Kit.wedge(parent, "Crown", V(0.66, high, 0.72) * s, foot * CF(side * 0.36 * s, high / 2 * s, 0) * A(0, side * math.rad(-90), 0), Palette.Gold, look)
		end
		Kit.ball(parent, "CrownTip", 0.62 * s, foot * CF(0, (high + 0.15) * s, 0), shade(Palette.Gold, 0.3), look)
	end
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
	Kit.block(parent, "SignBack", V(size.X + 1.3, size.Y + 1.3, thick * 0.6), at, Palette.Trim, { shadow = false })
	local board = Kit.block(parent, name, size + V(0, 0, 0.2), at, face or Palette.Ink, { shadow = false })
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

-- A cloud: a few soft balls.
function Scenery.cloud(parent: Instance, at: Vector3, size: number, tint: Color3)
	for _, c in { { 0, 0, 0, 1 }, { 0.7, -0.1, 0.1, 0.7 }, { -0.72, -0.12, -0.1, 0.74 }, { 0.2, 0.26, 0, 0.66 }, { -1.2, -0.2, 0, 0.46 }, { 1.15, -0.2, 0, 0.44 } } do
		Kit.egg(parent, "Cloud", V(c[4] * size * 1.3, c[4] * size * 0.72, c[4] * size), CF(at + V(c[1], c[2], c[3]) * size), tint, { shadow = false })
	end
end

return Scenery
