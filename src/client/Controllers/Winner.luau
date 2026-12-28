--!strict
-- The moment a round is won. The view swings round to the front of whoever kept the finest cocoon (or of
-- this player, if they kept one), closes in on them for a breath with it over their head, and is given
-- back as the results come up. It never tips, and never goes through a wall: the ways round to them that
-- can't be seen from are left out.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Room = require(ReplicatedStorage.Shared.Room)
local Blink = require(script.Parent.Parent.UI.Blink)

local Winner = {}

Winner.TIME = 1.8 -- seconds, in all
local ROUND = 0.5 -- of that, getting there
local FAR, NEAR = 15, 12.5 -- studs from them, to begin with and at the end
local HIGH, LOOK = 1.2, 2.6 -- over their middle: the camera, and where it looks
local UNDER = 6.8 -- where it looks if there are words across the screen: they're all below them, then
local LEAP = 46 -- further off than this it's there at once, behind a blink

type Shot = { at: number, root: BasePart, from: number, turn: number, far: number, high: number, look: Vector3, up: number, cut: boolean }
local shot: Shot? = nil

local function level(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function bearing(v: Vector3): number
	return math.atan2(v.Z, v.X)
end
local function ease(x: number): number
	local t = math.clamp(x, 0, 1)
	return 1 - (1 - t) ^ 3
end

-- Whether there's nothing between them and a camera standing that way round.
local function open(at: Vector3, a: number): boolean
	for far = 2, FAR + 1 do
		local x, z = at.X + math.cos(a) * far, at.Z + math.sin(a) * far
		local ground = Room.ground(x, z)
		if ground > at.Y + LOOK + (HIGH - LOOK) * far / FAR - 1 or math.max(math.abs(x), math.abs(z)) > Room.SIZE / 2 - 2 then
			return false
		end
	end
	return true
end

-- Which side of them to stand: the front if there's room, or as near to it as there is.
local function side(root: BasePart): number?
	local at = root.CFrame.Position
	local front = bearing(root.CFrame.LookVector)
	for _, off in { 0.25, -0.25, 0.7, -0.7, 1.2, -1.2, 1.8, -1.8, 2.5, -2.5, math.pi } do
		local a = front + off
		if open(at, a) then
			return a
		end
	end
	return nil
end

-- `under`: a call is being read, in the top half of the screen.
function Winner.begin(root: BasePart, now: number, camera: Camera, under: boolean)
	local a = side(root)
	if not a or camera.CameraType == Enum.CameraType.Scriptable then
		return
	end
	local gap = camera.CFrame.Position - root.CFrame.Position
	local from = bearing(gap)
	-- (Round the short way.)
	local turn = (a - from + math.pi) % (math.pi * 2) - math.pi
	local cut = level(gap).Magnitude > LEAP
	if cut then
		Blink.go(0.3)
	end
	shot = { at = now, root = root, from = from, turn = turn, far = level(gap).Magnitude, high = gap.Y, look = camera.CFrame.LookVector, up = if under then UNDER else LOOK, cut = cut }
end

-- Gives the camera back, behind this player and looking the way they were.
function Winner.stop(camera: Camera?)
	local s = shot
	shot = nil
	if not s or not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Custom
	local character = (Players.LocalPlayer :: Player).Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root and root:IsA("BasePart") then
		local head = root.CFrame.Position + Vector3.new(0, 1.5, 0)
		camera.CFrame = CFrame.lookAt(head - s.look * 13, head)
	end
end

function Winner.step(now: number, camera: Camera?)
	local s = shot
	if not s or not camera then
		return
	elseif now - s.at >= Winner.TIME or not s.root.Parent then
		Winner.stop(camera)
		return
	end
	local t = now - s.at
	local x = if s.cut then 1 else ease(t / ROUND)
	local a = s.from + s.turn * x
	local far = s.far + (FAR + (NEAR - FAR) * (t / Winner.TIME) - s.far) * x
	local high = s.high + (HIGH - s.high) * x
	local at = s.root.CFrame.Position
	camera.CameraType = Enum.CameraType.Scriptable
	local eye = at + Vector3.new(math.cos(a) * far, high, math.sin(a) * far)
	-- (On its way round, and as they move about: over whatever's in the way, never in it.)
	local under = Room.ground(eye.X, eye.Z)
	camera.CFrame = CFrame.lookAt(Vector3.new(eye.X, math.max(eye.Y, under + 1.8), eye.Z), at + Vector3.new(0, s.up * x, 0))
end

return Winner
