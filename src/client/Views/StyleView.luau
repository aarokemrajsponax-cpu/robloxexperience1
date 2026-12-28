--!strict
-- Trails, auras, wings and crowns, put on whoever is wearing one (the character says which: Trail,
-- Aura, Wings, Crown). Only on characters near enough to see, and thinner with the calm setting on.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Bandit = require(ReplicatedStorage.Shared.Models.Bandit)
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Style = require(ReplicatedStorage.Shared.Models.Style)
local Wings = require(ReplicatedStorage.Shared.Models.Wings)
local Rig = require(script.Parent.Rig)
local Scarf = require(script.Parent.Scarf)

local StyleView = {}

type Worn = {
	trail: string,
	aura: string,
	wings: string,
	hat: string,
	root: BasePart,
	made: { Instance },
	emitter: ParticleEmitter?,
	rate: number,
	crown: BasePart?,
	halo: BasePart?,
	trailing: ParticleEmitter?, -- the sparks an earned trail leaves
	shards: { BasePart },
	floor: BasePart?, -- the ring of light they stand in
	pieces: { BasePart }, -- what circles them (Models/Style)
	back: Rig.Rig?, -- their wings
	dust: ParticleEmitter?, -- what falls from them
	flock: { Rig.Rig }, -- and the butterflies that go with them
	head: BasePart?, -- their crown
	scarf: { wrap: Part, tail: Scarf.Scarf }?, -- a real one, round the neck
}

local FAR = 130
local worn: { [Model]: Worn } = {}
StyleView.calm = false

-- How each aura's sparks behave: how many a second, how they move, how long and how big.
local SPARKS: { [string]: { rate: number, speed: number, lift: number, life: number, size: number, glow: number } } = {
	Motes = { rate = 7, speed = 0.6, lift = 1.2, life = 1.8, size = 0.34, glow = 0.4 },
	Frost = { rate = 11, speed = 1.2, lift = -2.4, life = 1.3, size = 0.42, glow = 0.7 },
	Cinders = { rate = 15, speed = 1.6, lift = 7, life = 0.9, size = 0.36, glow = 1 },
	Crowned = { rate = 6, speed = 0.8, lift = 1, life = 1.4, size = 0.45, glow = 1 },
	Halo = { rate = 9, speed = 0.7, lift = 1.6, life = 1.6, size = 0.4, glow = 1 },
	Nova = { rate = 12, speed = 2.4, lift = 0.4, life = 1.1, size = 0.5, glow = 1 },
	-- The seasons' own.
	Blizzard = { rate = 12, speed = 1.4, lift = -2, life = 1.4, size = 0.34, glow = 0.8 },
	Lucky = { rate = 6, speed = 0.7, lift = 1.4, life = 1.6, size = 0.32, glow = 0.8 },
	Petalfall = { rate = 6, speed = 0.8, lift = -1.4, life = 1.8, size = 0.3, glow = 0.3 },
	Sunbeams = { rate = 9, speed = 0.8, lift = 2, life = 1.4, size = 0.36, glow = 1 },
	Windfall = { rate = 6, speed = 1.2, lift = -1.6, life = 1.6, size = 0.3, glow = 0.3 },
	Spirits = { rate = 8, speed = 0.6, lift = 2.6, life = 1.5, size = 0.4, glow = 1 },
	Snowfall = { rate = 14, speed = 0.9, lift = -2.6, life = 1.6, size = 0.3, glow = 0.7 },
	-- For Robux.
	Emerald = { rate = 8, speed = 0.7, lift = 1.2, life = 1.6, size = 0.34, glow = 0.8 },
	Starburst = { rate = 14, speed = 2.2, lift = -0.6, life = 1.2, size = 0.44, glow = 1 },
	Heartbeat = { rate = 9, speed = 0.8, lift = 1.8, life = 1.6, size = 0.36, glow = 0.7 },
	Tempest = { rate = 14, speed = 2, lift = 0.4, life = 0.8, size = 0.4, glow = 1 },
	Lagoon = { rate = 11, speed = 0.9, lift = 1.6, life = 1.6, size = 0.34, glow = 0.7 },
	Stardust = { rate = 12, speed = 0.7, lift = 0.5, life = 1.9, size = 0.4, glow = 1 },
	Bonfire = { rate = 15, speed = 1.4, lift = 6, life = 1, size = 0.38, glow = 1 },
}

local function strip(model: Model)
	local w = worn[model]
	if w then
		worn[model] = nil
		for _, d in w.made do
			d:Destroy()
		end
	end
end

-- Wings on the back: two halves a side, a ribbon of light from each tip, dust falling, and two small
-- butterflies that never go far.
local SPAN = 3.4
local function wing(w: Worn, model: Model, name: string)
	local style = Config.Styles[name]
	local m = Kit.model(model, "StyleWings")
	local core = Kit.block(m, "Core", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), style.colour, { fade = 1, shadow = false })
	local joints: { [string]: { base: CFrame, parts: { BasePart } } } = {}
	for _, side in { -1, 1 } do
		local at = CFrame.new(side * 0.2, 0, 0)
		local up, low = Wings.side(m, at, side, SPAN, Wings.Vespera, if StyleView.calm then 1 else 2)
		local letter = if side < 0 then "L" else "R"
		joints["up" .. letter] = { base = at, parts = up.parts }
		joints["low" .. letter] = { base = at, parts = low.parts }
		local tip = up.parts[#up.parts]
		local ends: { Attachment } = {}
		for k, y in { 0.98, 0.5 } do
			local a = Instance.new("Attachment")
			a.Name = "WingEnd" .. k
			a.CFrame = tip.CFrame:Inverse() * CFrame.new(side * (0.2 + SPAN * 0.98), y * SPAN, 0)
			a.Parent = tip
			table.insert(ends, a)
		end
		local ribbon = Instance.new("Trail")
		ribbon.Name = "WingTrail"
		ribbon.Attachment0, ribbon.Attachment1 = ends[1], ends[2]
		ribbon.Color = ColorSequence.new(style.colour, style.to)
		ribbon.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		ribbon.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		ribbon.Lifetime = 0.45
		ribbon.LightEmission = 0.5
		ribbon.LightInfluence = 0
		ribbon.MinLength = 0.2
		ribbon.Parent = tip
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "WingDust"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(style.to, style.colour)
	e.LightEmission = 0.8
	e.Lifetime = NumberRange.new(0.9, 1.6)
	e.Speed = NumberRange.new(0.2, 0.9)
	e.Acceleration = Vector3.new(0, -1.6, 0)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.3), NumberSequenceKeypoint.new(1, 0) })
	e.Rate = 0
	local box = Kit.block(m, "Dust", Vector3.new(SPAN * 1.8, SPAN * 1.4, 0.4), CFrame.new(0, 0.4, 0.3), style.colour, { fade = 1, shadow = false })
	e.Parent = box
	w.dust = e
	w.back = Rig.bind(m, core, joints)
	table.insert(w.made, m)
	for k = 1, if StyleView.calm then 0 else 2 do
		local f = Kit.model(model, "StyleFlock")
		local s = Wings.small(f, 0.9, if k == 1 then style.colour else style.to, if k == 1 then style.to else style.colour)
		table.insert(w.flock, Rig.bind(f, s.root, { left = { base = CFrame.new(), parts = s.left }, right = { base = CFrame.new(), parts = s.right } }))
		table.insert(w.made, f)
	end
end

local function put(model: Model, root: BasePart, trail: string, aura: string, wings: string, crown: string): Worn
	local w: Worn = { trail = trail, aura = aura, wings = wings, hat = crown, back = nil, dust = nil, flock = {}, head = nil, root = root, made = {}, emitter = nil, rate = 0, crown = nil, halo = nil, floor = nil, trailing = nil, shards = {}, pieces = {}, scarf = nil }
	local t = Config.Styles[trail]
	if t and t.cloth then
		local m = Kit.model(model, "StyleScarf")
		local core = Kit.block(m, "Core", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), t.colour, { fade = 1, shadow = false })
		for k = 0, 9 do
			local a = k / 10 * math.pi * 2
			Kit.egg(m, "Wrap", Vector3.new(0.66, 0.6, 0.56), CFrame.Angles(0, a, 0) * CFrame.new(0, math.sin(a * 2) * 0.04, -0.78), Bandit.link(k), { shadow = false })
		end
		Kit.ball(m, "Knot", 0.58, CFrame.new(0.46, -0.04, 0.78), t.colour, { shadow = false })
		Rig.bind(m, core, nil)
		w.scarf = { wrap = core, tail = Scarf.make(m, 0.82, 5) }
		table.insert(w.made, m)
	elseif t then
		local ends: { Attachment } = {}
		for k, y in { 0.9, -1.5 } do
			local a = Instance.new("Attachment")
			a.Name = "StyleEnd" .. k
			a.CFrame = CFrame.new(0, y, 0.6)
			a.Parent = root
			table.insert(ends, a)
			table.insert(w.made, a)
		end
		local ribbon = Instance.new("Trail")
		ribbon.Name = "StyleTrail"
		ribbon.Attachment0, ribbon.Attachment1 = ends[1], ends[2]
		ribbon.Color = ColorSequence.new(t.colour, t.to)
		ribbon.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) })
		ribbon.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.25) })
		ribbon.Lifetime = if trail == "Royal" or t.price == 0 then 0.8 else 0.55
		ribbon.LightEmission = 0.35
		ribbon.LightInfluence = 0.2
		ribbon.MinLength = 0.2
		ribbon.Parent = root
		table.insert(w.made, ribbon)
		if Style.grand(trail) then
			-- (A second, lying flat through the first.)
			local sides: { Attachment } = {}
			for k, x in { -1.25, 1.25 } do
				local s = Instance.new("Attachment")
				s.Name = "StyleSide" .. k
				s.CFrame = CFrame.new(x, -0.3, 0.6)
				s.Parent = root
				table.insert(sides, s)
				table.insert(w.made, s)
			end
			local second = ribbon:Clone()
			second.Name = "StyleSecond"
			second.Attachment0, second.Attachment1 = sides[1], sides[2]
			second.Color = ColorSequence.new(t.colour:Lerp(Color3.new(1, 1, 1), 0.35), t.colour)
			second.Lifetime = 0.95
			second.Parent = root
			table.insert(w.made, second)
		end
		if t.price == 0 then
			-- (The ones that are earned leave sparks hanging in the air behind them.)
			local e = Instance.new("ParticleEmitter")
			e.Name = "TrailSparks"
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Color = ColorSequence.new(t.colour, t.to)
			e.LightEmission = 0.9
			e.Lifetime = NumberRange.new(0.7, 1.3)
			e.Speed = NumberRange.new(0.2, 1)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(1, 0) })
			e.Rate = 0
			e.Parent = ends[1]
			w.trailing = e
			table.insert(w.made, e)
		end
	end
	local a = Config.Styles[aura]
	local how = SPARKS[aura]
	if a and how then
		local e = Instance.new("ParticleEmitter")
		e.Name = "StyleAura"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(a.colour, a.to)
		e.LightEmission = how.glow
		e.Lifetime = NumberRange.new(how.life * 0.7, how.life)
		e.Speed = NumberRange.new(how.speed * 0.5, how.speed)
		e.Acceleration = Vector3.new(0, how.lift, 0)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, how.size), NumberSequenceKeypoint.new(1, 0) })
		e.Rate = how.rate
		w.rate = how.rate
		-- (From a box round the whole body, not from its middle.)
		local box = Kit.block(model, "StyleBox", Vector3.new(3.4, 4.6, 3.4), root.CFrame, a.colour, { fade = 1, shadow = false })
		Rig.hang(root, box)
		e.Parent = box
		w.emitter = e
		table.insert(w.made, box)
	end
	if aura == "Orbit" and a then
		for k = 1, 3 do
			local s = Kit.block(model, "StyleShard", Vector3.new(0.5, 0.5, 0.5), root.CFrame, a.colour:Lerp(a.to, (k - 1) / 3), { material = Enum.Material.Neon, shadow = false })
			table.insert(w.shards, s)
			table.insert(w.made, s)
		end
	elseif aura == "Crowned" then
		local hat = Kit.model(model, "StyleCrown")
		local core = Kit.block(hat, "Core", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), Color3.new(1, 1, 1), { fade = 1, shadow = false })
		Style.crown(hat, CFrame.new(), 1.7)
		Rig.bind(hat, core, nil)
		w.crown = core
		table.insert(w.made, hat)
	end
	if a and Style.grand(aura) then
		local m = Kit.model(model, "StyleFloor")
		local core = Kit.block(m, "Core", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), a.colour, { fade = 1, shadow = false })
		Style.floor(m, CFrame.new(), a.colour, a.to)
		Rig.bind(m, core, nil)
		w.floor = core
		table.insert(w.made, m)
	end
	local piece = Style.pieces[aura]
	if a and piece then
		for _ = 1, 4 do
			local m = Kit.model(model, "StylePiece")
			local core = Kit.block(m, "Core", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), a.colour, { fade = 1, shadow = false })
			piece(m, CFrame.new(), a.colour, a.to)
			Rig.bind(m, core, nil)
			table.insert(w.pieces, core)
			table.insert(w.made, m)
		end
	elseif aura == "Halo" and a then
		local m = Kit.model(model, "StyleHalo")
		local core = Kit.block(m, "Core", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), a.colour, { fade = 1, shadow = false })
		Style.halo(m, CFrame.new(), a.colour)
		Rig.bind(m, core, nil)
		w.halo = core
		table.insert(w.made, m)
	end
	if Config.Styles[wings] then
		wing(w, model, wings)
	end
	if crown == "VesperaCrown" then
		local m = Kit.model(model, "StyleHat")
		local core = Kit.block(m, "Core", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), Color3.new(1, 1, 1), { fade = 1, shadow = false })
		Style.monarch(m, CFrame.new(), 1.3)
		Rig.bind(m, core, nil)
		w.head = core
		table.insert(w.made, m)
	end
	worn[model] = w
	return w
end

local last = 0
function StyleView.step(now: number, eye: Vector3)
	local dt = math.clamp(now - last, 0, 0.1)
	last = now
	for model, w in worn do
		if not model.Parent or not w.root.Parent then
			strip(model)
		end
	end
	for _, player in Players:GetPlayers() do
		local model = player.Character
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if not model or not root or not root:IsA("BasePart") then
			continue
		end
		local trail, aura = model:GetAttribute("Trail"), model:GetAttribute("Aura")
		local wings, hat = model:GetAttribute("Wings"), model:GetAttribute("Crown")
		local at = root.CFrame.Position
		-- (Kept a little further than it's put on, or somebody right at the edge would be dressed over and over.)
		local near = (at - eye).Magnitude < (if worn[model] then FAR + 15 else FAR) and player:GetAttribute("Hidden") ~= true
		local t: string, a: string = if near and type(trail) == "string" then trail else "", if near and type(aura) == "string" then aura else ""
		local b: string, h: string = if near and type(wings) == "string" then wings else "", if near and type(hat) == "string" then hat else ""
		local had: Worn? = worn[model]
		if had and (had.trail ~= t or had.aura ~= a or had.wings ~= b or had.hat ~= h) then
			strip(model)
			had = nil
		end
		local w: Worn
		if had then
			w = had
		else
			if t == "" and a == "" and b == "" and h == "" then
				continue
			end
			w = put(model, root, t, a, b, h)
		end
		-- (Carrying a cocoon, there's no room over their head; hidden by a decoy, nothing gives them away.)
		local hidden = model:GetAttribute("Decoy") ~= nil or model:GetAttribute("Out") == true
		if w.emitter then
			w.emitter.Rate = if hidden then 0 elseif StyleView.calm then w.rate / 3 else w.rate
		end
		local v = root.AssemblyLinearVelocity
		if w.trailing then
			w.trailing.Rate = if hidden or Vector3.new(v.X, 0, v.Z).Magnitude < 4 then 0 elseif StyleView.calm then 6 else 18
		end
		for k, p in w.pieces do
			local turn = now * 1.1 + k * math.pi / 2
			local high = math.sin(now * 1.3 + k * 1.9) * 1.5
			local here_ = at + Vector3.new(math.cos(turn) * 2.7, if hidden then -60 else high, math.sin(turn) * 2.7)
			p.CFrame = CFrame.new(here_) * CFrame.Angles(0, -turn + math.pi / 2, math.sin(now * 1.7 + k) * 0.5)
		end
		local scarf = w.scarf
		if scarf then
			local chest = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
			local on = if chest and chest:IsA("BasePart") then chest.CFrame * CFrame.new(0, chest.Size.Y / 2 + 0.06, 0) else root.CFrame * CFrame.new(0, 1, 0)
			if hidden then
				scarf.wrap.CFrame = on * CFrame.new(0, -60, 0)
				Scarf.hide(scarf.tail)
			else
				scarf.wrap.CFrame = on
				Scarf.step(scarf.tail, root.CFrame, on * Vector3.new(0.5, -0.06, 0.92), now, dt)
			end
		end
		if w.back then
			-- (Folded back and slow while they stand; wide and quick when they run.)
			local chest = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
			local on = if chest and chest:IsA("BasePart") then chest.CFrame else root.CFrame
			local fast = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 16, 0, 1)
			local beat = math.sin(now * (2.2 + fast * 9)) * (0.16 + fast * 0.2)
			w.back.root.CFrame = if hidden then on * CFrame.new(0, -60, 0) else on * CFrame.new(0, 0.35, 0.62)
			for _, letter in { "L", "R" } do
				local side = if letter == "L" then 1 else -1
				Rig.turn(w.back, "up" .. letter, CFrame.Angles(0, side * (0.5 - fast * 0.2 + beat), 0))
				Rig.turn(w.back, "low" .. letter, CFrame.Angles(0, side * (0.42 - fast * 0.2 + math.sin(now * (2.2 + fast * 9) - 0.6) * (0.13 + fast * 0.16)), 0))
			end
			if w.dust then
				w.dust.Rate = if hidden then 0 elseif StyleView.calm then 3 else 9
			end
			for k, f in w.flock do
				local turn = now * (0.9 + k * 0.23) + k * math.pi
				local off = Vector3.new(math.cos(turn) * 2.9, 1.3 + math.sin(now * 1.7 + k * 2) * 0.8, math.sin(turn) * 2.9)
				f.root.CFrame = CFrame.new(at + (if hidden then Vector3.new(0, -60, 0) else off)) * CFrame.Angles(0.35, -turn + math.pi, 0)
				local flap = math.sin(now * 15 + k) * 0.8 + 0.35
				Rig.turn(f, "left", CFrame.Angles(0, 0, -flap))
				Rig.turn(f, "right", CFrame.Angles(0, 0, flap))
			end
		end
		if w.head then
			local head = model:FindFirstChild("Head")
			local on = if head and head:IsA("BasePart") then head.CFrame * CFrame.new(0, head.Size.Y / 2 + 0.05, 0) else root.CFrame * CFrame.new(0, 2.1, 0)
			w.head.CFrame = on * (if hidden then CFrame.new(0, -60, 0) else CFrame.Angles(-0.08, 0, 0))
		end
		if w.floor then
			-- (At their feet, and turning.)
			local tall = if model:FindFirstChildOfClass("Humanoid") then (model:FindFirstChildOfClass("Humanoid") :: Humanoid).HipHeight + root.Size.Y / 2 else 3
			w.floor.CFrame = CFrame.new(at - Vector3.new(0, if hidden then 60 else math.max(2, tall) - 0.12, 0)) * CFrame.Angles(0, now * 0.7, 0)
		end
		if w.halo then
			w.halo.CFrame = root.CFrame * CFrame.new(0, if hidden then -60 else 1.55, 0)
		end
		for k, s in w.shards do
			local turn = now * 1.9 + k * math.pi * 2 / 3
			s.CFrame = CFrame.new(at + Vector3.new(math.cos(turn) * 2.9, math.sin(now * 2.4 + k * 2) * 0.7, math.sin(turn) * 2.9)) * CFrame.Angles(now * 2, now * 3, 0.8)
			s.Transparency = if hidden then 1 else 0
		end
		if w.crown then
			local over = model:GetAttribute("Holding") ~= nil or hidden
			w.crown.CFrame = root.CFrame * CFrame.new(0, if over then -60 else 3.5 + math.sin(now * 2) * 0.12, 0) * CFrame.Angles(0, now * 0.8, 0)
		end
	end
end

return StyleView
