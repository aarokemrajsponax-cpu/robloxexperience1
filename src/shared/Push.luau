--!strict
-- Knocks a character away the way a real blow does: off at once, fast, and slower and slower until their
-- own legs have hold of the ground again. A good one takes them off their feet. However hard it looks, it
-- carries them just as far as it says.

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local Push = {}
local HOP = 5 -- studs: less than that and their feet stay on the ground

-- How long it takes them to stop.
function Push.time(distance: number): number
	return math.min(0.55, 0.28 + distance * 0.018)
end
-- How fast they're going, `t` seconds in; and how far they've gone by then.
function Push.speed(distance: number, t: number): number
	local long = Push.time(distance)
	return distance / long * 2.5 * (1 - math.clamp(t / long, 0, 1)) ^ 1.5
end
function Push.gone(distance: number, t: number): number
	return distance * (1 - (1 - math.clamp(t / Push.time(distance), 0, 1)) ^ 2.5)
end
-- How fast they leave the ground.
function Push.lift(distance: number): number
	return if distance < HOP then 0 else math.min(30, 5 + distance * 1.7)
end

-- Holds a character's speed over the ground. (Gravity does the rest.)
local function hold(root: BasePart, x: number, z: number): (Attachment, LinearVelocity)
	local old = root:FindFirstChild("PushForce")
	if old then
		old:Destroy()
	end
	local holder = Instance.new("Attachment")
	holder.Name = "PushForce"
	holder.Parent = root
	local force = Instance.new("LinearVelocity")
	force.Attachment0 = holder
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	force.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	force.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	force.PlaneVelocity = Vector2.new(x, z)
	force.MaxForce = 60000
	force.Parent = holder
	return holder, force
end

function Push.apply(root: BasePart, direction: Vector3, distance: number)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if flat.Magnitude < 0.01 or distance <= 0 then
		return
	end
	flat = flat.Unit
	local long, fast = Push.time(distance), Push.speed(distance, 0)
	local holder, force = hold(root, flat.X * fast, flat.Z * fast)
	Debris:AddItem(holder, long)
	local model = root.Parent
	local humanoid = if model then model:FindFirstChildOfClass("Humanoid") else nil
	local lift = Push.lift(distance)
	if lift > 0 then
		local now = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(flat.X * fast, math.max(now.Y, lift), flat.Z * fast)
		if humanoid then
			-- (Standing, their legs would hold them down.)
			pcall(function()
				humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			end)
		end
	end
	local start = os.clock()
	local each: RBXScriptConnection
	each = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		if t >= long or holder.Parent ~= root then
			each:Disconnect()
			if holder.Parent == root then
				holder:Destroy()
			end
			return
		end
		local v = flat * Push.speed(distance, t)
		-- (Their legs get a say again, little by little.)
		if humanoid then
			v += humanoid.MoveDirection * humanoid.WalkSpeed * (t / long) ^ 1.5
		end
		force.PlaneVelocity = Vector2.new(v.X, v.Z)
	end)
end

-- Throws a character through the air. (The game's legs slow a jump down to walking pace, so its speed
-- over the ground is held for as long as it flies; gravity does the rest.)
function Push.fling(root: BasePart, velocity: Vector3, time: number)
	root.AssemblyLinearVelocity = velocity
	Debris:AddItem(hold(root, velocity.X, velocity.Z), time)
end

return Push
