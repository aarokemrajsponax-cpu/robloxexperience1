--!strict
-- Builds a pet from its look (Shared/Pets): a little animal with great dark eyes, facing -Z, with a body all
-- its own (Models/PetBody), a face (Models/PetFace), and for the finer ones a light round it that suits it
-- (Models/PetAura). Its moving parts are handed back by name, so a screen can trot it, flap its wings, wag
-- its tail and blink its eyes (client/Views/PetView).
--
-- A pet can come in a finish: Gold (cast in it from nose to tail) or Starlit (night blue, full of stars); and
-- one of the owner's shows can leave a mutation on it (Models/PetMutation). `coat` says both (Pets.coat). How big it
-- came out is in that word as well, and makes no difference here: whoever puts it somewhere says how big it stands.

local Kit = require(script.Parent.Parent.Kit)
local Palette = require(script.Parent.Parent.Palette)
local Again = require(script.Parent.Again)
local PetAura = require(script.Parent.PetAura)
local PetBody = require(script.Parent.PetBody)
local PetFinest = require(script.Parent.PetFinest)
local PetMutation = require(script.Parent.PetMutation)
local PetPen = require(script.Parent.PetPen)
local Pets = require(script.Parent.Parent.Pets)

local Pet = {}

export type Limb = PetPen.Limb
export type Joint = PetPen.Joint
-- `gait`: how it gets about. `top`: how high it reaches, from the middle of its feet.
export type Built = { model: Model, root: Part, joints: { [string]: Joint }, gait: string, top: number }

local function make(id: string, coat: string?): Built
	local at = CFrame.identity
	local pet = Pets.byId[id] or Pets.list[1]
	local m = Kit.model(nil, "Pet")
	m:SetAttribute("Pet", pet.id)
	m:SetAttribute("Finish", coat)
	local root = Kit.block(m, "Root", Vector3.new(1, 1, 1), at, Palette.White, { fade = 1, shadow = false })
	m.PrimaryPart = root
	local whole = pet.look.size or 1
	local P = PetPen.new(m, at, pet, coat, whole)
	local plan = PetBody[pet.id] or PetFinest[pet.id] or PetBody.pup
	plan(P)
	local top = 0
	for _, joint in P.joints do
		for _, limb in joint.limbs do
			top = math.max(top, limb.part.CFrame.Position.Y - at.Position.Y + math.max(limb.part.Size.Y, limb.part.Size.X) * 0.4)
		end
	end
	PetAura.build(P, whole)
	PetMutation.build(P)
	return { model = m, root = root, joints = P.joints, gait = P.gait, top = top }
end
local function name(id: string, coat: string?): string
	return "pet " .. id .. " " .. (coat or "")
end
function Pet.build(id: string, at: CFrame, parent: Instance?, coat: string?): Built
	local bare = Pets.bare(coat)
	local built = Again.make(name(id, bare), function(): Built
		return make(id, bare)
	end)
	if at ~= CFrame.identity then
		for _, p in built.model:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame = at * p.CFrame
			end
		end
	end
	if parent then
		built.model.Parent = parent
	end
	return built
end
-- Whether there's been one just like it lately (so another's no work).
function Pet.known(id: string, coat: string?): boolean
	return Again.has(name(id, Pets.bare(coat)))
end

-- Moves a picture's camera till the whole pet is in it, horns and wings and all: some are twice as wide or as
-- tall as others. Hands the same picture back.
function Pet.frame(picture: ViewportFrame): ViewportFrame
	local camera = picture:FindFirstChildOfClass("Camera")
	if not camera then
		return picture
	end
	local from = camera.CFrame
	local slope = math.tan(math.rad(camera.FieldOfView / 2)) * 0.95
	local spots = {}
	local left, right, low, high = math.huge, -math.huge, math.huge, -math.huge
	for _, p in picture:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local at, r = from:PointToObjectSpace(p.CFrame.Position), p.Size.Magnitude * 0.36
			table.insert(spots, { at = at, r = r })
			left, right, low, high = math.min(left, at.X - r), math.max(right, at.X + r), math.min(low, at.Y - r), math.max(high, at.Y + r)
		end
	end
	if #spots > 0 then
		local x, y, back = (left + right) / 2, (low + high) / 2, -math.huge
		for _, s in spots do
			back = math.max(back, (math.max(math.abs(s.at.X - x), math.abs(s.at.Y - y)) + s.r) / slope + s.at.Z)
		end
		camera.CFrame = from * CFrame.new(x, y, back)
	end
	return picture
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
