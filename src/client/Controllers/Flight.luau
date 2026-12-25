--!strict
-- The owner's flying. Only the server turns it on (the player attribute "Fly"), and only on the
-- island; a screen that turns it on for itself is caught by the server's own movement check. Move with
-- the stick or the keys, the way you're looking; Space or the jump button to rise, Q to sink.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Flight = {}
local SPEED = 70

type On = { at: Attachment, push: LinearVelocity, turn: AlignOrientation, humanoid: Humanoid, root: BasePart }
local on: On? = nil

local function stop()
	local f = on
	on = nil
	if f then
		f.push:Destroy()
		f.turn:Destroy()
		f.at:Destroy()
		f.humanoid.PlatformStand = false
	end
end

local function start(humanoid: Humanoid, root: BasePart)
	local at = Instance.new("Attachment")
	at.Name = "Flight"
	at.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = at
	push.MaxForce = math.huge
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VectorVelocity = Vector3.zero
	push.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = at
	turn.MaxTorque = math.huge
	turn.Responsiveness = 40
	turn.CFrame = root.CFrame.Rotation
	turn.Parent = root
	humanoid.PlatformStand = true
	on = { at = at, push = push, turn = turn, humanoid = humanoid, root = root }
end

-- Every frame.
function Flight.step()
	local player = Players.LocalPlayer
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local want = player:GetAttribute("Fly") == true and player:GetAttribute("Place") == "home"
	local f = on
	if f and (not want or f.root ~= root) then
		stop()
		f = nil
	end
	if not want or not humanoid or not root or not root:IsA("BasePart") then
		return
	elseif not f then
		start(humanoid, root)
		return
	end
	local camera = Workspace.CurrentCamera
	local look, right = camera.CFrame.LookVector, camera.CFrame.RightVector
	-- (The humanoid's own direction is flat: turned back into forward and sideways, then the way the
	-- camera points.)
	local ahead = Vector3.new(look.X, 0, look.Z)
	ahead = if ahead.Magnitude > 0.01 then ahead.Unit else Vector3.new(0, 0, -1)
	local d = humanoid.MoveDirection
	local go = look * d:Dot(ahead) + right * d:Dot(right)
	if humanoid.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
		go += Vector3.yAxis
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.Q) then
		go -= Vector3.yAxis
	end
	f.push.VectorVelocity = if go.Magnitude > 0.05 then go.Unit * math.min(1, go.Magnitude) * SPEED else Vector3.zero
	f.turn.CFrame = CFrame.lookAt(Vector3.zero, ahead)
end

return Flight
