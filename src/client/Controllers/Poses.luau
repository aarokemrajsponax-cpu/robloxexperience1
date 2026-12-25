--!strict
-- Moves arms and legs: a swing of its own for every weapon, both arms up while carrying, a push for a
-- shove, and a walk for the computer players (players bring their own). It works on every kind of
-- character by turning the shoulders after their own animations have played.

local WeaponView = require(script.Parent.Parent.Views.WeaponView)

local Poses = {}

type Joint = Motor6D
type Rig = {
	model: Model,
	computer: boolean,
	joints: { [string]: { joint: Joint, frame: CFrame }? },
	raise: number, -- 0 arms down, 1 up
	step: number,
	hold: number, -- 0 empty-handed, 1 weapon up
}

-- A swing, moment by moment. pitch: the arm forward and up; yaw: across the body (minus is out to
-- the right); tip: the wrist turning the weapon over; lean: the body turning with it; reach: the
-- spring glove's spring; left: the other hand helping.
export type Key = { t: number, pitch: number, yaw: number, tip: number, lean: number, reach: number?, left: number? }
export type Swing = { time: number, keys: { Key } } -- (when it lands is in Config.Weapons)

local REST: Key = { t = 0, pitch = 0.95, yaw = -0.15, tip = 0.15, lean = 0 }

Poses.SWINGS = {
	-- A proper baseball swing: round from the shoulder.
	Bat = {
		time = 0.34,
		keys = {
			{ t = 0.24, pitch = 1.75, yaw = -1.35, tip = 0.2, lean = -0.5 },
			{ t = 0.55, pitch = 1.45, yaw = 0.35, tip = 1.35, lean = 0.45 },
			{ t = 0.75, pitch = 1.35, yaw = 0.95, tip = 1.1, lean = 0.55 },
		},
	},
	-- Little taps, one after another.
	Squeaker = {
		time = 0.22,
		keys = {
			{ t = 0.28, pitch = 2.5, yaw = -0.1, tip = -0.1, lean = -0.1 },
			{ t = 0.6, pitch = 1.15, yaw = 0.05, tip = 1.1, lean = 0.15 },
		},
	},
	-- The whole arm, the whole body.
	Slap = {
		time = 0.46,
		keys = {
			{ t = 0.28, pitch = 1.55, yaw = -1.75, tip = 1.1, lean = -0.85 },
			{ t = 0.55, pitch = 1.5, yaw = 0.7, tip = 1.45, lean = 0.75 },
			{ t = 0.78, pitch = 1.4, yaw = 1.5, tip = 1.35, lean = 1.05 },
		},
	},
	-- The arm stays put. The glove doesn't.
	Glove = {
		time = 0.42,
		keys = {
			{ t = 0.12, pitch = 1.45, yaw = -0.1, tip = 1.5, lean = -0.25, reach = -0.5 },
			{ t = 0.32, pitch = 1.57, yaw = 0, tip = 1.55, lean = 0.2, reach = 11 },
			{ t = 0.5, pitch = 1.57, yaw = 0, tip = 1.55, lean = 0.2, reach = 9 },
			{ t = 0.86, pitch = 1.4, yaw = 0, tip = 1.4, lean = 0, reach = 0.3 },
		},
	},
	-- Both hands, right over the top.
	Pan = {
		time = 0.52,
		keys = {
			{ t = 0.3, pitch = 3.1, yaw = 0.1, tip = -0.7, lean = 0, left = 3 },
			{ t = 0.5, pitch = 1.05, yaw = 0.2, tip = 1.25, lean = 0, left = 1.1 },
			{ t = 0.68, pitch = 0.9, yaw = 0.2, tip = 1.3, lean = 0, left = 0.95 },
		},
	},
	-- One long cut across, and through.
	Moon = {
		time = 0.32,
		keys = {
			{ t = 0.2, pitch = 1.9, yaw = -1.5, tip = 0.5, lean = -0.55 },
			{ t = 0.5, pitch = 1.45, yaw = 0.45, tip = 1.45, lean = 0.5 },
			{ t = 0.75, pitch = 1.1, yaw = 1.25, tip = 1.3, lean = 0.7 },
		},
	},
	-- Up behind the head with both hands, then down like weather.
	Storm = {
		time = 0.5,
		keys = {
			{ t = 0.28, pitch = 3.2, yaw = -0.2, tip = -0.8, lean = -0.35, left = 3.1 },
			{ t = 0.5, pitch = 1.1, yaw = 0.3, tip = 1.3, lean = 0.3, left = 1.15 },
			{ t = 0.7, pitch = 0.8, yaw = 0.35, tip = 1.35, lean = 0.4, left = 0.9 },
		},
	},
} :: { [string]: Swing }

-- What an ability looks like on whoever used it.
Poses.CASTS = {
	Repel = { time = 0.5, pitch = 1.5, yaw = 1.35, lean = -0.2 },
	Dash = { time = 0.35, pitch = -0.9, yaw = 0.2, lean = -0.5 },
	Magnet = { time = 0.6, pitch = 1.55, yaw = -0.1, lean = 0.15 },
	Wind = { time = 0.6, pitch = 2.4, yaw = 0.6, lean = 0.15 },
	Shield = { time = 0.5, pitch = 1.3, yaw = -0.75, lean = 0 },
	Decoy = { time = 0.4, pitch = 0.6, yaw = 0.9, lean = 0 },
	Grip = { time = 0.5, pitch = 2.2, yaw = -0.5, lean = -0.1 },
	Helper = { time = 0.6, pitch = 2.9, yaw = 0.25, lean = 0.1 },
	Guard = { time = 0.6, pitch = 2.9, yaw = 0.25, lean = 0.1 },
	Freeze = { time = 0.6, pitch = 1.55, yaw = 1.2, lean = -0.15 },
	Glitch = { time = 0.5, pitch = 1.6, yaw = 0.35, lean = 0.2 },
} :: { [string]: { time: number, pitch: number, yaw: number, lean: number } }

local rigs: { [Model]: Rig } = {}
local swings: { [string]: { at: number, kind: string } } = {}

-- (A character's joints: Motor6Ds, or the newer AnimationConstraints. Both turn by .Transform.)
local function find(model: Model, name: string): { joint: Joint, frame: CFrame }?
	local d = model:FindFirstChild(name, true)
	if d and d:IsA("Motor6D") then
		return { joint = d, frame = d.C0.Rotation }
	elseif d and d.ClassName == "AnimationConstraint" then
		local a = (d :: any).Attachment0
		return { joint = d :: any, frame = if a then a.CFrame.Rotation else CFrame.new() }
	end
	return nil
end

function Poses.watch(model: Model): Rig?
	local known = rigs[model]
	local shoulder = known and known.joints.right
	if known and shoulder and shoulder.joint.Parent then
		return known
	end
	local classic = model:FindFirstChild("Torso") ~= nil
	local rig: Rig = {
		model = model,
		computer = model:GetAttribute("Computer") == true,
		joints = {
			right = find(model, if classic then "Right Shoulder" else "RightShoulder"),
			left = find(model, if classic then "Left Shoulder" else "LeftShoulder"),
			rightHip = find(model, if classic then "Right Hip" else "RightHip"),
			leftHip = find(model, if classic then "Left Hip" else "LeftHip"),
			waist = find(model, if classic then "RootJoint" else "Waist"),
			root = find(model, if classic then "RootJoint" else "Root"),
		},
		raise = 0,
		step = 0,
		hold = 0,
	}
	if not rig.joints.right then
		return nil
	end
	rigs[model] = rig
	return rig
end

-- Turns a joint by `by`, said in the body's own directions (right, up, back), whichever way the
-- joint itself happens to face. `over`: instead of what the character was doing, or on top of it.
local function turn(rig: Rig, name: string, by: CFrame, over: boolean, much: number?)
	local j = rig.joints[name]
	if not j then
		return
	end
	local cf = j.frame:Inverse() * by * j.frame
	if not over then
		cf = j.joint.Transform * cf
	end
	j.joint.Transform = if much and much < 1 then j.joint.Transform:Lerp(cf, much) else cf
end

local function aim(pitch: number, yaw: number): CFrame
	return CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
end

function Poses.swing(fighter: string, kind: string)
	swings[fighter] = { at = os.clock(), kind = kind }
end

local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Where a swing is, `t` of the way through it (0 to 1).
function Poses.keyAt(swing: Swing, t: number): Key
	local from, to: Key = REST, REST
	local start, finish = 0, 1
	for _, k in swing.keys do
		if k.t <= t then
			from, start = k, k.t
		else
			to, finish = k, k.t
			break
		end
	end
	local x = math.clamp((t - start) / math.max(1e-3, finish - start), 0, 1)
	x = x * x * (3 - 2 * x)
	return {
		t = t,
		pitch = mix(from.pitch, to.pitch, x),
		yaw = mix(from.yaw, to.yaw, x),
		tip = mix(from.tip, to.tip, x),
		lean = mix(from.lean, to.lean, x),
		reach = mix(from.reach or 0, to.reach or 0, x),
		left = if from.left or to.left then mix(from.left or 0.5, to.left or 0.5, x) else nil,
	}
end

function Poses.step(model: Model, dt: number)
	local rig = Poses.watch(model)
	if not rig then
		return
	end
	local fighter = model:GetAttribute("Fighter")
	local holding = model:GetAttribute("Holding") ~= nil
	local out = model:GetAttribute("Out") == true
	local held = WeaponView.watch(model)
	rig.raise = math.clamp(rig.raise + (if holding then dt else -dt) * 8, 0, 1)
	rig.hold = math.clamp(rig.hold + (if held then dt else -dt) * 6, 0, 1)
	local swing = if type(fighter) == "string" then swings[fighter] else nil
	local now = os.clock()
	local walk = 0
	if rig.computer then
		local root = model:FindFirstChild("HumanoidRootPart")
		local v = if root and root:IsA("BasePart") then root.AssemblyLinearVelocity else Vector3.zero
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		rig.step += dt * speed * 0.62
		walk = math.sin(rig.step) * math.clamp(speed / 12, 0, 1) * 0.85
		turn(rig, "rightHip", aim(-walk, 0), true)
		turn(rig, "leftHip", aim(walk, 0), true)
		turn(rig, "waist", CFrame.new(), true)
		turn(rig, "right", aim(walk, 0), true)
		turn(rig, "left", aim(-walk, 0), true)
	end
	if out then
		-- (In Vespera's Domain they stay where they fell, until somebody gets them up.)
		if model:GetAttribute("Lives") ~= nil then
			turn(rig, "root", CFrame.new(0, -2.2, 0) * CFrame.Angles(math.rad(86), 0, 0), true)
			turn(rig, "right", aim(0.35 + math.sin(now * 2.2) * 0.06, -0.5), true)
			turn(rig, "left", aim(0.2, 0.6), true)
		end
		return
	end
	if rig.raise > 0 then
		local up = 2.85
		local t = if swing and swing.kind ~= "hit" then (now - swing.at) / 0.3 else 1
		if t < 1 then
			up -= math.sin(t * math.pi) * 1.4
			turn(rig, "waist", CFrame.Angles(-math.sin(t * math.pi) * 0.3, 0, 0), rig.computer)
		end
		turn(rig, "right", aim(up, 0.12), true, rig.raise)
		turn(rig, "left", aim(up, -0.12), true, rig.raise)
		return
	end
	if held then
		local how = Poses.SWINGS[held.kind] or Poses.SWINGS.Bat
		local t = if swing and swing.kind == "hit" then (now - swing.at) / how.time else 1
		if t < 1 then
			local key = Poses.keyAt(how, t)
			turn(rig, "right", aim(key.pitch, key.yaw), true)
			turn(rig, "waist", CFrame.Angles(0, key.lean, 0), rig.computer)
			if key.left then
				turn(rig, "left", aim(key.left, -0.35), true)
			end
			WeaponView.pose(model, held, key.tip, key.reach or 0)
		else
			turn(rig, "right", aim(REST.pitch + walk * 0.12, REST.yaw), true, rig.hold)
			WeaponView.pose(model, held, REST.tip, 0)
		end
	end
	-- An ability: arms flung wide, thrown forward, or up over the head, and back again.
	local cast = if swing then Poses.CASTS[swing.kind] else nil
	local t = if cast and swing then (now - swing.at) / cast.time else 1
	if cast and t < 1 then
		local much = math.sin(math.min(1, t * 1.25 + 0.2) * math.pi) ^ 0.6
		turn(rig, "right", aim(cast.pitch, -cast.yaw), true, much)
		turn(rig, "left", aim(cast.pitch, cast.yaw), true, much)
		turn(rig, "waist", CFrame.Angles(cast.lean * much, 0, 0), rig.computer)
	end
end

-- The copy a decoy leaves: running, on the spot it's moved along.
function Poses.stride(model: Model, now: number)
	local rig = Poses.watch(model)
	if not rig then
		return
	end
	local walk = math.sin(now * 10) * 0.85
	turn(rig, "rightHip", aim(-walk, 0), true)
	turn(rig, "leftHip", aim(walk, 0), true)
	if model:GetAttribute("Holding") ~= nil then
		turn(rig, "right", aim(2.85, 0.12), true)
		turn(rig, "left", aim(2.85, -0.12), true)
	else
		turn(rig, "right", aim(walk, 0), true)
		turn(rig, "left", aim(-walk, 0), true)
	end
end

-- A workout, on the machine each kind is done on.
function Poses.train(model: Model, kind: string, now: number)
	local rig = Poses.watch(model)
	if not rig then
		return
	end
	if kind == "speed" then
		local s = math.sin(now * 15)
		turn(rig, "rightHip", aim(s * 1.05, 0), true)
		turn(rig, "leftHip", aim(-s * 1.05, 0), true)
		turn(rig, "right", aim(0.35 - s * 1.0, -0.1), true)
		turn(rig, "left", aim(0.35 + s * 1.0, 0.1), true)
		turn(rig, "root", CFrame.new(0, math.abs(s) * 0.22, 0) * CFrame.Angles(-0.14, 0, 0), true)
	elseif kind == "strength" then
		local up = 0.5 - 0.5 * math.cos(now * 4.2)
		turn(rig, "root", CFrame.new(0, 0.9 + up * 1.5, 0), true)
		turn(rig, "right", aim(3.05 - up * 0.55, 0.15 + up * 0.2), true)
		turn(rig, "left", aim(3.05 - up * 0.55, -0.15 - up * 0.2), true)
		turn(rig, "rightHip", aim(-0.3 * up, 0), true)
		turn(rig, "leftHip", aim(0.4 * up, 0), true)
	elseif kind == "power" then
		local r, l = math.max(0, math.sin(now * 9)) ^ 2, math.max(0, -math.sin(now * 9)) ^ 2
		turn(rig, "right", aim(0.9 + r * 0.72, 0.35 - r * 0.3), true)
		turn(rig, "left", aim(0.9 + l * 0.72, -0.35 + l * 0.3), true)
		turn(rig, "waist", CFrame.Angles(0, (r - l) * 0.4, 0), true)
	else
		local squeeze = 0.5 - 0.5 * math.cos(now * 6)
		turn(rig, "right", aim(1.35, 0.55 * squeeze - 0.05), true)
		turn(rig, "left", aim(1.35, -0.55 * squeeze + 0.05), true)
		turn(rig, "root", CFrame.new(0, -0.12 * squeeze, 0), true)
	end
end

function Poses.tidy()
	for model in rigs do
		if not model.Parent then
			rigs[model] = nil
		end
	end
	WeaponView.tidy()
end

return Poses
