--!strict
-- A pillar of light, fading as it goes up: over the rarest cocoons, and the stands of the rarest pets.
-- It's a flat beam that always faces you, through the middle of whatever stands in it: so the front of
-- a pet is never washed out by its own light.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)

local Shaft = {}

export type Shaft = { part: BasePart }

-- (Halved, for a `soft` one.)
local function fade(soft: boolean, a: number, b: number, c: number): NumberSequence
	if soft then
		a, b, c = (1 + a) / 2, (1 + b) / 2, (1 + c) / 2
	end
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.35, b), NumberSequenceKeypoint.new(0.7, c), NumberSequenceKeypoint.new(1, 1) })
end

-- Standing at the middle of the world, `high` tall: a wide one with a brighter one inside it. "soft": half as
-- bright, for where there's a row of them. "strong": for the very finest, the inner one a good deal brighter.
function Shaft.make(parent: Instance, colour: Color3, across: number, high: number, kind: ("soft" | "strong")?): Shaft
	local soft, strong = kind == "soft", kind == "strong"
	local part = Kit.block(parent, "Shaft", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), colour, { fade = 1, shadow = false })
	local ends = {}
	for k = 0, 1 do
		local a = Instance.new("Attachment")
		a.Name = if k == 0 then "Foot" else "Top"
		a.Position = Vector3.new(0, k * high, 0)
		a.Parent = part
		ends[k] = a
	end
	for k, share in { 1, if strong then 0.26 else 0.45 } do
		local b = Instance.new("Beam")
		b.Name = "Light" .. k
		b.Attachment0, b.Attachment1 = ends[0], ends[1]
		b.FaceCamera = true
		b.Segments = 1
		b.Width0, b.Width1 = across * share, across * share * 1.15
		b.Color = ColorSequence.new(colour)
		b.LightEmission, b.LightInfluence = 0.8, 0
		b.Transparency = if k == 1 then fade(soft, 0.72, 0.84, 0.94) elseif strong then fade(false, 0.36, 0.52, 0.8) else fade(soft, 0.62, 0.78, 0.92)
		b.Parent = part
	end
	return { part = part }
end

-- (Only for one that isn't part of something else that moves.)
function Shaft.move(s: Shaft, at: Vector3)
	s.part.CFrame = CFrame.new(at)
end

return Shaft
