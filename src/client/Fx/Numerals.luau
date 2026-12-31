--!strict
-- Giant numbers, for the sky: each figure's a few strokes of light, a wide warm one with a thin white-hot one in
-- front of it. The parts are made once and moved from one figure to the next.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local NEON: Kit.Look = { material = Enum.Material.Neon, shadow = false }
local MOST = 17 -- strokes in one figure

local Numerals = {}

---------------------------------------------------------------------------------------------------
-- How each is drawn: points along it, in a box one high and 0.6 wide with its middle at nought
---------------------------------------------------------------------------------------------------
type Point = { number }
local function arc(x: number, y: number, wide: number, high: number, from: number, to: number, count: number): { Point }
	local list: { Point } = {}
	for k = 0, count do
		local a = math.rad(from + (to - from) * k / count)
		table.insert(list, { x + math.cos(a) * wide, y + math.sin(a) * high })
	end
	return list
end
local function join(...: { Point }): { Point }
	local all: { Point } = {}
	for _, list in { ... } do
		table.move(list, 1, #list, #all + 1, all)
	end
	return all
end
local SIX = join({ { 0.2, 0.47 }, { -0.04, 0.33 }, { -0.21, 0.1 } }, arc(0, -0.2, 0.28, 0.27, 165, 525, 12))
local NINE: { Point } = {}
for k, p in SIX do
	NINE[k] = { -p[1], -p[2] }
end
local DRAWN: { [string]: { { Point } } } = {
	["0"] = { arc(0, 0, 0.27, 0.47, 90, 450, 16) },
	["1"] = { { { -0.17, 0.29 }, { 0.03, 0.47 }, { 0.03, -0.47 } }, { { -0.17, -0.47 }, { 0.23, -0.47 } } },
	["2"] = { join(arc(0, 0.2, 0.26, 0.27, 165, -30, 9), { { -0.26, -0.47 }, { 0.27, -0.47 } }) },
	["3"] = { arc(-0.01, 0.23, 0.24, 0.24, 150, -80, 7), arc(-0.01, -0.21, 0.28, 0.26, 80, -150, 8) },
	["4"] = { { { 0.12, -0.47 }, { 0.12, 0.47 }, { -0.28, -0.17 }, { 0.3, -0.17 } } },
	["5"] = { join({ { 0.24, 0.47 }, { -0.2, 0.47 }, { -0.23, 0.07 } }, arc(-0.01, -0.18, 0.28, 0.29, 118, -145, 10)) },
	["6"] = { SIX },
	["7"] = { { { -0.27, 0.47 }, { 0.27, 0.47 }, { -0.08, -0.47 } } },
	["8"] = { arc(0, 0.24, 0.22, 0.23, 90, 450, 8), arc(0, -0.22, 0.27, 0.25, 90, 450, 9) },
	["9"] = { NINE },
}
-- (`a`, `b`: how far past each of its ends a stroke goes for its corners to meet, in widths.)
type Stroke = { x: number, y: number, turn: number, long: number, a: number, b: number }
local STROKES: { [string]: { Stroke } } = {}
for figure, lines in DRAWN do
	local list: { Stroke } = {}
	for _, line in lines do
		local first, last = line[1], line[#line]
		local shut = math.abs(first[1] - last[1]) + math.abs(first[2] - last[2]) < 0.01
		local function way(k: number): number
			return math.atan2(line[k + 1][2] - line[k][2], line[k + 1][1] - line[k][1])
		end
		-- (The bend between two strokes; at a loose end, square.)
		local function bend(k: number, n: number): number
			local count = #line - 1
			if n < 1 or n > count then
				if not shut then
					return 0
				end
				n = if n < 1 then count else 1
			end
			local gap = math.abs((way(k) - way(n) + math.pi) % (math.pi * 2) - math.pi)
			return math.min(0.5, math.tan(math.min(gap, 2.6) / 2) / 2)
		end
		for k = 1, #line - 1 do
			local p, q = line[k], line[k + 1]
			table.insert(list, { x = (p[1] + q[1]) / 2, y = (p[2] + q[2]) / 2, turn = way(k), long = math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2), a = bend(k, k - 1), b = bend(k, k + 1) })
		end
	end
	STROKES[figure] = list
end

---------------------------------------------------------------------------------------------------
-- The figures
---------------------------------------------------------------------------------------------------
export type Figure = { wide: { Part }, core: { Part }, shown: string, size: number }
local AWAY = CF(0, -900, 0)

function Numerals.make(parent: Instance, warm: Color3, hot: Color3): Figure
	local f: Figure = { wide = {}, core = {}, shown = "", size = 0 }
	for k = 1, MOST do
		f.wide[k] = Kit.block(parent, "Figure", V(1, 1, 1), AWAY, warm, NEON)
		f.core[k] = Kit.block(parent, "Figure", V(1, 1, 1), AWAY, hot, NEON)
	end
	return f
end

-- Puts it where it goes: `at` is the middle of it, facing -Z; `high` how tall; "" for nothing. `move` takes each part
-- and where it's to be (they're all moved at once).
function Numerals.set(f: Figure, figure: string, at: CFrame, high: number, move: (p: BasePart, cf: CFrame) -> ())
	local list = STROKES[figure]
	if not list or high < 0.5 then
		if f.shown ~= "" then
			f.shown = ""
			for k = 1, MOST do
				move(f.wide[k], AWAY)
				move(f.core[k], AWAY)
			end
		end
		return
	end
	local new = f.shown ~= figure or math.abs(f.size - high) > high * 0.004
	for k = 1, MOST do
		local s = list[k]
		if s then
			-- (Whoever's in front of it sees its right on their left.)
			local mid = at * CF(-s.x * high, s.y * high, 0) * A(0, 0, -s.turn)
			for n, p in { f.wide[k], f.core[k] } do
				local across = high * (if n == 1 then 0.17 else 0.055)
				local a, b = s.a * across, s.b * across
				if n == 1 then
					-- (Loose ends stick out past the bright one all round.)
					a, b = if s.a == 0 then high * 0.057 else a, if s.b == 0 then high * 0.057 else b
				end
				if new then
					p.Size = V(s.long * high + a + b, across, high * (if n == 1 then 0.05 else 0.07))
				end
				move(p, mid * CF((a - b) / 2, 0, if n == 1 then 0 else -high * 0.025))
			end
		elseif f.shown ~= figure then
			move(f.wide[k], AWAY)
			move(f.core[k], AWAY)
		end
	end
	if new then
		f.shown, f.size = figure, high
	end
end

return Numerals
