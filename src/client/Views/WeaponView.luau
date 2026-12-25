--!strict
-- Puts each fighter's weapon in their hand. It goes away while they carry a cocoon (both hands are
-- full), and Poses turns it at the wrist through a swing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Weapon = require(ReplicatedStorage.Shared.Models.Weapon)

local WeaponView = {}

export type Held = { model: Model, kind: string, wrist: Weld, stretch: { { weld: Weld, base: CFrame, share: number } } }

local held: { [Model]: Held } = {}

local HOLD = CFrame.Angles(math.rad(-90), 0, 0)

function WeaponView.gripOf(character: Model): (BasePart?, CFrame)
	local hand = character:FindFirstChild("RightHand")
	if hand and hand:IsA("BasePart") then
		return hand, CFrame.new(0, -0.2, 0)
	end
	local arm = character:FindFirstChild("Right Arm")
	if arm and arm:IsA("BasePart") then
		return arm, CFrame.new(0, -1, 0)
	end
	return nil, CFrame.new()
end

local STRETCH = { Coil = true, Cuff = true, Fist = true, Knuckles = true, Thumb = true }

local function arm(character: Model, kind: string): Held?
	local hand, at = WeaponView.gripOf(character)
	if not hand then
		return nil
	end
	local model = Weapon.build(kind, CFrame.new(), nil)
	local grip = model.PrimaryPart :: BasePart
	local h: Held = { model = model, kind = kind, wrist = Instance.new("Weld"), stretch = {} }
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p ~= grip then
			local w = Instance.new("Weld")
			w.Part0, w.Part1 = grip, p
			w.C0 = p.CFrame
			w.Parent = p
			p.Massless = true
			p.Anchored = false
			if kind == "Glove" and STRETCH[p.Name] then
				local y = p.CFrame.Position.Y
				table.insert(h.stretch, { weld = w, base = p.CFrame, share = if p.Name == "Coil" then math.clamp((y - 1.4) / 1.4, 0.1, 0.9) else 1 })
			end
		end
	end
	grip.Massless = true
	grip.Anchored = false
	h.wrist.Name = "Wrist"
	h.wrist.Part0, h.wrist.Part1 = hand, grip
	h.wrist.C0 = at * HOLD
	h.wrist.Parent = grip
	model.Parent = character
	return h
end

-- The weapon this character should have in hand, made or taken away as needed.
function WeaponView.watch(character: Model): Held?
	local kind = character:GetAttribute("Weapon")
	local want = if type(kind) == "string" and character:GetAttribute("Holding") == nil and character:GetAttribute("Out") ~= true then kind else nil
	local h: Held? = held[character]
	if h and (h.kind ~= want or h.model.Parent ~= character) then
		h.model:Destroy()
		held[character] = nil
		h = nil
	end
	if want and not h then
		local new = arm(character, want)
		if new then
			held[character] = new
		end
		return new
	end
	return h
end

-- `tip`: how far the wrist has turned the weapon over (radians); `reach`: how far the spring is out.
function WeaponView.pose(character: Model, h: Held, tip: number, reach: number)
	local _, at = WeaponView.gripOf(character)
	h.wrist.C0 = at * CFrame.Angles(math.rad(-90) - tip, 0, 0)
	for _, s in h.stretch do
		s.weld.C0 = CFrame.new(0, reach * s.share, 0) * s.base
	end
end

function WeaponView.tidy()
	for character in held do
		if not character.Parent then
			held[character] = nil
		end
	end
end

return WeaponView
