--!strict
-- Knocked out, for real: every joint goes loose, and the blow sends them tumbling over whatever's in the
-- way. It's a copy of them, on this screen only. The character itself stays where the game has it, out of
-- sight, until it's carried off to the edge and wrapped in silk (Views/WrapView).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)

local Ragdoll = {}

type Body = {
	model: Model,
	middle: BasePart,
	born: number,
	from: Vector3, -- where the character was standing
	hid: { BasePart },
	own: boolean,
	speed: Vector3, -- a moment ago
	thud: number, -- when they last hit something
}
local bodies: { [Model]: Body } = {}

local MOST = 3 -- at once
local LONG = 1.8 -- seconds, at the most

-- How far each joint bends, in degrees. (By what's in its name: the old bodies and the new ones.)
local BENDS: { [string]: number } = { Neck = 45, Waist = 28, Shoulder = 110, Elbow = 80, Wrist = 35, Hip = 80, Knee = 75, Ankle = 30 }
local function bend(name: string): number
	for part, much in BENDS do
		if string.find(name, part, 1, true) then
			return much
		end
	end
	return 60
end

local function socket(name: string, a: Attachment, b: Attachment, parent: Instance)
	local s = Instance.new("BallSocketConstraint")
	s.Name = "Loose"
	s.Attachment0, s.Attachment1 = a, b
	s.LimitsEnabled = true
	s.UpperAngle = bend(name)
	s.TwistLimitsEnabled = true
	s.TwistLowerAngle, s.TwistUpperAngle = -40, 40
	s.Parent = parent
end

-- Every joint of a copy, loose.
local function loosen(model: Model)
	local held: { [Instance]: boolean } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BallSocketConstraint") and d.Attachment0 then
			held[d.Attachment0] = true
		end
	end
	for _, d in model:GetDescendants() do
		local root = d.Name == "RootJoint" or d.Name == "Root"
		if d:IsA("Motor6D") then
			local a, b = d.Part0, d.Part1
			if a and b then
				if root then
					local w = Instance.new("Weld")
					w.Part0, w.Part1 = a, b
					w.C0 = a.CFrame:ToObjectSpace(b.CFrame)
					w.Parent = a
				else
					local x, y = Instance.new("Attachment"), Instance.new("Attachment")
					x.CFrame, y.CFrame = d.C0, d.C1
					x.Parent, y.Parent = a, b
					socket(d.Name, x, y, a)
				end
			end
			d:Destroy()
		elseif d.ClassName == "AnimationConstraint" then
			local a, b = (d :: any).Attachment0, (d :: any).Attachment1
			if a and b and root and a.Parent and b.Parent then
				local w = Instance.new("Weld")
				w.Part0, w.Part1 = a.Parent, b.Parent
				w.C0 = a.Parent.CFrame:ToObjectSpace(b.Parent.CFrame)
				w.Parent = a.Parent
			elseif a and b and not held[a] then
				socket(d.Name, a, b, a.Parent)
			end
			d:Destroy()
		end
	end
end

local LIMBS = { "Arm", "Leg", "Torso", "Head", "Hand", "Foot" }
local function limb(p: BasePart, model: Model): boolean
	if p.Parent ~= model or p.Name == "HumanoidRootPart" then
		return false
	end
	for _, name in LIMBS do
		if string.find(p.Name, name, 1, true) then
			return true
		end
	end
	return false
end

local made: Model? = nil -- (so that nothing's left lying about if one can't be finished)
local function make(character: Model, root: BasePart, way: Vector3, much: number): Body?
	local could = character.Archivable
	character.Archivable = true
	local model = character:Clone()
	character.Archivable = could
	if not model then
		return nil
	end
	made = model
	model.Name = "Ragdoll"
	model:SetAttribute("Fighter", nil)
	-- (Backwards: what's inside something before the thing itself.)
	local all = model:GetDescendants()
	for k = #all, 1, -1 do
		local d = all[k]
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("Animator") or d.Name == "PushForce" then
			d:Destroy()
		elseif d:IsA("Humanoid") then
			-- (It's there for their clothes. It isn't to try and stand up.)
			d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			d.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			d.BreakJointsOnDeath, d.RequiresNeck = false, false
			d.PlatformStand = true
			d.EvaluateStateMachine = false
		end
	end
	loosen(model)
	local middle = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
	if not middle or not middle:IsA("BasePart") then
		model:Destroy()
		return nil
	end
	local parts: { BasePart } = {}
	local loose: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local real = limb(d, model)
			if d.Anchored and not real and d.Name ~= "HumanoidRootPart" then
				table.insert(loose, d) -- (what only floats round them: an aura's gems, wings)
			end
			d.CanCollide, d.CanTouch, d.CanQuery = real, false, false
			d.Massless = not real
			d.LocalTransparencyModifier = 0
			if real then
				d.CustomPhysicalProperties = PhysicalProperties.new(0.9, 0.55, 0.32)
				table.insert(parts, d)
			end
			d.Anchored = false
		end
	end
	for _, d in loose do
		d:Destroy()
	end
	local folder = Workspace:FindFirstChild("Ragdolls")
	if not folder then
		local new = Instance.new("Folder")
		new.Name = "Ragdolls"
		new.Parent = Workspace
		folder = new
	end
	model.Parent = folder
	-- The blow: the middle of them goes first, and takes the rest along, head over heels.
	local go = way * (26 + 22 * much) + Vector3.new(0, 26 + 12 * much, 0)
	local over = Vector3.new(way.Z, 0, -way.X) * (7 + 6 * much) + Vector3.new(0, (math.random() - 0.5) * 9, 0)
	for _, p in parts do
		p.AssemblyLinearVelocity = go * (if p == middle or p.Name == "Head" then 1.12 else 0.92) + over:Cross(p.CFrame.Position - middle.CFrame.Position)
		p.AssemblyAngularVelocity = over
	end
	made = nil
	local me = Players.LocalPlayer :: Player?
	return { model = model, middle = middle, born = os.clock(), from = root.CFrame.Position, hid = {}, own = me ~= nil and character == me.Character, speed = go, thud = 0 }
end

-- `way`: where the blow sends them, level. `much`: 1 for a hard one. False if they're to fall over the
-- simple way instead (Controllers/Poses).
function Ragdoll.drop(character: Model, way: Vector3, much: number): boolean
	local root = character:FindFirstChild("HumanoidRootPart")
	if Effects.calm or bodies[character] or not root or not root:IsA("BasePart") then
		return false
	end
	local many = 0
	for _ in bodies do
		many += 1
	end
	if many >= MOST then
		return false
	end
	made = nil
	local fine, body = pcall(make, character, root, way, much)
	if not fine or not body then
		if made then
			made:Destroy()
		end
		return false
	end
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(body.hid, d)
			d.LocalTransparencyModifier = 1
		end
	end
	bodies[character] = body
	if body.own then
		-- (You go with yourself.)
		local camera = Workspace.CurrentCamera
		if camera and camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraSubject = body.model:FindFirstChild("Head") or body.middle
		end
	end
	return true
end

function Ragdoll.on(character: Model): boolean
	return bodies[character] ~= nil
end

local function finish(character: Model, b: Body)
	bodies[character] = nil
	for _, p in b.hid do
		p.LocalTransparencyModifier = 0
	end
	local at = b.middle.CFrame.Position
	if at.Y > -40 then
		Effects.sparkle(at, Palette.White, 20, 14, 0.5)
		Effects.dust(at - Vector3.new(0, 0.8, 0), 7)
	end
	if b.own then
		local camera, humanoid = Workspace.CurrentCamera, character:FindFirstChildOfClass("Humanoid")
		if camera and humanoid then
			camera.CameraSubject = humanoid
		end
	end
	b.model:Destroy()
end

function Ragdoll.step(now: number)
	for character, b in bodies do
		local root = character:FindFirstChild("HumanoidRootPart")
		if not character.Parent or not root or not root:IsA("BasePart") or character:GetAttribute("Out") ~= true or now - b.born > LONG or (root.CFrame.Position - b.from).Magnitude > 7 then
			finish(character, b)
			continue
		end
		for _, p in b.hid do
			p.LocalTransparencyModifier = 1
		end
		-- (Stopped dead by something: heard, and seen, as hard as it was.)
		local v = b.middle.AssemblyLinearVelocity
		local lost = (b.speed - v).Magnitude
		b.speed = v
		if lost > 16 and now - b.thud > 0.14 and now - b.born > 0.08 then
			b.thud = now
			local at, hard = b.middle.CFrame.Position, math.clamp(lost / 55, 0.3, 1)
			Effects.dust(at - Vector3.new(0, 0.9, 0), 5 + 7 * hard)
			Effects.bits(at - Vector3.new(0, 0.6, 0), { Palette.Cream, Palette.White }, math.ceil(4 * hard), 13, 0.4, 0.5)
			Sounds.play("body", { at = at, pitch = 0.95 - 0.25 * hard, volume = 0.6 + 0.6 * hard })
			if b.own then
				Effects.shake(0.55 * hard)
			end
		end
	end
end

return Ragdoll
