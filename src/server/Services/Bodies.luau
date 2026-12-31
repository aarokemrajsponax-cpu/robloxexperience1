--!strict
-- The fighters' bodies, in the shape Match works with: a player's own character, or a small
-- robot for a computer player.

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

-- Where a body is, by its middle. A cheat's device can say that its place isn't a number, or is without
-- end, and then nothing measured from it means anything: that's far below the floor, where it's found at once.
local NOWHERE = Vector3.new(0, -1000, 0)
local function spotOf(root: BasePart): Vector3
	local at = root.CFrame.Position
	return if at.Magnitude < 1e6 then at else NOWHERE
end
Bodies.spotOf = spotOf

function Bodies.place(model: Model, at: Vector3, look: Vector3)
	local root = rootOf(model)
	if not root then
		return
	end
	local stand = at + Vector3.new(0, rise(model, root) + 0.2, 0)
	local to = CFrame.lookAt(stand, stand + Vector3.new(look.X, 0, look.Z))
	if spotOf(root) == NOWHERE then
		root.CFrame = to -- (the rest hangs from it)
	else
		model:PivotTo(to * root.CFrame:ToObjectSpace(model:GetPivot()))
	end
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

-- `onPush` and `onPlace` tell the movement check what the game itself did to them (`from`: where they
-- were when it put them somewhere).
function Bodies.ofPlayer(player: Player, onPush: (distance: number) -> (), onPlace: (at: Vector3, from: Vector3?) -> ()): Match.Body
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
			return spotOf(root) - Vector3.new(0, rise(character, root), 0)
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
		push = function(direction: Vector3, distance: number, after: number?)
			-- (A player's own device moves their character, so it does the pushing, as the blow lands.)
			onPush(distance)
			Net.event("Push"):FireClient(player, direction, distance, after)
		end,
		fling = function(from: Vector3, to: Vector3, time: number?)
			local flight = time or FLIGHT
			flyUntil = os.clock() + flight
			onPush((to - from).Magnitude + 10)
			Net.event("Fling"):FireClient(player, Room.fling(from, to, flight, Workspace.Gravity), flight)
		end,
		flying = function(): boolean
			return os.clock() < flyUntil
		end,
		place = function(at: Vector3, look: Vector3)
			local character = player.Character
			if character then
				onPlace(at, body.feet())
				Bodies.place(character, at, look)
			end
		end,
		still = function(on: boolean)
			still(rootOf(player.Character), on)
		end,
		-- (Their connection, and the moment other people are always drawn behind.)
		late = function(): number
			local ok, ping = pcall(function()
				return player:GetNetworkPing()
			end)
			return 0.1 + (if ok and type(ping) == "number" then ping * 1.5 else 0)
		end,
	}
	return body
end

-- A robot: the classic six blocks, in grey plate with one bright colour of its own, a dark visor and
-- something on its head that says which it is (Config.Bots.cast). Built from code; each screen moves its
-- arms and legs (client/Controllers/Poses).
type Hat = (wear: (partName: string, size: Vector3, at: Vector3, c: Color3, lit: boolean?, turn: CFrame?) -> (), colour: Color3) -> ()
local BONE = Color3.fromRGB(240, 232, 210)
local HATS: { [string]: Hat } = {
	aerial = function(wear, colour)
		wear("Aerial", Vector3.new(0.12, 0.7, 0.12), Vector3.new(0.45, 5.8, 0.2), Palette.Deep)
		wear("Tip", Vector3.new(0.26, 0.26, 0.26), Vector3.new(0.45, 6.2, 0.2), colour, true)
	end,
	ears = function(wear, colour)
		for _, side in { -1, 1 } do
			wear("LongEar", Vector3.new(0.4, 1.15, 0.24), Vector3.new(side * 0.4, 6.02, 0.1), Palette.Lilac)
			wear("Inner", Vector3.new(0.2, 0.8, 0.08), Vector3.new(side * 0.4, 6.02, -0.04), colour)
		end
	end,
	crest = function(wear, colour)
		for k, high in { 0.4, 0.72, 0.5 } do
			wear("Crest", Vector3.new(0.26, high, 0.36), Vector3.new(0, 5.5 + high / 2, -0.74 + k * 0.37), colour)
		end
	end,
	hat = function(wear, colour)
		wear("Brim", Vector3.new(1.9, 0.12, 1.7), Vector3.new(0, 5.56, 0), Palette.Deep)
		wear("Hat", Vector3.new(1.16, 0.86, 1.04), Vector3.new(0, 6.05, 0), Palette.Deep)
		wear("Band", Vector3.new(1.2, 0.2, 1.08), Vector3.new(0, 5.78, 0), colour)
	end,
	-- Out from the sides and up; and a frown.
	horns = function(wear)
		for _, side in { -1, 1 } do
			wear("Horn", Vector3.new(0.62, 0.36, 0.36), Vector3.new(side * 0.98, 5.3, 0), BONE)
			wear("Horn", Vector3.new(0.3, 0.62, 0.3), Vector3.new(side * 1.2, 5.68, 0), BONE)
			wear("Point", Vector3.new(0.2, 0.34, 0.2), Vector3.new(side * 1.16, 6.1, 0), Palette.White)
			wear("Brow", Vector3.new(0.52, 0.15, 0.12), Vector3.new(side * 0.33, 5.08, -0.74), Palette.Ink, false, CFrame.Angles(0, 0, side * 0.42))
		end
	end,
	-- Down over one side, with a bobble on the end.
	nightcap = function(wear, colour)
		wear("Fold", Vector3.new(1.66, 0.3, 1.46), Vector3.new(0, 5.46, 0), Palette.White)
		wear("Nightcap", Vector3.new(1.3, 0.5, 1.14), Vector3.new(0.08, 5.84, 0.05), colour)
		wear("Nightcap", Vector3.new(0.9, 0.46, 0.8), Vector3.new(0.4, 6.14, 0.1), colour, false, CFrame.Angles(0, 0, -0.5))
		wear("Nightcap", Vector3.new(0.6, 0.62, 0.52), Vector3.new(0.9, 6.02, 0.12), colour, false, CFrame.Angles(0, 0, 0.5))
		wear("Nightcap", Vector3.new(0.36, 0.5, 0.34), Vector3.new(1.12, 5.6, 0.12), colour, false, CFrame.Angles(0, 0, 0.12))
		wear("Bobble", Vector3.new(0.44, 0.44, 0.44), Vector3.new(1.16, 5.2, 0.12), Palette.White)
	end,
	bow = function(wear, colour)
		for _, side in { -1, 1 } do
			wear("Loop", Vector3.new(0.78, 0.74, 0.3), Vector3.new(side * 0.56, 5.9, 0.05), colour, false, CFrame.Angles(0, 0, side * 0.3))
			wear("Hole", Vector3.new(0.3, 0.3, 0.34), Vector3.new(side * 0.62, 5.92, 0.05), Palette.Ink, false, CFrame.Angles(0, 0, side * 0.3))
		end
		wear("Knot", Vector3.new(0.4, 0.44, 0.42), Vector3.new(0, 5.8, 0.05), Palette.White)
	end,
	wizard = function(wear, colour)
		wear("Brim", Vector3.new(2.1, 0.14, 1.9), Vector3.new(0, 5.56, 0), colour)
		wear("Band", Vector3.new(1.24, 0.24, 1.12), Vector3.new(0, 5.74, 0), Palette.Deep)
		wear("Cone", Vector3.new(1.12, 0.42, 1), Vector3.new(0, 6.04, 0), colour)
		wear("Cone", Vector3.new(0.78, 0.46, 0.7), Vector3.new(0.05, 6.44, 0.04), colour, false, CFrame.Angles(0, 0, -0.12))
		wear("Cone", Vector3.new(0.44, 0.5, 0.42), Vector3.new(0.18, 6.86, 0.08), colour, false, CFrame.Angles(0, 0, -0.38))
		wear("Star", Vector3.new(0.34, 0.34, 0.34), Vector3.new(0.38, 7.18, 0.1), Palette.White, true, CFrame.Angles(0, 0, 0.785))
	end,
	-- A thief's: two holes in a black band, tied behind.
	mask = function(wear, colour)
		wear("Mask", Vector3.new(1.62, 0.56, 1.42), Vector3.new(0, 4.86, 0), Palette.Ink)
		wear("Beanie", Vector3.new(1.6, 0.34, 1.4), Vector3.new(0, 5.42, 0), colour)
		wear("Beanie", Vector3.new(1.24, 0.3, 1.08), Vector3.new(0, 5.7, 0), colour)
		for _, side in { -1, 1 } do
			wear("Tie", Vector3.new(0.22, 0.62, 0.1), Vector3.new(side * 0.2, 4.62, 0.76), Palette.Ink, false, CFrame.Angles(0, 0, side * 0.45))
		end
	end,
}
-- (One wide eye, two half shut, or two round ones.)
local EYES: { [string]: string } = { crest = "wide", nightcap = "half" }

local function figure(name: string, colour: Color3, hat: string, small: number): (Model, BasePart, Humanoid)
	local model = Instance.new("Model")
	model.Name = name
	local plate, dark = Palette.Lilac, Palette.Deep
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
	local function body(partName: string, size: Vector3, at: Vector3, c: Color3): Part
		return part(partName, size * small, at * small, c)
	end
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), colour)
	root.Transparency = 1
	local torso = body("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), colour)
	local head = body("Head", Vector3.new(1.5, 1.2, 1.3), Vector3.new(0, 4.75, 0), plate)
	local rightArm = body("Right Arm", Vector3.new(0.9, 2, 0.9), Vector3.new(1.5, 3, 0), plate)
	local leftArm = body("Left Arm", Vector3.new(0.9, 2, 0.9), Vector3.new(-1.5, 3, 0), plate)
	-- (The legs are what a character stands on: a small one keeps full-sized ones, unseen, and wears its
	-- own over them, so it's no nearer the ground than anybody else as far as the rules go.)
	local hip = 2 * small - 1
	local rightLeg = part("Right Leg", Vector3.new(0.95, 2, 0.95), Vector3.new(0.5 * small, hip, 0), plate)
	local leftLeg = part("Left Leg", Vector3.new(0.95, 2, 0.95), Vector3.new(-0.5 * small, hip, 0), plate)
	for _, limb in { rightArm, leftArm, rightLeg, leftLeg } do
		limb.CanCollide = false
	end
	-- What they wear is only for show: it hangs on the part it's nearest.
	local function wear(on: BasePart, partName: string, size: Vector3, at: Vector3, c: Color3, lit: boolean?, turn: CFrame?)
		local p = Kit.block(model, partName, size * small, CFrame.new(at * small) * (turn or CFrame.new()), c, { material = if lit then Enum.Material.Neon else nil, shadow = false })
		p.Anchored = false
		p.Massless = true
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = on, p
		w.C0 = on.CFrame:Inverse() * p.CFrame
		w.Parent = p
	end
	wear(torso, "Chest", Vector3.new(1.3, 0.9, 0.14), Vector3.new(0, 3.3, -0.53), dark)
	wear(torso, "Light", Vector3.new(0.34, 0.34, 0.1), Vector3.new(0.34, 3.4, -0.6), Palette.Yellow, true)
	wear(torso, "Belt", Vector3.new(2.06, 0.34, 1.06), Vector3.new(0, 2.16, 0), dark)
	if hat == "mask" then
		-- (Somewhere to put it.)
		wear(torso, "Sack", Vector3.new(1.5, 1.5, 1), Vector3.new(0, 3, 0.98), Palette.Sand)
		wear(torso, "Sack", Vector3.new(0.7, 0.4, 0.6), Vector3.new(0, 3.9, 0.9), Palette.Wood)
	else
		wear(torso, "Pack", Vector3.new(1.3, 1.3, 0.5), Vector3.new(0, 3.2, 0.72), dark)
	end
	wear(head, "Neck", Vector3.new(0.8, 0.26, 0.8), Vector3.new(0, 4.08, 0), dark)
	wear(head, "Visor", Vector3.new(1.24, 0.62, 0.14), Vector3.new(0, 4.82, -0.64), Palette.Ink)
	wear(head, "Cap", Vector3.new(1.56, 0.2, 1.36), Vector3.new(0, 5.4, 0), colour)
	-- (Heads differ too, not just colours, so you can tell them apart across the arena.)
	HATS[hat](function(partName, size, at, c, lit, turn)
		wear(head, partName, size, at, c, lit, turn)
	end, colour)
	local glass, eyes = Color3.fromRGB(150, 226, 255), EYES[hat]
	if eyes == "wide" then
		wear(head, "Eye", Vector3.new(0.86, 0.24, 0.1), Vector3.new(0, 4.82, -0.7), glass, true)
	end
	for _, side in { -1, 1 } do
		if eyes ~= "wide" then
			wear(head, "Eye", Vector3.new(0.26, if eyes == "half" then 0.13 else 0.32, 0.1), Vector3.new(side * 0.3, if eyes == "half" then 4.76 else 4.82, -0.7), glass, true)
		end
		wear(head, "Ear", Vector3.new(0.18, 0.5, 0.5), Vector3.new(side * 0.82, 4.75, 0), colour)
		wear(if side > 0 then rightArm else leftArm, "Shoulder", Vector3.new(1, 0.5, 1), Vector3.new(side * 1.52, 3.8, 0), colour)
		wear(if side > 0 then rightArm else leftArm, "Hand", Vector3.new(0.96, 0.5, 0.96), Vector3.new(side * 1.5, 2.2, 0), dark)
		local leg = if side > 0 then rightLeg else leftLeg
		if small ~= 1 then
			leg.Transparency = 1
			wear(leg, "Shin", Vector3.new(0.95, 2, 0.95), Vector3.new(side * 0.5, 1, 0), plate)
		end
		wear(leg, "Boot", Vector3.new(1, 0.55, 1.15), Vector3.new(side * 0.5, 0.3, -0.05), dark)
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
	joint("RootJoint", root, torso, CFrame.new(0, 3 * small - 3, 0) * upright, upright)
	joint("Neck", torso, head, CFrame.new(0, small, 0) * upright, CFrame.new(0, -0.75 * small, 0) * upright)
	joint("Right Shoulder", torso, rightArm, CFrame.new(small, 0.5 * small, 0) * right, CFrame.new(-0.5 * small, 0.5 * small, 0) * right)
	joint("Left Shoulder", torso, leftArm, CFrame.new(-small, 0.5 * small, 0) * left, CFrame.new(0.5 * small, 0.5 * small, 0) * left)
	joint("Right Hip", torso, rightLeg, CFrame.new(small, -small, 0) * right, CFrame.new(0.5 * small, 1, 0) * right)
	joint("Left Hip", torso, leftLeg, CFrame.new(-small, -small, 0) * left, CFrame.new(-0.5 * small, 1, 0) * left)
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.DisplayName = name
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- (each screen draws its own)
	humanoid.Parent = model
	-- (A hard knock or a landing never trips them over.)
	pcall(function()
		humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	end)
	model.PrimaryPart = root
	return model, root, humanoid
end

export type Bot = { body: Match.Body, model: Model }

-- `who`: which of the cast it is, if it's one of them.
function Bodies.bot(id: string, name: string, parent: Instance, colour: Color3?, who: Config.Character?): Bot
	local its = if who then (Palette :: any)[who.colour] :: Color3 else nil
	local model, root, humanoid = figure(name, colour or its or Palette.Sky, if who then who.look else "aerial", who and who.small or 1)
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
					if gap.Magnitude > 1 and gap.Unit:Dot(flatLook(root)) < 0.995 then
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
		push = function(direction: Vector3, distance: number, after: number?)
			-- (A little early: it takes a moment to be seen on everyone's screen.)
			if after and after > 0.1 then
				task.delay(after - 0.08, Push.apply, root, direction, distance)
			else
				Push.apply(root, direction, distance)
			end
		end,
		fling = function(from: Vector3, to: Vector3, time: number?)
			local flight = time or FLIGHT
			flyUntil = os.clock() + flight
			Push.fling(root, Room.fling(from, to, flight, Workspace.Gravity), flight)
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
