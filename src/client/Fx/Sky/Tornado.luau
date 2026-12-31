--!strict
-- A twister walks round the place with everybody's money in it. It has picked up half a garden on its way: a palm
-- tree, a bit of fence, and somebody's hamster, who's having the time of its life. It keeps out of the middle of
-- the island, and stays outside the walls of anywhere there's a battle on.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Effects)
local Flock = require(script.Parent.Parent.Flock)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Sounds = require(script.Parent.Parent.Sounds)
local Spare = require(script.Parent.Parent.Parent.Spare)
local PetView = require(script.Parent.Parent.Parent.Views.PetView)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local PLAIN = { shadow = false }
local WIND = rgb(206, 234, 236)
local TAU = math.pi * 2

local HIGH = 178 -- from its foot to the cloud
local TIERS = 19
local NEAR, FAR = 62, 104 -- how far from the middle it goes on the island...
local OUTSIDE, DEEP = 172, -52 -- ...and everywhere else, with its foot down there
local WALK = 0.062 -- how fast it goes round, radians a second
local DROP = 1.3 -- (a coin falls for so long: Views/ShowView)
local THROW = 0.9 -- seconds from the twister to where a coin starts to fall

-- Where its foot is, `t` seconds after it came.
local function foot(t: number, place: string): Vector3
	local a = math.pi - 1.15 + t * WALK
	if place ~= "home" then
		return SkyKit.C + V(math.sin(a) * OUTSIDE, DEEP, math.cos(a) * OUTSIDE)
	end
	local out = (NEAR + FAR) / 2 + (FAR - NEAR) / 2 * math.sin(t * 0.23 + 1)
	return SkyKit.C + V(math.sin(a) * out, 0, math.cos(a) * out)
end
-- How wide it is, `up` it from 0 to 1.
local function wide(up: number): number
	return 7 + 11 * up + 50 * up ^ 2.6
end
-- And how far off straight it leans just there: it's never still.
local function sway(up: number, t: number): Vector3
	local much = 4 + 15 * up
	return V(math.sin(t * 0.9 - up * 3.4) * much, 0, math.cos(t * 0.7 - up * 2.8) * much) - V(math.sin(t * 0.9), 0, math.cos(t * 0.7)) * 4 * (1 - up)
end

type Tier = { part: Part, up: number, spin: number, turn: number }
type Swoosh = { part: Part, up: number, spin: number, turn: number, wide: number }
type Bit = { group: Flock.Group, up: number, turn: number, out: number, spin: number, tumble: number }
type Twister = { flock: Flock.Flock, folder: Folder, tiers: { Tier }, swooshes: { Swoosh }, bits: { Bit }, dust: { Tier }, cap: { Tier }, thrown: { Part }, pet: PetView.View }

local function twister(): Twister
	local folder = Instance.new("Folder")
	folder.Name = "Twister"
	local flock = Flock.new()
	local random = Random.new(8)
	local tiers: { Tier }, swooshes: { Swoosh }, bits: { Bit }, dust: { Tier }, cap: { Tier } = {}, {}, {}, {}, {}

	-- The body of it: rings of wind, one on another, each a little to one side and tipped.
	for k = 0, TIERS - 1 do
		local up = k / (TIERS - 1)
		local w = wide(up) * 2
		local tint = rgb(226, 216, 192):Lerp(rgb(184, 208, 212), math.min(1, up * 2.8)):Lerp(rgb(112, 142, 148), math.max(0, up - 0.35) * 1.5)
		local p = Kit.egg(folder, "Tier", V(w, HIGH / TIERS * (2.1 - up * 0.5), w), CF(), Palette.shade(tint, if k % 2 == 0 then 0.2 else -0.08), PLAIN)
		flock.add(p)
		table.insert(tiers, { part = p, up = up, spin = 5.4 - 3.2 * up, turn = k * 1.9 })
	end
	-- The wind itself: bright strokes going round, thin at the ends.
	for k = 0, 11 do
		local up = 0.03 + k / 11 * 0.9
		local r = wide(up) * 1.05 + 1
		for side = 0, 1 do
			for n = -2, 2 do
				local long = r * 0.36
				local thick = (0.7 + 2.1 * up) * (1 - math.abs(n) * 0.3)
				local p = Kit.egg(folder, "Wind", V(long * 1.35, thick * 1.2, thick * 0.6), CF(), WIND, { material = NEON, fade = 0.5 + math.abs(n) * 0.14, shadow = false })
				flock.add(p)
				table.insert(swooshes, { part = p, up = up, spin = 7.2 - 3.8 * up, turn = k * 2.3 + side * math.pi + n * 0.34, wide = r })
			end
		end
	end
	for k = 1, 10 do
		local s = random:NextNumber(9, 15)
		local p = Kit.egg(folder, "Dust", V(s * 1.5, s * 0.8, s), CF(), if k % 2 == 0 then rgb(206, 196, 172) else rgb(180, 176, 164), { fade = 0.25, shadow = false })
		flock.add(p)
		table.insert(dust, { part = p, up = random:NextNumber(0, 5), spin = random:NextNumber(1.8, 2.8), turn = k / 10 * TAU })
	end
	-- What it hangs from: a wheel of cloud.
	for k = 1, 16 do
		local s = random:NextNumber(52, 70) * (if k > 9 then 1.25 else 1)
		local p = Kit.egg(folder, "Cap", V(s * 1.3, s * 0.52, s), CF(), if k % 3 == 0 then rgb(98, 122, 122) elseif k % 3 == 1 then rgb(72, 94, 98) else rgb(56, 74, 82), PLAIN)
		flock.add(p)
		table.insert(cap, { part = p, up = if k > 9 then 104 else 58, spin = 0.55, turn = if k > 9 then k / 7 * TAU else k / 9 * TAU })
	end

	-- And what it has picked up.
	local function bit(up: number, out: number, spin: number, tumble: number): Flock.Group
		local group = Flock.group()
		table.insert(bits, { group = group, up = up, turn = #bits * 2.4, out = out, spin = spin, tumble = tumble })
		return group
	end
	for k = 1, 16 do
		local w = random:NextNumber(4.6, 7.4)
		local coin = bit(0.04 + k / 16 * 0.62, random:NextNumber(3, 13), random:NextNumber(1.9, 2.7), random:NextNumber(3, 6))
		flock.add(Kit.cylinder(folder, "Coin", w, 0.8, CF(), Palette.Gold, { shine = 0.12, shadow = false }), coin, A(0, 0, math.pi / 2))
		flock.add(Kit.cylinder(folder, "Coin", w * 0.72, 0.94, CF(), rgb(255, 236, 140), { material = NEON, shadow = false }), coin, A(0, 0, math.pi / 2))
	end
	local fence = bit(0.2, 9, 2, 1.4)
	for x = -2, 2 do
		flock.add(Kit.block(folder, "Fence", V(1.5, 7.4, 0.8), CF(), Palette.White, PLAIN), fence, CF(x * 2.5, 0, 0))
	end
	for y = -1, 1, 2 do
		flock.add(Kit.block(folder, "Fence", V(13, 1.1, 0.6), CF(), Palette.Cream, PLAIN), fence, CF(0, y * 1.9, 0.5))
	end
	local palm = bit(0.4, 12, 1.7, 0.9)
	for k = 0, 3 do
		flock.add(Kit.egg(folder, "Trunk", V(2.6 - k * 0.3, 7.4, 2.6 - k * 0.3), CF(), if k % 2 == 0 then rgb(168, 122, 82) else rgb(146, 102, 70), PLAIN), palm, CF(k * k * 0.3, k * 4.6 - 9, 0) * A(0, 0, -k * 0.1))
	end
	for k = 0, 6 do
		flock.add(Kit.egg(folder, "Leaf", V(2.8, 0.8, 11), CF(), if k % 2 == 0 then rgb(74, 172, 92) else rgb(52, 140, 82), PLAIN), palm, CF(2.6, 7.4, 0) * A(0, k / 7 * TAU, 0) * A(-0.42, 0, 0) * CF(0, 0, -5))
	end
	flock.add(Kit.ball(folder, "Nut", 2.2, CF(), rgb(118, 78, 52), PLAIN), palm, CF(3.4, 5.8, 1.2))
	local brolly = bit(0.56, 10, 1.8, 1.1)
	for k = 0, 7 do
		flock.add(Kit.egg(folder, "Shade", V(3.6, 0.7, 7), CF(), if k % 2 == 0 then rgb(236, 92, 88) else Palette.White, PLAIN), brolly, CF(0, 4, 0) * A(0, k / 8 * TAU, 0) * A(-0.3, 0, 0) * CF(0, 0, -3))
	end
	flock.add(Kit.cylinder(folder, "Pole", 0.6, 11, CF(), Palette.Cream, PLAIN), brolly, CF(0, -1, 0) * A(0, 0, math.pi / 2))

	-- (Money on its way out to where it comes down.)
	local thrown: { Part } = {}
	for _ = 1, 8 do
		local p = Kit.cylinder(folder, "Thrown", 3.4, 0.7, CF(0, -900, 0), Palette.Gold, { material = NEON, shadow = false })
		flock.add(p)
		table.insert(thrown, p)
	end
	local pet = PetView.make("hamster", folder, nil, { size = 5, plain = true })
	for _, d in pet.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = false
			flock.add(d)
		end
	end
	return { flock = flock, folder = folder, tiers = tiers, swooshes = swooshes, bits = bits, dust = dust, cap = cap, thrown = thrown, pet = pet }
end

local function draw(w: Twister, n: SkyKit.Now)
	local f, t = w.flock, n.t
	local home = foot(t, n.place)
	local big = if n.place == "home" then 1 else 1.15
	local function at(up: number): Vector3
		return home + (V(0, up * HIGH, 0) + sway(up, t)) * big
	end
	-- (It comes down out of the cloud as it arrives, and goes back up.)
	local reach = 1.25 * n.here
	-- (Nobody's shut up inside it: what's round them goes thin.)
	local close = ((n.eye - home) * V(1, 0, 1)).Magnitude
	for _, x in w.tiers do
		local a = x.turn - t * x.spin
		local r = wide(x.up)
		f.move(x.part, CF(at(x.up) + V(math.sin(a), 0, math.cos(a)) * r * 0.13) * A(math.sin(a) * 0.17, 0, math.cos(a) * 0.17))
		local shown = math.clamp((reach - (1 - x.up)) * 5, 0, 1)
		local thin = if math.abs(n.eye.Y - at(x.up).Y) < 46 then 0.75 * math.clamp(1 - (close - r) / 26, 0, 1) else 0
		f.dim(x.part, 1 - shown * (1 - thin))
	end
	for _, x in w.swooshes do
		local a = x.turn - t * x.spin
		f.move(x.part, CF(at(x.up)) * A(0.1 * math.sin(a), a, 0) * CF(0, 0, -x.wide))
	end
	for k, x in w.dust do
		local a = x.turn - t * x.spin
		local out = 13 + 5 * math.sin(t * 1.3 + k)
		f.move(x.part, CF(at(0) + V(math.sin(a) * out, 2 + x.up + math.sin(t * 2 + k * 2) * 1.5, math.cos(a) * out)) * A(0, a, 0))
	end
	local top = at(1)
	for k, x in w.cap do
		local a = x.turn - t * x.spin * (if k > 9 then 0.6 else 1)
		f.move(x.part, CF(top + V(math.sin(a) * x.up, if k > 9 then 24 else 6, math.cos(a) * x.up)) * A(0, a, 0))
	end
	for _, x in w.bits do
		-- (Round and round, up a little and down a little.)
		local up = math.clamp(x.up + 0.07 * math.sin(t * 0.8 + x.turn), 0.03, 0.9)
		local a = x.turn - t * x.spin
		local out = wide(up) + x.out
		f.put(x.group, CF(at(up) + V(math.sin(a) * out, 0, math.cos(a) * out)) * A(t * x.tumble * 0.4, a, t * x.tumble * 0.7))
	end
	-- Whoever's hamster that is.
	local a = 1.2 - t * 1.35
	local up = 0.3 + 0.08 * math.sin(t * 0.6)
	local out = wide(up) + 11
	local spot = at(up) + V(math.sin(a) * out, 0, math.cos(a) * out)
	PetView.pose(w.pet, CF(spot) * A(0, a + math.pi, 0) * A(0.4 * math.sin(t * 1.7), 0, 0.5 * math.sin(t * 1.3)), n.now, 1)

	-- The coins, flung out to where they fall from.
	local used = 0
	local act = n.act
	if act and not n.calm then
		local clock = t + n.began
		for _, c in act.coins do
			local x = (clock - (c.at - DROP - THROW)) / THROW
			if x > 0 and x < 1 and used < #w.thrown then
				used += 1
				local from, to = at(0.45), c.spot + V(0, 72, 0)
				f.move(w.thrown[used], CF(from:Lerp(to, x) + V(0, 30 * 4 * x * (1 - x), 0)) * A(clock * 9, clock * 5, 0))
			end
		end
	end
	for k = used + 1, #w.thrown do
		f.move(w.thrown[k], CF(home - V(0, 900, 0)))
	end
	f.fade(math.min(1, n.here * 1.6))
	f.done()
end

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(74, 96, 98), rgb(96, 118, 112), rgb(58, 76, 86) }, 15, 188, 66, 0, 0.05)
	end,
	live = function(folder)
		local it: Twister? = nil
		local blown, coins = -math.huge, 0
		return function(n)
			if not it then
				it = Spare.make("twister", twister)
				if it then
					draw(it, n)
					it.folder.Parent = folder
				end
			end
			if it and it.flock.due(n.dt) then
				draw(it, n)
			end
			-- It's heard before it's seen, and the ground feels it.
			if n.t - blown > 1.7 and n.here > 0.5 then
				blown = n.t
				local spot = foot(n.t, n.place)
				local near = math.clamp(1 - ((spot - n.eye) * V(1, 0, 1)).Magnitude / 150, 0, 1)
				coins += 1
				Sounds.play("herGust", { pitch = 0.62 + coins % 3 * 0.05, volume = 0.16 + 0.5 * near })
				if near > 0.55 then
					Effects.shake(0.16 * near)
				end
			end
		end
	end,
	-- The green light there is before a big storm.
	light = { time = 16.9, bright = 1.45, ambient = rgb(84, 104, 104), outdoor = rgb(100, 126, 122), top = rgb(214, 232, 190), exposure = 0.05, air = 0.33, haze = 2.1, airColour = rgb(108, 138, 130), airFade = rgb(48, 74, 78), tint = rgb(242, 252, 244), contrast = 0.13, bloom = 0.38 },
	air = "downpour",
	aura = "Storm",
	tune = "tempest",
}

return Sky
