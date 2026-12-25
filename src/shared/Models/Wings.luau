--!strict
-- Butterfly wings: coloured cells between dark veins, lit spots along the edge, an eye on each. The
-- same wing at every size: a pet's, the ones players wear, Vespera's own, and the great gate's.
--
-- A wing is drawn flat, out along +X and up along +Y from its hinge, for the right side; the left is
-- its mirror. `span` is how far it reaches. Upper and lower halves are handed back apart, so they can
-- beat one just after the other.

local Kit = require(script.Parent.Parent.Kit)

local Wings = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local NEON = Enum.Material.Neon

export type Colours = {
	edge: Color3, -- veins and border
	near: Color3, -- the cells by the body...
	far: Color3, -- ...running to this at the tips
	spot: Color3, -- the lights along the edge
	eye: Color3, -- the middle of the eyes
	lit: boolean?, -- the cells themselves glow
}
export type Half = { parts: { BasePart } }
-- `detail`: 1 for something small (a pet), 2 for something worn, 3 for something to stand and look at.

-- Round the outside, from the hinge along the top to the tip and back.
local UPPER = { { 0.02, 0.03 }, { 0.24, 0.4 }, { 0.52, 0.74 }, { 0.8, 0.95 }, { 1.0, 0.98 }, { 1.03, 0.8 }, { 0.93, 0.56 }, { 0.86, 0.34 }, { 0.74, 0.17 }, { 0.36, 0.04 } }
local LOWER = { { 0.02, 0.0 }, { 0.42, 0.03 }, { 0.7, 0.02 }, { 0.84, -0.14 }, { 0.82, -0.36 }, { 0.68, -0.54 }, { 0.6, -0.7 }, { 0.6, -0.96 }, { 0.5, -1.02 }, { 0.44, -0.72 }, { 0.3, -0.62 }, { 0.16, -0.38 } }
-- (The same with fewer corners, for the small ones.)
local UPPER_ = { UPPER[1], UPPER[2], UPPER[4], UPPER[5], UPPER[7], UPPER[9], UPPER[10] }
local LOWER_ = { LOWER[1], LOWER[3], LOWER[5], LOWER[7], LOWER[8], LOWER[9], LOWER[11], LOWER[12] }
-- The cells: { which way (degrees up from flat), from, to (how far out), how wide }.
local CELLS_UP = { { 47, 0.2, 1.16, 0.15 }, { 38.5, 0.3, 1.16, 0.15 }, { 29.5, 0.32, 0.96, 0.14 }, { 19.5, 0.28, 0.86, 0.13 }, { 10, 0.22, 0.7, 0.1 } }
local CELLS_LOW = { { -8, 0.2, 0.78, 0.15 }, { -22, 0.22, 0.84, 0.17 }, { -37, 0.22, 0.86, 0.17 }, { -52, 0.24, 0.9, 0.15 }, { -64, 0.2, 0.6, 0.12 } }
local SPOTS_UP = { { 0.9, 0.93 }, { 0.98, 0.8 }, { 0.915, 0.62 }, { 0.855, 0.44 }, { 0.76, 0.265 } }
local SPOTS_LOW = { { 0.785, -0.12 }, { 0.785, -0.3 }, { 0.7, -0.47 }, { 0.36, -0.6 } }

local function half(m: Instance, at: CFrame, side: number, span: number, c: Colours, detail: number, outline: { { number } }, cells: { { number } }, spots: { { number } }, eye: { number }): Half
	local parts: { BasePart } = {}
	local thin = math.max(0.05, span * 0.012)
	local function on(x: number, y: number, z: number?): CFrame
		return at * CF(side * x * span, y * span, z or 0)
	end
	local dark: Kit.Look = { shadow = detail >= 3 }
	if detail >= 2 then
		-- (The dark of it: a fan from the hinge round the outline.)
		local hinge = on(outline[1][1], outline[1][2]).Position
		for k = 2, #outline - 1 do
			for _, p in Kit.triangle(m, "Vein", hinge, on(outline[k][1], outline[k][2]).Position, on(outline[k + 1][1], outline[k + 1][2]).Position, thin, c.edge, dark) do
				table.insert(parts, p)
			end
		end
	end
	for k, cell in cells do
		local turn = math.rad(cell[1])
		local middle, long = (cell[2] + cell[3]) / 2, cell[3] - cell[2]
		if detail == 1 then
			-- (Small: each cell wears its own dark edge.)
			table.insert(parts, Kit.egg(m, "Vein", V((long + 0.2) * span, cell[4] * 1.9 * span, thin * 1.6), on(math.cos(turn) * middle, math.sin(turn) * middle) * A(0, 0, side * turn), c.edge, { shadow = false }))
		end
		local n = if detail == 1 then 1 else 2
		for h = 1, n do
			-- (Deep by the body, and lighter towards the tip.)
			local from = cell[2] + long * (h - 1) / n * 0.82
			local to = if h == n then cell[3] else from + long * 0.62
			local mid = (from + to) / 2
			table.insert(parts, Kit.egg(
				m,
				"Cell",
				V((to - from) * span, cell[4] * (if h == 1 and n == 2 then 0.8 else 1) * span, thin * (2.6 + h * 0.5 + (k % 2) * 0.2)),
				on(math.cos(turn) * mid, math.sin(turn) * mid) * A(0, 0, side * turn),
				c.near:Lerp(c.far, if n == 1 then 0.35 + (k - 1) / #cells * 0.5 else (h - 1) * 0.8 + (k - 1) / #cells * 0.2),
				{ shadow = false, shine = 0.1, material = if c.lit then NEON else nil }
			))
		end
	end
	for k, s in spots do
		if detail > 1 or k % 2 == 1 then
			local size = (if detail == 1 then 0.12 else 0.075) * span
			table.insert(parts, Kit.egg(m, "Spot", V(size, size, thin * 3.4), on(s[1], s[2]), c.spot, { material = NEON, shadow = false }))
		end
	end
	if detail >= 2 then
		local colours = { c.edge, c.spot, c.edge, c.eye }
		for n, wide in { 0.25, 0.2, 0.145, 0.085 } do
			local size = wide * eye[3] * span
			table.insert(parts, Kit.egg(m, "Eye", V(size, size, thin * (3.4 + n * 0.5)), on(eye[1], eye[2]), colours[n], { material = if n == 4 then NEON else nil, shine = if n == 2 then 0.15 else 0, shadow = false }))
		end
	end
	return { parts = parts }
end

-- One side's wing. `side`: 1 the right (+X), -1 the left.
function Wings.side(m: Instance, at: CFrame, side: number, span: number, c: Colours, detail: number): (Half, Half)
	-- (The lower half sits a touch behind the upper.)
	local low = half(m, at * CF(0, 0, span * 0.03), side, span, c, detail, if detail >= 3 then LOWER else LOWER_, CELLS_LOW, SPOTS_LOW, { 0.55, -0.27, 0.95 })
	local up = half(m, at, side, span, c, detail, if detail >= 3 then UPPER else UPPER_, CELLS_UP, SPOTS_UP, { 0.7, 0.6, 1.1 })
	return up, low
end

-- A small butterfly, about `size` across, that somebody else flies: its body, and the two wings that
-- turn about it (each a joint, for client/Views/Rig).
export type Small = { root: BasePart, left: { BasePart }, right: { BasePart } }
function Wings.small(m: Instance, size: number, colour: Color3, to: Color3): Small
	local root = Kit.egg(m, "Body", V(0.1, 0.1, 0.5) * size, CF(), Color3.fromRGB(30, 24, 48), { shadow = false })
	local function wing(side: number): { BasePart }
		return {
			Kit.egg(m, "Wing", V(0.62, 0.04, 0.46) * size, CF(side * 0.32 * size, 0, -0.13 * size) * A(0, side * 0.5, 0), colour, { material = NEON, fade = 0.1, shadow = false }),
			Kit.egg(m, "Wing", V(0.44, 0.04, 0.36) * size, CF(side * 0.25 * size, 0, 0.2 * size) * A(0, side * -0.5, 0), to, { material = NEON, fade = 0.1, shadow = false }),
		}
	end
	return { root = root, left = wing(-1), right = wing(1) }
end

local rgb = Color3.fromRGB
Wings.Vespera = { edge = rgb(30, 20, 58), near = rgb(146, 66, 206), far = rgb(58, 184, 208), spot = rgb(246, 220, 150), eye = rgb(120, 240, 240) } :: Colours
-- (After she changes.)
Wings.Risen = { edge = rgb(16, 10, 34), near = rgb(176, 48, 214), far = rgb(48, 176, 190), spot = rgb(255, 226, 140), eye = rgb(255, 246, 214), lit = true } :: Colours
-- (The gate, asleep.)
Wings.Asleep = { edge = rgb(34, 30, 58), near = rgb(74, 58, 122), far = rgb(70, 108, 146), spot = rgb(150, 138, 176), eye = rgb(110, 150, 176) } :: Colours

return Wings
