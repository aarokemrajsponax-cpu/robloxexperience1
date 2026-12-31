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
local Holidays = require(ReplicatedStorage.Shared.Holidays)
local Shows = require(ReplicatedStorage.Shared.Shows)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Music = require(script.Parent.Parent.Fx.Music)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Strikes = require(script.Parent.Parent.Fx.Strikes)
local Billing = require(script.Parent.Parent.UI.Billing)
local Butterflies = require(script.Parent.Parent.Views.Butterflies)
local GateView = require(script.Parent.Parent.Views.GateView)
local AuraView = require(script.Parent.Parent.Views.AuraView)
local OrinView = require(script.Parent.Parent.Views.OrinView)
local StageView = require(script.Parent.Parent.Views.StageView)
local TitanView = require(script.Parent.Parent.Views.TitanView)

local S = Config.Shows
local ShowScene = {}

local V, CF = Vector3.new, CFrame.new
local BEAT = S.beat
local HAND = 1.5 -- (every one of his moves has it happen this far in)
local POWER = BEAT - 3.3 -- he gathers it all up...
local CLOSE = BEAT - HAND -- ...then in close, for the moment itself
local WIDE = BEAT + 0.85 -- and out, for what it did
local ROAR = BEAT + TitanView.ROARS -- (what it woke says hello)
local TITLE = ROAR + 0.55
local OUT = S.intro - 0.35 -- back to their own eyes
local GATE = { title = BEAT + 2.7, out = BEAT + 6 } -- (the gate takes longer over it)

-- Who starts them. Anybody who can hold a pose will do: `play` puts them somewhere in the middle of one, and
-- `face` says how they look. (It's Orin. The owner's own avatar goes in here, by this name in Config.Shows.)
type Star = OrinView.Actor
local STARS: { [string]: (parent: Instance) -> Star } = {
	Orin = OrinView.actor,
}

type Scene = { prop: string, act: string, aura: string, one: string, two: string, close: { Vector3 }?, sound: string, pitch: number? }
local SCENES: { [string]: Scene } = {
	Admin = { prop = "Button", act = "Slam", aura = "Fire", one = "I found a button. Should I?", two = "I'm pressing it!", sound = "landBoom" },
	Mega = { prop = "Mega", act = "Slam", aura = "Royal", one = "Oh. There's a BIGGER button.", two = "Hold on to your pets!", close = { V(-9.4, 4.4, -12), V(0.4, 4, -1.2) }, sound = "landBoom", pitch = 0.8 },
	Thunder = { prop = "Lever", act = "Pull", aura = "Storm", one = "Let's wake up the sky.", two = "Lightning!", close = { V(-6.5, 5, -9), V(0.4, 3.6, -1.6) }, sound = "crash" },
	Blizzard = { prop = "Globe", act = "Shake", aura = "Ice", one = "Is it warm, or is it just me?", two = "Much better!", close = { V(-6, 5.2, -11.4), V(0, 4.9, -1) }, sound = "freeze" },
	Meteors = { prop = "Rocket", act = "Spark", aura = "Fire", one = "What goes up...", two = "...comes down on FIRE!", close = { V(6, 4.4, -9.4), V(0.4, 3, -3) }, sound = "landBoom", pitch = 1.1 },
	Galaxy = { prop = "Cord", act = "Tug", aura = "Cosmic", one = "Who left the sun on?", two = "Now look up!", close = { V(-5.4, 5.4, -10.6), V(0.7, 6.4, -0.6) }, sound = "press", pitch = 0.7 },
	Gold = { prop = "Tap", act = "Twist", aura = "Royal", one = "Who wants some money?", two = "Then run and grab it!", close = { V(-7.4, 6.8, -9), V(0, 3.2, -1.8) }, sound = "coins" },
	Gate = { prop = "", act = "Release", aura = "Cosmic", one = "Vespera. You have visitors.", two = "She's awake!", sound = "bloomWake" },
}
-- (The rest go by what he uses: the same few things, and something else to say.)
for id, x in {
	Invasion = { "Lever", "Cosmic", "I left the sky lights on...", "Uh oh. They saw us!" },
	Heist = { "Tap", "Royal", "Has anybody seen my raccoons?", "They took EVERYTHING!" },
	Eruption = { "Rocket", "Fire", "Is the sea meant to bubble?", "It's a VOLCANO!" },
	Deep = { "Tap", "Ice", "I'll only be a second...", "I left the tap on!" },
	Sugar = { "Globe", "Royal", "I shook it. It's all sugar!", "Open your mouths!" },
	Fright = { "Cord", "Fire", "Don't be scared. It's only dark.", "RUN!" },
	Dance = { "Cord", "Cosmic", "It's too quiet in here.", "DANCE!" },
	Chase = { "Globe", "Storm", "What weather shall we have?", "ALL OF IT!" },
	Mystery = { "Button", "Cosmic", "It doesn't say what it does.", "Let's find out!" },
	Doom = { "Mega", "Fire", "It says: NEVER PRESS THIS.", "It's the end of the world!" },
	Space = { "Mega", "Cosmic", "This one calls outer space.", "They answered!" },
	Party = { "Mega", "Royal", "This is the party button.", "NOBODY'S GOING HOME!" },
	Clash = { "Mega", "Ice", "Hot, or cold?", "BOTH!" },
	Nightmare = { "Mega", "Fire", "I had a bad dream about this.", "It was THIS dream!" },
	MegaMystery = { "Mega", "Cosmic", "Even I don't know this one.", "Hold on to something!" },
	Volcano = { "Rocket", "Fire", "Is the sea meant to bubble?", "It's a VOLCANO!" },
	Tornado = { "Globe", "Storm", "Round and round and round...", "TWISTER!" },
	BlackHole = { "Cord", "Cosmic", "Who left the sky on?", "I think I broke space!" },
	Aliens = { "Lever", "Cosmic", "I left the sky lights on...", "Uh oh. They saw us!" },
	Ocean = { "Tap", "Ice", "I'll only be a second...", "I left the tap on!" },
	Candy = { "Globe", "Royal", "I shook it. It's all sugar!", "Open your mouths!" },
	Blossom = { "Globe", "Royal", "Do you smell flowers?", "Look at them all!" },
	Disco = { "Cord", "Cosmic", "It's too quiet in here.", "DANCE!" },
	Spooky = { "Cord", "Fire", "Don't be scared. It's only dark.", "RUN!" },
	Fireworks = { "Rocket", "Royal", "I've only got one match.", "One was enough!" },
	Raid = { "Tap", "Royal", "Has anybody seen my raccoons?", "They took EVERYTHING!" },
	-- (The holidays.)
	NewYear = { "Rocket", "Royal", "Is it midnight yet?", "Nearly! Get ready to count!" },
	Snow = { "Globe", "Ice", "Everybody got their mittens?", "SNOW DAY!" },
	Valentine = { "Lever", "Royal", "I've written a few letters.", "All right. A LOT of letters!" },
	Lucky = { "Tap", "Royal", "I feel lucky today.", "Clovers! Everywhere!" },
	Easter = { "Globe", "Royal", "I hid some eggs. I forget where.", "Go and find them!" },
	BigStorm = { "Lever", "Storm", "The weather man said it's fine.", "The weather man was WRONG!" },
	Beach = { "Tap", "Ice", "Who's got their swimsuit on?", "Last one in is a turtle!" },
	Summer = { "Rocket", "Royal", "No school, no shoes...", "NO BEDTIME!" },
	Stars = { "Cord", "Cosmic", "Everybody make a wish.", "That's a lot of wishes!" },
	Fair = { "Lever", "Royal", "I grew these myself.", "I may have grown too many!" },
	Halloween = { "Cord", "Fire", "I'm not scared. Are you scared?", "I'M SCARED!" },
	Turkey = { "Lever", "Royal", "Who left the gate open?", "It was me. RUN, TURKEYS!" },
	Christmas = { "Globe", "Ice", "I made a list. I lost the list.", "So it's presents for EVERYBODY!" },
} :: { [string]: { string } } do
	local like = ({ Button = "Admin", Mega = "Mega", Lever = "Thunder", Globe = "Blizzard", Rocket = "Meteors", Cord = "Galaxy", Tap = "Gold" })[x[1]] :: string
	local s = table.clone(SCENES[like])
	s.aura, s.one, s.two = x[2], x[3], x[4]
	SCENES[id] = s
end
ShowScene.SCENES = SCENES

-- Bits of the ground, that come up round him as he does it, and are blown away by it.
type Rock = { part: BasePart, turn: number, out: number, up: number, late: number, spin: Vector3 }
type On = {
	id: string, about: Scene, began: number, folder: Folder, star: Star, stage: StageView.Stage?,
	frame: CFrame, eye: CFrame?, stood: Vector3?, done: { [string]: boolean }, mood: string,
	spark: { model: Model, parts: { { part: BasePart, off: CFrame } } }?, high: number, trail: number,
	aura: AuraView.Aura, rocks: { Rock }, drawn: number, trembled: number,
}
local on: On? = nil
local seen = "" -- the last one they've had, or been too busy for
local filmed = false -- and whether they saw it
local saw = false -- (they've nothing else in front of them just now)
local near = false -- (they're on the island: ShowAway has everywhere else)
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
	Effects.gloom(0)
	o.folder:Destroy()
end

local function rubble(parent: Instance, glow: Color3): { Rock }
	local random, list = Random.new(11), {}
	for k = 1, 22 do
		local s = random:NextNumber(0.4, 1.4)
		local lit = k % 5 == 0
		local p: BasePart = Kit.block(parent, "Rock", V(s, s * random:NextNumber(0.7, 1.2), s * random:NextNumber(0.7, 1.2)), CF(0, -500, 0), if lit then glow elseif k % 2 == 0 then Palette.Lilac else Color3.fromRGB(120, 112, 158), { shadow = false, material = if lit then Enum.Material.Neon else nil })
		table.insert(list, { part = p, turn = k / 22 * math.pi * 2 + random:NextNumber(-0.2, 0.2), out = random:NextNumber(5.5, 10.5), up = random:NextNumber(1, 11), late = random:NextNumber(0, 1.3), spin = V(random:NextNumber(-3, 3), random:NextNumber(-3, 3), random:NextNumber(-3, 3)) })
	end
	return list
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
		frame = if gate then GateView.FRAME * CF(6.5, 3.4, 21) else StageView.FRAME * (if about.prop == "Mega" then CF(0, 0, 0.1) else CF()),
		eye = camera.CFrame, stood = c.at, done = {}, mood = "Calm",
		spark = if gate then butterfly(folder) else nil,
		high = 0, trail = 0,
		aura = AuraView.make(folder, about.aura, if about.prop == "Mega" then 1.9 else 1.45, true),
		rocks = rubble(folder, AuraView.LOOKS[about.aura].main), drawn = 0, trembled = 0,
	}
	folder.Parent = Workspace
	OrinView.elsewhere = STARS[S.star] == OrinView.actor
	camera.CameraType = Enum.CameraType.Scriptable
	Billing.edges(true)
	Billing.fade(1, 0)
	Billing.fade(0, 0.3)
	Music.duck(0.65, S.intro)
	Sounds.play("rise")
	if S.List[id] and S.List[id].money then
		Sounds.play("siren")
	end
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
	saw, near = false, false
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
		if t >= POWER and t < CLOSE then
			local x = (t - POWER) / (CLOSE - POWER)
			return CFrame.lookAt((o.frame * CF(-8.5 + x * 5, 1.6, -11 + x * 1.4)).Position, (o.frame * CF(0, 4.6 + x, 0)).Position), 62 - 6 * x
		elseif t < CLOSE then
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
	if t >= POWER and t < CLOSE then
		-- (Low down, going round him, as it all comes up off the ground.)
		local x = (t - POWER) / (CLOSE - POWER)
		local a = -0.95 + x * 0.75
		return CFrame.lookAt((f * CF(math.sin(a) * 13.5, 4.6 - x * 1.2, -math.cos(a) * 13.5)).Position, (f * CF(0, 4 + x * 1.5, 0)).Position), 64 - 7 * x
	elseif t < CLOSE then
		local x = t / POWER
		return CFrame.lookAt((f * CF(-7 + x * 1.2, 5.6 - x * 0.4, -15 + x * 1.8)).Position, (f * CF(0.2, 3.7, 0)).Position), 54
	elseif t < WIDE then
		local close = o.about.close or { V(-5, 4.6, -8.6), V(0, 3.4, -1.4) }
		local x = (t - CLOSE) / (WIDE - CLOSE)
		local from = close[1]:Lerp(close[2], 0.1 * x)
		-- (And up with him, if he goes up.)
		local up = V(0, math.clamp(o.high * 0.62, 0, 3.6), 0)
		return CFrame.lookAt((f * CF(from + up * 0.5)).Position, (f * CF(close[2] + up)).Position), 58 - 6 * smooth((t - CLOSE) / (BEAT - CLOSE)) + (if t > BEAT then 8 * (1 - (t - BEAT) / (WIDE - BEAT)) else 0)
	end
	-- Behind him, going up and back: the island, and the sky over it turning, and what's coming up behind it.
	local x = smooth((t - WIDE) / (ROAR - WIDE))
	local wideOf = CFrame.lookAt((f * CF(5 - x * 5, 7 + x * 7, 15 + x * 9)).Position, (f * CF(0, -26 + x * 14, -150)).Position)
	local far = 76 + x * 4
	local face, big = TitanView.face()
	if t < ROAR - 0.22 or not face then
		return wideOf, far
	end
	-- (And right up to it, in a blink, as it roars; then slowly back.)
	-- (From in front of the stage: there's only the two of them.)
	local near = smooth((t - ROAR + 0.22) / 0.26)
	local off = smooth((t - ROAR - 0.7) / (OUT - ROAR - 0.7))
	local eye = (f * CF(-42, 3 + off * 5, -20)).Position
	local gap = (face - eye).Magnitude
	local tight = math.clamp(math.deg(math.atan(big * 1.9 / gap)) * 2, 20, 60)
	return CFrame.lookAt(eye, face - V(0, big * 0.25 * off, 0)), far + (tight + off * 15 - far) * near
end

-- Everything coming to him, faster and faster, and the ground coming up with it.
local function gather(o: On, t: number, root: CFrame, now: number, eye: Vector3)
	local x = math.clamp((t - POWER) / (BEAT - POWER), 0, 1)
	local since = t - BEAT
	local look = AuraView.LOOKS[o.about.aura]
	local power = if t < POWER then 0 elseif since < 0 then 0.2 + 0.9 * x ^ 1.5 else 0.8 + 1.2 * math.max(0, 1 - since / 0.7)
	o.aura.step((root * CF(0, -0.2, 0)).Position, now, power)
	local f = o.frame
	for _, r in o.rocks do
		local up = smooth((t - POWER - r.late) / 1.4)
		if up <= 0 or since > 2.4 then
			r.part.Transparency = 1
			continue
		end
		r.part.Transparency = 0
		local a = r.turn + t * 0.35 + x * x * 0.8
		local high, out = -1 + up * r.up + math.sin(t * 2 + r.turn * 5) * 0.4, r.out * (1 - 0.22 * x * x)
		if since > 0 then
			out += since * 46
			high += since * (8 + r.up * 2.4) - 22 * since * since
		end
		local spin = r.spin * (t + math.max(0, since) * 3)
		local spot = f * CF(math.sin(a) * out, high, math.cos(a) * out)
		r.part.CFrame = spot * CFrame.Angles(spin.X, spin.Y, spin.Z)
		-- (Not in front of the lens.)
		if (spot.Position - eye).Magnitude < 6 then
			r.part.Transparency = 1
		end
	end
	if since >= 0 or t < POWER then
		return
	end
	Effects.gloom(0.95 * x)
	if t - o.drawn > 0.13 - 0.08 * x then
		o.drawn = t
		local k = math.floor(t * 100)
		local a, b = k * 2.4, math.sin(k * 1.7) * 0.6 + 0.35
		local to = (root * CF(0, 2.6, 0)).Position
		local from = to + V(math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b)) * (17 - x * 3)
		Effects.streak(from, from:Lerp(to, 0.72), if k % 3 == 0 then look.glow else look.main, 0.14 + 0.16 * x, 0.24)
	end
	if t - o.trembled > 0.1 then
		o.trembled = t
		Effects.shake(0.2 + 0.5 * x)
	end
	for n = 1, 3 do
		if t > POWER + 0.2 + n * 0.75 and once(o, "beat" .. n) then
			local at = f.Position + V(0, 0.3, 0)
			Effects.ring(at, if n == 2 then Palette.White else look.main, 20 + n * 9, 0.6)
			Effects.dust(at, 10 + n * 3)
			Sounds.play("landBoom", { pitch = 0.7 + n * 0.1, volume = 0.3 + n * 0.12 })
		end
	end
end

-- Each part of a show says what it is as it begins; and at the end of a big one, what's left of it.
local part: Shows.Act? = nil
local ended, rung = "", ""
local counted = 0
local rockets = 0
local function parts(c: Now, plan: Shows.Plan)
	if c.t < 0 then
		-- (Said beforehand: the last few seconds, out loud.)
		local n = math.ceil(-c.t)
		if n <= 5 and n ~= counted and c.free then
			counted = n
			Billing.title(tostring(n), plan.name, S.List[plan.id].colour or S.Acts[plan.acts[1].kind].colour, true)
			Billing.lines(0.35, Palette.White, 0.3 + (5 - n) * 0.06)
			Sounds.play("tick", { pitch = 0.8 + (5 - n) * 0.12 })
			Sounds.play("landBoom", { pitch = 0.8 + (5 - n) * 0.1, volume = 0.5 })
			Effects.shake(0.15 + (5 - n) * 0.09)
		end
		return
	end
	counted = 0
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
		Billing.lines(0.6, Palette.Gold, 0.5)
		Effects.shake(0.6)
		local left = math.max(1, math.floor(((about.boost or 0) * 60 - c.t) / 60 + 0.5))
		Billing.title("WHAT A SHOW!", about.money .. "x money and " .. (about.luck or 1) .. "x luck for " .. left .. " more minutes", about.colour or Palette.Gold, true)
		Sounds.play("fanfare")
	end
	-- Midnight, in a show that counts down to it: and if the clocks somewhere have just struck it too, that's said.
	local zero = Shows.zero(plan)
	if zero and c.t >= zero and c.t < zero + 2 and rung ~= seen and c.free then
		rung = seen
		local city, year = Holidays.midnight(Workspace:GetServerTimeNow())
		Billing.title("HAPPY NEW YEAR!", if city then "Happy New Year, " .. city .. "!" else "Hello, " .. year .. "!", about.colour or Palette.Gold, true)
		Billing.lines(0.6, Palette.Gold, 0.5)
	end
	ShowScene.rockets(c.now, plan, c.t, Plot.CENTRE, 50)
end
-- And fireworks, over all of it, till the very end. (`out`: how far from the middle the nearest go up.)
function ShowScene.rockets(now: number, plan: Shows.Plan, t: number, middle: Vector3, out: number)
	if t >= plan.ends and t < plan.over - 1 and now - rockets > (if Effects.calm then 1.1 else 0.38) and S.List[plan.id].money then
		rockets = now
		local k = math.floor(now * 10)
		local a, far = k * 2.39, out + k % 7 * 14
		local at = middle + V(math.sin(a) * far, 74 + k % 5 * 12, math.cos(a) * far)
		local colour = ({ Palette.Gold, Palette.Mutation.Frozen.main, Palette.Mutation.Molten.main, Palette.Mutation.Cosmic.main, Palette.White })[k % 5 + 1]
		Effects.firework(at, colour)
		Sounds.play("landBoom", { at = at, pitch = 1.4 + k % 4 * 0.1, volume = 0.5 })
	end
end
-- One of the giants has roared. (The first one's is part of the scene.)
TitanView.onRoar = function(kind, first)
	if not near or (first and not on) then
		return
	end
	Billing.lines(if on then 1.1 else 0.8, S.Acts[kind].colour, if on then 0.55 else 0.45)
	if not on and saw then
		Billing.title(TitanView.NAMES[kind] .. "!", if S.Acts[kind].mutation then "It fires at the lights. Stand in one!" else S.Acts[kind].line, S.Acts[kind].colour, true)
		Sounds.play("reveal", { volume = 0.6 })
	end
end

function ShowScene.step(c: Now)
	local plan = c.plan
	local now = c.now
	saw, near = c.free, true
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
	if t >= CLOSE then
		act, since = about.act, t - CLOSE
	elseif t >= POWER then
		act, since = "Power", t - POWER
	end
	local lift = 0
	if about.prop == "Mega" then
		-- (It's a big one: he needs a run at it.)
		lift = 5.5 * smooth((t - (BEAT - 1.2)) / 0.9) * (if t < BEAT - 0.14 then 1 else math.max(0, (BEAT - t) / 0.14)) + (if t >= BEAT then 1.1 else 0)
	end
	local root = o.star.play(act, since, o.frame * CF(0, lift, 0), now)
	local high = (o.frame:Inverse() * root).Position.Y
	o.high = if t < CLOSE or high > o.high then math.max(high, 0) else math.max(high, o.high - math.min(o.high, 0.09))
	o.star.face(if t < POWER then "Calm" elseif t < BEAT then "Curious" else "Happy", Billing.talking(), now)
	gather(o, t, root, now, if c.camera then c.camera.CFrame.Position else root.Position)
	if t > 0.35 and once(o, "one") then
		Billing.say(about.one)
		Sounds.play("orin")
	elseif t > POWER + 0.55 and once(o, "hush") then
		Billing.say(nil)
		Sounds.play("tick", { pitch = 0.8 })
	elseif t > WIDE - 0.25 and t < title - 0.4 and once(o, "two") then
		Billing.say(about.two)
		Sounds.play("orin", { pitch = 1.12 })
	end
	if t > POWER and once(o, "close") then
		Sounds.play("riseLong", { pitch = 1, volume = 0.8 })
		Sounds.play("crumble", { pitch = 0.8, volume = 0.6 })
	end
	local stage = o.stage
	if stage then
		stage.step(t - BEAT, hit)
	end
	if hit then
		local look = AuraView.LOOKS[about.aura]
		Effects.gloom(0)
		if o.id == "Gate" then
			Effects.flare()
		else
			Effects.impact(look.main)
			Billing.lines(0.7, look.main, 0.75)
			local at = o.frame.Position
			Effects.hoop(at + V(0, 1, 0), Palette.White, 60, 0.6)
			Effects.hoop(at + V(0, 2.4, 0), look.main, 110, 0.9)
			Effects.dome(at, look.glow, 14, 0.3)
			Effects.column(at, look.glow, 1.6)
			Effects.dust(at, 26)
		end
		Effects.shake(1.4)
		Sounds.play(about.sound, { pitch = about.pitch })
		if about.sound ~= "landBoom" then
			Sounds.play("landBoom", { volume = 0.6 })
		end
	end
	-- Out over the whole island, from under him.
	if o.id ~= "Gate" then
		for k = 0, 2 do
			if t > WIDE + 0.05 + k * 0.28 and once(o, "wave" .. k) then
				Effects.hoop(Plot.CENTRE + V(0, 6 + k * 4, 0), if k == 1 then Palette.White else AuraView.LOOKS[about.aura].main, 420 + k * 90, 1.7)
				Effects.shake(0.3)
			end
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
			Effects.impact(Color3.fromRGB(196, 84, 255))
			Billing.lines(0.8, Palette.Purple, 0.7)
			Effects.ring(to, Palette.White, 46, 0.7, GateView.FRAME.Rotation * CFrame.Angles(math.pi / 2, 0, 0))
			Effects.dome(to, Color3.fromRGB(150, 230, 255), 26, 0.6)
			Butterflies.burst(to, 18, 2, 4)
			Effects.shake(1.3)
			Sounds.play("reveal")
		end
	end
	if t > title and once(o, "title") then
		Billing.say(nil)
		if o.id == "Gate" then
			Billing.title("SHE'S AWAKE!", "Vespera's gate is open", Palette.Purple)
		else
			local list = S.List[o.id]
			local opens = Shows.first(o.id)
			local first = if opens then S.Acts[opens] else nil
			Billing.title(list.name, if list.money then list.money .. "x MONEY, " .. (list.luck or 1) .. "x LUCK, MUTATED PETS" elseif first then first.line else "", list.colour or (if first then first.colour else Palette.Gold))
		end
		Sounds.play("landBoom", { pitch = 1.15 })
		Sounds.play("fanfare")
		Effects.shake(0.9)
		Billing.lines(0.45, Palette.White, 0.5)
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
