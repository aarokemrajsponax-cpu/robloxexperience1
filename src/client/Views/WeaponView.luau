--!strict
-- Puts each fighter's weapon in their hand. It goes away while they carry a cocoon (both hands are
-- full), and Poses turns it at the wrist through a swing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Weapon = require(ReplicatedStorage.Shared.Models.Weapon)
local Spare = require(script.Parent.Parent.Spare)

local WeaponView = {}

export type Held = { model: Model, kind: string, rank: number, wrist: Weld, stretch: { { weld: Weld, base: CFrame, share: number } }, sweep: Trail }

local held: { [Model]: Held } = {}

local HOLD = CFrame.Angles(math.rad(-90), 0, 0)

function WeaponView.gripOf(character: Model): (BasePart?, CFrame)
	local hand = character:FindFirstChild("RightHand")
	if hand and hand:IsA("BasePart") then
		return hand, CFrame.new(0, -0.2, 0)
	end
	local arm = character:FindFirstChild("Right Arm")
	if arm and arm:IsA("BasePart") then
		return arm, CFrame.new(0, -arm.Size.Y / 2, 0)
	end
	return nil, CFrame.new()
end

-- The streak a weapon leaves through the air: pale and short, but for the two that are something special.
local PLAIN = { colour = Color3.fromRGB(240, 244, 255), life = 0.12, fade = 0.62, lit = 0.2 }
local SWEEPS: { [string]: typeof(PLAIN) } = {
	Moon = { colour = Color3.fromRGB(176, 196, 255), life = 0.22, fade = 0.2, lit = 0.8 },
	Storm = { colour = Color3.fromRGB(150, 206, 255), life = 0.2, fade = 0.25, lit = 0.8 },
	Trout = { colour = Color3.fromRGB(150, 226, 232), life = 0.18, fade = 0.35, lit = 0.4 },
	Lolly = { colour = Color3.fromRGB(255, 150, 196), life = 0.18, fade = 0.35, lit = 0.4 },
	Wand = { colour = Color3.fromRGB(255, 232, 140), life = 0.26, fade = 0.2, lit = 0.8 },
	Scepter = { colour = Color3.fromRGB(255, 206, 110), life = 0.24, fade = 0.25, lit = 0.7 },
	Loot = { colour = Color3.fromRGB(255, 214, 110), life = 0.2, fade = 0.35, lit = 0.5 },
}
-- (And from Gold on it glitters, more with every rank.)
local function glitter(grip: BasePart, tip: BasePart, high: number, rank: number)
	local about = Mastery.about(rank)
	if not about or rank < 3 then
		return
	end
	local a = Instance.new("Attachment")
	a.Name = "Glitter"
	a.Position = Vector3.new(0, if tip == grip then high * 0.75 else 0, 0)
	a.Parent = tip
	local e = Instance.new("ParticleEmitter")
	e.Name = "Glitter"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(about.colour)
	e.LightEmission = 0.7
	e.Rate = 2 + (rank - 3) * 3
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(0.2, 0.8)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.34), NumberSequenceKeypoint.new(1, 0) })
	e.Parent = a
end

local function sweep(kind: string, rank: number, grip: BasePart, tip: BasePart, high: number): Trail
	local about = SWEEPS[kind] or PLAIN
	local good = Mastery.about(rank)
	if good then
		about = { colour = good.colour, life = math.max(about.life, 0.14 + rank * 0.02), fade = math.min(about.fade, 0.45 - rank * 0.05), lit = math.max(about.lit, 0.3 + rank * 0.1) }
	end
	local low, top = Instance.new("Attachment"), Instance.new("Attachment")
	low.Position = Vector3.new(0, 1.2, 0)
	low.Parent = grip
	top.Position = Vector3.new(0, high, 0)
	top.Parent = tip
	local t = Instance.new("Trail")
	t.Name = "Sweep"
	t.Attachment0, t.Attachment1 = low, top
	t.Color = ColorSequence.new(about.colour)
	t.Transparency = NumberSequence.new(about.fade, 1)
	t.LightEmission = about.lit
	t.LightInfluence = 0
	t.Lifetime = about.life
	t.WidthScale = NumberSequence.new(1, 0.1) -- (to a point, like a stroke of a brush)
	t.MinLength = 0.05
	t.Enabled = false
	t.Parent = grip
	return t
end

local STRETCH = { Coil = true, Cuff = true, Fist = true, Knuckles = true, Thumb = true }

local function arm(character: Model, kind: string, rank: number): Held?
	local hand, at = WeaponView.gripOf(character)
	if not hand then
		return nil
	end
	local model = Weapon.build(kind, CFrame.new(), nil, rank)
	local grip = model.PrimaryPart :: BasePart
	local wrist, stretch = Instance.new("Weld"), {} :: { { weld: Weld, base: CFrame, share: number } }
	local tip, high = grip, 1.6
	for _, p in model:GetDescendants() do
		-- (Its far end: the glove's is on the glove, which leaves the rest behind.)
		if p:IsA("BasePart") and p ~= grip then
			if kind == "Glove" then
				tip, high = if p.Name == "Fist" then p else tip, 0.8
			else
				high = math.max(high, p.CFrame.Position.Y + 0.3)
			end
		end
	end
	glitter(grip, tip, high, rank)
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
				table.insert(stretch, { weld = w, base = p.CFrame, share = if p.Name == "Coil" then math.clamp((y - 1.4) / 1.4, 0.1, 0.9) else 1 })
			end
		end
	end
	grip.Massless = true
	grip.Anchored = false
	wrist.Name = "Wrist"
	wrist.Part0, wrist.Part1 = hand, grip
	wrist.C0 = at * HOLD
	wrist.Parent = grip
	local streak = sweep(kind, rank, grip, tip, high)
	model.Parent = character
	return { model = model, kind = kind, rank = rank, wrist = wrist, stretch = stretch, sweep = streak }
end

-- The weapon this character should have in hand, made or taken away as needed.
function WeaponView.watch(character: Model): Held?
	local kind = character:GetAttribute("Weapon")
	local want = if type(kind) == "string" and character:GetAttribute("Holding") == nil and character:GetAttribute("Out") ~= true then kind else nil
	local rank = tonumber(character:GetAttribute("Mastery")) or 0
	local h: Held? = held[character]
	if h and (h.kind ~= want or h.rank ~= rank or h.model.Parent ~= character) then
		h.model:Destroy()
		held[character] = nil
		h = nil
	end
	if want and not h then
		local new = Spare.make("weapon " .. tostring(character:GetAttribute("Fighter")) .. want .. rank, function(): Held?
			return arm(character, want, rank)
		end)
		if new then
			held[character] = new
		end
		return new
	end
	return h
end

-- `tip`: how far the wrist has turned the weapon over (radians); `reach`: how far the spring is out;
-- `live`: it's on its way through the air.
function WeaponView.pose(character: Model, h: Held, tip: number, reach: number, live: boolean?)
	if h.sweep.Enabled ~= (live == true) then
		h.sweep.Enabled = live == true
	end
	local _, at = WeaponView.gripOf(character)
	h.wrist.C0 = at * CFrame.Angles(math.rad(-90) - tip, 0, 0)
	for _, s in h.stretch do
		s.weld.C0 = CFrame.new(0, reach * s.share, 0) * s.base
	end
end

-- (Every frame, wherever this player is: whoever has stopped fighting, or gone home, has it taken out of
-- their hand. Nobody asks after them any more, so `watch` never would.)
function WeaponView.tidy()
	for character, h in held do
		if not character.Parent or character:GetAttribute("Fighter") == nil or character:GetAttribute("Weapon") == nil then
			h.model:Destroy()
			held[character] = nil
		end
	end
end

return WeaponView
