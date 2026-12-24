--!strict
-- The fighters' bodies, in the shape Match works with: a player's own character, or a plain grey
-- figure for a computer player.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Match = require(script.Parent.Parent.Match)
local Net = require(ReplicatedStorage.Shared.Net)
local Push = require(ReplicatedStorage.Shared.Push)

local Bodies = {}

local GROUP = "Fighters"
pcall(function()
	-- (Fighters pass through each other, so nobody can be boxed into a corner.)
	PhysicsService:RegisterCollisionGroup(GROUP)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
end)

function Bodies.noCrowding(model: Model)
	local function each(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = GROUP
		end
	end
	for _, d in model:GetDescendants() do
		each(d)
	end
	model.DescendantAdded:Connect(each)
end

local function rootOf(model: Model?): BasePart?
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- How far a character's middle is above its feet.
local function rise(model: Model, root: BasePart): number
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 then
		return humanoid.HipHeight + root.Size.Y / 2
	end
	return 3
end

local function flatLook(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local level = Vector3.new(look.X, 0, look.Z)
	return if level.Magnitude > 0.01 then level.Unit else Vector3.new(0, 0, -1)
end

function Bodies.place(model: Model, at: Vector3, look: Vector3)
	local root = rootOf(model)
	if not root then
		return
	end
	local stand = at + Vector3.new(0, rise(model, root) + 0.2, 0)
	model:PivotTo(CFrame.lookAt(stand, stand + Vector3.new(look.X, 0, look.Z)) * root.CFrame:ToObjectSpace(model:GetPivot()))
	root.AssemblyLinearVelocity = Vector3.zero
end

function Bodies.idOf(player: Player): string
	return "p" .. player.UserId
end

function Bodies.ofPlayer(player: Player, onPush: (distance: number) -> ()): Match.Body
	local body: Match.Body
	body = {
		id = Bodies.idOf(player),
		name = player.DisplayName,
		bot = false,
		feet = function(): Vector3?
			local character = player.Character
			local root = rootOf(character)
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not character or not root or not humanoid or humanoid.Health <= 0 then
				return nil
			end
			return root.CFrame.Position - Vector3.new(0, rise(character, root), 0)
		end,
		facing = function(): Vector3
			local root = rootOf(player.Character)
			return if root then flatLook(root) else Vector3.new(0, 0, -1)
		end,
		walk = function() end,
		pace = function(speed: number)
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.WalkSpeed = speed
			end
		end,
		push = function(direction: Vector3, distance: number)
			-- (A player's own device moves their character, so it does the pushing.)
			onPush(distance)
			Net.event("Push"):FireClient(player, direction, distance)
		end,
	}
	return body
end

-- A plain figure with the classic six parts, built from code. Each screen moves its arms and legs
-- (client/Controllers/Poses).
local function figure(name: string): (Model, BasePart, Humanoid)
	local model = Instance.new("Model")
	model.Name = name
	local function part(partName: string, size: Vector3, at: Vector3, shade: number): Part
		local p = Instance.new("Part")
		p.Name = partName
		p.Size = size
		p.Color = Color3.fromRGB(shade, shade, shade + 6)
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = CFrame.new(at)
		p.Parent = model
		return p
	end
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), 100)
	root.Transparency = 1
	local torso = part("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), 112)
	local head = part("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.6, 0), 205)
	local rightArm = part("Right Arm", Vector3.new(1, 2, 1), Vector3.new(1.5, 3, 0), 190)
	local leftArm = part("Left Arm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3, 0), 190)
	local rightLeg = part("Right Leg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), 78)
	local leftLeg = part("Left Leg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), 78)
	for _, limb in { rightArm, leftArm, rightLeg, leftLeg } do
		limb.CanCollide = false
	end
	local function joint(jointName: string, a: BasePart, b: BasePart, c0: CFrame, c1: CFrame)
		local m = Instance.new("Motor6D")
		m.Name = jointName
		m.Part0 = a
		m.Part1 = b
		m.C0 = c0
		m.C1 = c1
		m.Parent = a
	end
	local upright = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
	local right = CFrame.new(0, 0, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
	local left = CFrame.new(0, 0, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
	joint("RootJoint", root, torso, upright, upright)
	joint("Neck", torso, head, CFrame.new(0, 1, 0) * upright, CFrame.new(0, -0.6, 0) * upright)
	joint("Right Shoulder", torso, rightArm, CFrame.new(1, 0.5, 0) * right, CFrame.new(-0.5, 0.5, 0) * right)
	joint("Left Shoulder", torso, leftArm, CFrame.new(-1, 0.5, 0) * left, CFrame.new(0.5, 0.5, 0) * left)
	joint("Right Hip", torso, rightLeg, CFrame.new(1, -1, 0) * right, CFrame.new(0.5, 1, 0) * right)
	joint("Left Hip", torso, leftLeg, CFrame.new(-1, -1, 0) * left, CFrame.new(-0.5, 1, 0) * left)
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.DisplayName = name
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Parent = model
	model.PrimaryPart = root
	return model, root, humanoid
end

export type Bot = { body: Match.Body, model: Model }

function Bodies.bot(id: string, name: string, parent: Instance): Bot
	local model, root, humanoid = figure(name)
	model:SetAttribute("Fighter", id)
	model:SetAttribute("Computer", true)
	Bodies.noCrowding(model)
	model.Parent = parent
	pcall(function()
		root:SetNetworkOwner(nil) -- (the server moves them, whoever is standing near)
	end)
	local wasAt, wasT, slowFor = root.CFrame.Position, os.clock(), 0
	local body: Match.Body = {
		id = id,
		name = name,
		bot = true,
		feet = function(): Vector3?
			return root.CFrame.Position - Vector3.new(0, 3, 0)
		end,
		facing = function(): Vector3
			return flatLook(root)
		end,
		walk = function(to: Vector3?, face: Vector3?)
			local now = os.clock()
			local dt = now - wasT
			if to then
				humanoid.AutoRotate = true
				humanoid:MoveTo(Vector3.new(to.X, root.CFrame.Position.Y, to.Z))
				-- (Caught on something: a hop gets them over it.)
				if dt > 0.05 then
					local gone = (root.CFrame.Position - wasAt).Magnitude
					slowFor = if gone < humanoid.WalkSpeed * dt * 0.25 then slowFor + dt else 0
					if slowFor > 0.6 then
						slowFor = 0
						humanoid.Jump = true
					end
				end
			else
				humanoid:MoveTo(root.CFrame.Position)
				slowFor = 0
				if face then
					local gap = Vector3.new(face.X - root.CFrame.Position.X, 0, face.Z - root.CFrame.Position.Z)
					if gap.Magnitude > 1 then
						humanoid.AutoRotate = false
						root.CFrame = CFrame.lookAt(root.CFrame.Position, root.CFrame.Position + gap)
					end
				end
			end
			wasAt, wasT = root.CFrame.Position, now
		end,
		pace = function(speed: number)
			humanoid.WalkSpeed = speed
		end,
		push = function(direction: Vector3, distance: number)
			Push.apply(root, direction, distance)
		end,
	}
	return { body = body, model = model }
end

-- The character of whoever has this id.
function Bodies.modelOf(id: string, bots: { [string]: Bot }): Model?
	local bot = bots[id]
	if bot then
		return bot.model
	end
	for _, player in Players:GetPlayers() do
		if Bodies.idOf(player) == id then
			return player.Character
		end
	end
	return nil
end

Bodies.rootOf = rootOf

return Bodies
