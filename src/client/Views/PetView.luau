--!strict
-- A pet that's alive: it breathes, looks about, blinks, wags and flaps. Moved by a few joints rather
-- than part by part, so a base full of them costs little.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Pet = require(ReplicatedStorage.Shared.Models.Pet)
local Rig = require(script.Parent.Rig)

local PetView = {}

export type View = { model: Model, rig: Rig.Rig, seed: number, id: string }

function PetView.make(id: string, parent: Instance?): View
	local built = Pet.build(id, CFrame.new(), nil)
	local joints: { [string]: { base: CFrame, parts: { BasePart } } } = {}
	for name, j in built.joints do
		local parts: { BasePart } = {}
		for _, limb in j.limbs do
			table.insert(parts, limb.part)
		end
		joints[name] = { base = j.base, parts = parts }
	end
	local rig = Rig.bind(built.model, built.root, joints)
	built.model.Parent = parent
	return { model = built.model, rig = rig, seed = math.random() * 20, id = id }
end

-- `at`: where its feet are, and which way it faces. `joy`: 0 at rest, 1 jumping about.
function PetView.pose(view: View, at: CFrame, now: number, joy: number?)
	local t, j = now + view.seed, joy or 0
	local breath = math.sin(t * 2.2)
	local hop = math.abs(math.sin(t * 7)) * j
	view.rig.root.CFrame = at * CFrame.new(0, hop * 1.1, 0)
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
