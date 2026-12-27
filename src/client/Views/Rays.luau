--!strict
-- Light coming out from behind something, all round it: long thin rays, turning slowly. (Beams, so it's
-- one part however many there are.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)

-- (Out of sight is 440 down everywhere in the game, never 500: Roblox clears away what's below that.)
local Rays = {}

export type Rays = { part: BasePart, tips: { Attachment }, beams: { Beam } }

local MANY = 11

function Rays.make(parent: Instance, colour: Color3): Rays
	local part = Kit.block(parent, "Rays", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, -440, 0), colour, { fade = 1, shadow = false })
	local middle = Instance.new("Attachment")
	middle.Name = "Middle"
	middle.Parent = part
	local r: Rays = { part = part, tips = {}, beams = {} }
	for k = 1, MANY do
		local tip = Instance.new("Attachment")
		tip.Name = "Tip" .. k
		tip.Parent = part
		local b = Instance.new("Beam")
		b.Name = "Ray" .. k
		b.Attachment0, b.Attachment1 = middle, tip
		b.FaceCamera = true
		b.Segments = 1
		b.LightEmission, b.LightInfluence = 0.9, 0
		b.Parent = part
		table.insert(r.tips, tip)
		table.insert(r.beams, b)
	end
	Rays.tint(r, colour)
	Rays.pose(r, CFrame.new(0, -440, 0), 0, 0)
	return r
end

function Rays.tint(r: Rays, colour: Color3)
	for _, b in r.beams do
		b.Color = ColorSequence.new(colour)
	end
end

-- `at`: the middle of them, looking at whoever's to see them. `long`: how far they reach. `turn`: how far
-- round they've gone. `faint`: 0 as bright as they get, 1 out.
function Rays.pose(r: Rays, at: CFrame, long: number, turn: number, faint: number?)
	r.part.CFrame = at
	local see = faint or 0
	local fade = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42 + 0.58 * see), NumberSequenceKeypoint.new(0.5, 0.66 + 0.34 * see), NumberSequenceKeypoint.new(1, 1) })
	for k, tip in r.tips do
		local a = turn + k / MANY * math.pi * 2
		-- (Not all as long, or as wide: a cog has teeth, light doesn't.)
		local far = math.max(0.1, long * (0.74 + 0.26 * math.sin(k * 2.7)))
		tip.Position = Vector3.new(math.cos(a) * far, math.sin(a) * far, 0)
		local b = r.beams[k]
		b.Enabled = long > 0.2 and see < 1
		b.Width0, b.Width1 = 0.2, far * (0.16 + 0.07 * math.sin(k * 4.1))
		b.Transparency = fade
	end
end

return Rays
