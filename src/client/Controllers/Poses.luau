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
	outAt: number?, -- when they were knocked out...
	fellAt: number?, -- ...and when they went over
	tilt: Vector3, -- how far over the whole of them is: which way round, times how much
	sway: Vector3, -- ...and how fast that's changing
	felt: number, -- the last blow to have moved them
	laid: { [string]: { under: CFrame, left: CFrame, beat: number } }, -- joints turned on top of what the character was doing
	beat: number,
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
	-- Up behind the ear, and round with both hands.
	Pillow = {
		time = 0.38,
		keys = {
			{ t = 0.26, pitch = 2.5, yaw = -0.9, tip = -0.2, lean = -0.55, left = 2.4 },
			{ t = 0.54, pitch = 1.4, yaw = 0.4, tip = 1.35, lean = 0.45, left = 1.3 },
			{ t = 0.76, pitch = 1.1, yaw = 0.9, tip = 1.25, lean = 0.65, left = 1 },
		},
	},
	-- Over the shoulder, and round: the bag gets there a moment after the arm does.
	Loot = {
		time = 0.4,
		keys = {
			{ t = 0.2, pitch = 2.7, yaw = -0.7, tip = -0.9, lean = -0.5, left = 1.6 },
			{ t = 0.43, pitch = 1.45, yaw = 0.25, tip = 1.2, lean = 0.4, left = 1.2 },
			{ t = 0.76, pitch = 1.1, yaw = 0.7, tip = 1.6, lean = 0.6, left = 0.9 },
		},
	},
	-- By the tail, backhand, with a flick at the end of it.
	Trout = {
		time = 0.36,
		keys = {
			{ t = 0.24, pitch = 1.8, yaw = 1.0, tip = 0.3, lean = 0.5 },
			{ t = 0.52, pitch = 1.5, yaw = -0.35, tip = 1.5, lean = -0.45 },
			{ t = 0.74, pitch = 1.35, yaw = -0.8, tip = 1.7, lean = -0.6 },
		},
	},
	Lolly = {
		time = 0.4,
		keys = {
			{ t = 0.26, pitch = 2.8, yaw = -0.5, tip = -0.4, lean = -0.35 },
			{ t = 0.52, pitch = 1.3, yaw = 0.2, tip = 1.3, lean = 0.3 },
			{ t = 0.74, pitch = 1, yaw = 0.4, tip = 1.3, lean = 0.4 },
		},
	},
	-- Dragged right round from behind. It takes the whole body to stop it.
	Anchor = {
		time = 0.6,
		keys = {
			{ t = 0.2, pitch = 1.2, yaw = -1.8, tip = 1.2, lean = -1, left = 1.1 },
			{ t = 0.42, pitch = 1.5, yaw = 0.1, tip = 1.45, lean = 0.6, left = 1.4 },
			{ t = 0.68, pitch = 1.3, yaw = 1.4, tip = 1.35, lean = 1.1, left = 1.2 },
		},
	},
	-- A flick of the wrist.
	Wand = {
		time = 0.3,
		keys = {
			{ t = 0.24, pitch = 2.2, yaw = 0.35, tip = -0.3, lean = -0.15 },
			{ t = 0.5, pitch = 1.55, yaw = -0.05, tip = 1.45, lean = 0.2 },
			{ t = 0.78, pitch = 1.5, yaw = -0.1, tip = 1.4, lean = 0.15 },
		},
	},
	Scepter = {
		time = 0.42,
		keys = {
			{ t = 0.26, pitch = 1.7, yaw = -1.5, tip = 0.6, lean = -0.6 },
			{ t = 0.54, pitch = 1.5, yaw = 0.5, tip = 1.4, lean = 0.55 },
			{ t = 0.76, pitch = 1.35, yaw = 1.15, tip = 1.25, lean = 0.75 },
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
	Hop = { time = 0.45, pitch = 2.9, yaw = 0.7, lean = 0.2 },
	Hook = { time = 0.4, pitch = 1.6, yaw = -0.25, lean = 0.25 },
	Trap = { time = 0.45, pitch = 0.5, yaw = 0.3, lean = -0.6 },
	Swap = { time = 0.45, pitch = 1.5, yaw = -0.7, lean = 0 },
	Comet = { time = 0.7, pitch = 3, yaw = 0.35, lean = 0.2 },
	-- (Not an ability: both hands out for a cocoon.)
	Reach = { time = 0.75, pitch = 1.3, yaw = -0.2, lean = -0.22 },
} :: { [string]: { time: number, pitch: number, yaw: number, lean: number } }

local rigs: { [Model]: Rig } = {}
local swings: { [string]: { at: number, kind: string, stopAt: number, stop: number } } = {}
local knocks: { [string]: { at: number, way: Vector3, much: number, stop: number } } = {}

-- (A character's joints: Motor6Ds, or the newer AnimationConstraints. Both turn by .Transform. Found by
-- kind as well as by name: something else may be called the same.)
local function find(model: Model): { [string]: { joint: Joint, frame: CFrame } }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			out[d.Name] = { joint = d, frame = d.C0.Rotation }
		elseif d.ClassName == "AnimationConstraint" and not out[d.Name] then
			local a = (d :: any).Attachment0
			out[d.Name] = { joint = d :: any, frame = if a then a.CFrame.Rotation else CFrame.new() }
		end
	end
	return out
end

function Poses.watch(model: Model): Rig?
	local known = rigs[model]
	local shoulder = known and known.joints.right
	if known and shoulder and shoulder.joint.Parent then
		return known
	end
	local classic = model:FindFirstChild("Torso") ~= nil
	local all = find(model)
	local rig: Rig = {
		model = model,
		computer = model:GetAttribute("Computer") == true,
		joints = {
			right = all[if classic then "Right Shoulder" else "RightShoulder"],
			left = all[if classic then "Left Shoulder" else "LeftShoulder"],
			rightHip = all[if classic then "Right Hip" else "RightHip"],
			leftHip = all[if classic then "Left Hip" else "LeftHip"],
			waist = all[if classic then "RootJoint" else "Waist"],
			root = all[if classic then "RootJoint" else "Root"],
			neck = all.Neck,
		},
		raise = 0,
		step = 0,
		hold = 0,
		outAt = nil,
		fellAt = nil,
		tilt = Vector3.zero,
		sway = Vector3.zero,
		felt = 0,
		laid = {},
		beat = 0,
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
		local was = j.joint.Transform
		-- (Their own animations set most joints afresh every frame, but not every joint in every one. A
		-- joint still where this left it a frame ago gets what was under that, or it would wind up.)
		local laid = rig.laid[name]
		local under = if laid and laid.beat ~= rig.beat and laid.left == was then laid.under else was
		cf = under * cf
		j.joint.Transform = if much and much < 1 then under:Lerp(cf, much) else cf
		if laid then
			laid.under = if laid.beat == rig.beat then laid.under else under
			laid.left, laid.beat = j.joint.Transform, rig.beat
		else
			rig.laid[name] = { under = under, left = j.joint.Transform, beat = rig.beat }
		end
		return
	end
	j.joint.Transform = if much and much < 1 then j.joint.Transform:Lerp(cf, much) else cf
end

-- Joints this has finished with go back to what was under them.
local function settle(rig: Rig)
	for name, laid in rig.laid do
		if laid.beat ~= rig.beat then
			local j = rig.joints[name]
			if j and j.joint.Transform == laid.left then
				j.joint.Transform = laid.under
			end
			rig.laid[name] = nil
		end
	end
end

local function aim(pitch: number, yaw: number): CFrame
	return CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
end

function Poses.swing(fighter: string, kind: string)
	swings[fighter] = { at = os.clock(), kind = kind, stopAt = math.huge, stop = 0 }
end
-- A blow meets something: whoever swung it sticks there for a blink...
function Poses.stop(fighter: string, seconds: number)
	local s = swings[fighter]
	if s and s.kind == "hit" then
		s.stopAt, s.stop = os.clock(), seconds
	end
end
-- ...and whoever it met is bent back by it, stuck there for the same blink, and let go. `way`: which way
-- it sends them, level; `much`: 1 for a hard one.
function Poses.knock(fighter: string, way: Vector3, much: number, stop: number?)
	knocks[fighter] = { at = os.clock(), way = way, much = much, stop = stop or 0 }
end
-- Thrown (a giant's stomp): head over heels through the air, and on their feet again as they come down.
local tumbles: { [string]: { at: number, way: Vector3, time: number, turns: number } } = {}
function Poses.tumble(fighter: string, way: Vector3, time: number, turns: number?)
	tumbles[fighter] = { at = os.clock(), way = way, time = time, turns = turns or 1 }
end
-- A body is a weight on a spring: hit, it goes over, comes back too far, and settles; and it leans the way
-- it's running, and rocks as it stops.
local SPRING, DRAG = 210, 12.5
local LEAN = 0.1 -- how far over, at a run
local BENT = 0.045 -- how soon a blow has them bent

-- Knocked out: off their feet and flat on the ground, the way the blow sent them. (It waits for the blow
-- to be seen to land, but not for long.)
Poses.FALL = 0.6
local WAIT = 0.22
local UP = 8.5 -- studs into the air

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

local function pose(model: Model, rig: Rig, dt: number)
	local fighter = model:GetAttribute("Fighter")
	local holding = model:GetAttribute("Holding") ~= nil
	local out = model:GetAttribute("Out") == true
	local held = WeaponView.watch(model)
	rig.raise = math.clamp(rig.raise + (if holding then dt else -dt) * 8, 0, 1)
	rig.hold = math.clamp(rig.hold + (if held then dt else -dt) * 6, 0, 1)
	local swing = if type(fighter) == "string" then swings[fighter] else nil
	local now = os.clock()
	-- (How long it's been going, not counting the blink it stuck for.)
	local since = if swing then now - swing.at - math.clamp(now - swing.stopAt, 0, swing.stop) else 0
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
			return
		end
		local knock = if type(fighter) == "string" then knocks[fighter] else nil
		local from = rig.outAt or now
		rig.outAt = from
		local root = model:FindFirstChild("HumanoidRootPart")
		if not rig.fellAt and (now - from >= WAIT or (knock and now - knock.at < WAIT)) then
			rig.fellAt = now
		end
		local fell = rig.fellAt
		if fell and root and root:IsA("BasePart") then
			local x = math.clamp((now - fell) / Poses.FALL, 0, 1)
			local way = if knock and now - knock.at < 2 then root.CFrame:VectorToObjectSpace(knock.way) else Vector3.new(0, 0, 1)
			local axis = Vector3.new(way.Z, 0, -way.X)
			axis = if axis.Magnitude > 0.1 then axis.Unit else Vector3.new(1, 0, 0)
			-- (Way up, head over heels once and most of the way to flat, and down hard on the spot they left:
			-- only the picture of them flies, so nothing about where they are has to be put right.)
			turn(rig, "root", CFrame.new(0, 4 * UP * x * (1 - x) - 2 * x * x, 0) * CFrame.fromAxisAngle(axis, math.rad(360 + 84) * x), true)
			local loose = math.min(1, x * 2.5)
			turn(rig, "right", aim(1.9, -1), true, loose)
			turn(rig, "left", aim(1.9, 1), true, loose)
			turn(rig, "rightHip", aim(0.55, -0.25), true, loose)
			turn(rig, "leftHip", aim(0.2, 0.25), true, loose)
		end
		return
	end
	if rig.outAt then
		-- (On their feet again. Their own animations don't always say where the hips go.)
		rig.outAt, rig.fellAt = nil, nil
		turn(rig, "root", CFrame.new(), true)
	end
	local thrown = if type(fighter) == "string" then tumbles[fighter] else nil
	if thrown and type(fighter) == "string" then
		local x = (now - thrown.at) / thrown.time
		local root = model:FindFirstChild("HumanoidRootPart")
		if x >= 1 or not (root and root:IsA("BasePart")) then
			tumbles[fighter] = nil
			turn(rig, "root", CFrame.new(), true)
		else
			local way = root.CFrame:VectorToObjectSpace(thrown.way)
			local axis = Vector3.new(way.Z, 0, -way.X)
			axis = if axis.Magnitude > 0.1 then axis.Unit else Vector3.new(1, 0, 0)
			-- (Round fast to begin with, and slower as they come down.)
			turn(rig, "root", CFrame.fromAxisAngle(axis, math.pi * 2 * thrown.turns * (1 - (1 - x) ^ 1.6)), true)
			local loose = math.min(1, x * 6, (1 - x) * 5)
			local kick = math.sin(now * 26) * 0.5
			turn(rig, "right", aim(2.3 + kick, -0.9), true, loose)
			turn(rig, "left", aim(2.3 - kick, 0.9), true, loose)
			turn(rig, "rightHip", aim(0.6 - kick, -0.3), true, loose)
			turn(rig, "leftHip", aim(-0.2 + kick, 0.3), true, loose)
			return
		end
	end
	-- (A computer player that's asleep, sitting up.)
	if rig.computer and model:GetAttribute("Asleep") == true then
		local breath = math.sin(now * 1.9)
		turn(rig, "root", CFrame.new(0, -1.75, 0) * CFrame.Angles(-0.16 - breath * 0.05, 0, 0.05), true)
		turn(rig, "rightHip", aim(1.42, -0.2), true)
		turn(rig, "leftHip", aim(1.42, 0.2), true)
		turn(rig, "right", aim(0.75 + breath * 0.04, 0.25), true)
		turn(rig, "left", aim(0.75 + breath * 0.04, -0.25), true)
		if held then
			WeaponView.pose(model, held, 1.3, 0)
		end
		return
	end
	if rig.raise > 0 then
		local up = 2.85
		local t = if swing and swing.kind ~= "hit" and swing.kind ~= "Reach" then since / 0.3 else 1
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
		local t = if swing and swing.kind == "hit" then since / how.time else 1
		if t < 1 then
			local key = Poses.keyAt(how, t)
			turn(rig, "right", aim(key.pitch, key.yaw), true)
			-- (And their weight goes into it.)
			turn(rig, "waist", CFrame.Angles(-math.sin(t * math.pi) * math.min(0.34, how.time * 0.55), key.lean, 0), rig.computer)
			if key.left then
				turn(rig, "left", aim(key.left, -0.35), true)
			end
			WeaponView.pose(model, held, key.tip, key.reach or 0, t > how.keys[1].t * 0.8 and t < 0.8)
		else
			turn(rig, "right", aim(REST.pitch + walk * 0.12, REST.yaw), true, rig.hold)
			WeaponView.pose(model, held, REST.tip, 0)
		end
	end
	-- An ability: arms flung wide, thrown forward, or up over the head, and back again.
	local cast = if swing then Poses.CASTS[swing.kind] else nil
	local t = if cast and swing then since / cast.time else 1
	if cast and t < 1 then
		local much = math.sin(math.min(1, t * 1.25 + 0.2) * math.pi) ^ 0.6
		turn(rig, "right", aim(cast.pitch, -cast.yaw), true, much)
		turn(rig, "left", aim(cast.pitch, cast.yaw), true, much)
		turn(rig, "waist", CFrame.Angles(cast.lean * much, 0, 0), rig.computer)
	end
end

-- (All of it in the world's own directions: they can turn round while it's going on.)
local function rock(model: Model, rig: Rig, root: BasePart, dt: number)
	local now = os.clock()
	local fighter = model:GetAttribute("Fighter")
	local knock = if type(fighter) == "string" then knocks[fighter] else nil
	if knock and knock.at ~= rig.felt then
		rig.felt = knock.at
		if now - knock.at < 0.3 then
			local axis = Vector3.new(knock.way.Z, 0, -knock.way.X)
			rig.tilt += axis * 0.2 * knock.much
			rig.sway += axis * 12.5 * knock.much
		end
	end
	local v = root.AssemblyLinearVelocity
	local run = Vector3.new(v.Z, 0, -v.X) / 16
	local want = (if run.Magnitude > 1.4 then run.Unit * 1.4 else run) * LEAN
	-- (Bent, and stuck to what hit them for a blink.)
	local since = if knock then now - knock.at else math.huge
	if not knock or since < BENT or since >= BENT + knock.stop then
		local many = math.clamp(math.ceil(dt * 120), 1, 10)
		local step = math.min(dt, 0.1) / many
		for _ = 1, many do
			rig.sway += ((want - rig.tilt) * SPRING - rig.sway * DRAG) * step
			rig.tilt += rig.sway * step
		end
	end
	local tilt = root.CFrame:VectorToObjectSpace(rig.tilt)
	if tilt.Magnitude > 0.008 then
		turn(rig, "waist", CFrame.fromAxisAngle(tilt.Unit, math.min(tilt.Magnitude, 0.95)), false)
	end
	-- (A head and an empty hand come along after the rest.)
	local loose = root.CFrame:VectorToObjectSpace(rig.tilt - want)
	if loose.Magnitude > 0.05 then
		turn(rig, "neck", CFrame.fromAxisAngle(loose.Unit, -0.55 * math.min(loose.Magnitude, 0.8)), false)
		if rig.raise <= 0 then
			turn(rig, "left", CFrame.fromAxisAngle(loose.Unit, -1.5 * math.min(loose.Magnitude, 0.8)), false)
		end
	end
end

function Poses.step(model: Model, dt: number)
	local rig = Poses.watch(model)
	if not rig then
		return
	end
	rig.beat += 1
	pose(model, rig, dt)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and model:GetAttribute("Out") ~= true and model:GetAttribute("Asleep") ~= true then
		rock(model, rig, root, dt)
	else
		rig.tilt, rig.sway = Vector3.zero, Vector3.zero
	end
	settle(rig)
end

-- They've won one: a hop for joy, over and over. (Computer players: a person does their own.)
function Poses.cheer(model: Model, now: number)
	local rig = Poses.watch(model)
	if rig and rig.computer then
		local up = math.abs(math.sin(now * 6.5 + #model.Name))
		turn(rig, "root", CFrame.new(0, up * 1.1, 0), true)
		turn(rig, "rightHip", aim(up * 0.5, 0), true)
		turn(rig, "leftHip", aim(-up * 0.35, 0), true)
	end
end

-- Both arms up, holding something overhead (at home, where nobody's in a round). `much`: 0 to 1.
function Poses.lift(model: Model, much: number)
	local rig = Poses.watch(model)
	if rig then
		turn(rig, "right", aim(3.0, 0.22), true, much)
		turn(rig, "left", aim(3.0, -0.22), true, much)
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

-- Everybody dances (one of the owner's pokes, Views/PokeView): three moves, turn about, all in time. Only their
-- arms if they're on their way somewhere. `k`: so that not everybody starts with the same one.
local BEAT = 7.4
function Poses.dance(model: Model, now: number, k: number, walking: boolean)
	local rig = Poses.watch(model)
	if not rig then
		return
	end
	local b = now * BEAT
	local s, half, up = math.sin(b), math.sin(b / 2), math.abs(math.sin(b))
	local move = (math.floor(b / (math.pi * 4)) + k) % 3
	if move == 0 then
		-- Both arms up, swaying.
		turn(rig, "right", aim(2.8 + s * 0.2, 0.35 + half * 0.4), true)
		turn(rig, "left", aim(2.8 - s * 0.2, -0.35 + half * 0.4), true)
	elseif move == 1 then
		-- Up to the lights, and down across, and up again.
		local x = 0.5 + 0.5 * half
		turn(rig, "right", aim(0.5 + x * 2.2, 0.7 - x * 1.2), true)
		turn(rig, "left", aim(0.9, -0.55), true)
	else
		-- Elbows out, one after the other.
		turn(rig, "right", aim(1.5 + s * 0.7, 0.4), true)
		turn(rig, "left", aim(1.5 - s * 0.7, -0.4), true)
	end
	if not walking then
		turn(rig, "root", CFrame.new(half * 0.35, up * 0.45, 0) * CFrame.Angles(0, half * 0.5, s * 0.09), true)
		turn(rig, "rightHip", aim(math.max(0, s) * 0.75, -0.1), true)
		turn(rig, "leftHip", aim(math.max(0, -s) * 0.75, 0.1), true)
	end
end
-- They look at something. `much`: 0 to 1.
function Poses.look(model: Model, at: Vector3, much: number)
	local rig = Poses.watch(model)
	local root = model:FindFirstChild("HumanoidRootPart")
	if rig and root and root:IsA("BasePart") then
		local p = root.CFrame:PointToObjectSpace(at)
		local across, up = math.clamp(math.atan2(-p.X, -p.Z), -1.2, 1.2), math.clamp(math.atan2(p.Y - 1.5, math.sqrt(p.X * p.X + p.Z * p.Z)), -0.5, 0.9)
		turn(rig, "neck", CFrame.Angles(up * much, across * much, 0), true)
	end
end
-- That's over. (Their own animations don't always say where everything goes.)
function Poses.rest(model: Model)
	local rig = Poses.watch(model)
	if rig then
		for name in rig.joints do
			turn(rig, name, CFrame.identity, true)
		end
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
