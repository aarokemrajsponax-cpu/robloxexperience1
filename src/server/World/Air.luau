--!strict
-- What hangs in the air of an arena: sunlight coming down slantwise through the trees, mist over the
-- ground, dust or star-motes drifting. All of it so faint that you'd only miss it if it went. A ray is
-- a flat beam that turns to face you; everything else is a few particles, which a screen can stop
-- (Views/ArenaView: Settings, fewer sparks).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)

local Air = {}

local V, CF = Vector3.new, CFrame.new
local K = NumberSequenceKeypoint.new

-- One ray, from `from` (up in the leaves) down to `to`. `clear`: how much you see through the middle of it.
function Air.ray(parent: Instance, from: Vector3, to: Vector3, wide: number, colour: Color3, clear: number)
	-- (All of a place's rays hang from one part, its dust if it has any: only what's drawn between their ends is ever seen.)
	local known = parent:FindFirstChild("Ray") or parent:FindFirstChild("AirDust")
	local part = if known and known:IsA("BasePart") then known else Kit.block(parent, "Ray", V(0.2, 0.2, 0.2), CF(to), colour, { fade = 1, shadow = false })
	local ends = {}
	for k, at in { from, to } do
		local a = Instance.new("Attachment")
		a.Name = if k == 1 then "Top" else "Foot"
		a.Position = part.CFrame:PointToObjectSpace(at)
		a.Parent = part
		ends[k] = a
	end
	local b = Instance.new("Beam")
	b.Name = "Light"
	b.Attachment0, b.Attachment1 = ends[1], ends[2]
	b.FaceCamera = true
	b.Segments = 1
	b.Width0, b.Width1 = wide * 0.55, wide
	b.Color = ColorSequence.new(colour)
	b.LightEmission, b.LightInfluence = 0.55, 0
	-- (Nothing at either end, so it never stops at a line.)
	b.Transparency = NumberSequence.new({ K(0, 1), K(0.3, clear), K(0.65, clear + (1 - clear) * 0.35), K(1, 1) })
	b.Parent = part
end

export type Drift = { texture: string, size: number, rate: number, life: number, speed: number, clear: number, glow: number }
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
Air.KINDS = {
	-- (Few, and as big as Roblox draws them: about fifty lie over a whole garden.)
	Mist = { texture = SMOKE, size = 9, rate = 4.6, life = 11, speed = 0.5, clear = 0.9, glow = 0 },
	Dust = { texture = SPARK, size = 0.22, rate = 5, life = 9, speed = 0.5, clear = 0.45, glow = 0.5 },
	Stars = { texture = SPARK, size = 0.3, rate = 5, life = 9, speed = 0.4, clear = 0.25, glow = 1 },
} :: { [string]: Drift }

-- `size` of air, its middle at `at`, with `kind` drifting in it.
function Air.drift(parent: Instance, kind: string, at: Vector3, size: Vector3, colour: Color3)
	local d = Air.KINDS[kind]
	local part = Kit.block(parent, "Air" .. kind, size, CF(at), colour, { fade = 1, shadow = false })
	part.CanQuery = false
	local e = Instance.new("ParticleEmitter")
	e.Name = "Drift"
	e.Texture = d.texture
	e.Color = ColorSequence.new(colour)
	e.Size = NumberSequence.new({ K(0, d.size * 0.6), K(0.5, d.size), K(1, d.size * 1.1) })
	e.Transparency = NumberSequence.new({ K(0, 1), K(0.3, d.clear), K(0.7, d.clear), K(1, 1) })
	e.Lifetime = NumberRange.new(d.life * 0.8, d.life * 1.2)
	e.Rate = d.rate
	e.Speed = NumberRange.new(d.speed * 0.5, d.speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.RotSpeed = NumberRange.new(-4, 4)
	e.Rotation = NumberRange.new(0, 360)
	e.LightEmission, e.LightInfluence = d.glow, 1 - d.glow
	e.Parent = part
end

return Air
