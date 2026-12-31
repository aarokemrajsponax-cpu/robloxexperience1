--!strict
-- The big auras: flames of light standing up off somebody, the ground lit and cracked under them, and what
-- the sky's made of going round them. Everybody on the island has one while one of the owner's shows is on
-- (in that sky's own colour); the owner's is twice the size, with a pillar of light up out of it, and is
-- theirs to switch on whenever they like. Orin has one as he starts a show (Controllers/ShowScene).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Shaft = require(script.Parent.Shaft)

local AuraView = {}
AuraView.calm = false

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local WHITE = Palette.White
local TAU = math.pi * 2

type Look = { main: Color3, glow: Color3, tip: Color3 }
local M = Palette.Mutation
local LOOKS: { [string]: Look } = {
	Storm = { main = M.Shocked.main, glow = rgb(255, 246, 190), tip = rgb(126, 108, 255) },
	Ice = { main = M.Frozen.main, glow = M.Frozen.glow, tip = rgb(70, 130, 255) },
	Fire = { main = M.Molten.main, glow = rgb(255, 214, 110), tip = rgb(255, 44, 30) },
	Cosmic = { main = M.Cosmic.main, glow = M.Cosmic.glow, tip = rgb(96, 70, 255) },
	Royal = { main = Palette.Gold, glow = rgb(255, 240, 180), tip = rgb(255, 120, 40) },
	Sea = { main = M.Bubbly.main, glow = M.Bubbly.glow, tip = rgb(30, 110, 210) },
	Sugar = { main = M.Candied.main, glow = M.Candied.glow, tip = rgb(120, 226, 190) },
	Petal = { main = M.Blooming.main, glow = M.Blooming.glow, tip = rgb(255, 104, 160) },
	Party = { main = rgb(255, 88, 180), glow = rgb(255, 206, 120), tip = rgb(120, 90, 255) },
	Ghost = { main = rgb(96, 226, 140), glow = M.Haunted.glow, tip = M.Haunted.main },
}
AuraView.LOOKS = LOOKS
-- The one that goes with each sky.
AuraView.OF = { Thunder = "Storm", Blizzard = "Ice", Meteors = "Fire", Galaxy = "Cosmic", Gold = "Royal" } :: { [string]: string }

export type Aura = { kind: string, folder: Folder, step: (feet: Vector3, now: number, power: number) -> (), done: () -> () }

local function see(...: number): NumberSequence
	local list = { ... }
	local keys = {}
	for k, x in list do
		table.insert(keys, NumberSequenceKeypoint.new((k - 1) / (#list - 1), x))
	end
	return NumberSequence.new(keys)
end

-- `size`: times as big as somebody needs. `grand`: with the pillar, and hoops of light going up it.
function AuraView.make(parent: Instance, kind: string, size: number, grand: boolean?): Aura
	local look = LOOKS[kind] or LOOKS.Royal
	local random = Random.new(#kind * 7)
	local folder = Instance.new("Folder")
	folder.Name = "Aura"
	local moving: { BasePart }, to: { CFrame } = {}, {}
	local function add(p: BasePart): number
		table.insert(moving, p)
		table.insert(to, p.CFrame)
		return #moving
	end
	local LIT = { material = NEON, shadow = false }
	local foot = Kit.block(folder, "Foot", V(2.6, 0.4, 2.6) * size, CF(), look.main, { fade = 1, shadow = false })
	local footAt = add(foot)
	Kit.light(foot, look.main, if grand then 1.3 else 1, math.min(60, 13 * size))

	-- The flames: each is a tongue of light, narrow, wide, and to a point.
	type Flame = { low: Attachment, mid: Attachment, high: Attachment, beams: { Beam }, turn: number, tall: number, seed: number }
	local flames: { Flame } = {}
	local count = if grand then 8 else 6
	for k = 1, count do
		local inner = k % 3 == 0
		local ends = {}
		for n = 1, 3 do
			local a = Instance.new("Attachment")
			a.Parent = foot
			ends[n] = a
		end
		local beams = {}
		for n = 1, 2 do
			local b = Instance.new("Beam")
			b.Name = "Flame"
			b.Attachment0, b.Attachment1 = ends[n], ends[n + 1]
			b.FaceCamera = true
			b.Segments = 1
			b.LightEmission, b.LightInfluence = 1, 0
			b.Brightness = 2
			local colour = if inner then look.glow:Lerp(look.main, 0.5) else look.main
			b.Color = ColorSequence.new(colour, if n == 1 then colour else look.tip)
			b.Transparency = if n == 1 then see(1, 0.72) else see(0.72, 0.8, 1)
			b.Parent = foot
			table.insert(beams, b)
		end
		table.insert(flames, { low = ends[1], mid = ends[2], high = ends[3], beams = beams, turn = k / count * TAU, tall = (if inner then 1.25 else 1) * random:NextNumber(0.85, 1.15), seed = random:NextNumber(0, 40) })
	end
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Blaze"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(look.glow, look.tip)
	smoke.LightEmission, smoke.LightInfluence = 1, 0
	smoke.Lifetime = NumberRange.new(0.5, 0.9)
	smoke.Speed = NumberRange.new(7 * size, 12 * size)
	smoke.SpreadAngle = Vector2.new(9, 9)
	smoke.Rotation, smoke.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-90, 90)
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8 * size), NumberSequenceKeypoint.new(0.4, 2.3 * size), NumberSequenceKeypoint.new(1, 0.3 * size) })
	smoke.Transparency = see(0.75, 0.62, 1)
	smoke.ZOffset = -1
	smoke.Rate = 0
	smoke.Parent = foot
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(WHITE, look.main)
	sparks.LightEmission = 1
	sparks.Lifetime = NumberRange.new(0.6, 1.3)
	sparks.Speed = NumberRange.new(4 * size, 13 * size)
	sparks.SpreadAngle = Vector2.new(24, 24)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * size), NumberSequenceKeypoint.new(1, 0) })
	sparks.Rate = 0
	sparks.Parent = foot

	-- The ground: a pool of light, a broken ring going round, and cracks out of it.
	local pool = Kit.cylinder(folder, "Pool", 6.4 * size, 0.08, CF(), look.main, { material = NEON, fade = 0.72, shadow = false })
	local poolAt = add(pool)
	local ring = Kit.ring(folder, "Ring", 7.2 * size, 0.3 * size, 0.12, CF(), { look.main }, 15, LIT)
	local ringAt = {}
	for k, p in ring do
		ringAt[k] = add(p)
		p.Transparency = if k % 3 == 0 then 1 else 0.1
	end
	local cracks: { { part: BasePart, at: number, off: CFrame } } = {}
	for k = 1, if grand then 9 else 5 do
		local a = k / (if grand then 9 else 5) * TAU + random:NextNumber(-0.3, 0.3)
		local long = random:NextNumber(2.4, 4.6) * size
		local p: BasePart = Kit.block(folder, "Crack", V(0.2 * size, 0.1, long), CF(), if k % 2 == 0 then look.glow else look.main, LIT)
		table.insert(cracks, { part = p, at = add(p), off = A(0, a, 0) * CF(0, 0.02, -(2.2 * size + long / 2)) * A(0, random:NextNumber(-0.35, 0.35), 0) })
	end

	-- And what goes round them.
	type Bit = { at: number, part: BasePart, turn: number, out: number, speed: number, seed: number, spin: number }
	local bits: { Bit } = {}
	local function bit(p: BasePart, out: number)
		table.insert(bits, { at = add(p), part = p, turn = random:NextNumber(0, TAU), out = out * size, speed = random:NextNumber(1.6, 2.8), seed = random:NextNumber(0, 1), spin = random:NextNumber(2, 5) })
	end
	for k = 1, if grand then 11 else 6 do
		local s = random:NextNumber(0.8, 1.25) * size
		if kind == "Ice" then
			bit(Kit.block(folder, "Shard", V(0.34, 1.3, 0.34) * s, CF(), if k % 2 == 0 then WHITE else look.glow, { material = if k % 2 == 0 then NEON else Enum.Material.Glass, fade = 0.1, shadow = false }), 2.6)
		elseif kind == "Fire" then
			bit(Kit.block(folder, "Ember", V(0.5, 0.5, 0.5) * s, CF(), if k % 3 == 0 then rgb(60, 40, 46) else look.glow, if k % 3 == 0 then { shadow = false } else LIT), 2.4)
		elseif kind == "Cosmic" then
			bit(Kit.ball(folder, "World", 0.75 * s, CF(), ({ rgb(255, 150, 210), rgb(130, 180, 255), rgb(255, 214, 120), WHITE })[k % 4 + 1], LIT), 3)
		elseif kind == "Royal" then
			bit(Kit.cylinder(folder, "Gold", 0.95 * s, 0.2 * s, CF(), look.main, { shine = 0.3, shadow = false }), 2.8)
		elseif kind == "Petal" then
			bit(Kit.egg(folder, "Petal", V(0.62, 0.12, 0.95) * s, CF(), if k % 2 == 0 then look.main else look.glow, { shadow = false }), 2.8)
		elseif kind ~= "Storm" then
			bit(Kit.ball(folder, "Mote", (0.4 + k % 3 * 0.16) * s, CF(), if k % 3 == 0 then look.tip elseif k % 3 == 1 then look.main else look.glow, LIT), 2.8)
		end
	end
	-- (A storm has lightning instead: a few crooked lines up and down them, never the same twice.)
	type Bolt = { parts: { number } }
	local bolts: { Bolt } = {}
	if kind == "Storm" then
		for _ = 1, if grand then 6 else 3 do
			local list = {}
			for _ = 1, 4 do
				table.insert(list, add(Kit.block(folder, "Bolt", V(0.16 * size, 0.16 * size, 1.7 * size), CF(), WHITE, LIT)))
			end
			table.insert(bolts, { parts = list })
		end
	end
	local jumped, jump = -1, Random.new(3)

	local hoops: { { list: { number }, parts: { BasePart } } } = {}
	local shaft: BasePart? = nil
	if grand then
		for _ = 1, 2 do
			local list, parts: { BasePart } = {}, {}
			for k, p in Kit.ring(folder, "Hoop", 6 * size, 0.09 * size, 0.09 * size, CF(), { look.main }, 18, LIT) do
				list[k], parts[k] = add(p), p
			end
			table.insert(hoops, { list = list, parts = parts })
		end
		shaft = Shaft.make(folder, look.main, 4.4 * size, 130, "soft").part
	end
	folder.Parent = parent

	local function step(feet: Vector3, now: number, power: number)
		local here = CF(feet)
		to[footAt] = here
		local up = math.clamp(power, 0, 2)
		for _, f in flames do
			local n = math.noise(now * 2.6, f.seed)
			local a = f.turn + now * 0.7
			local high = (6.6 + n * 3.2) * f.tall * size * up
			local lean = math.noise(f.seed, now * 1.9) * 1.6 * size
			-- (Round them, not over them: whoever's inside is still to be seen.)
			f.low.Position = V(math.cos(a) * 1.9, 0, math.sin(a) * 1.9) * size
			f.mid.Position = V(math.cos(a) * 2.3 * size + lean * 0.3, high * 0.36, math.sin(a) * 2.3 * size)
			f.high.Position = V(math.cos(a) * 1.3 * size + lean, math.max(0.1, high), math.sin(a) * 1.3 * size + lean * 0.4)
			local wide = (1.5 + n * 0.6) * size * math.min(1, up)
			f.beams[1].Width0, f.beams[1].Width1 = wide * 0.5, wide
			f.beams[2].Width0, f.beams[2].Width1 = wide, 0.05
		end
		smoke.Rate = if AuraView.calm then 4 else (if grand then 34 else 14) * up
		sparks.Rate = if AuraView.calm then 2 else (if grand then 26 else 9) * up
		local wide = 6.4 * size * math.min(1.25, up) * (1 + 0.05 * math.sin(now * 7))
		pool.Size = V(0.08, wide, wide)
		to[poolAt] = here * CF(0, 0.12, 0) * A(0, 0, math.pi / 2)
		for k, at in ringAt do
			to[at] = here * CF(0, 0.16, 0) * A(0, k / #ringAt * TAU + now * 1.5, 0) * CF(0, 0, -3.6 * size * math.min(1.25, up))
		end
		for k, c in cracks do
			to[c.at] = here * CF(0, if up > 0.25 then 0.12 else -6, 0) * c.off
			c.part.Transparency = 0.25 + 0.35 * math.sin(now * 6 + k * 1.9) * 0.9
		end
		for _, b in bits do
			-- (Round and up, and in at the top; then it starts again from the ground.)
			local x = (now * 0.42 + b.seed) % 1
			local a = b.turn + now * b.speed
			local out = b.out * (1 - x * 0.55)
			to[b.at] = here * CF(math.cos(a) * out, (0.4 + x * 7.4 * math.min(1.3, up)) * size, math.sin(a) * out) * A(now * b.spin, a, b.seed * 6)
			b.part.Transparency = math.clamp((x - 0.75) / 0.25, 0, 1)
		end
		local beat = math.floor(now * 14)
		if beat ~= jumped then
			jumped = beat
			for _, b in bolts do
				local a = jump:NextNumber(0, TAU)
				local on = jump:NextNumber() < 0.7
				local last = V(math.cos(a) * 2.2, 0.2, math.sin(a) * 2.2) * size
				for n, at in b.parts do
					a += jump:NextNumber(-0.6, 0.6)
					local out = jump:NextNumber(1.5, 2.7)
					local spot = V(math.cos(a) * out, n * 1.55 * math.min(1.3, up), math.sin(a) * out) * size
					local gap = spot - last
					to[at] = CF(0, if on then 0 else -500, 0) * CFrame.lookAt(last + gap / 2, spot)
					last = spot
				end
			end
		end
		-- (Those are kept from the feet, and carried along with them.)
		local set = to
		if #bolts > 0 then
			set = table.clone(to)
			for _, b in bolts do
				for _, at in b.parts do
					set[at] = to[at] + feet
				end
			end
		end
		for k, h in hoops do
			local x = (now * 0.55 + k * 0.5) % 1
			local across = 3 * size * (1.15 - x * 0.45)
			for n, at in h.list do
				set[at] = here * CF(0, x * 9 * size * up, 0) * A(0, n / #h.list * TAU - now * 2, 0) * CF(0, 0, -across)
				h.parts[n].Transparency = 0.35 + 0.65 * x
			end
		end
		Workspace:BulkMoveTo(moving, set, Enum.BulkMoveMode.FireCFrameChanged)
		local s = shaft
		if s then
			s.CFrame = here
			for _, b in s:GetChildren() do
				if b:IsA("Beam") then
					b.Brightness = up * (0.9 + 0.2 * math.sin(now * 4))
				end
			end
		end
	end
	return {
		kind = kind, folder = folder, step = step,
		done = function()
			folder:Destroy()
		end,
	}
end

---------------------------------------------------------------------------------------------------
-- On people
---------------------------------------------------------------------------------------------------
local FAR = 150
AuraView.most = 10 -- (fewer on a phone: Controllers/Home says)
type Worn = { aura: Aura, grand: boolean, size: number, power: number, want: boolean }
local worn: { [Player]: Worn } = {}
local bursts: { [number]: { kind: string, to: number } } = {}
local home: Folder? = nil

-- For a few seconds, whatever else is on: they've just said something to everyone.
function AuraView.burst(who: number, kind: string, seconds: number)
	bursts[who] = { kind = kind, to = os.clock() + seconds }
end
function AuraView.clear()
	for _, w in worn do
		w.aura.done()
	end
	table.clear(worn)
end

-- `sky`: which of the owner's shows is on, if one is. `at`: from where it's seen.
function AuraView.step(now: number, dt: number, sky: string?, at: Vector3)
	local near: { { player: Player, root: BasePart, far: number, kind: string, grand: boolean } } = {}
	local clock = os.clock()
	for _, player in Players:GetPlayers() do
		local model = player.Character
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or player:GetAttribute("Place") ~= "home" or player:GetAttribute("Hidden") then
			continue
		end
		local owner = player:GetAttribute("Owner") ~= nil
		local own = player:GetAttribute("BigAura")
		local burst = bursts[player.UserId]
		local kind: string? = nil
		if burst and burst.to > clock then
			kind = burst.kind
		elseif type(own) == "string" and LOOKS[own] then
			kind = own
		elseif sky == "Chaos" then
			-- (Everything at once: everybody has a different one.)
			kind = ({ "Storm", "Ice", "Fire", "Cosmic" })[player.UserId % 4 + 1]
		elseif sky then
			kind = AuraView.OF[sky]
		end
		local far = if player == Players.LocalPlayer then 0 else (root.CFrame.Position - at).Magnitude
		-- (Not round your own eyes, close up.)
		local inside = player == Players.LocalPlayer and (root.CFrame.Position - at).Magnitude < 4
		if kind and far < FAR and not inside then
			table.insert(near, { player = player, root = root, far = if owner then 0 else far, kind = kind, grand = owner or type(own) == "string" })
		end
	end
	table.sort(near, function(a, b)
		return a.far < b.far
	end)
	for _, w in worn do
		w.want = false
	end
	for k, n in near do
		if k > AuraView.most then
			break
		end
		local w = worn[n.player]
		local size = math.clamp(math.floor(n.root.Size.Y * 2 + 0.5) / 4, 0.5, 4) * (if n.grand then 1.75 else 1)
		if w and (w.aura.kind ~= n.kind or w.grand ~= n.grand or w.size ~= size) then
			w.aura.done()
			worn[n.player] = nil
			w = nil :: any
		end
		if not w then
			local f = home
			if not f or not f.Parent then
				local new = Instance.new("Folder")
				new.Name = "Auras"
				new.Parent = Workspace
				f, home = new, new
			end
			w = { aura = AuraView.make(f :: Folder, n.kind, size, n.grand), grand = n.grand, size = size, power = 0, want = true }
			worn[n.player] = w
		end
		w.want = true
		-- (It catches with a rush, and settles.)
		w.power = math.min(1, w.power + dt * 1.6)
		local root = n.root
		local model = root.Parent
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		local down = root.Size.Y / 2 + (if humanoid then math.max(humanoid.HipHeight, 0) else 2)
		w.aura.step(root.CFrame.Position - V(0, math.max(down, root.Size.Y * 1.5), 0), now, w.power * (1 + 0.7 * math.sin(math.min(1, w.power) * math.pi)))
	end
	for player, w in worn do
		if not w.want then
			w.aura.done()
			worn[player] = nil
		end
	end
end

return AuraView
