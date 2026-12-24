--!strict
-- Moves arms and legs: both arms up while holding something, a swing for a hit, a push for a shove,
-- and a walk for the computer players (players bring their own). It works on every kind of
-- character by turning the shoulders after their own animations have played.

local Poses = {}

type Joint = Motor6D
type Rig = {
	model: Model,
	classic: boolean, -- six parts (their shoulders turn about another axis)
	computer: boolean,
	rightShoulder: Joint?,
	leftShoulder: Joint?,
	rightHip: Joint?,
	leftHip: Joint?,
	raise: number, -- 0 arms down, 1 up
	step: number,
}

local rigs: { [Model]: Rig } = {}
local swings: { [string]: { at: number, kind: string } } = {}

-- (A character's joints: Motor6Ds, or the newer AnimationConstraints. Both turn by .Transform.)
local function find(model: Model, name: string): Joint?
	local d = model:FindFirstChild(name, true)
	return if d and (d:IsA("Motor6D") or d.ClassName == "AnimationConstraint") then d :: any else nil
end

function Poses.watch(model: Model): Rig?
	local known = rigs[model]
	if known and known.rightShoulder and known.rightShoulder.Parent then
		return known
	end
	local classic = model:FindFirstChild("Torso") ~= nil
	local rig: Rig = {
		model = model,
		classic = classic,
		computer = model:GetAttribute("Computer") == true,
		rightShoulder = find(model, if classic then "Right Shoulder" else "RightShoulder"),
		leftShoulder = find(model, if classic then "Left Shoulder" else "LeftShoulder"),
		rightHip = find(model, if classic then "Right Hip" else "RightHip"),
		leftHip = find(model, if classic then "Left Hip" else "LeftHip"),
		raise = 0,
		step = 0,
	}
	if not rig.rightShoulder then
		return nil
	end
	rigs[model] = rig
	return rig
end

-- Forward and up is a positive angle for both arms, whatever the rig.
local function turn(rig: Rig, joint: Joint?, right: boolean, angle: number, over: boolean)
	if not joint then
		return
	end
	local cf = if rig.classic then CFrame.Angles(0, 0, if right then angle else -angle) else CFrame.Angles(angle, 0, 0)
	joint.Transform = if over then cf else joint.Transform * cf
end

function Poses.swing(fighter: string, kind: string)
	swings[fighter] = { at = os.clock(), kind = kind }
end

function Poses.step(model: Model, dt: number)
	local rig = Poses.watch(model)
	if not rig then
		return
	end
	local fighter = model:GetAttribute("Fighter")
	local holding = model:GetAttribute("Holding") ~= nil
	rig.raise = math.clamp(rig.raise + (if holding then dt else -dt) * 8, 0, 1)
	local swing = if type(fighter) == "string" then swings[fighter] else nil
	local t = if swing then (os.clock() - swing.at) / 0.28 else 1
	local walk = 0
	if rig.computer then
		local root = model:FindFirstChild("HumanoidRootPart")
		local v = if root and root:IsA("BasePart") then root.AssemblyLinearVelocity else Vector3.zero
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		rig.step += dt * speed * 0.62
		walk = math.sin(rig.step) * math.clamp(speed / 12, 0, 1) * 0.85
		turn(rig, rig.rightHip, true, -walk, true)
		turn(rig, rig.leftHip, false, walk, true)
	end
	if rig.raise > 0 then
		local up = 2.85 * rig.raise
		if swing and swing.kind == "shove" and t < 1 then
			up -= math.sin(t * math.pi) * 1.3
		end
		turn(rig, rig.rightShoulder, true, up, true)
		turn(rig, rig.leftShoulder, false, up, true)
	elseif t < 1 then
		-- (Back a little, then through.)
		local a = if t < 0.3 then -t / 0.3 * 0.7 else -0.7 + (t - 0.3) / 0.7 * 2.9
		turn(rig, rig.rightShoulder, true, a, true)
		if rig.computer then
			turn(rig, rig.leftShoulder, false, -walk, true)
		end
	elseif rig.computer then
		turn(rig, rig.rightShoulder, true, walk, true)
		turn(rig, rig.leftShoulder, false, -walk, true)
	end
end

function Poses.tidy()
	for model in rigs do
		if not model.Parent then
			rigs[model] = nil
		end
	end
end

return Poses
