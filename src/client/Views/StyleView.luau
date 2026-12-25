--!strict
-- Trails and auras, put on whoever is wearing one (the character says which: Trail, Aura). Only on
-- characters near enough to see, and thinner with the calm setting on.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Style = require(ReplicatedStorage.Shared.Models.Style)
local Rig = require(script.Parent.Rig)

local StyleView = {}

type Worn = {
	trail: string,
	aura: string,
	root: BasePart,
	made: { Instance },
	emitter: ParticleEmitter?,
	rate: number,
	crown: BasePart?,
	halo: BasePart?,
	trailing: ParticleEmitter?, -- the sparks an earned trail leaves
	shards: { BasePart },
	pieces: { BasePart }, -- what circles them (Models/Style)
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
	-- The seasons' own.
	Blizzard = { rate = 12, speed = 1.4, lift = -2, life = 1.4, size = 0.34, glow = 0.8 },
	Lucky = { rate = 6, speed = 0.7, lift = 1.4, life = 1.6, size = 0.32, glow = 0.8 },
	Petalfall = { rate = 6, speed = 0.8, lift = -1.4, life = 1.8, size = 0.3, glow = 0.3 },
	Sunbeams = { rate = 9, speed = 0.8, lift = 2, life = 1.4, size = 0.36, glow = 1 },
	Windfall = { rate = 6, speed = 1.2, lift = -1.6, life = 1.6, size = 0.3, glow = 0.3 },
	Spirits = { rate = 8, speed = 0.6, lift = 2.6, life = 1.5, size = 0.4, glow = 1 },
	Snowfall = { rate = 14, speed = 0.9, lift = -2.6, life = 1.6, size = 0.3, glow = 0.7 },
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

local function put(model: Model, root: BasePart, trail: string, aura: string): Worn
	local w: Worn = { trail = trail, aura = aura, root = root, made = {}, emitter = nil, rate = 0, crown = nil, halo = nil, trailing = nil, shards = {}, pieces = {} }
	local t = Config.Styles[trail]
	if t then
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
	worn[model] = w
	return w
end

function StyleView.step(now: number, eye: Vector3)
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
		local at = root.CFrame.Position
		local near = (at - eye).Magnitude < FAR and player:GetAttribute("Hidden") ~= true
		local t: string, a: string = if near and type(trail) == "string" then trail else "", if near and type(aura) == "string" then aura else ""
		local had: Worn? = worn[model]
		if had and (had.trail ~= t or had.aura ~= a) then
			strip(model)
			had = nil
		end
		local w: Worn
		if had then
			w = had
		else
			if t == "" and a == "" then
				continue
			end
			w = put(model, root, t, a)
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
