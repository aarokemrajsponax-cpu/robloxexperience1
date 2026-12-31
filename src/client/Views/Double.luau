--!strict
-- A still copy of somebody, for a picture they're in while they're really somewhere else: their clothes and
-- all, with nobody inside. It stands where it's put, and shields its eyes, or holds something up.

local Poses = require(script.Parent.Parent.Controllers.Poses)

local Double = {}

local A = CFrame.Angles

-- (`tall`: how far its middle is off the ground. `rest`: how each joint was.)
export type Double = { model: Model, root: BasePart, tall: number, rest: { [string]: CFrame } }

function Double.make(character: Model?, parent: Instance): Double?
	local real = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not real or not real:IsA("BasePart") then
		return nil
	end
	local could = character.Archivable
	character.Archivable = true
	local model = character:Clone()
	character.Archivable = could
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not model or not root or not root:IsA("BasePart") then
		return nil
	end
	model.Name = "Double"
	for name in model:GetAttributes() do
		model:SetAttribute(name, nil)
	end
	-- (Backwards: what's inside something before the thing itself.)
	local all = model:GetDescendants()
	local tall = 3
	for k = #all, 1, -1 do
		local d = all[k]
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("Animator") or d:IsA("ForceField") or d:IsA("Highlight") then
			d:Destroy()
		elseif d:IsA("Humanoid") then
			-- (It's there for their clothes.)
			tall = if model:FindFirstChild("Torso") then 3 else d.HipHeight + root.Size.Y / 2
			d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			d.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			d.BreakJointsOnDeath, d.RequiresNeck = false, false
			d.EvaluateStateMachine = false
		elseif d:IsA("Motor6D") then
			d.Transform = CFrame.identity
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanTouch, d.CanQuery = false, false, false
			d.LocalTransparencyModifier = 0
			-- (What only floats round them, an aura's gems say, stays behind.)
			if d.Anchored and d ~= root then
				d:Destroy()
			else
				d.Anchored = d == root
			end
		end
	end
	root.Anchored = true
	model.Parent = parent
	return { model = model, root = root, tall = if tall > 1 then tall else 3, rest = {} }
end

-- (Where the joint is, not its animation: nothing's animating it.)
local function turn(d: Double, name: string, by: CFrame)
	local rig = Poses.watch(d.model)
	local j = rig and rig.joints[name]
	if j and j.joint:IsA("Motor6D") then
		local rest = d.rest[name] or j.joint.C0
		d.rest[name] = rest
		j.joint.C0 = rest * j.frame:Inverse() * by * j.frame
	end
end

-- `feet`: where it stands, and which way it faces. `shield`: an arm up against the light, 0 to 1. `hold`: both of
-- them up with something in them. `back`: how far it's bent back by the wind.
function Double.pose(d: Double, feet: CFrame, now: number, shield: number, hold: number, back: number)
	d.root.CFrame = feet * CFrame.new(0, d.tall, 0) * A(back * 0.34, 0, 0)
	local breath = math.sin(now * 2.2) * 0.03
	local up = math.max(hold, 0)
	turn(d, "right", A(0, 0.22 * up - 0.5 * shield, 0) * A(3 * up + (2.1 * shield + breath) * (1 - up), 0, 0))
	turn(d, "left", A(0, -0.22 * up, 0) * A(3 * up + (0.5 * shield - breath - back * 0.6) * (1 - up), 0, 0))
	turn(d, "rightHip", A(-back * 0.7, 0, 0))
	turn(d, "leftHip", A(back * 0.35, 0, 0))
	turn(d, "neck", A(0.12 + shield * 0.12 - back * 0.3 + up * 0.18, 0, 0))
end

function Double.drop(d: Double?)
	if d then
		d.model:Destroy()
	end
end

return Double
