--!strict
-- Cuddle: one of your pets, up close, and your own hand. Every hair on it is a hair of its own that bends the
-- way it's stroked and springs back; it leans into the hand, shuts its eyes, purrs, rolls over to have its belly
-- rubbed, and each has a place it likes best. Nothing's won or lost here, and nothing's asked for.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Look = require(script.Parent.Parent.UI.Look)
local PetView = require(script.Parent.Parent.Views.PetView)
local Host = require(script.Parent.Host)
local Set = require(script.Parent.Set)

local Cuddle: any = { name = "Cuddle" }

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local SOFT: Kit.Look = { shadow = false }
local sin, cos, abs, clamp, pi = math.sin, math.cos, math.abs, math.clamp, math.pi

local FOV = 24
local TALL = 3.6 -- how high they sit
local HAIRS = { 330, 220 } -- on a computer, and on a phone or tablet
local REACH = 0.62 -- how far round the hand the fur feels it
local PINK = rgb(255, 92, 122)

-- (No fur on these: scales, skin, shell, light.)
local BARE: { [string]: boolean } = { whale = true, kraken = true, manta = true, jelly = true, axolotl = true, dragon = true, glacier = true, turtle = true, qilin = true, piglet = true }
-- What fur grows on, by the name of the part.
local FURRY: { [string]: boolean } = { Head = true, Cheeks = true, Body = true, Belly = true, Breast = true, Shoulder = true, Mask = true, Patch = true, Stripe = true, Spot = true, Neck = true, Down = true, Ruff = true, Wool = true, Mane = true }
-- What a hand feels, that is; the rest (eyes, whiskers, what's floating round it) it goes through.
local AIR: { [string]: boolean } = { Whisker = true, Aura = true, Light = true, Lash = true, Glint = true, Lid = true, Feeler = true, Flame = true, Aurora = true, Cloud = true, Star = true }

-- The places there are, what each is called, and which joints it's on.
local SPOTS = { "top", "cheek", "chin", "ears", "belly", "back" }
local CALLED: { [string]: string } = { top = "head scratches", cheek = "cheek rubs", chin = "chin scratches", ears = "ear rubs", belly = "belly rubs", back = "back rubs" }

type Hair = { part: BasePart, on: BasePart, rest: CFrame, long: number, lift: number, side: number, up: number, vs: number, vu: number, ruffle: number }
type Feel = { part: BasePart, joint: string }
type Touch = { part: BasePart, joint: string, at: Vector3, normal: Vector3, zone: string }

local host: Host.Host? = nil
local set: Set.Scene? = nil
local pet: Set.Puppet? = nil
local who: Host.Mine? = nil
local size = 1
local feels: { Feel } = {}
local nose: BasePart?, head: BasePart? = nil, nil
local places: { [string]: number } = {} -- how much of each there is to be got at, from the front
local hairs: { Hair } = {}
local hand: { model: Instance, palm: { { part: BasePart, off: CFrame } }, fingers: { { joints: { CFrame }, parts: { BasePart }, long: { number }, thumb: boolean } } }? = nil
local press_: BasePart? = nil -- the dark under the hand
local parts: { [string]: any } = {}
local hearts: { { t: Frame, big: number, x: number, y: number, age: number, by: number } } = {}
local purr: Sound? = nil
local buzz: any = nil

-- The finger (or the mouse): where it is on the picture, -1 to 1 each way, and whether it's down.
local finger = { x = 0, y = 0, down = false, seen = false, since = 0, moved = 0 }
local touch: Touch? = nil
local last: Vector3? = nil
local stroke = Vector3.zero
local handAt = CF(0, 0, 0)
local reach = 0 -- how near the hand is: 0 out of the picture, 1 on the fur
local arm = 1 -- which side it comes from
local off = 0 -- how long since it was last on it

-- How it feels about it.
local state = { joy = 0, calm = 0, shut = 0, glad = 1, time = 0, lean = 0, leanV = 0, tilt = 0, nod = 0, roll = 0, rolled = false, rubbed = {} :: { [string]: number }, love = 0, full = false, boops = 0, boop = 9, sneeze = 9, kick = 0, idle = 0, flick = 0, asleep = false, squash = 0, squashV = 0, told = {} :: { [string]: boolean }, tick = 0 }

local function favourite(mine: Host.Mine): string
	local there: { string } = {}
	for _, zone in SPOTS do
		if (places[zone] or 0) >= 4 then
			table.insert(there, zone)
		end
	end
	if #there == 0 then
		return "back"
	end
	local n = 0
	for k = 1, #mine.id do
		n += string.byte(mine.id, k) * k
	end
	return there[(n + mine.uid) % #there + 1]
end

-- Rays, and what they hit --------------------------------------------------------------------------------

-- Everything on it is an egg of some sort: where a ray first meets one, and which way that faces.
local function meet(p: BasePart, from: Vector3, way: Vector3): (number?, Vector3?)
	local cf, r = p.CFrame, p.Size / 2
	local o, d = cf:PointToObjectSpace(from) / r, cf:VectorToObjectSpace(way) / r
	local a, b, c = d:Dot(d), 2 * o:Dot(d), o:Dot(o) - 1
	local under = b * b - 4 * a * c
	if under < 0 then
		return nil, nil
	end
	local t = (-b - math.sqrt(under)) / (2 * a)
	if t < 0 then
		return nil, nil
	end
	local at = o + d * t
	return t, cf:VectorToWorldSpace(at / r).Unit
end
local function cast(list: { Feel }, from: Vector3, way: Vector3): (Feel?, Vector3, Vector3)
	local best, found, normal = math.huge, nil :: Feel?, V(0, 1, 0)
	for _, f in list do
		if f.part.Transparency < 0.5 then
			local t, n = meet(f.part, from, way)
			if t and n and t < best then
				best, found, normal = t, f, n
			end
		end
	end
	return found, if found then from + way * best else from, normal
end
local function ray(x: number, y: number): (Vector3, Vector3)
	local s = set :: Set.Scene
	local cf = s.camera.CFrame
	local t = math.tan(math.rad(s.camera.FieldOfView / 2))
	return cf.Position, cf:VectorToWorldSpace(V(x * t * s.wide, y * t, -1)).Unit
end

-- Which place on it this is. (By where it is on its head, or its body: they're all built differently.)
local function zoneOf(f: Feel, at: Vector3): string
	local p = pet :: Set.Puppet
	local n = nose
	if n and (at - n.CFrame.Position).Magnitude < math.max(n.Size.X, n.Size.Y) * 0.5 + 0.16 * size then
		return "nose"
	elseif f.joint == "earL" or f.joint == "earR" or f.part.Name == "Ear" then
		return "ears"
	end
	local root = p.view.rig.root.CFrame
	local h = head
	if h then
		local r = h.Size / 2
		local d = root:VectorToObjectSpace(at - h.CFrame.Position)
		if f.joint == "head" or (d / math.max(r.X, r.Y)).Magnitude < 1.1 then
			return if d.Y > r.Y * 0.34 then "top" elseif d.Y < -r.Y * 0.5 then "chin" else "cheek"
		end
	end
	if string.sub(f.joint, 1, 3) == "leg" or string.sub(f.joint, 1, 3) == "arm" or f.part.Name == "Foot" or f.part.Name == "Paw" then
		return "paw"
	elseif f.part.Name == "Belly" or f.part.Name == "Breast" then
		return "belly"
	end
	local flat = root:PointToObjectSpace(at)
	return if f.joint == "body" and flat.Z < -0.1 * size and abs(flat.X) < 0.45 * size then "belly" else "back"
end
local function under(x: number, y: number): Touch?
	local from, way = ray(x, y)
	local f, at, normal = cast(feels, from, way)
	return if f then { part = f.part, joint = f.joint, at = at, normal = normal, zone = zoneOf(f, at) } else nil
end

-- What it's made of --------------------------------------------------------------------------------------

local function grow(world: Instance, p: Set.Puppet, id: string, many: number)
	table.clear(hairs)
	if BARE[id] then
		return
	end
	local root = p.view.rig.root.CFrame
	local neck = p.view.neck or CF(0, 1.9 * size, 0)
	local face = (root * neck).Position + V(0, -0.25, -1.1) * size
	local bird = false
	for _, f in feels do
		bird = bird or f.part.Name == "Beak" or f.part.Name == "Bill"
	end
	local random = Random.new(7)
	-- (Nothing hangs in its eyes, or over its nose.)
	Set.shut(p, 0)
	local keep: { { at: Vector3, r: Vector3 } } = {}
	local eyes = p.eyes
	if eyes then
		for _, e in eyes.parts do
			if e.part.Name == "Eye" then
				table.insert(keep, { at = (root * eyes.weld.C0 * CF(e.mid)).Position, r = V(e.size.X * 0.62, e.size.Y * 0.6, 1) })
			end
		end
	end
	for _, d in p.view.model:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "Nose" or d.Name == "Blush" or d.Name == "Brow" or d.Name == "Tongue" or d.Name == "Beak") then
			table.insert(keep, { at = d.CFrame.Position, r = V(d.Size.X * 0.6, d.Size.Y * 0.7, 1) })
		end
	end
	local function covers(at: Vector3): boolean
		for _, k in keep do
			local d = (at - k.at) / k.r
			if d.X * d.X + d.Y * d.Y < 1 and at.Z < k.at.Z + 0.6 * size then
				return true
			end
		end
		return false
	end
	-- (Rays in from all round the front of it: wherever one lands on fur there's a hair, the colour of what it
	-- landed on, so markings are markings in the fur too.)
	local function round(middle: Vector3, tries: number, most: number)
		local got = 0
		for k = 0, tries - 1 do
			local y = 1 - (k + 0.5) / tries * 1.86
			local a = k * 2.399963
			local r = math.sqrt(1 - y * y)
			local way = V(cos(a) * r, y, sin(a) * r)
			if way.Z < 0.34 and got < most then
				local from = middle + way * 4 * size
				local f, at, n = cast(feels, from, -way)
				if f and FURRY[f.part.Name] and f.part.Material ~= Enum.Material.Neon then
					-- (A stripe's only a line on it: its hair lies the way the rest of it does.)
					if f.part.Name == "Stripe" or f.part.Name == "Spot" or f.part.Name == "Patch" then
						n = (n + way * 2.5).Unit
					end
					-- (Away from the nose, and down.)
					local g = (at - face) * 0.55 + V(0, -0.8, 0.12) * size
					g = g - n * g:Dot(n)
					if g.Magnitude > 0.05 then
						local long = (if bird then 0.3 else 0.36) * random:NextNumber(0.85, 1.2) * size
						if covers(at) or covers(at + g.Unit * long * 0.45) or covers(at + g.Unit * long * 0.85) then
							continue
						end
						local tone = f.part.Color
						local light = random:NextNumber(-0.035, 0.06)
						local part: BasePart = Kit.egg(world, "Hair", V((if bird then 0.19 else 0.085) * size, 0.05 * size, long), CF(), Palette.shade(tone, light), SOFT)
						local rest = f.part.CFrame:ToObjectSpace(CFrame.lookAt(at, at + g.Unit, n))
						table.insert(hairs, { part = part, on = f.part, rest = rest, long = long, lift = random:NextNumber(0.03, 0.12), side = 0, up = 0, vs = 0, vu = 0, ruffle = random:NextNumber(-0.12, 0.12) })
						got += 1
					end
				end
			end
		end
	end
	round((root * neck).Position, math.floor(many * 1.6), math.floor(many * 0.62))
	round(root.Position + V(0, p.view.top * 0.3, 0), math.floor(many * 1.5), math.floor(many * 0.42))
end

-- The player's own hand: palm down on -Y, fingers along -Z.
local function handOf(world: Instance, skin: Color3)
	local m = Kit.model(world, "Hand")
	local h = { model = m :: Instance, palm = {} :: { { part: BasePart, off: CFrame } }, fingers = {} :: any }
	local pale = Palette.shade(skin, 0.08)
	local function add(name: string, sz: Vector3, off: CFrame, c: Color3)
		local part: BasePart = Kit.egg(m, name, sz, CF(), c, SOFT)
		table.insert(h.palm, { part = part, off = off })
	end
	add("Palm", V(1.0, 0.36, 0.9), CF(0, 0.19, 0.3), skin)
	add("Palm", V(0.86, 0.4, 1.1), CF(0, 0.2, 0.56), skin)
	add("Heel", V(0.7, 0.42, 0.7), CF(0, 0.22, 0.88), skin)
	add("Base", V(0.4, 0.34, 0.72), CF(-0.34, 0.17, 0.52) * A(0, 0.4, 0), skin)
	-- (Knuckles, and the cords that run back from them.)
	for k = 1, 4 do
		local x = -0.34 + (k - 1) * 0.225
		add("Knuckle", V(0.22, 0.17, 0.24), CF(x, 0.27, 0.02 + abs(k - 2.4) * 0.05), pale)
		add("Cord", V(0.1, 0.1, 0.62), CF(x * 0.86, 0.325 - abs(k - 2.5) * 0.02, 0.34) * A(-0.03, -x * 0.34, 0), pale)
	end
	add("Wrist", V(0.68, 0.52, 1.1), CF(0, 0.27, 1.18) * A(-0.14, 0, 0), skin)
	local arm_: BasePart = Kit.cylinder(m, "Arm", 0.56, 2.1, CF(), skin, SOFT)
	table.insert(h.palm, { part = arm_, off = CF(0, 0.52, 2.2) * A(-0.22, 0, 0) * A(0, pi / 2, 0) })
	add("Cuff", V(1.02, 0.9, 0.62), CF(0, 0.7, 3.02) * A(-0.22, 0, 0), Palette.shade(Look.VIOLET, 0.2))
	add("Sleeve", V(1.16, 1.02, 3.4), CF(0, 1.02, 4.5) * A(-0.22, 0, 0), Look.VIOLET)
	for k = 1, 4 do
		local x = -0.34 + (k - 1) * 0.225
		local long = ({ 0.3, 0.36, 0.34, 0.27 })[k]
		local f = { joints = { CF(x, 0.2, -0.02 + abs(k - 2.4) * 0.05) * A(0, (2.5 - k) * 0.07, 0) }, parts = {} :: { BasePart }, long = { long, long * 0.84, long * 0.72 }, thumb = false }
		for n = 1, 3 do
			f.parts[n] = Kit.egg(m, "Finger", V(0.235 - n * 0.012, 0.225 - n * 0.012, f.long[n] * 1.5), CF(), if n == 3 then pale else skin, SOFT)
		end
		f.parts[4] = Kit.egg(m, "Nail", V(0.13, 0.05, 0.15), CF(), Palette.shade(skin, 0.4):Lerp(rgb(255, 196, 200), 0.35), SOFT)
		table.insert(h.fingers, f)
	end
	local t = { joints = { CF(-0.42, 0.16, 0.5) * A(0, 0.86, 0) }, parts = {} :: { BasePart }, long = { 0.34, 0.3 }, thumb = true }
	for n = 1, 2 do
		t.parts[n] = Kit.egg(m, "Thumb", V(0.27 - n * 0.015, 0.25 - n * 0.015, t.long[n] * 1.5), CF(), if n == 2 then pale else skin, SOFT)
	end
	table.insert(h.fingers, t)
	return h
end
-- `curl`: how far its fingers bend round what they're on. `scratch`: how they're moving.
local function poseHand(at: CFrame, curl: number, scratch: number, time: number)
	local h = hand
	if not h then
		return
	end
	-- (Their right from the right, and their left from the left: the same hand, seen in a mirror.)
	local left = arm < 0
	local function mirror(c: CFrame): CFrame
		if not left then
			return c
		end
		local x, y, z, a, b, c_, d, e, f_, g, i, j = c:GetComponents()
		return CFrame.new(-x, y, z, a, -b, -c_, -d, e, f_, -g, i, j)
	end
	for _, p in h.palm do
		p.part.CFrame = at * mirror(p.off)
	end
	for k, f in h.fingers do
		local j = at * mirror(f.joints[1])
		local bend = if f.thumb then curl * 0.45 else curl + sin(time * 17 + k * 0.9) * scratch * 0.26
		for n, long in f.long do
			j *= A(-bend * (if n == 1 then 0.7 else 1), 0, 0)
			f.parts[n].CFrame = j * CF(0, 0, -long / 2)
			j *= CF(0, 0, -long)
			if n == #f.long and f.parts[n + 1] then
				f.parts[n + 1].CFrame = j * CF(0, 0.085, 0.07)
			end
		end
	end
end

-- The room, and one of them in it -----------------------------------------------------------------------

local function frame()
	local s = set :: Set.Scene
	-- (Near enough that it's most of what there is to see; on its side there's room for its ears and its feet.)
	local high = if s.wide > 1 then TALL * 1.3 else math.max(TALL * 1.55, 3.7 / s.wide)
	local far = Set.back(high, FOV)
	s.camera.CFrame = CFrame.lookAt(V(0, TALL * 0.62 + 0.9, far), V(0, TALL * (if s.wide > 1 then 0.47 else 0.56), 0))
end
local function settle(h: Host.Host)
	local s = set :: Set.Scene
	local mine = h.pet()
	who = mine
	if pet then
		pet.view.model:Destroy()
	end
	for _, one in hairs do
		one.part:Destroy()
	end
	table.clear(hairs)
	table.clear(feels)
	local m = Set.measure(mine.id)
	size = TALL / math.max(m.top, m.across * 1.9)
	local p = Set.pet(s.world, mine.id, mine.finish, size, false, true)
	pet = p
	Set.pose(p, A(0, pi, 0), 0, 0)
	-- What there is to feel, and which joint each bit is on.
	local names: { [number]: string } = {}
	for name, j in p.view.rig.joints do
		local k = Set.which(p, j.weld.Part1 :: BasePart)
		if k then
			names[k] = name
		end
	end
	local function feel(part: BasePart, joint: string?)
		if joint ~= "eyes" and joint ~= "ring" and joint ~= "aura" and joint ~= "orbit" and joint ~= "shaft" and joint ~= "halo" and not AIR[part.Name] and part.Transparency < 0.5 and math.min(part.Size.X, part.Size.Y, part.Size.Z) > 0.08 * size then
			table.insert(feels, { part = part, joint = joint or "body" })
		end
	end
	for k, one in p.first do
		feel(one.part, names[k])
	end
	for _, one in p.second do
		feel(one.part, names[one.on])
	end
	nose, head = nil, nil
	for _, d in p.view.model:GetDescendants() do
		if d:IsA("BasePart") then
			if (d.Name == "Nose" or d.Name == "Beak" or d.Name == "Bill") and not nose then
				nose = d
			elseif d.Name == "Head" and (not head or d.Size.X > head.Size.X) then
				head = d
			end
		end
	end
	-- (Where there is to stroke it. The place it likes best is one of these.)
	table.clear(places)
	for a = 0, 23 do
		for b = 0, 15 do
			local t = under((b / 7.5 - 1) * math.min(0.8, 0.5 / s.wide), 0.85 - a / 23 * 1.6)
			if t then
				places[t.zone] = (places[t.zone] or 0) + 1
			end
		end
	end
	-- (Built facing away, and posed facing us: hairs are put in where they stand when it faces away.)
	Set.pose(p, CF(), 0, 0)
	grow(p.view.model, p, mine.id, HAIRS[if h.touch then 2 else 1])
	Set.pose(p, A(0, pi, 0), 0, 0)
	state.joy, state.calm, state.shut, state.roll, state.rolled, state.love, state.full, state.asleep, state.boops, state.idle, state.time = 0, 0, 0, 0, false, 0, false, false, 0, 0, 0
	table.clear(state.rubbed)
	touch, last = nil, nil
	parts.who.Text = Pets.title(mine.id, mine.finish)
	parts.hint.Text = if state.told[mine.id] then "Loves " .. CALLED[favourite(mine)] else "Find its favourite spot"
end

local function heart(big: number)
	local h = host
	if not h then
		return
	end
	for _, one in hearts do
		if one.age > 1.3 then
			one.age, one.by = 0, math.random() * 2 - 1
			one.x = 0.5 + finger.x * 0.5 + (math.random() - 0.5) * 0.12
			one.y = 0.5 - finger.y * 0.5 - 0.06
			one.big = (if h.wide then 20 else 26) * big
			return
		end
	end
end
local function say(text: string)
	parts.say.Text = text
	parts.say.Visible = true
	parts.sayAge = 0
end

-- The finger, down and up again. `x`, `y`: -1 to 1, from the middle, up being up.
local function point(x: number, y: number)
	finger.x, finger.y, finger.seen = x, y, true
end
local function down()
	finger.down, finger.since, finger.moved = true, 0, 0
	last = nil
	if state.asleep then
		state.asleep = false
		state.calm = 0.5
	end
end
local function up()
	if finger.down and touch and finger.since < 0.3 and finger.moved < 0.25 and touch.zone == "nose" then
		-- Boop.
		state.boops += 1
		state.boop = 0
		state.squashV = -1.6
		say("boop")
		if host then
			host.sound("pop", { pitch = 1.5 })
		end
		if state.boops % 3 == 0 then
			state.sneeze = 0
		end
	end
	finger.down = false
	last = nil
end

function Cuddle.open(h: Host.Host)
	host = h
	pet = nil
	table.clear(hairs)
	local small = h.wide
	local back = Look.box(h.screen, "Room", UDim2.fromScale(1, 1), nil, Look.WHITE)
	Look.shade(back, rgb(86, 62, 104), rgb(238, 178, 142))
	-- (A lamp, somewhere behind it, out of focus.)
	for k, g in { { 0.16, 0.24, 0.52, 0.86 }, { 0.16, 0.24, 0.3, 0.8 }, { 0.86, 0.16, 0.3, 0.9 }, { 0.92, 0.42, 0.2, 0.92 } } do
		local side = h.size.Y * g[3]
		local glow = Look.box(back, "Glow" .. k, UDim2.fromOffset(side, side), UDim2.fromScale(g[1], g[2]), rgb(255, 224, 178), g[4])
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		Look.round(glow, -1)
	end
	local s = Set.scene(back, "Lap", FOV, h.size.X / h.size.Y)
	s.frame.Ambient = Color3.fromRGB(176, 160, 172)
	s.frame.LightColor = Color3.fromRGB(255, 236, 210)
	s.frame.LightDirection = V(0.6, -1, -0.9)
	set = s
	-- A cushion, with a seam and four buttons, sunk where it's sat on.
	Kit.egg(s.world, "Cushion", V(8.6, 1.9, 5.4), CF(0, -0.8, 0), rgb(150, 118, 196), SOFT)
	Kit.egg(s.world, "Seam", V(8.75, 0.26, 5.52), CF(0, -0.78, 0), rgb(196, 168, 230), SOFT)
	Kit.egg(s.world, "Dent", V(3.6, 0.3, 2.8), CF(0, 0.05, 0.1), rgb(126, 96, 174), SOFT)
	hand = handOf(s.world, h.skin)
	poseHand(CF(0, -60, 0), 0.2, 0, 0)
	press_ = Kit.egg(s.world, "Press", V(0.8, 0.16, 1), CF(0, -60, 0), rgb(40, 20, 44), { shadow = false, fade = 0.75 })
	frame()

	parts.who = Look.text(h.screen, "Who", if small then 20 else 24, true)
	parts.who.Position = if small then UDim2.fromOffset(12, 50) else UDim2.fromOffset(0, 48)
	parts.who.Size = if small then UDim2.fromOffset(176, 26) else UDim2.new(1, 0, 0, 28)
	Look.outline(parts.who, 2.5)
	-- How it's going: a heart that fills up.
	local bar = Look.box(h.screen, "Bar", UDim2.fromOffset(if small then 150 else 180, 14), if small then UDim2.fromOffset(100, 80) else UDim2.new(0.5, 0, 0, 78), Look.NIGHTEST, 0.25)
	bar.AnchorPoint = Vector2.new(0.5, 0)
	Look.round(bar, -1)
	Look.edge(bar, Look.WHITE, 2)
	parts.fill = Look.box(bar, "Fill", UDim2.fromScale(0, 1), nil, PINK)
	Look.round(parts.fill, -1)
	parts.hint = Look.text(h.screen, "Hint", if small then 14 else 16, true)
	parts.hint.AnchorPoint = Vector2.new(0.5, 1)
	parts.hint.Position = if small then UDim2.new(0.5, 0, 1, -8) else UDim2.new(0.5, 0, 1, -26)
	parts.hint.Size = UDim2.new(1, -136, 0, 24)
	Look.outline(parts.hint, 2)
	parts.say = Look.text(h.screen, "Say", if small then 26 else 32, true)
	parts.say.AnchorPoint = Vector2.new(0.5, 0.5)
	parts.say.Position = UDim2.fromScale(0.5, if small then 0.8 else 0.86)
	parts.say.Size = UDim2.new(1, -10, 0, 44)
	parts.say.Visible = false
	parts.sayAge = 9
	Look.outline(parts.say, 3)
	table.clear(hearts)
	for k = 1, 8 do
		local t = Look.heart(h.screen, "Heart" .. k, 26, PINK)
		t.Visible = false
		hearts[k] = { t = t, big = 26, x = 0, y = 0, age = 9, by = 0 }
	end

	local pad = Instance.new("TextButton")
	pad.Name = "Touch"
	pad.Text = ""
	pad.AutoButtonColor = false
	pad.BackgroundTransparency = 1
	pad.Size = UDim2.fromScale(1, 1)
	pad.Parent = h.screen
	local function where(input: InputObject)
		local at, over = pad.AbsolutePosition, pad.AbsoluteSize
		if over.X > 0 then
			local was = Vector2.new(finger.x, finger.y)
			point((input.Position.X - at.X) / over.X * 2 - 1, 1 - (input.Position.Y - at.Y) / over.Y * 2)
			if finger.down then
				finger.moved += (Vector2.new(finger.x, finger.y) - was).Magnitude
			end
		end
	end
	local function pointer(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
	end
	pad.InputBegan:Connect(function(input)
		if pointer(input) then
			where(input)
			down()
		end
	end)
	pad.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
			where(input)
		end
	end)
	pad.InputEnded:Connect(function(input)
		if pointer(input) then
			up()
		end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			finger.seen = false
		end
	end)

	-- The next one along.
	local list = h.pets()
	if #list > 1 then
		local function go(by: number)
			local now = 1
			for k, one in list do
				if who and one.id == who.id and one.finish == who.finish then
					now = k
				end
			end
			h.choose(list[(now - 1 + by) % #list + 1])
			settle(h)
		end
		for _, side in { -1, 1 } do
			local b = Look.button(h.screen, if side < 0 then "Before" else "After", UDim2.fromOffset(48, 48), Look.VIOLET, if side < 0 then "<" else ">", 24, function()
				go(side)
			end)
			b.AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 1)
			b.Position = UDim2.new(if side < 0 then 0 else 1, -side * 12, 1, -14)
		end
	end
	purr = h.loop("purr", h.screen)
	pcall(function()
		-- (A phone that can, purrs too.)
		local e = (Instance.new :: any)("HapticEffect")
		e.Type = (Enum :: any).HapticEffectType.UIHover
		e.Parent = h.screen
		buzz = e
	end)
	settle(h)
end

-- What it does about being touched there.
local function feel(t: Touch, speed: number, dt: number)
	local h, mine = host :: Host.Host, who :: Host.Mine
	local zone = t.zone
	local gentle = clamp(speed / 1.2, 0, 1) * (1 - clamp((speed - 14) / 14, 0, 0.8))
	local best = zone == favourite(mine)
	state.rubbed[zone] = (state.rubbed[zone] or 0) + gentle * dt
	state.idle = 0
	local good = gentle * (if zone == "nose" or zone == "paw" then 0.4 elseif best then 1.9 else 1)
	state.joy = math.min(1, state.joy + good * dt * 0.55)
	state.calm = math.min(1, state.calm + good * dt * 0.09)
	state.love = math.min(1, state.love + good * dt * 0.068)
	state.tick += good * dt
	if state.tick > (if h.calm() then 1.6 else 0.75) then
		state.tick = 0
		heart(if best then 1.25 else 0.9)
	end
	if best and not state.told[mine.id] and (state.rubbed[zone] or 0) > 1.6 then
		state.told[mine.id] = true
		say("That's the spot!")
		parts.hint.Text = "Loves " .. CALLED[zone]
		h.sound("settle", { pitch = 1.25, volume = 0.6 })
	end
	if zone == "belly" and not state.rolled and (state.rubbed.belly or 0) > 1.3 and not BARE[mine.id] then
		-- It rolls right over, to have all of it done.
		state.rolled = true
		h.sound("land", { volume = 0.35 })
	end
	if (best or zone == "belly") and gentle > 0.5 and (state.rubbed[zone] or 0) > 2 then
		state.kick = math.min(1, state.kick + dt * 3)
	end
	if zone == "ears" then
		state.flick = math.min(1, state.flick + dt * 4)
	end
	if state.love >= 1 and not state.full then
		state.full = true
		say(Pets.title(mine.id, mine.finish) .. " loves you")
		h.sound("winBig", { volume = 0.3 })
		h.score("cuddles", 1)
		for _ = 1, 5 do
			heart(1.4)
		end
	end
end

local function hairStep(dt: number)
	local s = pet
	if not s then
		return
	end
	local at = if touch and finger.down and reach > 0.85 then touch.at else nil
	local near = REACH * size
	local v = stroke
	local go = clamp(v.Magnitude / 2, 0, 1)
	local way = if v.Magnitude > 0.05 then v.Unit else Vector3.zero
	for _, h in hairs do
		local base = h.on.CFrame * h.rest
		local wantS, wantU, stiff = 0, 0, 70
		if at then
			local d = (base.Position - at).Magnitude
			if d < near then
				local w = 1 - (d / near) ^ 2
				local inway = base:VectorToObjectSpace(way)
				-- (Along it: flat. Across it: over to that side. Against it: it stands up, and stays up a while.)
				wantS = -inway.X * w * 1.15 * go
				wantU = (if inway.Z > 0 then inway.Z * 0.85 else inway.Z * 0.1) * w * go - w * 0.06
				h.ruffle += (clamp(inway.Z * 0.4 - inway.X * 0.2, -0.3, 0.42) - h.ruffle) * math.min(1, dt * 4 * w * go)
				stiff = 260
			end
		end
		h.vs += ((wantS + h.ruffle * 0.5 - h.side) * stiff - h.vs * 13) * dt
		h.vu += ((wantU + math.max(0, h.ruffle) * 0.6 - h.up) * stiff - h.vu * 13) * dt
		h.side = clamp(h.side + h.vs * dt, -1.3, 1.3)
		h.up = clamp(h.up + h.vu * dt, -0.3, 1.3)
		h.ruffle -= h.ruffle * math.min(1, dt * 0.16)
		h.part.CFrame = base * A(h.lift + h.up, h.side, 0) * CF(0, 0, -h.long * 0.42)
	end
end

function Cuddle.step(now: number, dt_: number)
	local h, s, p, mine = host, set, pet, who
	if not h or not s or not p or not mine then
		return
	end
	local dt = math.min(dt_, 1 / 20)
	finger.since += dt
	state.idle += dt

	-- Where the hand is on it.
	local was = touch
	touch = if finger.seen then under(finger.x, finger.y) else nil
	off = if touch then 0 else off + dt
	if not touch and was and finger.down and finger.seen and off < 0.35 then
		-- (It lifts its chin, or turns its head, and the finger's over nothing for a moment: the hand stays where
		-- it was, that far away, rather than letting go.)
		local from, way = ray(finger.x, finger.y)
		touch = { part = was.part, joint = was.joint, at = from + way * (was.at - from).Magnitude, normal = was.normal, zone = was.zone }
	end
	local on = finger.down and touch ~= nil
	if on and touch then
		local move = if last then (touch.at - last) / math.max(dt, 1 / 240) else Vector3.zero
		-- (A finger that's left one part of it for another, a long way off, hasn't stroked what's between.)
		if move.Magnitude > 60 then
			move = Vector3.zero
		end
		stroke = stroke:Lerp(move, math.min(1, dt * 14))
		last = touch.at
		feel(touch, stroke.Magnitude, dt)
	else
		stroke = stroke:Lerp(Vector3.zero, math.min(1, dt * 8))
		last = nil
	end
	reach += ((if on then 1 elseif finger.seen and touch then 0.55 else 0) - reach) * math.min(1, dt * (if on then 16 else 7))

	-- How it feels, wearing off.
	state.joy = math.max(0, state.joy - dt * (if on then 0.04 else 0.22))
	state.calm = math.max(0, state.calm - dt * (if on then 0 else 0.03))
	state.kick = math.max(0, state.kick - dt * 1.6)
	state.flick = math.max(0, state.flick - dt * 2.5)
	state.boop += dt
	state.sneeze += dt
	if state.rolled and state.idle > 4 then
		state.rolled = false
		state.rubbed.belly = 0
	end
	if state.calm > 0.85 and state.idle > 1.5 and state.boop > 6 then
		state.asleep = true
	end
	if state.idle > 25 then
		state.asleep = false
	end
	state.time += dt * (1 - state.calm * 0.35 - (if state.asleep then 0.2 else 0))
	state.roll += ((if state.rolled then 1 else 0) - state.roll) * math.min(1, dt * 5)
	local r = state.roll

	-- It leans into it. (A weight on a spring: it comes back past the middle, a little.)
	local side, toward = 0, 0
	if on and touch then
		side = clamp(touch.at.X / size, -1, 1)
		toward = clamp((touch.at.Y / size - 1.9) * 0.5, -0.4, 0.5)
	end
	state.leanV += (((if on then -side * 0.11 else 0) - state.lean) * 60 - state.leanV * 9) * dt
	state.lean += state.leanV * dt
	state.squashV += ((if on then 0.035 else 0) - state.squash) * 160 * dt - state.squashV * 11 * dt
	state.squash += state.squashV * dt
	local head = on and touch ~= nil and (touch.zone == "top" or touch.zone == "cheek" or touch.zone == "chin" or touch.zone == "ears")
	state.tilt += ((if head then side * 0.42 else 0) - state.tilt) * math.min(1, dt * 6)
	state.nod += ((if head and touch and touch.zone == "chin" then 0.42 elseif head then 0.16 + toward * 0.1 elseif state.asleep then -0.42 else 0) - state.nod) * math.min(1, dt * 4)

	local you: Vector3? = nil
	if not state.asleep and r < 0.3 then
		-- (It watches the hand come; once it's being stroked, it's looking at you.)
		you = if finger.seen and touch and not on then handAt.Position + V(0, 0, 1.5) else s.camera.CFrame.Position * V(0.2, 0.55, 1)
	end
	-- (Shaken by it: a purr is 25 times a second.)
	local content = if on then math.min(1, state.joy * 1.3) elseif state.asleep then 0.5 else state.joy
	local shake = if h.calm() then 0 else content * 0.006 * size
	local root = CF(sin(now * 157) * shake, 0, 0) * CF(0, r * 0.35 * size, r * 0.9 * size) * A(r * -0.95, 0, state.lean) * A(0, pi, 0)
	PetView.pose(p.view, root, state.time, 0, you)
	local view = p.view
	-- Its head, pushed up into the hand.
	if view.neck then
		local neck = view.neck
		local ah = if state.sneeze < 0.7 then state.sneeze / 0.7 * 0.35 elseif state.sneeze < 0.95 then -0.5 else 0
		local pull = if state.boop < 0.4 then sin(state.boop / 0.4 * pi) * 0.12 else 0
		local about = neck * CF(state.tilt * -0.12 * size, 0, pull * size) * A(state.nod + ah, 0, state.tilt) * neck:Inverse()
		for _, j in view.head do
			j.weld.C0 = about * j.weld.C0
		end
	end
	local joints = view.rig.joints
	local ear = sin(now * 34) * state.flick * 0.16 + state.flick * 0.2
	for _, side_ in { 1, -1 } do
		local j = joints[if side_ > 0 then "earL" else "earR"]
		if j then
			-- (Laid back a little, when it's happy.)
			j.weld.C0 *= A(-state.joy * 0.2, 0, side_ * (ear + state.joy * 0.14))
		end
	end
	if joints.tail and view.gait ~= "swim" then
		joints.tail.weld.C0 *= A(0, sin(now * (6 + state.joy * 8)) * state.joy * 0.45, 0)
	end
	-- Its feet: in the air, or one of them thumping away by itself.
	for k, name in { "legFL", "legFR", "legBL", "legBR", "armL", "armR" } do
		local j = joints[name]
		if j then
			local thump = if k == 4 or (k == 3 and r > 0.3) then sin(now * 30) * state.kick * 0.5 else 0
			j.weld.C0 *= A(-r * 0.5 + r * sin(now * 2.4 + k) * 0.14 + thump, 0, 0)
		end
	end
	Set.settle(p)
	-- Breathing, and giving where it's pressed.
	local breath = sin(state.time * 2.2)
	for _, one in feels do
		local n = one.part.Name
		if n == "Body" or n == "Belly" then
			one.part.CFrame *= CF(0, breath * 0.012 * size, -breath * 0.02 * size)
		end
		if on and touch and one.part == touch.part then
			one.part.CFrame -= touch.normal * clamp(state.squash, -0.05, 0.08) * size
		end
	end
	local blink = (now * 0.27) % 1 < 0.03
	local want = if state.asleep then 1 elseif state.boop < 0.5 then 0 elseif state.sneeze < 1 then 1 elseif head and state.joy > 0.12 then 1 elseif r > 0.5 or state.joy > 0.55 then 1 elseif on then 0.35 elseif blink then 1 else state.calm * 0.3
	state.shut += (want - state.shut) * math.min(1, dt * (if blink then 30 else 9))
	Set.shut(p, state.shut, if state.asleep then -1 else 1)
	if state.sneeze - dt < 0.72 and state.sneeze >= 0.72 then
		say("achoo!")
		h.sound("pop", { pitch = 0.8 })
	end
	hairStep(dt)

	-- The hand itself, laid along what it's on.
	local far = s.camera.CFrame
	local target: CFrame
	if touch then
		if abs(touch.at.X) > 0.25 * size then
			arm += ((if touch.at.X > 0 then 1 else -1) - arm) * math.min(1, dt * 7)
		end
		local n = (touch.normal + far.RightVector * arm * 0.12 + V(0, 0.1, 0.1)).Unit
		-- (Fingers pointing up from below; but over the top of its head the arm comes in level, not across its face.)
		local neck = if view.neck then view.neck.Y / size else 1.9
		local along = V(-arm * 0.92, clamp(0.42 - (touch.at.Y / size - neck) * 1.3, -0.3, 0.42), -0.25)
		along = (along - n * along:Dot(n))
		along = if along.Magnitude > 0.05 then along.Unit else V(0, 1, 0)
		local gap = (1 - reach) * 1.5 + 0.02
		target = CFrame.lookAt(touch.at + n * gap * size, touch.at + n * gap * size + along, n)
	else
		target = CFrame.lookAt(V(arm * 3.4, 0.4, 2.4), V(arm * 2, 1.4, 1.4), V(0, 1, 0.4))
	end
	if finger.seen or on then
		handAt = if (handAt.Position - target.Position).Magnitude > 6 then target else handAt:Lerp(target, math.min(1, dt * 22))
	else
		-- (Taken away, out of the picture.)
		handAt = handAt:Lerp(CFrame.lookAt(V(arm * 5.5, -1.6, 3), V(arm * 3, 0.5, 1), V(0, 1, 0)), math.min(1, dt * 5))
	end
	poseHand(handAt * CF(0, 0, 0.26), 0.16 + reach * 0.24, if on then clamp(stroke.Magnitude / 5, 0, 1) else 0, now)
	if press_ then
		press_.CFrame = if touch and reach > 0.3 then CFrame.lookAt(touch.at, touch.at + handAt.LookVector, touch.normal) * CF(0, -0.02, 0.2) else CF(0, -60, 0)
		press_.Transparency = 1 - reach * 0.26
	end

	-- What's heard, and felt.
	if purr then
		if content > 0.12 and not purr.Playing then
			purr:Play()
		elseif content < 0.02 and purr.Playing then
			purr:Stop()
		end
		purr.Volume += (math.max(0, content - 0.08) * 1.6 - purr.Volume) * math.min(1, dt * 2.5)
		purr.PlaybackSpeed = 1.08 - size * 0.04 - state.calm * 0.06
	end
	if buzz and on and content > 0.3 and (now * 3.2) % 1 < dt * 3.2 then
		pcall(function()
			buzz:Play()
		end)
	end

	-- And what's written.
	parts.fill.Size = UDim2.fromScale(clamp(state.love, 0.02, 1), 1)
	if parts.sayAge < 1.6 then
		parts.sayAge += dt
		local x = parts.sayAge :: number
		parts.say.TextTransparency = clamp((x - 1.1) / 0.45, 0, 1)
		local stroke_ = parts.say:FindFirstChildOfClass("UIStroke")
		if stroke_ then
			stroke_.Transparency = parts.say.TextTransparency
		end
		parts.say.Visible = x < 1.55
	elseif state.asleep then
		parts.say.Text, parts.say.TextTransparency, parts.say.Visible = "zzz", 0.25, true
		local stroke_ = parts.say:FindFirstChildOfClass("UIStroke")
		if stroke_ then
			stroke_.Transparency = 0.25
		end
	else
		parts.say.Visible = false
	end
	for _, one in hearts do
		one.age += dt
		local x = one.age / 1.3
		one.t.Visible = x < 1
		if x < 1 then
			one.t.Position = UDim2.fromScale(one.x + one.by * 0.05 * x + sin(x * 7) * 0.012, one.y - x * 0.26)
			local big = one.big * (if x < 0.12 then x / 0.12 elseif x > 0.75 then (1 - x) / 0.25 else 1)
			one.t.Size = UDim2.fromOffset(big, big)
		end
	end
end

function Cuddle.close()
	if purr then
		purr:Destroy()
	end
	if set then
		Set.away(set)
	end
	host, set, pet, who, hand, press_, purr, buzz, touch, last = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
	finger.down, finger.seen = false, false
	table.clear(hairs)
	table.clear(feels)
	table.clear(hearts)
	table.clear(parts)
end

function Cuddle.peek()
	return { state = state, touch = touch, hairs = hairs, feels = feels, finger = finger, feel = under, places = places, point = point, down = down, up = up, favourite = if who then favourite(who) else nil, reach = reach, hand = handAt, purr = purr, pet = pet }
end

return Cuddle
