--!strict
-- Quiet snow on a clear night, warm lights strung out from the top of the tower, white hills with trees on them; and
-- Orin, all in red, going round over the roofs in a sleigh with four deer in front of it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local SkyKit = require(script.Parent.Parent.SkyKit)
local OrinView = require(script.Parent.Parent.Parent.Views.OrinView)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local HOLD, around = SkyKit.HOLD, SkyKit.around
local WHITE = Palette.White
local NEON: Kit.Look = { material = Enum.Material.Neon, shadow = false }
local PLAIN: Kit.Look = { shadow = false }
local RED, GOLD, SNOW, DEER = rgb(206, 38, 50), rgb(255, 206, 104), rgb(238, 246, 255), rgb(158, 108, 74)
local BULBS = { rgb(255, 214, 130), rgb(255, 96, 88), rgb(255, 240, 214), rgb(120, 214, 150) }
local OUT, HIGH, PACE = 84, 60, 0.2 -- the way the sleigh goes: how far from the middle, how high, how fast round
local BIG = 1.7 -- the sleigh and its deer, next to him

local function build(add: SkyKit.Add)
	local random = Random.new(12)
	for k = 1, 26 do
		local size = random:NextNumber(1.2, 2.8)
		add(Kit.egg(HOLD, "Star", V(size, size, size), CF(around(k * 2.399, 350, 90 + 210 * (k / 26) ^ 0.8)), rgb(226, 234, 255), NEON), { wheel = 0.004 })
	end
	local moon = around(math.pi - 0.8, 330, 190)
	add(Kit.ball(HOLD, "Moon", 58, CF(moon), rgb(250, 246, 230), NEON))
	add(Kit.ball(HOLD, "Glow", 82, CF(moon), rgb(190, 214, 255), { material = Enum.Material.Neon, fade = 0.88, shadow = false }))
	for k, top in SkyKit.hills(add, { SNOW, rgb(214, 230, 250), rgb(226, 238, 255) }, 11, 80) do
		for n = -1, 1 do
			-- (A fir: three skirts, snow on each.)
			local at = CF(top) * A(0, k / 11 * math.pi * 2, 0) * CF(n * 38, -math.abs(n) * 7 - 2, -10)
			local tall = 1 + ((k + n) % 3) * 0.2
			for r = 0, 2 do
				add(Kit.egg(HOLD, "Fir", V(26 - r * 7, 20, 26 - r * 7) * tall, at * CF(0, (8 + r * 11) * tall, 0), if r == 2 then SNOW else rgb(52, 116 + r * 18, 104), PLAIN))
			end
		end
	end
	-- Lights on strings, from over the middle out to the roofs.
	for k = 0, 7 do
		local turn = (k + 0.5) / 8 * math.pi * 2
		for n = 1, 9 do
			local x = n / 9
			add(Kit.ball(HOLD, "Bulb", 2.6, CF(around(turn, 14 + x * 158, 88 - x * 22 - math.sin(x * math.pi) * 17)), BULBS[(k + n) % 4 + 1], NEON))
		end
	end
end

type Bit = { part: BasePart, off: CFrame, leg: number? }

local live = SkyKit.alive("Snowfall", function(folder)
	local sleigh: { Bit } = {}
	local function on(list: { Bit }, p: BasePart, leg: number?)
		p.Size *= BIG
		table.insert(list, { part = p, off = CF(p.CFrame.Position * BIG) * p.CFrame.Rotation, leg = leg })
	end
	-- (It faces -Z, its floor at nought.)
	on(sleigh, Kit.block(folder, "Floor", V(3.6, 0.5, 5.4), CF(0, 0, 0), RED, PLAIN))
	on(sleigh, Kit.block(folder, "Back", V(3.8, 3.2, 0.5), CF(0, 1.6, 2.8) * A(0.2, 0, 0), RED, PLAIN))
	on(sleigh, Kit.block(folder, "Rail", V(4, 0.36, 0.7), CF(0, 3.2, 3.1), GOLD, NEON))
	on(sleigh, Kit.egg(folder, "Front", V(3.7, 2.8, 1.8), CF(0, 0.7, -2.7), RED, PLAIN))
	for _, x in { -1, 1 } do
		on(sleigh, Kit.block(folder, "Side", V(0.4, 1.7, 5.4), CF(x * 1.75, 0.8, 0.1), RED, PLAIN))
		on(sleigh, Kit.block(folder, "Rail", V(0.56, 0.3, 5.6), CF(x * 1.75, 1.75, 0.1), GOLD, NEON))
		on(sleigh, Kit.block(folder, "Runner", V(0.36, 0.3, 7.4), CF(x * 1.5, -1.3, -0.4), GOLD, NEON))
		on(sleigh, Kit.block(folder, "Runner", V(0.36, 0.3, 1.8), CF(x * 1.5, -0.8, -4.6) * A(0.7, 0, 0), GOLD, NEON))
		for _, z in { -1.6, 1.6 } do
			on(sleigh, Kit.block(folder, "Post", V(0.3, 1.2, 0.3), CF(x * 1.5, -0.7, z), GOLD, NEON))
		end
	end
	on(sleigh, Kit.egg(folder, "Sack", V(3.4, 4, 3), CF(0, 2.6, 1.6), rgb(176, 122, 78), PLAIN))
	for k, x in { { at = V(-0.9, 4.6, 1.2), colour = rgb(62, 150, 210) }, { at = V(0.8, 4.8, 1.8), colour = rgb(250, 246, 236) }, { at = V(0, 5.1, 1.2), colour = rgb(74, 176, 116) } } do
		on(sleigh, Kit.block(folder, "Present", V(1.5, 1.5, 1.5), CF(x.at) * A(0.2, k * 0.7, 0.2), x.colour, PLAIN))
	end
	-- Four deer, two and two.
	local deer: { { bits: { Bit }, off: CFrame, seed: number } } = {}
	for k = 0, 3 do
		local bits: { Bit } = {}
		on(bits, Kit.egg(folder, "Body", V(1.5, 1.6, 3), CF(0, 2.1, 0), DEER, PLAIN))
		on(bits, Kit.egg(folder, "Neck", V(0.8, 1.9, 0.9), CF(0, 3.1, -1.4) * A(-0.5, 0, 0), DEER, PLAIN))
		on(bits, Kit.egg(folder, "Head", V(0.9, 0.9, 1.5), CF(0, 3.9, -2.1) * A(-0.2, 0, 0), Palette.shade(DEER, 0.12), PLAIN))
		on(bits, Kit.ball(folder, "Nose", 0.4, CF(0, 3.8, -2.8), rgb(66, 46, 44), PLAIN))
		on(bits, Kit.cylinder(folder, "Collar", 1.15, 0.36, CF(0, 2.9, -1.3) * A(-0.5, 0, 0), RED, PLAIN))
		on(bits, Kit.ball(folder, "Bell", 0.5, CF(0, 2.5, -1.8), GOLD, NEON))
		on(bits, Kit.egg(folder, "Tail", V(0.5, 0.7, 0.5), CF(0, 2.5, 1.5), WHITE, PLAIN))
		for _, x in { -1, 1 } do
			on(bits, Kit.block(folder, "Antler", V(0.18, 1.5, 0.18), CF(x * 0.5, 4.9, -1.8) * A(0.2, 0, x * -0.42), rgb(244, 222, 180), PLAIN))
			on(bits, Kit.block(folder, "Antler", V(0.16, 0.8, 0.16), CF(x * 0.95, 5.1, -1.95) * A(-0.5, 0, x * -1.0), rgb(244, 222, 180), PLAIN))
			on(bits, Kit.egg(folder, "Leg", V(0.44, 2, 0.5), CF(x * 0.45, 1.1, -0.9), DEER, PLAIN), 1)
			on(bits, Kit.egg(folder, "Leg", V(0.44, 2, 0.5), CF(x * 0.45, 1.1, 1), DEER, PLAIN), -1)
		end
		table.insert(deer, { bits = bits, off = CF((k % 2 * 2 - 1) * 1.6 * BIG, -1.4 * BIG, (-7.2 - k // 2 * 4.4) * BIG), seed = k // 2 * 0.9 + k % 2 * 0.3 })
	end
	-- Him: his coat's red tonight, with white on its edges, and he's left his wings under it.
	local him = OrinView.actor(folder)
	for _, p in him.model:GetChildren() do
		if p.Name == "Vein" or p.Name == "Cell" then
			p.Parent = nil
		elseif p:IsA("BasePart") then
			if p.Name == "Coat" or p.Name == "Tail" or p.Name == "Collar" then
				p.Color = RED
			elseif p.Name == "Sleeve" then
				p.Color = Palette.shade(RED, 0.08)
			elseif p.Name == "Trim" or p.Name == "Cuff" then
				p.Color = WHITE
			end
			p.CastShadow = false
		end
	end
	local hat = {
		{ part = Kit.cylinder(folder, "Hat", 2.3, 0.6, CF(), WHITE, PLAIN), off = CF(0, 6.05, 0.1) * A(0, 0, math.pi / 2) },
		{ part = Kit.egg(folder, "Hat", V(1.9, 1.7, 1.9), CF(), RED, PLAIN), off = CF(0, 6.6, 0.15) },
		{ part = Kit.egg(folder, "Hat", V(1.2, 1.7, 1.2), CF(), RED, PLAIN), off = CF(0.35, 7.3, 0.4) * A(0.4, 0, -0.6) },
		{ part = Kit.ball(folder, "Hat", 0.8, CF(), WHITE, PLAIN), off = CF(0.95, 7.7, 0.7) },
	}
	-- What it leaves behind it.
	local wake = Kit.block(folder, "Wake", V(3, 0.4, 0.4), CF(), GOLD, { fade = 1, shadow = false })
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(GOLD, WHITE)
	e.LightEmission = 0.9
	e.Lifetime = NumberRange.new(1.4, 2.6)
	e.Speed = NumberRange.new(1, 4)
	e.SpreadAngle = Vector2.new(40, 40)
	e.Acceleration = V(0, -3, 0)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) })
	e.Rate = 34
	e.Parent = wake
	return function(n, move)
		-- (Dipping and rising, and leaning in to the turn.)
		local turn = n.now * PACE + 1.2
		local function way(a: number): Vector3
			return around(a, OUT, HIGH + math.sin(a * 3) * 7)
		end
		local cf = CFrame.lookAt(way(turn), way(turn + 0.06)) * A(0, 0, 0.2)
		for _, b in sleigh do
			move(b.part, cf * b.off)
		end
		for _, d in deer do
			-- (Each a little further along the curve than the one behind.)
			local ahead = -d.off.Position.Z / OUT
			local at = CFrame.lookAt(way(turn + ahead), way(turn + ahead + 0.06)) * A(0, 0, 0.2) * CF(d.off.Position.X, d.off.Position.Y, 0)
			local beat = n.now * 9 + d.seed
			at *= CF(0, math.sin(beat) * 0.5, 0) * A(math.cos(beat) * 0.12, 0, 0)
			for _, b in d.bits do
				if b.leg then
					local hip = CF(b.off.Position.X, 2 * BIG, b.off.Position.Z)
					move(b.part, at * hip * A(math.sin(beat) * 0.8 * b.leg, 0, 0) * CF(0, -0.9 * BIG, 0))
				else
					move(b.part, at * b.off)
				end
			end
		end
		local since = n.now % 5
		local root = him.play(if since < 2.4 then "Wave" else nil, since, cf * CF(0, 0.4, -0.9 * BIG), n.now)
		him.face("Happy", since < 1.2, n.now)
		for _, h in hat do
			move(h.part, root * h.off)
		end
		move(wake, cf * CF(0, -0.6 * BIG, 4 * BIG))
		e.Enabled = not n.calm and n.here > 0.5
	end
end)

local Sky: SkyKit.Sky = {
	build = build,
	live = live,
	light = { time = 0.4, bright = 2, ambient = rgb(116, 128, 178), outdoor = rgb(130, 146, 198), top = rgb(226, 232, 255), exposure = 0.15, air = 0.24, haze = 1, airColour = rgb(104, 130, 196), airFade = rgb(58, 74, 142), tint = rgb(250, 251, 255), contrast = 0.1, bloom = 0.44 },
	air = "snow",
	aura = "Ice",
	tune = "snowfall",
}

return Sky
