--!strict
-- Builds the sealed gate at the end of the welcome avenue: a great ring of stone and gold on a
-- stair, budded columns either side, and a sign with the time on it. The butterfly's wings that
-- close it, and everything about it that moves, belong to each screen (client/Views/GateView).
--
-- Parts that a screen looks for: GatePool (the light inside the ring), GateLamp (what wakes up when
-- it opens), and the sign called GateSign.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Domain = require(ReplicatedStorage.Shared.Domain)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Scenery = require(script.Parent.Scenery)

local Gate = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIT: Kit.Look = { material = Enum.Material.Neon, shadow = false }
local SOFT: Kit.Look = { shadow = false }
local GILT: Kit.Look = { shine = 0.18, shadow = false }
local STONE, STONE_, DARK, PALE, GOLD = rgb(78, 66, 124), rgb(94, 82, 146), rgb(44, 36, 80), rgb(206, 198, 232), rgb(214, 176, 100)
local ASLEEP = rgb(92, 84, 128)

local function lamp(p: BasePart)
	p:SetAttribute("GateLamp", 1)
end

function Gate.build(parent: Instance): Model
	local m = Kit.model(parent, "Gate")
	local c = Plot.around(Domain.GATE.turn, Domain.GATE.far) -- (facing the middle: +Z)
	for n, r in { 23, 20.5, 18 } do
		Kit.cylinder(m, "Step", r * 2, 0.8, c * CF(0, 0.1 + n * 0.8, 0), if n % 2 == 1 then STONE_ else STONE, { solid = true, shadow = false })
		Kit.cylinder(m, "StepEdge", r * 2 + 0.4, 0.2, c * CF(0, n * 0.8 - 0.1, 0), GOLD, GILT)
	end
	-- The ring, standing on the stair.
	local mid = c * CF(0, 20.5, -2)
	local flat = mid * A(math.rad(90), 0, 0)
	Kit.ring(m, "Ring", 34, 4, 5, flat, { STONE, STONE_ }, 24, { solid = true })
	Kit.ring(m, "RingEdge", 38, 1, 6, flat, { PALE }, 30, SOFT)
	Kit.ring(m, "RingGold", 30, 0.8, 6, flat, { GOLD }, 28, GILT)
	for k = 0, 11 do
		-- (Twelve petals round it, each with a lamp.)
		local cf = mid * A(0, 0, k * math.pi / 6)
		Kit.egg(m, "Petal", V(4.4, 7.6, 1.6), cf * CF(0, 21.4, 0), if k % 2 == 0 then rgb(120, 78, 190) else rgb(74, 122, 172), SOFT)
		lamp(Kit.egg(m, "Lamp", V(1.7, 2.4, 1.4), cf * CF(0, 17, 2.9), ASLEEP, LIT))
	end
	for n, across in { 28.6, 21, 13, 6 } do
		local p = Kit.cylinder(m, "Pool", across, 0.7 + n * 0.3, flat * CF(0, 0, 0), ({ rgb(44, 32, 86), rgb(64, 46, 120), rgb(86, 64, 154), rgb(112, 90, 180) })[n], { material = Enum.Material.Neon, fade = 0.1, shadow = false })
		p:SetAttribute("GatePool", n)
	end
	for _, x in { -1, 1 } do
		-- Columns, each with a flower in bud on top.
		local at = c * CF(x * 27, 0, 1)
		Kit.cylinder(m, "Foot", 9, 3, at * CF(0, 1.5, 0), DARK, { solid = true, shadow = false })
		Kit.cylinder(m, "Column", 5.4, 30, at * CF(0, 16, 0), STONE, { solid = true })
		for n = 0, 2 do
			Kit.cylinder(m, "Band", 6.4, 1, at * CF(0, 6 + n * 11, 0), if n == 1 then PALE else GOLD, GILT)
		end
		for k = 0, 5 do
			Kit.egg(m, "Bud", V(4.4, 9, 2), at * CF(0, 31, 0) * A(0, k * math.pi / 3, 0) * CF(0, 3.6, 1.9) * A(math.rad(-8), 0, 0), if k % 2 == 0 then rgb(150, 96, 222) else rgb(120, 78, 190), SOFT)
		end
		lamp(Kit.ball(m, "Lamp", 3, at * CF(0, 40, 0), ASLEEP, LIT))
		-- Crystals and flowers at the foot.
		for k, s in { { 0, 0, 8, 0.1 }, { 2.2, 0.8, 5.4, -0.34 }, { -2, 0.6, 6, 0.32 } } do
			Kit.block(m, "Crystal", V(1.9, s[3], 1.9), c * CF(x * 20 + s[1], s[3] * 0.4, 9 + s[2]) * A(0.1, 0.78, s[4]), if k % 2 == 1 then rgb(150, 116, 232) else rgb(96, 190, 214), { material = Enum.Material.Glass, fade = 0.12, shine = 0.2, solid = true, shadow = false })
		end
		for k = 0, 3 do
			local at_ = c * CF(x * (15 + k * 4.6), 0, 15 - k * 1.6)
			Kit.block(m, "Stem", V(0.3, 2.2, 0.3), at_ * CF(0, 1.1, 0), rgb(48, 110, 92), SOFT)
			for n = 0, 4 do
				Kit.egg(m, "Bloom", V(0.9, 1.5, 0.24), at_ * CF(0, 2.2, 0) * A(0, n * 1.257, 0) * A(math.rad(-52), 0, 0) * CF(0, 0.7, 0), if k % 2 == 0 then rgb(160, 108, 230) else rgb(92, 180, 206), SOFT)
			end
			lamp(Kit.ball(m, "Lamp", 0.7, at_ * CF(0, 2.5, 0), ASLEEP, LIT))
		end
		Scenery.lamp(m, c * CF(x * 9.4, 0, 30))
	end
	-- What it says: on a board over the ring, big enough to read from the plaza.
	for _, x in { -11, 11 } do
		Kit.block(m, "Post", V(1, 7, 1), c * CF(x, 43.4, -2), GOLD, GILT)
	end
	Scenery.sign(m, "GateSign", V(38, 13, 1), c * CF(0, 50.6, -1) * A(0, math.pi, 0) * A(math.rad(4), 0, 0), {
		{ name = "Title", text = "VESPERA", size = 168, colour = rgb(236, 216, 160), y = 0.02, high = 0.38 },
		{ name = "Status", text = "THE HOLLOW MONARCH SLEEPS", size = 74, colour = rgb(190, 176, 232), y = 0.4, high = 0.2 },
		{ name = "Time", text = "", size = 150, y = 0.62, high = 0.34 },
	}, rgb(140, 100, 226), rgb(30, 22, 58))
	local spot = Kit.block(m, "Spot", V(1, 1, 1), c * CF(0, 6, 8), Palette.White, { fade = 1, shadow = false })
	spot:SetAttribute("Prompt", "gate")
	return m
end

return Gate
