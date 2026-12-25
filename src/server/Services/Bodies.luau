--!strict
-- The fighters' bodies, in the shape Match works with: a player's own character, or a little bug
-- person for a computer player.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)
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

local FLIGHT = Config.Arena.padFlight

-- Held where they are, or let go.
local function still(root: BasePart?, on: boolean)
	if root then
		root.Anchored = on
	end
end

function Bodies.idOf(player: Player): string
	return "p" .. player.UserId
end

-- `onPush` and `onPlace` tell the movement check what the game itself did to them.
function Bodies.ofPlayer(player: Player, onPush: (distance: number) -> (), onPlace: (at: Vector3) -> ()): Match.Body
	local body: Match.Body
	local flyUntil = -math.huge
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
		fling = function(from: Vector3, to: Vector3)
			flyUntil = os.clock() + FLIGHT
			onPush((to - from).Magnitude + 10)
			Net.event("Fling"):FireClient(player, Room.fling(from, to, FLIGHT, Workspace.Gravity), FLIGHT)
		end,
		flying = function(): boolean
			return os.clock() < flyUntil
		end,
		place = function(at: Vector3, look: Vector3)
			local character = player.Character
			if character then
				onPlace(at)
				Bodies.place(character, at, look)
			end
		end,
		still = function(on: boolean)
			still(rootOf(player.Character), on)
		end,
	}
	return body
end

-- A bug person: the classic six parts, rounded off, with feelers, big eyes and a pair of small wings.
-- Built from code; each screen moves its arms and legs (client/Controllers/Poses).
local function figure(name: string, colour: Color3): (Model, BasePart, Humanoid)
	local model = Instance.new("Model")
	model.Name = name
	local deep, pale = Palette.shade(colour, -0.35), Palette.shade(colour, 0.55)
	local function part(partName: string, size: Vector3, at: Vector3, c: Color3): Part
		local p = Instance.new("Part")
		p.Name = partName
		p.Size = size
		p.Color = c
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = CFrame.new(at)
		p.Parent = model
		return p
	end
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), colour)
	root.Transparency = 1
	local torso = part("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), colour)
	local head = part("Head", Vector3.new(1.9, 1.7, 1.8), Vector3.new(0, 4.85, 0), Palette.Cream)
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Parent = head
	local rightArm = part("Right Arm", Vector3.new(0.9, 2, 0.9), Vector3.new(1.5, 3, 0), Palette.Cream)
	local leftArm = part("Left Arm", Vector3.new(0.9, 2, 0.9), Vector3.new(-1.5, 3, 0), Palette.Cream)
	local rightLeg = part("Right Leg", Vector3.new(0.95, 2, 0.95), Vector3.new(0.5, 1, 0), deep)
	local leftLeg = part("Left Leg", Vector3.new(0.95, 2, 0.95), Vector3.new(-0.5, 1, 0), deep)
	for _, limb in { rightArm, leftArm, rightLeg, leftLeg } do
		limb.CanCollide = false
	end
	-- What they wear is only for show: it hangs on the part it's nearest.
	local function wear(on: BasePart, p: BasePart)
		p.Anchored = false
		p.Massless = true
		p.CastShadow = false
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = on, p
		w.C0 = on.CFrame:Inverse() * p.CFrame
		w.Parent = p
	end
	wear(torso, Kit.egg(model, "Belly", Vector3.new(1.5, 1.7, 0.5), CFrame.new(0, 2.95, -0.42), pale))
	for _, y in { 3.45, 2.85, 2.25 } do
		wear(torso, Kit.block(model, "Band", Vector3.new(2.06, 0.24, 1.06), CFrame.new(0, y, 0.02), deep))
	end
	for _, side in { -1, 1 } do
		wear(head, Kit.egg(model, "Eye", Vector3.new(0.42, 0.62, 0.24), CFrame.new(side * 0.4, 4.95, -0.82), Palette.Ink))
		wear(head, Kit.egg(model, "Glint", Vector3.new(0.16, 0.2, 0.12), CFrame.new(side * 0.4 + 0.08, 5.1, -0.93), Palette.White, { material = Enum.Material.Neon }))
		wear(head, Kit.egg(model, "Cheek", Vector3.new(0.34, 0.22, 0.2), CFrame.new(side * 0.66, 4.62, -0.68), Palette.Pink))
		wear(head, Kit.egg(model, "Feeler", Vector3.new(0.14, 1.1, 0.14), CFrame.new(side * 0.46, 6.05, -0.1) * CFrame.Angles(0, 0, side * math.rad(-24)), Palette.Ink))
		wear(head, Kit.ball(model, "Bulb", 0.42, CFrame.new(side * 0.7, 6.6, -0.1), colour, { material = Enum.Material.Neon }))
		wear(torso, Kit.egg(model, "Wing", Vector3.new(1.2, 1.9, 0.16), CFrame.new(side * 0.95, 3.7, 0.72) * CFrame.Angles(0, side * 0.4, side * math.rad(-30)), pale))
		wear(torso, Kit.egg(model, "Wing", Vector3.new(0.9, 1.2, 0.14), CFrame.new(side * 0.85, 2.7, 0.72) * CFrame.Angles(0, side * 0.4, side * math.rad(30)), colour))
	end
	for k = -2, 2 do -- (a smile, in five small pieces)
		wear(head, Kit.egg(model, "Smile", Vector3.new(0.17, 0.1, 0.12), CFrame.new(k * 0.1, 4.5 + k * k * 0.026, -0.88 + math.abs(k) * 0.012) * CFrame.Angles(0, 0, k * 0.28), Palette.Ink))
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
	joint("Neck", torso, head, CFrame.new(0, 1, 0) * upright, CFrame.new(0, -0.85, 0) * upright)
	joint("Right Shoulder", torso, rightArm, CFrame.new(1, 0.5, 0) * right, CFrame.new(-0.5, 0.5, 0) * right)
	joint("Left Shoulder", torso, leftArm, CFrame.new(-1, 0.5, 0) * left, CFrame.new(0.5, 0.5, 0) * left)
	joint("Right Hip", torso, rightLeg, CFrame.new(1, -1, 0) * right, CFrame.new(0.5, 1, 0) * right)
	joint("Left Hip", torso, leftLeg, CFrame.new(-1, -1, 0) * left, CFrame.new(-0.5, 1, 0) * left)
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.DisplayName = name
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- (each screen draws its own)
	humanoid.Parent = model
	model.PrimaryPart = root
	return model, root, humanoid
end

export type Bot = { body: Match.Body, model: Model }

function Bodies.bot(id: string, name: string, parent: Instance, colour: Color3?): Bot
	local model, root, humanoid = figure(name, colour or Palette.Sky)
	local flyUntil = -math.huge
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
		fling = function(from: Vector3, to: Vector3)
			flyUntil = os.clock() + FLIGHT
			Push.fling(root, Room.fling(from, to, FLIGHT, Workspace.Gravity), FLIGHT)
		end,
		flying = function(): boolean
			return os.clock() < flyUntil
		end,
		place = function(at: Vector3, look: Vector3)
			Bodies.place(model, at, look)
			humanoid:MoveTo(at)
		end,
		still = function(on: boolean)
			still(root, on)
			if not on then
				pcall(function()
					root:SetNetworkOwner(nil)
				end)
			end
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
