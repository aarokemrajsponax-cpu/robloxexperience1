--!strict
-- Bandit, the raccoon who robs every new player, and (with the Starter Pack) works for them after it: what
-- makes him the one and only, his eyebrows and his red scarf. Also his scarf and his loot, for pictures.

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local Pet = require(script.Parent.Pet)
local Weapon = require(script.Parent.Weapon)

local Bandit = {}
Bandit.SCARF = Color3.fromRGB(232, 58, 70)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local PLAIN: Kit.Look = { shadow = false }

-- The colour of one link of the scarf's end, counting from the knot.
function Bandit.link(k: number): Color3
	return Palette.shade(Bandit.SCARF, if k % 2 == 0 then 0.1 else 0)
end

-- His eyebrows and scarf, put on a raccoon standing at `from`, `size` times as big. Handed back: what goes
-- with his head, and what goes with his body.
function Bandit.wear(m: Model, from: CFrame, size: number): ({ BasePart }, { BasePart })
	-- (These instead of his own small ones.)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Brow" then
			d.Transparency = 1
		end
	end
	local head: { BasePart } = {}
	for side = -1, 1, 2 do
		table.insert(head, Kit.block(m, "Brow", V(0.74, 0.2, 0.2) * size, from * CF(V(side * 0.5, 2.98, -1.22) * size) * A(0.2, side * -0.28, side * 0.42), Color3.fromRGB(44, 46, 60), PLAIN))
	end
	return head, {
		Kit.egg(m, "Scarf", V(1.72, 0.5, 1.66) * size, from * CF(V(0, 1.78, -0.02) * size), Bandit.SCARF, PLAIN),
		Kit.ball(m, "Knot", 0.46 * size, from * CF(V(0.5, 1.78, 0.72) * size), Bandit.SCARF, PLAIN),
	}
end

-- The end of a scarf, caught by the wind: from `at`, along its +X, for a picture.
function Bandit.streamer(m: Instance, at: CFrame, long: number, wide: number)
	local n = 9
	local function spot(t: number): Vector3
		return V(t * long, math.sin(t * 5.2) * 0.2 * long * (0.35 + t * 0.4) * 0.6, math.sin(t * 4 + 1) * 0.06 * long)
	end
	for k = 1, n do
		local a, b = (at * CF(spot((k - 1) / n))).Position, (at * CF(spot(k / n))).Position
		Kit.block(m, "ScarfEnd", V(0.12, wide * (1 - k / n * 0.25), (b - a).Magnitude * 1.14), CFrame.lookAt((a + b) / 2, b, at.UpVector), Bandit.link(k), PLAIN)
	end
end

-- The scarf by itself, tied, its end flying.
function Bandit.scarf(parent: Instance)
	local m = Kit.model(nil, "Scarf")
	local at = CF(-0.95, 0.25, 0) * A(0.28, 0.35, -0.12)
	for k = 0, 13 do
		local a = k / 14 * math.pi * 2
		Kit.egg(m, "Wrap", V(0.62, 0.62, 0.5), at * A(0, a, 0) * CF(0, math.sin(a * 2) * 0.05, -0.78), Bandit.link(k), PLAIN)
	end
	Kit.ball(m, "Knot", 0.62, at * CF(0.74, -0.06, -0.52), Bandit.SCARF, PLAIN)
	Bandit.streamer(m, at * CF(0.86, -0.1, -0.5), 2.5, 0.82)
	Bandit.streamer(m, at * CF(0.8, -0.24, -0.6) * A(0, 0, -0.5), 1.4, 0.7)
	m.Parent = parent
end

-- Him, for a picture: facing -Z, scarf flying. `loot`: with his bag, and what's fallen out of it.
function Bandit.show(parent: Instance, at: CFrame, loot: boolean?): Model
	local built = Pet.build("raccoon", at, nil)
	local m = built.model
	Bandit.wear(m, at, 1)
	-- (On the other side of him from the bag.)
	Bandit.streamer(m, if loot then at * CF(-0.7, 1.82, 0.5) * A(0, math.pi + 0.35, 0.2) else at * CF(0.7, 1.82, 0.66) * A(0, 0.2, 0.34), 2.5, 0.72)
	if loot then
		-- (Set down beside him, the way a sack stands: on its bottom, its neck in the air.)
		Weapon.build("Loot", at * CF(2.3, 4.72, 0.95) * A(0, -0.2, 0) * A(0, 0, math.pi - 0.1), m)
		for k, p in { { 1.5, -1.5, 0.2 }, { 2.75, -1.15, -0.3 }, { 2.15, -1.75, 0.4 }, { -1.45, -1.3, 0.1 }, { -2.0, -0.85, -0.2 } } do
			local c = at * CF(p[1], 0.13, p[2]) * A(p[3], k, 0)
			Kit.cylinder(m, "Coin", 0.78, 0.16, c, Palette.Gold, { shine = 0.18, shadow = false })
			Kit.cylinder(m, "Coin", 0.54, 0.2, c, Palette.shade(Palette.Gold, 0.35), { shine = 0.18, shadow = false })
		end
	end
	m.Parent = parent
	return m
end

return Bandit
