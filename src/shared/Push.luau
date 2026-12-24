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

return Push
