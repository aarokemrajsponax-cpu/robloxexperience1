--!strict
-- The few seconds before one of the owner's shows: Orin, on a stage over the island, does something that
-- starts it (Views/StageView has what with), the sky turns behind him, and the show's name lands. And at the
-- gate, when the owner opens it, he wakes her. Every screen has its own, timed by the server's clock, so it
-- happens to everybody at once. It never takes the camera from somebody who's in the middle of anything, and
-- there's always a way out of it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Shows = require(ReplicatedStorage.Shared.Shows)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Music = require(script.Parent.Parent.Fx.Music)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Strikes = require(script.Parent.Parent.Fx.Strikes)
local Billing = require(script.Parent.Parent.UI.Billing)
local Butterflies = require(script.Parent.Parent.Views.Butterflies)
local GateView = require(script.Parent.Parent.Views.GateView)
local OrinView = require(script.Parent.Parent.Views.OrinView)
local StageView = require(script.Parent.Parent.Views.StageView)

local S = Config.Shows
local ShowScene = {}

local V, CF = Vector3.new, CFrame.new
local BEAT = S.beat
local CLOSE = BEAT - 1.9 -- in close, for the moment itself
local WIDE = BEAT + 0.75 -- and out, for what it did
local TITLE = BEAT + 1.35
local OUT = S.intro - 0.35 -- back to their own eyes
local GATE = { title = BEAT + 2.7, out = 10 } -- (the gate takes longer over it)
local HAND = 1.5 -- (every one of his moves has it happen this far in)

-- Who starts them. Anybody who can hold a pose will do: `play` puts them somewhere in the middle of one, and
-- `face` says how they look. (It's Orin. The owner's own avatar goes in here, by this name in Config.Shows.)
type Star = OrinView.Actor
local STARS: { [string]: (parent: Instance) -> Star } = {
	Orin = OrinView.actor,
}

type Scene = { prop: string, act: string, one: string, two: string, close: { Vector3 }?, sound: string, pitch: number? }
local SCENES: { [string]: Scene } = {
	Admin = { prop = "Button", act = "Slam", one = "I found a button. Should I?", two = "I'm pressing it!", sound = "landBoom" },
	Mega = { prop = "Mega", act = "Slam", one = "Oh. There's a BIGGER button.", two = "Hold on to your pets!", close = { V(-9.4, 4.4, -12), V(0.4, 4, -1.2) }, sound = "landBoom", pitch = 0.8 },
	Thunder = { prop = "Lever", act = "Pull", one = "Let's wake up the sky.", two = "Lightning!", close = { V(-6.5, 5, -9), V(0.4, 3.6, -1.6) }, sound = "crash" },
	Blizzard = { prop = "Globe", act = "Shake", one = "Is it warm, or is it just me?", two = "Much better!", close = { V(-6, 5.2, -11.4), V(0, 4.9, -1) }, sound = "freeze" },
	Meteors = { prop = "Rocket", act = "Spark", one = "What goes up...", two = "...comes down on FIRE!", close = { V(6, 4.4, -9.4), V(0.4, 3, -3) }, sound = "landBoom", pitch = 1.1 },
	Galaxy = { prop = "Cord", act = "Tug", one = "Who left the sun on?", two = "Now look up!", close = { V(-5.4, 5.4, -10.6), V(0.7, 6.4, -0.6) }, sound = "press", pitch = 0.7 },
	Gold = { prop = "Tap", act = "Twist", one = "Who wants some money?", two = "Then run and grab it!", close = { V(-7.4, 6.8, -9), V(0, 3.2, -1.8) }, sound = "coins" },
	Gate = { prop = "", act = "Release", one = "Vespera. You have visitors.", two = "She's awake!", sound = "bloomWake" },
}
ShowScene.SCENES = SCENES

type On = {
	id: string, about: Scene, began: number, folder: Folder, star: Star, stage: StageView.Stage?,
	frame: CFrame, eye: CFrame?, stood: Vector3?, done: { [string]: boolean }, mood: string,
	spark: { model: Model, parts: { { part: BasePart, off: CFrame } } }?, high: number, trail: number,
}
local on: On? = nil
local seen = "" -- the last one they've had, or been too busy for
local filmed = false -- and whether they saw it
local gateElse = function() end
local gateAt: number? = nil -- somebody has opened the gate, and this is when

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function finish(camera: Camera?, at: Vector3?)
	local o = on
	if not o then
		return
	end
	on = nil
	OrinView.elsewhere = false
	local eye = o.eye
	if camera and eye then
		camera.CFrame = if at and o.stood then eye + (at - o.stood) else eye
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end
	Billing.edges(false)
	Billing.say(nil)
	Billing.fade(0, 0.25)
	o.folder:Destroy()
end

-- His butterfly, by itself: what wakes the gate.
local function butterfly(parent: Instance): { model: Model, parts: { { part: BasePart, off: CFrame } } }
	local m = Kit.model(parent, "Spark")
	local parts: { { part: BasePart, off: CFrame } } = {}
	local LIT = { material = Enum.Material.Neon, shadow = false }
	local function add(p: BasePart, off: CFrame)
		table.insert(parts, { part = p, off = off })
	end
	add(Kit.egg(m, "Body", V(0.26, 0.26, 1.2), CF(), Color3.fromRGB(255, 244, 214), LIT), CF())
	for _, x in { -1, 1 } do
		add(Kit.egg(m, "Wing", V(1.5, 0.1, 1.1), CF(), Color3.fromRGB(150, 230, 255), LIT), CF(x * 0.78, 0, -0.24) * CFrame.Angles(0, x * 0.3, 0))
		add(Kit.egg(m, "Tip", V(1, 0.1, 0.8), CF(), Color3.fromRGB(206, 160, 255), LIT), CF(x * 0.6, 0, 0.5) * CFrame.Angles(0, -x * 0.4, 0))
	end
	add(Kit.ball(m, "Glow", 1.7, CF(), Color3.fromRGB(150, 230, 255), { material = Enum.Material.Neon, fade = 0.72, shadow = false }), CF())
	return { model = m, parts = parts }
end

type Now = { now: number, plan: Shows.Plan?, t: number, free: boolean, at: Vector3?, camera: Camera?, gui: Instance? }

local function begin(id: string, began: number, c: Now)
	local camera = c.camera
	if not camera or camera.CameraType == Enum.CameraType.Scriptable then
		return
	end
	local about = SCENES[id]
	local folder = Instance.new("Folder")
	folder.Name = "ShowScene"
	local gate = id == "Gate"
	local star = (STARS[S.star] or STARS.Orin)(folder)
	on = {
		id = id, about = about, began = began, folder = folder, star = star,
		stage = if gate then nil else StageView.make(folder, about.prop),
		-- (At the gate he stands to one side of the path to it, looking up at the seal.)
		frame = if gate then GateView.FRAME * CF(6.5, 3.4, 21) else StageView.FRAME * (if id == "Mega" then CF(0, 0, 0.1) else CF()),
		eye = camera.CFrame, stood = c.at, done = {}, mood = "Calm",
		spark = if gate then butterfly(folder) else nil,
		high = 0, trail = 0,
	}
	folder.Parent = Workspace
	OrinView.elsewhere = STARS[S.star] == OrinView.actor
	camera.CameraType = Enum.CameraType.Scriptable
	Billing.edges(true)
	Billing.fade(1, 0)
	Billing.fade(0, 0.3)
	Music.duck(0.65, S.intro)
	Sounds.play("rise")
	-- (A last word with Billing about who's asking to leave.)
	Billing.onSkip = function()
		local o = on
		if o and o.id == id then
			o.done.skip = true
		end
	end
end

-- The owner has opened Vespera's gate. `otherwise`: what to do if they're in the middle of something, and can't
-- be shown it. (It's given a moment: the owner's own panel is only just closing.)
function ShowScene.gate(otherwise: () -> ())
	gateAt, gateElse = os.clock(), otherwise
	GateView.hold(0.6)
end
-- Is the camera ours just now?
function ShowScene.filming(): boolean
	return on ~= nil
end
function ShowScene.stop(camera: Camera?)
	if on then
		finish(camera, nil)
		Billing.clear()
	end
	if gateAt then
		gateAt = nil
		gateElse()
	end
end

local function once(o: On, name: string): boolean
	if o.done[name] then
		return false
	end
	o.done[name] = true
	return true
end

-- Where it's seen from, at `t`: and how wide.
local function shot(o: On, t: number): (CFrame, number)
	if o.id == "Gate" then
		local g, mid = GateView.FRAME, GateView.MID.Position
		if t < CLOSE then
			-- (Over the path, him in front of the sleeping gate.)
			local x = t / CLOSE
			return CFrame.lookAt((g * CF(-11 + x * 3, 8, 62 - x * 6)).Position, (g * CF(2, 18, 0)).Position), 64
		elseif t < BEAT + 0.25 then
			local x = (t - CLOSE) / (BEAT + 0.25 - CLOSE)
			return CFrame.lookAt((o.frame * CF(-4.4 + x * 0.6, 3.4, -9.6 + x * 0.8)).Position, (o.frame * CF(0, 4.1, 0)).Position), 46
		end
		-- (Back, and up, as she opens.)
		local x = smooth((t - BEAT - 0.25) / (GATE.out - BEAT - 0.5))
		return CFrame.lookAt((g * CF(-4, 6 + x * 9, 52 + x * 26)).Position, mid + V(0, -3 + x * 4, 0)), 60 + x * 14
	end
	local f = StageView.FRAME
	if t < CLOSE then
		local x = t / CLOSE
		return CFrame.lookAt((f * CF(-7 + x * 1.2, 5.6 - x * 0.4, -15 + x * 1.8)).Position, (f * CF(0.2, 3.7, 0)).Position), 54
	elseif t < WIDE then
		local close = o.about.close or { V(-5, 4.6, -8.6), V(0, 3.4, -1.4) }
		local x = (t - CLOSE) / (WIDE - CLOSE)
		local from = close[1]:Lerp(close[2], 0.1 * x)
		-- (And up with him, if he goes up.)
		local up = V(0, math.clamp(o.high * 0.62, 0, 3.6), 0)
		return CFrame.lookAt((f * CF(from + up * 0.5)).Position, (f * CF(close[2] + up)).Position), 58 - 6 * smooth((t - CLOSE) / (BEAT - CLOSE)) + (if t > BEAT then 8 * (1 - (t - BEAT) / (WIDE - BEAT)) else 0)
	end
	-- Behind him, going up and back: the island, and the sky over it turning.
	local x = smooth((t - WIDE) / (OUT - WIDE))
	return CFrame.lookAt((f * CF(5 - x * 5, 7 + x * 9, 15 + x * 17)).Position, (f * CF(0, -26 + x * 6, -150)).Position), 74 + x * 6
end

-- Each part of a show says what it is as it begins; and at the end of a big one, what's left of it.
local part: Shows.Act? = nil
local ended = ""
local function parts(c: Now, plan: Shows.Plan)
	local act = Shows.act(plan, c.t)
	local about = S.List[plan.id]
	if act and act ~= part then
		part = act
		-- (A show that's only the one thing has just been introduced.)
		if c.t - act.from < 2 and c.free and (#plan.acts > 1 or not filmed) then
			local a = S.Acts[act.kind]
			Billing.title(string.upper(a.name), a.line, a.colour, true)
			Sounds.play("landBoom", { pitch = 1.15, volume = 0.8 })
			Sounds.play("reveal", { volume = 0.7 })
		end
	elseif c.t >= plan.ends and c.t < plan.ends + 2 and ended ~= seen and c.free and about.money then
		ended = seen
		local left = math.max(1, math.floor(((about.boost or 0) * 60 - c.t) / 60 + 0.5))
		Billing.title("WHAT A SHOW!", about.money .. "x money and " .. (about.luck or 1) .. "x luck for " .. left .. " more minutes", about.colour or Palette.Gold, true)
		Sounds.play("fanfare")
	end
end

function ShowScene.step(c: Now)
	local plan = c.plan
	local now = c.now
	local gate = gateAt
	if gate then
		-- (Straight away or not at all: it isn't kept for later.)
		if c.free and not on then
			gateAt = nil
			GateView.hold(BEAT + 1)
			begin("Gate", now, c)
		elseif os.clock() - gate > 0.4 then
			gateAt = nil
			gateElse()
		end
	elseif plan and c.t >= 0 and not on then
		local key = plan.id .. math.floor(now - c.t + 0.5)
		local new = seen ~= key and math.abs((tonumber(string.match(seen, "%d+$")) or 0) - math.floor(now - c.t + 0.5)) > 2
		if new then
			seen, filmed = key, false
			if c.t < 0.9 and c.free and SCENES[plan.id] then
				begin(plan.id, now - c.t, c)
				filmed = on ~= nil
			end
		end
	end
	local o = on
	if not o then
		if plan then
			parts(c, plan)
		else
			part = nil
		end
		return
	end
	local t = now - o.began
	local title, out = if o.id == "Gate" then GATE.title else TITLE, if o.id == "Gate" then GATE.out else OUT
	if o.done.skip or t >= out + 1 or (o.id ~= "Gate" and not plan) then
		finish(c.camera, c.at)
		return
	end
	local about = o.about
	local hit = t >= BEAT and once(o, "hit")
	-- Him. (He says something, gets on with it, and is very pleased with himself.)
	local act, since = "Wave", t - 0.25
	if t >= BEAT - HAND then
		act, since = about.act, t - (BEAT - HAND)
	end
	local lift = 0
	if o.id == "Mega" then
		-- (It's a big one: he needs a run at it.)
		lift = 5.5 * smooth((t - (BEAT - 1.2)) / 0.9) * (if t < BEAT - 0.14 then 1 else math.max(0, (BEAT - t) / 0.14)) + (if t >= BEAT then 1.1 else 0)
	end
	local root = o.star.play(act, since, o.frame * CF(0, lift, 0), now)
	local high = (o.frame:Inverse() * root).Position.Y
	o.high = if t < CLOSE or high > o.high then math.max(high, 0) else math.max(high, o.high - math.min(o.high, 0.09))
	o.star.face(if t < CLOSE then "Calm" elseif t < BEAT then "Curious" else "Happy", Billing.talking(), now)
	if t > 0.35 and once(o, "one") then
		Billing.say(about.one)
		Sounds.play("orin")
	elseif t > BEAT - 0.55 and once(o, "hush") then
		Billing.say(nil)
		Sounds.play("tick", { pitch = 0.8 })
	elseif t > WIDE - 0.25 and t < title - 0.4 and once(o, "two") then
		Billing.say(about.two)
		Sounds.play("orin", { pitch = 1.12 })
	end
	if t > CLOSE and once(o, "close") then
		Sounds.play("riseLong", { pitch = 1.2, volume = 0.7 })
	end
	local stage = o.stage
	if stage then
		stage.step(t - BEAT, hit)
	end
	if hit then
		Effects.flare()
		Effects.shake(1.3)
		Sounds.play(about.sound, { pitch = about.pitch })
		if about.sound ~= "landBoom" then
			Sounds.play("landBoom", { volume = 0.6 })
		end
	end
	local spark = o.spark
	if spark then
		-- From his hands to the seal, by the long way round.
		local from, to = (root * CF(0, 2.9, -1.9)).Position, GateView.MID.Position + GateView.FRAME.LookVector * -2
		local x = smooth((t - (BEAT - HAND) - 1.45) / 1.05)
		local gone = t > BEAT + 1
		local flat = from:Lerp(to, x)
		local spot = flat + V(0, math.sin(x * math.pi) * 5, 0) + GateView.FRAME.RightVector * math.sin(x * math.pi * 2) * 5
		local flap = math.sin(now * (if x > 0 then 26 else 9)) * 0.75
		local face = if x > 0.02 and (to - flat).Magnitude > 0.5 then CFrame.lookAt(spot, to) else CF(spot) * o.frame.Rotation
		for _, p in spark.parts do
			local side = p.off.Position.X
			p.part.CFrame = face * (if math.abs(side) > 0.1 then CFrame.Angles(0, 0, math.sign(side) * flap) else CF()) * p.off
			p.part.Transparency = if gone or t < BEAT - 0.9 then 1 elseif p.part.Name == "Glow" then 0.72 else 0
		end
		if x > 0 and x < 1 and t - o.trail > 0.05 then
			o.trail = t
			Effects.sparkle(spot, Color3.fromRGB(150, 230, 255), 3, 4, 0.7)
		end
		if t >= BEAT + 1 and once(o, "woken") then
			Effects.ring(to, Palette.White, 46, 0.7, GateView.FRAME.Rotation * CFrame.Angles(math.pi / 2, 0, 0))
			Effects.dome(to, Color3.fromRGB(150, 230, 255), 26, 0.6)
			Butterflies.burst(to, 18, 2, 4)
			Effects.shake(0.9)
			Sounds.play("reveal")
		end
	end
	if t > title and once(o, "title") then
		Billing.say(nil)
		if o.id == "Gate" then
			Billing.title("SHE'S AWAKE!", "Vespera's gate is open", Palette.Purple)
		else
			local list = S.List[o.id]
			local first = S.Acts[list.acts[1]]
			Billing.title(list.name, if list.money then list.money .. "x MONEY, " .. (list.luck or 1) .. "x LUCK, MUTATED PETS" elseif first then first.line else "", list.colour or (if first then first.colour else Palette.Gold))
		end
		Sounds.play("landBoom", { pitch = 1.15 })
		Sounds.play("fanfare")
		Effects.shake(0.7)
	end
	-- (The first of what's coming, a long way below.)
	if o.id ~= "Gate" and plan then
		local kind = plan.acts[1].kind
		for k, x in { { 0.9, 0.5, 40 }, { 1.7, 2.7, 74 }, { 2.4, 4.4, 46 }, { 3.1, 1.6, 84 } } do
			if S.Acts[kind].mutation and t > BEAT + x[1] - Strikes.falls(kind) and once(o, "far" .. k) then
				Strikes.add(kind, Plot.CENTRE + V(math.sin(x[2]) * x[3], 0.3, math.cos(x[2]) * x[3]), now + Strikes.falls(kind))
			end
		end
	end
	if t > out - 0.2 and once(o, "dark") then
		Billing.fade(1, 0.18)
	end
	local camera = c.camera
	if camera then
		local cf, across = shot(o, t)
		camera.CFrame, camera.FieldOfView = cf, across
	end
	if t >= out then
		finish(camera, c.at)
	end
end

return ShowScene
