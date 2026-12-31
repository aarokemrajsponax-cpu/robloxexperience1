--!strict
-- The last of a new player's five stars, and everything a battle is, in under a minute. The raccoon comes
-- back through the skylight, and this time what's over his head is the prize Orin was keeping for them. They
-- hit him till he drops it, pick it up, and hold on to it till zero while he comes back for it: the same
-- buttons in the same places as up in the arena (UI/Hud), and the same things happen when they're pressed. So
-- by the time they get up there, they've done all of it once, and won.
--
-- It's on their own screen only, and it can't be lost: he can bite, but not take it. What it was all for is
-- the server's to give (Services/Bases, ASK.practice), and it only ever gives it once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local First = require(ReplicatedStorage.Shared.First)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Music = require(script.Parent.Parent.Fx.Music)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Caper = require(script.Parent.Parent.UI.Caper)
local Surround = require(script.Parent.Parent.UI.Surround)
local Cue = require(script.Parent.Parent.UI.Cue)
local Hud = require(script.Parent.Parent.UI.Hud)
local Look = require(script.Parent.Parent.UI.Look)
local CocoonView = require(script.Parent.Parent.Views.CocoonView)
local HomeView = require(script.Parent.Parent.Views.HomeView)
local OrinView = require(script.Parent.Parent.Views.OrinView)
local PetView = require(script.Parent.Parent.Views.PetView)
local PrizeView = require(script.Parent.Parent.Views.PrizeView)
local Rays = require(script.Parent.Parent.Views.Rays)
local Scarf = require(script.Parent.Parent.Views.Scarf)
local SidekickView = require(script.Parent.Parent.Views.SidekickView)
local Poses = require(script.Parent.Poses)

local Practice = {}
-- (Set by Controllers/Home.) They've held on to it till zero: tell the server.
Practice.onWon = function() end
Practice.onStart = function() end -- (and this too) here he comes
Practice.calm = false

local V = Vector3.new
local F, C = Config.First, Config.Contest
local ME = "practice" -- who they are to Controllers/Poses while it's on
local SIZE = 2 -- the raccoon
-- Places, all from the middle of the front of the base (Shared/Plot).
local GLASS, SPOT, OUT = V(4, 21.4, -46), V(0, 1, -43), V(1, 21.4, -53) -- in through the skylight, down here, and out again
local LEFT, RIGHT, FRONT, BACK = -14, 12, -28, -54 -- the open floor he keeps to
local FEET = 1 -- how high he stands on it (his own middle's a little under it)
local FLOOR = Plot.FLOOR
-- The film: down through the glass, look what he's got, and the camera back round behind them.
local SLAM, NAME, TURN, FILM = 0.36, 0.62, 1.95, 2.5
local WAIT = 1.6 -- what comes before it gets this long to finish (Orin gets most of the way through a sentence)
-- The chase.
local RUN, REEL, TIRED = 19, 0.5, 12 -- how fast he runs, how long a blow stops him, and when he's had enough of it
local SHY = 1.3 -- somebody right beside him for this long, and he's off again
local DASHES = 2 -- but only this often between one blow and the next
-- And with the cocoon in their hands.
local CHARGE, NEAR = 13, 7 -- how fast he comes, and where he stops to jump
local WIND = { 1.75, 1.15 } -- how long he crouches first: the first time there's time to read what to do
local BITE, LEAST, MEND = 34, 12, 7 -- what a bite takes off their grip, what's always left of it, and what comes back a second
local AGAIN = 2.6 -- seconds from one shove to the next
local REACH = C.grabReach - 0.3

type Stage = "film" | "chase" | "loose" | "hold" | "won"
type Act = "wait" | "dash" | "reel" | "fly" | "down" | "charge" | "wind" | "lunge" | "back" | "leave" | "gone"
type Fight = {
	stage: Stage,
	at: number, -- when that began (all of it by the fight's own clock, which stops while a menu's open)
	now: number,
	frame: CFrame,
	rarity: string,
	weapon: string,
	folder: Folder,
	him: PetView.View,
	scarf: Scarf.Scarf,
	egg: CocoonView.View,
	rays: Rays.Rays,
	mark: BillboardGui,
	pips: BillboardGui,
	pip: { Frame },
	act: Act,
	actAt: number,
	from: Vector3,
	to: Vector3,
	long: number,
	pos: Vector3, -- where he is, on the floor of the base
	look: Vector3, -- and which way he faces
	stepped: number, -- how far he's run
	hits: number,
	misses: number, -- since the last of them
	hitAt: number,
	dashes: number,
	besideFor: number, -- seconds they've been right by him, or by what he dropped
	begun: number, -- when the film was over
	swingAt: number,
	landAt: number?,
	shoveAt: number,
	shoveLand: number?,
	shoves: number,
	winds: number,
	drop: Vector3, -- where it landed
	popped: Vector3, -- and where it came from
	grabAt: number?,
	held: number, -- seconds they've held it
	grip: number,
	told: number, -- the last whole second that was said
	eye: CFrame?, -- where the camera was before the film...
	stood: Vector3, -- ...and where they were
	beat: number,
	puff: number,
	pant: number,
	last: Vector3,
	asked: number,
	nest: number?, -- which nest it's going to
	homeAt: number?,
	homeFrom: Vector3,
	away: boolean, -- he's gone
}
local fight: Fight? = nil
local quiet = 0 -- how long there's been nothing in the way of it beginning
local filmed = false -- (the film's only once a visit)
local touch = false
local kept: { [number]: boolean } = {} -- the nests that had something in them before

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function flat(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end
local function inside(p: Vector3): Vector3
	return V(math.clamp(p.X, LEFT, RIGHT), FEET, math.clamp(p.Z, BACK, FRONT))
end
local function unit(v: Vector3, or_: Vector3): Vector3
	local l = flat(v)
	return if l.Magnitude > 0.05 then l.Unit else or_
end

---------------------------------------------------------------------------------------------------
-- What anybody else may ask
---------------------------------------------------------------------------------------------------
function Practice.on(): boolean
	return fight ~= nil
end
-- The camera isn't theirs yet.
function Practice.filming(): boolean
	local f = fight
	return f ~= nil and f.stage == "film" and f.eye ~= nil
end
-- He's got the prize off its stand (Views/PrizeView).
function Practice.took(): boolean
	local f = fight
	return f ~= nil and not (f.stage == "film" and f.now - f.at < SLAM)
end
-- There's something to press: the fight's own screen is up.
function Practice.fighting(): boolean
	local f = fight
	return f ~= nil and (f.stage == "chase" or f.stage == "loose" or f.stage == "hold" or (f.stage == "won" and f.now - f.at < 0.9))
end
-- Where there's something to run to, and how high over it an arrow should hang. nil: nowhere.
function Practice.spot(): (Vector3?, number)
	local f = fight
	if f and f.stage == "chase" then
		return f.frame * V(f.pos.X, FLOOR, f.pos.Z), f.him.top + 7.5
	elseif f and f.stage == "loose" then
		return f.frame * V(f.drop.X, FLOOR, f.drop.Z), 7
	end
	return nil, 0
end
-- (For tests, and for Orin.)
function Practice.peek(): any
	local f = fight
	return if f then { stage = f.stage, act = f.act, hits = f.hits, held = f.held, grip = f.grip, shoves = f.shoves, him = f.frame * V(f.pos.X, FLOOR, f.pos.Z), drop = f.frame * V(f.drop.X, FLOOR, f.drop.Z) } else nil
end

---------------------------------------------------------------------------------------------------
-- Him
---------------------------------------------------------------------------------------------------
local function act(f: Fight, what: Act, to: Vector3?, long: number?)
	f.act, f.actAt = what, f.now
	f.from, f.to, f.long = f.pos, to or f.pos, long or 0
end

local function middle(f: Fight): Vector3
	return f.frame * V(f.pos.X, FLOOR + 3, f.pos.Z)
end

-- Somewhere else in the room, away from them and not past them.
local function elsewhere(f: Fight, you: Vector3): Vector3
	local best, most = inside(f.pos), -math.huge
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2 + f.hits
		local p = inside(f.pos + V(math.cos(a), 0, math.sin(a)) * 12)
		local way = flat(p - f.pos)
		local far = way.Magnitude
		-- (How close to them he'd pass.)
		local along = if far > 0.1 then math.clamp(flat(you - f.pos):Dot(way) / (far * far), 0, 1) else 0
		local pass = flat(you - (f.pos + way * along)).Magnitude
		local score = math.min(flat(p - you).Magnitude, 15) + math.min(far, 12) * 0.8 - math.max(0, 6 - pass) * 2.5
		if score > most then
			best, most = p, score
		end
	end
	return best
end

-- A blow, a shove: up and over, and down on his back.
local function sendOff(f: Fight, way: Vector3, far: number, long: number)
	act(f, "fly", inside(f.pos + way * far), long)
	Effects.dust(f.frame * V(f.pos.X, FLOOR, f.pos.Z), 8)
end

-- Where he is and how he's standing, this frame. (`you`: where they are, on the floor of the base.)
local function acted(f: Fight, dt: number, you: Vector3): (CFrame, number)
	local t = f.now - f.actAt
	local to = unit(you - f.pos, f.look)
	local up, pitch, roll, joy, spin = 0, 0, 0, 0, 0
	local turn = 9
	local tired = f.stage == "chase" and f.now - f.at > TIRED
	if f.act == "wait" then
		-- (Hopping from foot to foot with it: come on, then.)
		f.look = f.look:Lerp(to, math.min(1, dt * turn))
		if tired or f.stage == "loose" then
			pitch, joy = -0.12 + math.sin(t * 7) * 0.06, 0
			roll = if f.stage == "loose" then math.sin(t * 5) * 0.16 else 0
		else
			up, roll, joy = math.abs(math.sin(t * 5.2)) * 0.95, math.sin(t * 5.2) * 0.13, 1
		end
	elseif f.act == "dash" then
		local x = if f.long > 0 then math.min(1, t / f.long) else 1
		local p = f.from:Lerp(f.to, x)
		f.stepped += flat(p - f.pos).Magnitude
		f.look = f.look:Lerp(unit(f.to - f.from, to), math.min(1, dt * 14))
		f.pos = p
		up, pitch, roll, joy = math.abs(math.sin(f.stepped * 0.62)) * 1.3, -0.28, math.sin(f.stepped * 0.62) * 0.17, 0.7
		if x >= 1 then
			act(f, "wait")
		end
	elseif f.act == "reel" then
		local x = math.min(1, t / 0.16)
		f.pos = f.from:Lerp(f.to, 1 - (1 - x) ^ 2)
		local left = 1 - math.min(1, t / REEL)
		pitch, roll = 0.42 * left, math.sin(f.now * 60) * 0.16 * left
	elseif f.act == "fly" then
		local x = if f.long > 0 then math.min(1, t / f.long) else 1
		f.pos = f.from:Lerp(f.to, x)
		up, spin = math.sin(x * math.pi) * 6, x * math.pi * 3.5
		if x >= 1 then
			local p = f.frame * V(f.pos.X, FLOOR, f.pos.Z)
			Effects.dust(p, 13)
			Effects.ring(p + V(0, 0.3, 0), Palette.White, 14, 0.35)
			Effects.shake(0.45)
			Sounds.play("landBoom", { volume = 0.8, pitch = 1.1 })
			act(f, "down", nil, if f.stage == "loose" then 2.4 else 1.25)
		end
	elseif f.act == "down" then
		-- (Flat on his back, paws in the air; and up again.)
		local rise = smooth((t - f.long + 0.35) / 0.35)
		pitch, up = 1.5 * (1 - rise), 1.5 * (1 - rise)
		roll = math.sin(f.now * 11) * 0.13 * (1 - rise)
		if t >= f.long then
			act(f, if f.stage == "hold" then "charge" else "wait")
		end
	elseif f.act == "charge" then
		local gap = flat(you - f.pos)
		f.look = f.look:Lerp(to, math.min(1, dt * 10))
		if gap.Magnitude > NEAR then
			local p = f.pos + gap.Unit * math.min(gap.Magnitude - NEAR + 0.2, CHARGE * dt)
			-- (He stays indoors: whoever takes it outside just has him at the door.)
			p = V(math.clamp(p.X, -31, 31), FEET, math.clamp(p.Z, -74, -22))
			f.stepped += flat(p - f.pos).Magnitude
			f.pos = p
			up, pitch, roll, joy = math.abs(math.sin(f.stepped * 0.62)) * 1.2, -0.3, math.sin(f.stepped * 0.62) * 0.17, 0.4
		else
			f.winds += 1
			act(f, "wind", nil, WIND[math.min(f.winds, #WIND)])
			Sounds.play("notice", { pitch = 1.15 })
		end
	elseif f.act == "wind" then
		-- (Down on his haunches, shaking: there's no missing what's coming.)
		f.look = to
		local x = math.min(1, t / f.long)
		up, pitch, roll = -0.25 * x, -0.2 - 0.3 * x, math.sin(f.now * 46) * 0.05 * (0.4 + x)
		if flat(you - f.pos).Magnitude > NEAR + 5 then
			act(f, "charge")
		elseif x >= 1 then
			act(f, "lunge", nil, 0.2)
			Sounds.play("dash", { pitch = 1.1 })
		end
	elseif f.act == "lunge" then
		local x = math.min(1, t / f.long)
		local at = f.from + unit(you - f.from, to) * math.max(0, flat(you - f.from).Magnitude - 2.2)
		f.pos = f.from:Lerp(V(at.X, FEET, at.Z), x)
		up, pitch = math.sin(x * math.pi) * 1.9 + x * 1.2, -0.6
		if x >= 1 then
			-- Got them: a good shake of it, but it stays where it is.
			f.grip = math.max(LEAST, f.grip - BITE)
			Surround.burst(Surround.BAD, 0.6, 0.6)
			local p = f.frame * V(you.X, FLOOR + 5, you.Z)
			Effects.word("CHOMP!", p + V(0, 3.4, 0), Palette.Red, 44)
			Effects.bits(p, { Palette.White, Palette.Yellow }, 9, 20, 0.6, 0.5)
			Effects.shake(0.6)
			Hud.hurt(0.8, 0)
			Sounds.play("hit_Bat", { pitch = 0.8 })
			Sounds.play("body")
			act(f, "back", f.pos + unit(f.pos - you, -to) * 7.5, 0.42)
		end
	elseif f.act == "back" then
		local x = math.min(1, t / f.long)
		f.pos = f.from:Lerp(f.to, x)
		f.look = to
		up = math.sin(x * math.pi) * 2.6
		if t >= f.long + 0.55 then
			act(f, "charge")
		end
	elseif f.act == "leave" then
		-- Not fair! (And out by the way he came in.)
		local k = (t - 0.75) / 0.85
		if k <= 0 then
			f.look = to
			up, roll = math.abs(math.sin(t * 13)) * 1.1, math.sin(t * 26) * 0.12
		elseif k < 1 then
			local p = (f.frame * V(f.from.X, FEET, f.from.Z)):Lerp(f.frame * OUT, k) + V(0, math.sin(k * math.pi) * 2, 0)
			if f.now - f.puff > 0.05 then
				local mid = p + V(0, 2, 0)
				Effects.streak(f.last, mid, Palette.White, 2.4, 0.45)
				f.last, f.puff = mid, f.now
			end
			return CFrame.new(p) * CFrame.new(0, 2, 0) * CFrame.Angles(k * 17, k * 6, 0) * CFrame.new(0, -2, 0), 1
		else
			local p = f.frame * OUT
			Effects.bits(p, { Palette.White, Palette.Cloud, Palette.Glow }, 14, 18, 0.8, 0.9)
			Effects.burst(p, Palette.White, 18, 8)
			Effects.sparkle(p, Palette.White, 20, 14, 0.8)
			Effects.shake(0.4)
			Sounds.play("crack")
			f.act, f.away = "gone", true
			f.him.model:Destroy()
		end
		if k <= 0 then
			f.last = middle(f)
		end
	end
	local p = V(f.pos.X, FEET + up, f.pos.Z)
	local cf = f.frame * CFrame.lookAt(p, p + unit(f.look, V(0, 0, 1)))
	if spin ~= 0 then
		cf = cf * CFrame.new(0, 2.2, 0) * CFrame.Angles(spin, 0, 0) * CFrame.new(0, -2.2, 0)
	end
	return cf * CFrame.Angles(pitch, 0, roll), joy
end

---------------------------------------------------------------------------------------------------
-- What they do to him
---------------------------------------------------------------------------------------------------
-- `kind`: what with. `n`: how many that makes.
local function struck(f: Fight, way: Vector3)
	f.hits += 1
	f.misses, f.dashes, f.besideFor, f.hitAt = 0, 0, 0, f.now
	local n, last = f.hits, f.hits >= F.hits
	local there = middle(f)
	local world = f.frame:VectorToWorldSpace(way)
	Effects.hit(f.weapon, there, true)
	Effects.flash(f.him.model, Palette.White)
	Effects.word(if last then "BONK!!" elseif n == 1 then "BONK!" else "AGAIN!", there + V(0, 5.6, 0), Palette.Yellow, 40 + n * 10)
	Effects.bits(there, { Palette.Yellow, Palette.White }, 6 + n * 5, 18 + n * 5, 0.6, 0.7)
	Effects.shake(0.3 + n * 0.22)
	Effects.punch(0.6 + n * 0.5)
	Effects.kick(world, 0.24)
	Poses.stop(ME, if last then 0.12 else 0.06)
	-- (Each one a note higher than the last.)
	Sounds.play("hit_" .. f.weapon, { pitch = 0.95 + n * 0.09 })
	Sounds.play("body", { pitch = 0.9 + n * 0.06 })
	Sounds.play("ding", { pitch = 0.8 + n * 0.16 })
	OrinView.act("Cheer")
	local pip = f.pip[F.hits + 1 - n]
	if pip then
		pip.Visible = false
	end
	if not last then
		act(f, "reel", inside(f.pos + way * 3), REEL)
		return
	end
	-- That's done it: he goes one way, and it goes the other.
	Effects.flare()
	Effects.burst(there, Palette.Yellow, 24, 12)
	Effects.ring(there, Palette.White, 18, 0.35)
	Surround.burst(Surround.GOOD, 0.8, 0.8)
	Sounds.play("steal")
	f.popped = f.egg.rig.root.CFrame.Position
	f.stage, f.at = "loose", f.now
	f.drop = inside(f.pos)
	sendOff(f, way, 9.5, 0.7)
	f.pips.Enabled = false
end

-- Anybody who's near him, or in front of him and not too far off.
local function meets(f: Fight, you: Vector3, look: Vector3, reach: number): boolean
	local gap = flat(f.pos - you)
	return gap.Magnitude < 5.5 or (gap.Magnitude <= reach and gap.Unit:Dot(look) >= 0.1)
end

-- One of the fight's own buttons: "Hit" (which is a shove, with the cocoon in both hands) or "Grab".
function Practice.press(name: string)
	local f = fight
	if not f or not Practice.fighting() then
		return
	end
	if name == "Grab" then
		if f.stage == "loose" and not f.grabAt then
			f.grabAt = f.now
			Poses.swing(ME, "Reach")
		elseif f.stage == "chase" then
			-- (He's still got it: say what to do about that, as a real battle does.)
			Sounds.play("nope")
			Effects.word("HIT HIM TO SHAKE IT LOOSE!", f.frame * V(f.pos.X, FLOOR + f.him.top + 2, f.pos.Z), Palette.White, 24)
		end
	elseif name == "Hit" then
		if f.stage == "hold" then
			if f.now - f.shoveAt >= AGAIN then
				f.shoveAt, f.shoveLand = f.now, f.now + 0.1
				Poses.swing(ME, "shove")
			end
		else
			local w = Config.Weapons[f.weapon]
			if f.now - f.swingAt >= w.cooldown then
				f.swingAt, f.landAt = f.now, f.now + w.lands
				Poses.swing(ME, "hit")
				Sounds.play("swing_" .. f.weapon)
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The film
---------------------------------------------------------------------------------------------------
-- The camera's theirs again.
local function hand(f: Fight, camera: Camera?, at: Vector3?)
	local eye = f.eye
	if camera and eye then
		camera.CFrame = if at then eye + (at - f.stood) else eye
		camera.CameraType = Enum.CameraType.Custom
	end
	f.eye = nil
	Caper.edges(false)
	Caper.rush(0)
	Caper.unname()
end

local BEATS: { { at: number, act: (f: Fight) -> () } } = {
	{ at = 0.02, act = function(f)
		local p = f.frame * GLASS
		Effects.bits(p, { Palette.White, Palette.Cloud, Palette.Glow }, 16, 20, 0.8, 1)
		Effects.shake(0.4)
		Surround.burst(Surround.BAD, 0.7, 0.5)
		Sounds.play("crack")
	end },
	{ at = SLAM, act = function(f)
		local p = f.frame * V(SPOT.X, FLOOR, SPOT.Z)
		Surround.burst(Surround.BAD, 1, 1.3)
		Effects.dust(p, 20)
		Effects.bits(p + V(0, 1.4, 0), { Palette.White, Palette.Gold, Palette.Yellow }, 26, 30, 1.1, 1.1)
		Effects.ring(p + V(0, 0.3, 0), Palette.Yellow, 28, 0.45)
		Effects.burst(p + V(0, 3, 0), Palette.Yellow, 20, 10)
		Effects.shake(1.2)
		Sounds.play("landBoom")
		Sounds.play("crash")
	end },
	{ at = NAME, act = function(f)
		Effects.flare()
		Effects.sparkle(f.egg.rig.root.CFrame.Position, Palette.Rarity[f.rarity].glow, 26, 16, 0.9)
		Effects.shake(0.5)
		Caper.name()
		Sounds.play("go", { pitch = 0.9 })
	end },
	{ at = TURN, act = function()
		Caper.unname()
		Caper.edges(false)
		Sounds.play("rise")
	end },
}

-- Where he and it are, `t` seconds in; and where it's seen from, and how wide.
local function filmed_(f: Fight, t: number): (CFrame, number, CFrame, number)
	local land = f.frame * SPOT
	local eye = f.frame * V(-3.5, 2.6, -29)
	local facing = CFrame.lookAt(land, V(eye.X, land.Y, eye.Z))
	local him: CFrame
	if t < SLAM then
		local k = math.max(0, t) / SLAM
		him = CFrame.new((f.frame * GLASS):Lerp(land, k ^ 1.4)) * facing.Rotation * CFrame.new(0, 2.4, 0) * CFrame.Angles(-(1 - k) * 13, 0, 0) * CFrame.new(0, -2.4, 0)
	else
		-- (He's very pleased with himself.)
		local s = t - SLAM
		local down = math.max(0, 1 - s / 0.16)
		him = facing * CFrame.new(0, math.abs(math.sin(s * 8.4)) * 0.9 * math.min(1, s / 0.3), 0) * CFrame.Angles(down * -0.35, 0, math.sin(s * 8.4) * 0.12)
	end
	local over = land + V(0, f.him.top + 2.2, 0)
	local view: CFrame
	local fov = 72
	if t < 0.95 then
		view = CFrame.lookAt(eye, land + V(0, 7.6 - 1.6 * smooth(t / 0.7), 0)) * CFrame.Angles(0, 0, math.rad(4))
	else
		-- Right in on what he's holding.
		local x = smooth((t - 0.95) / 0.7)
		view = CFrame.lookAt(eye:Lerp(f.frame * V(-2.6, 5.4, -33), x), over + V(0, -1.4, 0)) * CFrame.Angles(0, 0, math.rad(4 - 8 * x))
		fov = 72 - 14 * x
	end
	return him, if t < SLAM then 1 else 0.9, view, fov
end

---------------------------------------------------------------------------------------------------
-- Beginning and ending it
---------------------------------------------------------------------------------------------------
export type Now = {
	now: number,
	dt: number,
	frame: CFrame,
	save: any,
	ready: boolean, -- nothing else has the screen, and what they were doing is done
	paused: boolean, -- a menu's open
	root: BasePart?,
	character: Model?,
	camera: Camera?,
	gui: Instance?,
	touch: boolean,
}

local function sign(folder: Instance, him: PetView.View, name: string, size: Vector2, high: number): BillboardGui
	local g = Instance.new("BillboardGui")
	g.Name = name
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Size = UDim2.fromOffset(size.X, size.Y)
	g.StudsOffsetWorldSpace = V(0, him.top + high, 0)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Enabled = false
	g.Adornee = him.rig.root
	g.Parent = folder
	return g
end

local function begin(c: Now, root: BasePart)
	local folder = Instance.new("Folder")
	folder.Name = "Practice"
	folder.Parent = Workspace
	local him = PetView.make("raccoon", folder, nil, { size = SIZE })
	SidekickView.dress(him, SIZE)
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range = Palette.Yellow, 2.2, 16
	lamp.Parent = him.rig.root
	local rarity = Config.Economy.firstPrize
	local mark = sign(folder, him, "Mark", Vector2.new(90, 90), 3)
	local t = Look.text(mark, "Text", 70, true, Palette.Red)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "!"
	Look.outline(t, 5)
	-- (What he has left in him: a red one gone for every blow.)
	local pips = sign(folder, him, "Pips", Vector2.new(150, 40), 5.4)
	local pip = {}
	for k = 1, F.hits do
		local box = Look.box(pips, "Hole" .. k, UDim2.fromOffset(26, 26), UDim2.new(0.5, (k - (F.hits + 1) / 2) * 34, 0.5, 0), Look.INK)
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		Look.round(box, -1)
		Look.edge(box, Look.WHITE, 2.5)
		local on = Look.box(box, "Pip", UDim2.new(1, -4, 1, -4), UDim2.fromOffset(2, 2), Palette.Red)
		Look.round(on, -1)
		pip[k] = on
	end
	local at = root.CFrame.Position
	local you = c.frame:PointToObjectSpace(at)
	local eye: CFrame? = nil
	local camera = c.camera
	if not filmed and camera and camera.CameraType ~= Enum.CameraType.Scriptable then
		eye = camera.CFrame
		camera.CameraType = Enum.CameraType.Scriptable
		if c.gui then
			Caper.mount(c.gui, camera.ViewportSize, "BANDIT'S BACK!", "HE TOOK YOUR PRIZE!")
			Caper.edges(true)
		end
	end
	local f: Fight = {
		stage = if eye then "film" else "chase", at = 0, now = 0, frame = c.frame, rarity = rarity,
		weapon = if Config.Weapons[c.save.weapon] then c.save.weapon else "Bat",
		folder = folder, him = him, scarf = Scarf.make(folder, SIZE / 2, 5), egg = CocoonView.make(rarity, folder), rays = Rays.make(folder, Palette.Rarity[rarity].glow),
		mark = mark, pips = pips, pip = pip,
		act = "wait", actAt = 0, from = SPOT, to = SPOT, long = 0, pos = SPOT, look = unit(you - SPOT, V(0, 0, 1)), stepped = 0,
		hits = 0, misses = 0, hitAt = 0, dashes = 0, besideFor = 0, begun = 0, swingAt = -9, landAt = nil, shoveAt = -9, shoveLand = nil, shoves = 0, winds = 0,
		drop = SPOT, popped = at, grabAt = nil, held = 0, grip = 100, told = 99,
		eye = eye, stood = at, beat = 0, puff = 0, pant = 0, last = c.frame * GLASS, asked = -9, nest = nil, homeAt = nil, homeFrom = at, away = false,
	}
	table.clear(kept)
	for _, h in c.save.hatching do
		kept[h.nest] = true
	end
	touch = c.touch
	fight = f
	Practice.onStart()
	if eye then
		filmed = true
		Effects.gloom(0.7)
		Sounds.play("comet")
		Music.duck(0.7, 2.6)
	end
end

-- Their arms, and the weapon in their hand, are Controllers/Poses' to move while they've these on them.
local function dress(f: Fight?, character: Model?)
	if not character then
		return
	end
	if f and character:GetAttribute("Fighter") == nil then
		character:SetAttribute("Fighter", ME)
		character:SetAttribute("Weapon", f.weapon)
	elseif not f and character:GetAttribute("Fighter") == ME then
		for _, name in { "Fighter", "Weapon", "Holding" } do
			character:SetAttribute(name, nil)
		end
	end
	if f and character:GetAttribute("Fighter") == ME then
		local holding = f.stage == "hold" or (f.stage == "won" and f.homeAt == nil and f.held > 0)
		if (character:GetAttribute("Holding") ~= nil) ~= holding then
			character:SetAttribute("Holding", if holding then true else nil)
		end
	end
end

local function done(character: Model?, camera: Camera?)
	local f = fight
	if f then
		fight = nil
		hand(f, camera, nil)
		Caper.clear()
		Effects.gloom(0)
		dress(nil, character)
		Cue.tag(0, 0, nil)
		if f.nest then
			HomeView.hide("nest" .. f.nest, false)
		end
		f.folder:Destroy()
	end
end
-- Gone somewhere else in the middle of it. (He'll be back.)
function Practice.stop(character: Model?)
	quiet = 0
	done(character, Workspace.CurrentCamera)
end
-- (For tests.)
function Practice.reset()
	quiet, filmed = 0, false
	done(nil, nil)
end

---------------------------------------------------------------------------------------------------
-- What to do now
---------------------------------------------------------------------------------------------------
-- Said on the fight's own screen, and which of its buttons it's about; and over whom, with which key.
type Guide = { text: string, hot: boolean, button: string?, key: string?, word: string?, over: Vector3? }
local function guide(f: Fight, you: Vector3): Guide
	local over = f.frame * V(f.pos.X, FLOOR + f.him.top + 5.4, f.pos.Z)
	if f.stage == "chase" then
		local far = flat(f.pos - you).Magnitude
		local left = F.hits - f.hits
		if far > 11 then
			return { text = if f.hits == 0 then "He's got your prize! Get him!" else "After him!", hot = true }
		end
		local how = if touch then "Tap " .. Hud.does(f.weapon) else "Click"
		return { text = if f.hits == 0 then how .. " to hit him!" elseif left == 1 then "One more hit!" else "Hit him again!", hot = true, button = "Hit", key = "CLICK", word = "HIT", over = over }
	elseif f.stage == "loose" then
		local at = f.frame * V(f.drop.X, FLOOR + 6.6, f.drop.Z)
		if flat(f.drop - you).Magnitude > REACH then
			return { text = "He dropped it! Go and get it!", hot = true }
		end
		return { text = if touch then "Tap Grab!" else "Press E to grab it!", hot = true, button = "Grab", key = "E", word = "GRAB", over = at }
	elseif f.stage == "hold" then
		local coming = f.act == "wind" or f.act == "lunge" or (f.act == "charge" and flat(f.pos - you).Magnitude < NEAR + 3)
		if coming and f.now - f.shoveAt >= AGAIN then
			return { text = if touch then "Tap Shove to push him off!" else "Click to shove him off!", hot = true, button = "Hit", key = "CLICK", word = "SHOVE", over = over }
		end
		return { text = "Hold on till zero!", hot = false }
	elseif f.stage == "won" then
		return { text = "It's yours!", hot = true }
	end
	return { text = "", hot = false }
end

-- For UI/Hud, while Practice.fighting(): the same screen as in a round, with only what there's a use for.
function Practice.view(): any
	local f = fight :: Fight
	local at = f.stood
	local g = guide(f, f.frame:PointToObjectSpace(at))
	local w = Config.Weapons[f.weapon]
	local gap = flat(f.pos - f.frame:PointToObjectSpace(at))
	local hunted = if f.stage == "hold" and (f.act == "charge" or f.act == "wind" or f.act == "lunge") then math.clamp(1.3 - gap.Magnitude / 18, 0, 1) else 0
	local side = 0
	local camera = Workspace.CurrentCamera
	if camera and gap.Magnitude > 0.1 then
		side = f.frame:VectorToWorldSpace(gap.Unit):Dot(camera.CFrame.RightVector)
	end
	return {
		phase = "Fight",
		left = if f.stage == "hold" then math.max(0.01, F.hold - f.held) else 999,
		playing = true,
		cocoons = {},
		holding = if f.stage == "hold" then { rarity = f.rarity, grip = f.grip, settled = 0 } else nil,
		near = if g.button == "Grab" then f.rarity else nil,
		weapon = f.weapon,
		health = 100,
		cooldowns = { Hit = { left = math.max(0, w.cooldown - (f.now - f.swingAt)), of = w.cooldown }, Shove = { left = math.max(0, AGAIN - (f.now - f.shoveAt)), of = AGAIN } },
		boosting = false,
		hunted = hunted,
		huntedSide = side,
		practice = true,
		keep = true,
		guide = { text = g.text, hot = g.hot, button = g.button },
	}
end

---------------------------------------------------------------------------------------------------
-- Every frame at home
---------------------------------------------------------------------------------------------------
local function won(f: Fight, at: Vector3)
	f.stage, f.at = "won", f.now
	f.grip = 100
	local top = at + V(0, 5.6, 0)
	Effects.word("IT'S YOURS!", top + V(0, 3.4, 0), Palette.Yellow, 74)
	Effects.silk(top, { Palette.Yellow, Palette.White, Palette.Rarity[f.rarity].main }, 34)
	Effects.burst(top, Palette.Yellow, 24, 12)
	Effects.ring(at - V(0, 2.6, 0), Palette.Yellow, 34, 0.7)
	Effects.firework(at + V(-7, 11, 3), Palette.Yellow)
	Effects.firework(at + V(7, 13, 2), Palette.Rarity[f.rarity].glow)
	Effects.flare()
	Effects.shake(0.8)
	Effects.punch(2.2)
	Surround.burst(Surround.GOOD, 1, 1.4)
	Sounds.play("win")
	OrinView.act("Cheer")
	act(f, "leave")
	local over = middle(f) + V(0, f.him.top + 1, 0)
	Effects.word("I'LL BE BACK!", over, Palette.White, 34)
	Practice.onWon()
	f.asked = f.now
end

-- Which nest the server has put it in, once it has. nil: it hasn't said, or there wasn't one free.
local function given(f: Fight, save: any): number?
	for _, h in save.hatching do
		if h.rarity == f.rarity and not kept[h.nest] then
			return h.nest
		end
	end
	return nil
end

function Practice.step(c: Now)
	local root = c.root
	if not fight then
		if c.save.step ~= First.FIGHT or not root then
			quiet = 0
			return
		end
		quiet = if c.ready and Practice.indoors(c.frame, root.CFrame.Position) then quiet + c.dt else 0
		if quiet < WAIT then
			return
		end
		begin(c, root)
	end
	local f = fight :: Fight
	if not root then
		return
	end
	local dt = if c.paused and f.stage ~= "film" then 0 else math.clamp(c.dt, 0, 0.1)
	f.now += dt
	local now, at = f.now, root.CFrame.Position
	local you = f.frame:PointToObjectSpace(at)
	local look = unit(f.frame:VectorToObjectSpace(root.CFrame.LookVector), V(0, 0, 1))
	local t = now - f.at
	Caper.step(c.dt)

	-- The film.
	if f.stage == "film" then
		while BEATS[f.beat + 1] and t >= BEATS[f.beat + 1].at do
			f.beat += 1
			BEATS[f.beat].act(f)
		end
		local spot, joy, view, fov = filmed_(f, t)
		PetView.pose(f.him, spot, c.now, joy)
		Scarf.step(f.scarf, f.him.rig.root.CFrame, f.him.rig.root.CFrame * (V(0.86, 1.82, 0.4) * SIZE), c.now, c.dt)
		local over = spot * CFrame.new(0, f.him.top + 2.5, 0)
		if t < SLAM + 0.16 then
			-- (Off its stand, and up over his head.)
			over = PrizeView.at(f.frame, c.now):Lerp(over, smooth((t - SLAM) / 0.16))
		end
		CocoonView.pose(f.egg, over, c.now, 1.7)
		if t < SLAM and now - f.puff > 0.045 then
			local mid = spot.Position + V(0, 2.6, 0)
			Effects.streak(f.last, mid, Palette.White, 3, 0.4)
			f.last, f.puff = mid, now
		end
		local eye, camera = f.eye, c.camera
		if camera and eye then
			local x = smooth((t - TURN) / (FILM - TURN))
			camera.CFrame, camera.FieldOfView = view:Lerp(eye + (at - f.stood), x), fov + (70 - fov) * x
			local out = (over.Position - camera.CFrame.Position).Unit
			Rays.pose(f.rays, CFrame.lookAt(over.Position + out * 2.4, camera.CFrame.Position), 12 * smooth((t - NAME) / 0.2) * (1 - smooth((t - TURN) / 0.3)), c.now * 0.5, 0)
		end
		if t >= FILM then
			hand(f, c.camera, at)
			f.stage, f.at, f.begun = "chase", now, now
			f.look = unit(you - f.pos, f.look)
			act(f, "wait")
			f.stood = at
			f.pips.Enabled = true
			Effects.gloom(0.25)
			Sounds.play("notice")
		end
		dress(f, c.character)
		return
	end
	f.stood = at

	-- (The server's had enough of waiting for it, or was asked and has given it.)
	if c.save.step ~= First.FIGHT and f.stage ~= "won" then
		f.stage, f.at = "won", now
		act(f, "leave")
	end

	-- (Not their thing? He's off, and it's theirs all the same: nobody's kept out of the battles over a raccoon.)
	if now - f.begun > F.enough and (f.stage == "chase" or f.stage == "loose") and now - f.asked > 2.5 then
		f.asked = now
		Practice.onWon()
	end

	-- What they pressed lands.
	if f.landAt and now >= f.landAt then
		f.landAt = nil
		if f.stage == "chase" then
			if f.act ~= "reel" and meets(f, you, look, Config.Weapons[f.weapon].reach + 2) then
				struck(f, unit(f.pos - you, look))
			else
				f.misses += 1
			end
		end
	end
	if f.shoveLand and now >= f.shoveLand and f.stage == "hold" then
		f.shoveLand = nil
		local gap = flat(f.pos - you)
		Effects.ring(at - V(0, 1.6, 0), Palette.White, C.shoveReach * 2.2, 0.4)
		Effects.ring(at - V(0, 1.2, 0), Palette.Sky, C.shoveReach * 1.6, 0.34)
		Sounds.play("shove")
		if gap.Magnitude < C.shoveReach + 2.5 and f.act ~= "fly" and f.act ~= "down" then
			f.shoves += 1
			sendOff(f, unit(gap, look), 15, 0.62)
			local there = middle(f)
			Effects.hit(f.weapon, there, true)
			Effects.word(if f.shoves == 1 then "NICE SHOVE!" else "GET OUT!", there + V(0, 5, 0), Palette.Yellow, 48)
			Effects.shake(0.6)
			Effects.punch(1.2)
			Sounds.play("body", { pitch = 0.85 })
			OrinView.act("Cheer")
		else
			-- (Too soon: it's ready again almost at once.)
			f.shoveAt = now - AGAIN + 0.5
		end
	end

	if f.stage == "chase" then
		-- (Nobody's let him have it for ever.)
		local tired = t > TIRED
		local beside = flat(f.pos - you).Magnitude < 7
		f.besideFor = if beside then f.besideFor + dt else 0
		if f.act == "reel" and now - f.actAt >= REEL then
			local to = elsewhere(f, you)
			act(f, "dash", to, flat(to - f.pos).Magnitude / RUN)
			Sounds.play("dash", { pitch = 1.2, volume = 0.7 })
		elseif f.act == "wait" and f.hits > 0 and not tired and f.misses < 2 and f.dashes < DASHES and f.besideFor > SHY then
			f.dashes += 1
			f.besideFor = 0
			local to = elsewhere(f, you)
			act(f, "dash", to, flat(to - f.pos).Magnitude / RUN)
			Sounds.play("dash", { pitch = 1.3, volume = 0.7 })
		end
		if t > F.tires then
			-- (Too tired to hold it up any longer.)
			f.hits = F.hits - 1
			struck(f, unit(f.pos - you, look))
		end
	elseif f.stage == "loose" then
		local near = flat(f.drop - you).Magnitude <= REACH
		-- (Whichever button it is, they're standing by it: that'll do.)
		f.besideFor = if near then f.besideFor + dt else 0
		if f.besideFor > F.beside and not f.grabAt then
			f.grabAt = now - 0.3
			Poses.swing(ME, "Reach")
		end
		if f.grabAt and now - f.grabAt > 0.22 then
			f.grabAt = nil
			if near and t > 0.45 then
				f.stage, f.at, f.held, f.grip = "hold", now, 0, 100
				f.popped = f.egg.rig.root.CFrame.Position
				if f.act == "wait" then
					act(f, "charge")
				end
				Effects.word("GOT IT!", at + V(0, 9, 0), Palette.Yellow, 50)
				Effects.ring(at - V(0, 2.6, 0), Palette.Yellow, 20, 0.4)
				Effects.sparkle(at + V(0, 5, 0), Palette.Rarity[f.rarity].glow, 20, 14, 0.8)
				Effects.punch(1)
				Sounds.play("grab")
			elseif not near then
				Sounds.play("nope")
				Effects.word("GET CLOSER!", at + V(0, 4.5, 0), Palette.White, 24)
			end
		end
	elseif f.stage == "hold" then
		f.held += dt
		f.grip = math.min(100, f.grip + MEND * dt)
		local left = math.ceil(F.hold - f.held)
		if left ~= f.told and left > 0 then
			f.told = left
			Sounds.play("tick", { pitch = if left <= 3 then 1.25 else 1 })
			if left <= 3 then
				Effects.ring(at - V(0, 2.6, 0), Palette.Yellow, 12 + (3 - left) * 4, 0.4)
			end
		end
		if f.act == "wait" then
			act(f, "charge")
		end
		if (f.act == "charge" or f.act == "wind") and now - f.pant > (if f.act == "wind" then 0.34 else 0.55) then
			f.pant = now
			Sounds.play("beat", { pitch = 1.2, volume = 0.7 })
			if f.act == "wind" then
				Effects.ring(f.frame * V(f.pos.X, FLOOR + 0.3, f.pos.Z), Palette.Red, 15, 0.4)
			end
		end
		if f.held >= F.hold then
			won(f, at)
		end
	end
	f.mark.Enabled = f.stage == "hold" and (f.act == "wind" or f.act == "charge") and not f.away

	-- Him.
	if not f.away then
		local spot, joy = acted(f, dt, you)
		if not f.away then
			PetView.pose(f.him, spot, c.now, joy)
			local body = f.him.rig.root.CFrame
			Scarf.step(f.scarf, body, body * (V(0.86, 1.82, 0.4) * SIZE), c.now, c.dt)
			-- (Seeing stars.)
			if (f.act == "down" or (f.stage == "loose" and f.act == "wait")) and now - f.pant > 0.3 then
				f.pant = now
				Effects.sparkle(body.Position + V(0, if f.act == "down" then 3 else f.him.top, 0), Palette.Yellow, 4, 6, 0.6)
			elseif (f.act == "dash" or f.act == "charge") and now - f.puff > 0.1 then
				f.puff = now
				Effects.bits(body.Position + V(0, 0.4, 0), { Palette.Cream, Palette.White }, 2, 8, 0.6, 0.4)
			end
			if f.stage == "chase" then
				CocoonView.pose(f.egg, spot * CFrame.new(0, f.him.top + 2.5, 0) * CFrame.Angles(0, 0, math.sin(now * 9) * 0.07), c.now, 1.5)
			end
		else
			Scarf.hide(f.scarf)
		end
	end

	-- And it.
	if f.stage == "loose" then
		local x = math.min(1, t / 0.5)
		local rest = f.frame * V(f.drop.X, FLOOR + 3, f.drop.Z)
		local p = f.popped:Lerp(rest, x) + V(0, math.sin(x * math.pi) * 5 + (if x >= 1 then math.sin((t - 0.5) * 3) * 0.3 else 0), 0)
		CocoonView.pose(f.egg, CFrame.new(p) * CFrame.Angles((1 - x) * 8, t * 1.2, 0), c.now, 1.7)
		if x >= 1 and f.beat < 90 then
			f.beat = 90
			Effects.ring(rest - V(0, 2.8, 0), Palette.Yellow, 18, 0.5)
			Effects.word("HE DROPPED IT!", rest + V(0, 6, 0), Palette.White, 34)
			Sounds.play("settle")
		end
	elseif f.stage == "hold" or (f.stage == "won" and f.held > 0) then
		local over = at + V(0, 5.6, 0)
		local x = smooth((if f.stage == "hold" then t else 1) / 0.2)
		if f.stage == "won" and not f.homeAt then
			-- (Asked for again, if the answer never came.)
			if c.save.step == First.FIGHT and now - f.asked > 2.5 then
				f.asked = now
				Practice.onWon()
			end
			local nest = if c.save.step ~= First.FIGHT then f.nest or given(f, c.save) else nil
			if nest and not f.nest then
				-- (It's on its way there: not there already.)
				f.nest = nest
				HomeView.hide("nest" .. nest, true)
			end
			if t > 1.5 and c.save.step ~= First.FIGHT then
				f.homeAt, f.homeFrom, f.last = now, over, over
			end
		end
		local gone = f.homeAt
		if gone then
			local k = math.min(1, (now - gone) / 0.75)
			local nest = if f.nest then f.frame * (Plot.Nests[f.nest] + V(0, 2.4, 0)) else at + V(0, 40, 0)
			local p = f.homeFrom:Lerp(nest, smooth(k)) + V(0, math.sin(k * math.pi) * 5, 0)
			CocoonView.pose(f.egg, CFrame.new(p) * CFrame.Angles(0, (1 - k) * 6, 0), c.now, 1.4)
			if now - f.puff > 0.05 and k < 1 then
				Effects.streak(f.last, p, Palette.Yellow, 1.4, 0.35)
				f.last, f.puff = p, now
			end
			if k >= 1 and f.beat < 99 then
				f.beat = 99
				Effects.column(nest - V(0, 2, 0), Palette.Yellow, 0.9)
				Effects.ring(nest - V(0, 1.6, 0), Palette.Yellow, 14, 0.45)
				Effects.sparkle(nest, Palette.White, 18, 10, 0.6)
				Sounds.play("settle")
				f.egg.built.model:Destroy()
				if f.nest then
					HomeView.hide("nest" .. f.nest, false)
				end
			end
		else
			local strain = if f.stage == "hold" then (1 - f.grip / 100) * 0.16 else 0
			CocoonView.pose(f.egg, CFrame.new(f.popped:Lerp(over, x)) * CFrame.Angles(math.sin(now * 23) * strain, now * 1.4, math.cos(now * 19) * strain), c.now, 1.6)
		end
		-- (In a light of its own, once it's theirs.)
		local eye = if c.camera then c.camera.CFrame.Position else at + V(0, 6, 16)
		local out = if (over - eye).Magnitude > 0.5 then (over - eye).Unit else V(0, 0, -1)
		Rays.pose(f.rays, CFrame.lookAt(over + out * 2.2, eye), if f.stage == "won" and not gone then 12 * Effects.pop(math.clamp(t / 0.2, 0, 1)) else 0, c.now * 0.5, 0)
	end
	dress(f, c.character)

	-- Over whatever there's something to do to: which key.
	local g = guide(f, you)
	local say = not touch and not c.paused and f.stage ~= "won" and g.key ~= nil
	Cue.tag(c.now, c.dt, if say then g.over else nil, g.key, g.word)

	if f.stage == "won" and f.away and (f.beat >= 99 or f.held == 0) then
		done(c.character, c.camera)
	end
end

-- Is this inside their base? (It doesn't begin until they are, or they'd miss it.)
function Practice.indoors(frame: CFrame, at: Vector3): boolean
	local p = frame:PointToObjectSpace(at)
	local H = Plot.HALL
	return p.Z < H.front and p.Z > H.back and math.abs(p.X) < H.right
end

return Practice
