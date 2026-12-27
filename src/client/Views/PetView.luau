--!strict
-- A pet that's alive: it breathes, looks about, blinks, wags and flaps. Moved by a few joints rather
-- than part by part, so a base full of them costs little. The rarest are lit, and sparkle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Pet = require(ReplicatedStorage.Shared.Models.Pet)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Rig = require(script.Parent.Rig)
local Shaft = require(script.Parent.Shaft)

local PetView = {}
PetView.calm = false -- (Settings: fewer sparks)

export type View = { model: Model, rig: Rig.Rig, seed: number, id: string, finish: string?, float: number, size: number, sparks: ParticleEmitter?, rate: number }
-- `lit`: with its light and sparks, if it's fine enough to have any. `shaft`: with a pillar of light
-- this tall. `size`: times as big.
-- `plain`: without what goes round it and stands up from its ring (for the ones at the back).
export type How = { lit: boolean?, shaft: number?, size: number?, plain: boolean? }

-- The light a pet gives off.
function PetView.glow(id: string, finish: string?): Color3
	local f = if finish == "Gold" then Palette.Yellow elseif finish == "Starlit" then Color3.fromRGB(170, 196, 255) else nil
	local pet = Pets.byId[id]
	return f or (if pet then Palette.Rarity[pet.rarity].glow else Palette.White)
end

function PetView.make(id: string, parent: Instance?, finish: string?, how: How?): View
	local built = Pet.build(id, CFrame.new(), nil, finish)
	local h: How = how or {}
	local size = h.size or 1
	local show, colour = Pets.show(id, finish), PetView.glow(id, finish)
	if h.plain then
		for _, name in { "aura", "orbit" } do
			local j = built.joints[name]
			if j then
				for _, limb in j.limbs do
					limb.part:Destroy()
				end
				built.joints[name] = nil
			end
		end
	end
	if size ~= 1 then
		for _, d in built.model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Size *= size
				d.CFrame = d.CFrame - d.CFrame.Position * (1 - size)
			end
		end
	end
	local joints: { [string]: { base: CFrame, parts: { BasePart } } } = {}
	for name, j in built.joints do
		local parts: { BasePart } = {}
		for _, limb in j.limbs do
			table.insert(parts, limb.part)
		end
		joints[name] = { base = j.base - j.base.Position * (1 - size), parts = parts }
	end
	local sparks: ParticleEmitter? = nil
	if h.shaft and show >= 2 then
		joints.shaft = { base = CFrame.new(), parts = { Shaft.make(built.model, colour, 2.2 + show * 0.3, h.shaft).part } }
	end
	if h.lit and show >= 1 then
		Kit.light(built.root, colour, 0.6 + show * 0.35, 7 + show * 2)
		local box = Kit.block(built.model, "Glory", Vector3.new(4.4, 4.6, 4.4) * size, CFrame.new(0, 2.2 * size, 0), colour, { fade = 1, shadow = false })
		local e = Instance.new("ParticleEmitter")
		e.Name = "Sparks"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(colour, Palette.White)
		e.LightEmission = 0.9
		e.Lifetime = NumberRange.new(0.9, 1.7)
		e.Speed = NumberRange.new(0.3, 1.2)
		e.Acceleration = Vector3.new(0, 1.6, 0)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.34 * size), NumberSequenceKeypoint.new(1, 0) })
		e.Rate = 2 + show * 4
		e.Parent = box
		sparks = e
		-- Its aura: a slow mist of light, rising off it.
		if show >= 2 then
			local mist = Instance.new("ParticleEmitter")
			mist.Name = "Aura"
			mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
			mist.Color = ColorSequence.new(colour, Palette.Rarity[(Pets.byId[id] or Pets.list[1]).rarity].main)
			mist.LightEmission = 1
			mist.LightInfluence = 0
			mist.Lifetime = NumberRange.new(1.2, 2)
			mist.Speed = NumberRange.new(0.6, 1.4)
			mist.SpreadAngle = Vector2.new(14, 14)
			mist.Rotation = NumberRange.new(0, 360)
			mist.RotSpeed = NumberRange.new(-24, 24)
			mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2 * size), NumberSequenceKeypoint.new(0.5, 2.3 * size), NumberSequenceKeypoint.new(1, 1.4 * size) })
			mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.86), NumberSequenceKeypoint.new(1, 1) })
			mist.Rate = show * 2
			mist.ZOffset = -1.5
			mist.Parent = box
		end
	end
	local rig = Rig.bind(built.model, built.root, joints)
	built.model.Parent = parent
	local about = Pets.byId[id]
	return { model = built.model, rig = rig, seed = math.random() * 20, id = id, finish = finish, float = if about and about.look.float then 0.85 * size else 0, size = size, sparks = sparks, rate = 2 + show * 4 }
end

-- `at`: where its feet are, and which way it faces. `joy`: 0 at rest, 1 jumping about.
function PetView.pose(view: View, at: CFrame, now: number, joy: number?)
	local t, j = now + view.seed, joy or 0
	local breath = math.sin(t * 2.2)
	local hop = math.abs(math.sin(t * 7)) * j
	if view.sparks then
		view.sparks.Rate = if PetView.calm then view.rate / 3 else view.rate
	end
	local up = hop * 1.1 + (if view.float > 0 then view.float + math.sin(t * 1.6) * 0.16 else 0)
	view.rig.root.CFrame = at * CFrame.new(0, up, 0)
	-- (The ring stays on the ground while it hops.)
	Rig.turn(view.rig, "ring", CFrame.new(0, -(up - view.float), 0) * CFrame.Angles(0, t * 0.5, 0))
	Rig.turn(view.rig, "aura", CFrame.new(0, -(up - view.float) + math.sin(t * 2.6) * 0.1 - 0.05, 0) * CFrame.Angles(0, -t * 0.7, 0))
	Rig.turn(view.rig, "shaft", CFrame.new(0, -up, 0))
	Rig.turn(view.rig, "orbit", CFrame.new(0, math.sin(t * 1.4) * 0.12, 0) * CFrame.Angles(0, -t * 0.9, 0))
	Rig.turn(view.rig, "halo", CFrame.new(0, math.sin(t * 1.9) * 0.08, 0) * CFrame.Angles(0, t * 0.7, 0))
	-- (It looks somewhere new every few seconds.)
	local beat = t * 0.45
	local from, to = math.noise(math.floor(beat) * 7.13, view.seed) * 1.3, math.noise(math.floor(beat + 1) * 7.13, view.seed) * 1.3
	local x = math.clamp((beat % 1) * 5, 0, 1)
	local look = from + (to - from) * x * x * (3 - 2 * x)
	local nod = breath * 0.03 - hop * 0.12
	local head = CFrame.Angles(nod, look * (1 - j * 0.7), math.sin(t * 0.9) * 0.05)
	Rig.turn(view.rig, "body", CFrame.new(0, breath * 0.025, 0))
	for _, name in { "head", "eyes", "earL", "earR", "horns" } do
		-- (Everything on the head turns about the head's own middle.)
		local joint = view.rig.joints[name]
		local neck = view.rig.joints.head
		if joint and neck then
			joint.weld.C0 = neck.base * head * neck.base:Inverse() * joint.base
		end
	end
	local flick = math.max(0, math.sin(t * 1.3)) ^ 12
	local ears = view.rig.joints
	if ears.earL then
		ears.earL.weld.C0 *= CFrame.Angles(0, 0, flick * 0.25 + hop * 0.2)
	end
	if ears.earR then
		ears.earR.weld.C0 *= CFrame.Angles(0, 0, -flick * 0.25 - hop * 0.2)
	end
	Rig.turn(view.rig, "tail", CFrame.Angles(0, math.sin(t * (3 + j * 9)) * (0.3 + j * 0.3), 0))
	local flap = math.sin(t * (2.4 + j * 14)) * (0.16 + j * 0.5)
	Rig.turn(view.rig, "wingL", CFrame.Angles(0, flap, 0))
	Rig.turn(view.rig, "wingR", CFrame.Angles(0, -flap, 0))
	-- A blink: the eyes sink into the face for a moment.
	local shut = (t * 0.31) % 1 < 0.035
	local eyes = view.rig.joints.eyes
	if eyes and shut then
		eyes.weld.C0 *= CFrame.new(0, 0, 0.35)
	end
end

return PetView
