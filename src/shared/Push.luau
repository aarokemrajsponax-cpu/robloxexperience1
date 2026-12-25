--!strict
-- Moves a character a set distance in a set direction, quickly and whatever their legs are doing.
-- It lasts a fifth of a second and never takes away their controls.

local Debris = game:GetService("Debris")

local Push = {}
local TIME = 0.2

function Push.apply(root: BasePart, direction: Vector3, distance: number)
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
	force.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	force.VectorVelocity = Vector3.new(direction.X, 0, direction.Z) * (distance / TIME)
	force.MaxForce = 60000
	force.Parent = holder
	Debris:AddItem(holder, TIME)
end

-- Throws a character through the air. (The game's legs slow a jump down to walking pace, so its speed
-- over the ground is held for as long as it flies; gravity does the rest.)
function Push.fling(root: BasePart, velocity: Vector3, time: number)
	local old = root:FindFirstChild("PushForce")
	if old then
		old:Destroy()
	end
	root.AssemblyLinearVelocity = velocity
	local holder = Instance.new("Attachment")
	holder.Name = "PushForce"
	holder.Parent = root
	local force = Instance.new("LinearVelocity")
	force.Attachment0 = holder
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	force.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	force.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	force.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	force.MaxForce = 60000
	force.Parent = holder
	Debris:AddItem(holder, time)
end

return Push
