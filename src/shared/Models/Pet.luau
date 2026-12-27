--!strict
-- Builds a pet from its look (Shared/Pets): a little animal with great dark eyes, facing -Z, with a body all
-- its own (Models/PetBody), a face (Models/PetFace), and for the finer ones a light round it that suits it
-- (Models/PetAura). Its moving parts are handed back by name, so a screen can trot it, flap its wings, wag
-- its tail and blink its eyes (client/Views/PetView).
--
-- A pet can come in a finish: Gold (cast in it from nose to tail) or Starlit (night blue, full of stars).

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local PetAura = require(script.Parent.PetAura)
local PetBody = require(script.Parent.PetBody)
local PetFinest = require(script.Parent.PetFinest)
local PetPen = require(script.Parent.PetPen)
local Pets = require(script.Parent.Parent.Pets)

local Pet = {}

export type Limb = PetPen.Limb
export type Joint = PetPen.Joint
-- `gait`: how it gets about. `top`: how high it reaches, from the middle of its feet.
export type Built = { model: Model, root: Part, joints: { [string]: Joint }, gait: string, top: number }

function Pet.build(id: string, at: CFrame, parent: Instance?, finish: string?): Built
	local pet = Pets.byId[id] or Pets.list[1]
	local m = Kit.model(nil, "Pet")
	m:SetAttribute("Pet", pet.id)
	m:SetAttribute("Finish", finish)
	local root = Kit.block(m, "Root", Vector3.new(1, 1, 1), at, Palette.White, { fade = 1, shadow = false })
	m.PrimaryPart = root
	local whole = pet.look.size or 1
	local P = PetPen.new(m, at, pet, finish, whole)
	local plan = PetBody[pet.id] or PetFinest[pet.id] or PetBody.pup
	plan(P)
	local top = 0
	for _, joint in P.joints do
		for _, limb in joint.limbs do
			top = math.max(top, limb.part.CFrame.Position.Y - at.Position.Y + math.max(limb.part.Size.Y, limb.part.Size.X) * 0.4)
		end
	end
	PetAura.build(P, whole)
	if parent then
		m.Parent = parent
	end
	return { model = m, root = root, joints = P.joints, gait = P.gait, top = top }
end

-- Puts a pet at `at`, with each joint turned by `pose` (a joint it doesn't name stays as built).
function Pet.pose(built: Built, at: CFrame, pose: { [string]: CFrame })
	built.root.CFrame = at
	for name, joint in built.joints do
		local turn = pose[name]
		local cf = at * joint.base * (turn or CFrame.new())
		for _, limb in joint.limbs do
			limb.part.CFrame = cf * limb.offset
		end
	end
end

return Pet
