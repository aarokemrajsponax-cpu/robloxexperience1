--!strict
-- One of the owner's shows, over wherever this player is (the island, an arena or Vespera's Domain): the sky it
-- brings, the lights on the ground that say where something will land, what lands there, and the money that falls
-- in the gold rain. When and where all of it is comes from Shared/Shows, so everyone sees the same; what it does
-- to anybody's pets is the server's (Services/Shows), and this only draws it. Where there's a battle on, that's
-- still what's seen: the giants keep off, less comes down, and it doesn't shake the screen as hard.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Shows = require(ReplicatedStorage.Shared.Shows)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Skies = require(script.Parent.Parent.Fx.Skies)
local SkyKit = require(script.Parent.Parent.Fx.SkyKit)
local Strikes = require(script.Parent.Parent.Fx.Strikes)
local Look = require(script.Parent.Parent.UI.Look)
local Mood = require(script.Parent.Mood)
local Shaft = require(script.Parent.Shaft)
local TitanView = require(script.Parent.TitanView)

local S = Config.Shows
local ShowView = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon
local WHITE = Palette.White
local C = Plot.CENTRE -- (the middle of wherever this player is: ShowView.place)
local place = "home"
-- How much room the giants leave a battle. (Hers has a palace and islands round it.)
local ROOM: { [string]: TitanView.Room } = {
	arena = { least = 205, swing = 36, sink = 0 },
	domain = { least = 340, swing = 0, sink = 40 },
}

local root: Folder? = nil
local function home(): Folder
	local f = root
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Show"
	new.Parent = Workspace
	root = new
	return new
end
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

---------------------------------------------------------------------------------------------------
-- The sky
---------------------------------------------------------------------------------------------------
type Thing = { part: BasePart, base: CFrame, fade: number, wheel: number?, axis: CFrame?, wave: number?, colour: Color3, cloud: boolean?, beams: { Beam }? }
type Sky = { kind: string, folder: Folder, things: { Thing }, here: number, going: boolean, live: ((n: SkyKit.Now) -> ())?, t: number, began: number, act: Shows.Act? }
local skies: { Sky } = {}
local lit = 0 -- lightning in the clouds
local litAt = C

local function rise(kind: string, began: number, act: Shows.Act?)
	for _, s in skies do
		s.going = true
	end
	local sky = Skies[kind]
	if not sky then
		return
	end
	SkyKit.C = C
	local folder = Instance.new("Folder")
	folder.Name = kind
	local s: Sky = { kind = kind, folder = folder, things = {}, here = 0, going = false, t = 0, began = began, act = act }
	sky.build(function(p, how)
		local h: any = how or {}
		table.insert(s.things, { part = p, base = p.CFrame, fade = p.Transparency, wheel = h.wheel, axis = h.axis, beams = h.beams, wave = h.wave, colour = p.Color, cloud = h.cloud })
		if p.Transparency < 1 then
			p.Transparency = 1
		end
	end)
	for _, p in SkyKit.HOLD:GetChildren() do
		p.Parent = folder
	end
	local live = sky.live
	if live then
		s.live = live(folder)
	end
	folder.Parent = home()
	table.insert(skies, s)
end

local tock = 0
local function turn(now: number, dt: number)
	lit = math.max(0, lit - dt * 5)
	tock += dt
	-- (It's all a long way off: twenty times a second is plenty.)
	local whole = tock >= 0.05
	if not whole and lit <= 0 then
		return
	end
	local step = tock
	tock = 0
	for i = #skies, 1, -1 do
		local s = skies[i]
		s.here = math.clamp(s.here + (if s.going then -step / 1.4 else step / 2.2), 0, 1)
		if s.going and s.here <= 0 then
			s.folder:Destroy()
			table.remove(skies, i)
			continue
		end
		local x = smooth(s.here)
		local moving: { BasePart }, to: { CFrame } = {}, {}
		for _, t in s.things do
			local axis = t.axis
			if t.wheel and axis then
				table.insert(moving, t.part)
				table.insert(to, axis * A(0, now * t.wheel, 0) * axis:Inverse() * t.base)
			elseif t.wheel then
				table.insert(moving, t.part)
				table.insert(to, CF(C) * A(0, now * t.wheel, 0) * CF(-C) * CF(0, (1 - x) * 40, 0) * t.base)
			elseif t.wave and t.part.Name == "Aurora" then
				table.insert(moving, t.part)
				table.insert(to, t.base * CF(0, math.sin(now * 0.7 + t.wave) * 7, math.sin(now * 0.5 + t.wave) * 10))
			end
			if t.beams then
				for _, b in t.beams do
					b.Brightness = x * (0.8 + 0.3 * math.sin(now * 1.1 + (t.wave or 0) * 1.7))
				end
			elseif s.here < 1 or s.going then
				t.part.Transparency = 1 - (1 - t.fade) * x
			end
			if t.cloud and (s.kind == "Thunder" or s.kind == "Chaos") then
				local near = math.clamp(1 - ((t.part.CFrame.Position - litAt) * V(1, 0, 1)).Magnitude / 170, 0, 1)
				t.part.Color = t.colour:Lerp(rgb(236, 232, 255), lit * near * 0.75)
			end
		end
		if #moving > 0 then
			Workspace:BulkMoveTo(moving, to, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

-- What's in the air in each, as Views/Weather takes a season.
local AIR: { [string]: any } = {}
for kind, sky in Skies do
	local colour = S.Acts[kind].colour
	AIR[kind] = { id = "Show" .. kind, air = sky.air, colour = colour, glow = colour, wraps = { colour } }
end
local up: string? = nil -- the sky that's up
function ShowView.air(): any
	return if up then AIR[up] else nil
end

---------------------------------------------------------------------------------------------------
-- The lights
---------------------------------------------------------------------------------------------------
-- (`mine`: they can get to it from where they are.)
type Lit = { light: Shows.Light, mine: boolean, folder: Folder, disc: Part, fill: Part, wall: Part, beams: { Beam }, ring: { Part }, gui: BillboardGui, count: TextLabel, line: TextLabel, said: number, inside: boolean }
local lights: { [Shows.Light]: Lit } = {}

local function shine(light: Shows.Light): Lit
	local colour = S.Acts[light.kind].colour
	local folder = Instance.new("Folder")
	folder.Name = "Light"
	local wide = S.reach * 2
	local at = CF(light.spot)
	local disc = Kit.cylinder(folder, "Disc", wide, 0.1, at * CF(0, 0.05, 0), colour, { material = NEON, fade = 0.72, shadow = false })
	local fill = Kit.cylinder(folder, "Fill", 1, 0.12, at * CF(0, 0.1, 0), colour, { material = NEON, fade = 0.4, shadow = false })
	local wall = Kit.cylinder(folder, "Wall", wide * 0.98, 3.4, at * CF(0, 1.7, 0), colour, { material = NEON, fade = 0.86, shadow = false })
	-- (And a tall soft light over it, to be seen from the far side of the island.)
	local shaft = Shaft.make(folder, colour, wide * 1.1, 64, "strong")
	Shaft.move(shaft, light.spot)
	local beams: { Beam } = {}
	for _, b in shaft.part:GetChildren() do
		if b:IsA("Beam") then
			table.insert(beams, b)
		end
	end
	local ring = Kit.ring(folder, "Edge", wide, 0.7, 0.34, at * CF(0, 0.14, 0), { WHITE, colour }, 24, { material = NEON, shadow = false })
	local gui = Instance.new("BillboardGui")
	gui.Name = "Here"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Size = UDim2.fromOffset(240, 112)
	gui.StudsOffsetWorldSpace = V(0, 10, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 260
	gui.Adornee = disc
	gui.Parent = folder
	local count = Look.text(gui, "Count", 62, true, WHITE)
	count.Size = UDim2.new(1, 0, 0, 66)
	Look.outline(count, 5)
	local line = Look.text(gui, "Line", 27, true, colour:Lerp(WHITE, 0.35))
	line.Size, line.Position = UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 68)
	Look.outline(line, 4)
	folder.Parent = home()
	return { light = light, mine = true, folder = folder, disc = disc, fill = fill, wall = wall, beams = beams, ring = ring, gui = gui, count = count, line = line, said = -1, inside = false }
end

local function shineStep(l: Lit, t: number, at: Vector3?, mine: boolean)
	local light = l.light
	local gone = t - light.at
	local left = light.lands - t
	local x = math.clamp(gone / S.light, 0, 1)
	local pop = Effects.pop(math.clamp(gone / 0.35, 0, 1))
	local inside = at ~= nil and math.abs(at.Y - light.spot.Y) < 12 and ((at - light.spot) * V(1, 0, 1)).Magnitude <= S.reach
	local wide = S.reach * 2
	l.disc.Size = V(0.1, wide * pop, wide * pop)
	local w = math.max(0.4, wide * x)
	l.fill.Size = V(0.12, w, w)
	-- (Thinner in a battle: whoever's behind it is still to be seen.)
	local thin = if place == "home" then 1 else 0.55
	l.wall.Transparency = 1 - (1 - (if inside then 0.72 else 0.86) + 0.05 * math.sin(t * 5) + 0.12 * x ^ 4) * thin
	for _, b in l.beams do
		b.Brightness = ((if inside then 1.5 else 1) + 0.2 * math.sin(t * 5) + 0.6 * x ^ 4) * thin
	end
	local turned = CF(light.spot) * CF(0, 0.14, 0) * A(0, t * (if inside then 1.4 else 0.5), 0)
	for k, p in l.ring do
		p.CFrame = turned * A(0, k / #l.ring * math.pi * 2, 0) * CF(0, if inside then 0.3 + 0.3 * math.sin(t * 8 + k) else 0, -wide / 2 * pop)
	end
	local n = math.max(1, math.ceil(left))
	if n ~= l.said or inside ~= l.inside then
		if inside and not l.inside then
			Sounds.play("portal", { pitch = 1.3, volume = 0.6 })
		elseif inside and n <= 3 then
			Sounds.play("tick", { pitch = 1.5 - n * 0.1 })
		end
		l.said, l.inside = n, inside
		l.count.Text = tostring(n)
		l.line.Text = if inside then "STAY HERE!" else "STAND HERE!"
	end
	if mine ~= l.mine then
		l.mine = mine
		l.gui.Enabled = mine
	end
	if at then
		l.gui.StudsOffsetWorldSpace = V(0, if inside then 13 else 10, 0)
	end
end

---------------------------------------------------------------------------------------------------
-- The gold rain
---------------------------------------------------------------------------------------------------
type Gold = { folder: Folder, parts: { { part: Part, off: CFrame } }, pool: Part, rang: boolean }
local coins: { [Shows.Coin]: Gold } = {}
local had: { [string]: boolean } = {} -- (by which it is, and in which part of the show)
local DROP = 1.3
local loose: { { part: Part, at: Vector3, fall: number, seed: number } } = {} -- and some that nobody can catch, far off

local function coin(spot: Vector3): Gold
	local folder = Instance.new("Folder")
	folder.Name = "Coin"
	local parts: { { part: Part, off: CFrame } } = {}
	local flat = A(math.pi / 2, 0, 0)
	for _, x in { { wide = 3.6, thick = 0.6, colour = Palette.Gold }, { wide = 2.9, thick = 0.7, colour = rgb(255, 232, 130) }, { wide = 2.4, thick = 0.76, colour = Palette.Gold } } do
		table.insert(parts, { part = Kit.cylinder(folder, "Gold", x.wide, x.thick, CF(spot), x.colour, { shine = 0.12, shadow = false }), off = flat * A(0, 0, math.pi / 2) })
	end
	for k = 0, 1 do
		table.insert(parts, { part = Kit.block(folder, "Mark", V(0.95, 0.95, 0.84), CF(spot), WHITE, { material = NEON, shadow = false }), off = A(0, 0, k * math.pi / 4) })
	end
	local pool = Kit.cylinder(folder, "Pool", 5.4, 0.08, CF(spot + V(0, 0.06, 0)), Palette.Gold, { material = NEON, fade = 0.55, shadow = false })
	folder.Parent = home()
	return { folder = folder, parts = parts, pool = pool, rang = false }
end
local function coinStep(g: Gold, spot: Vector3, t: number, now: number)
	-- `t`: since it could be caught. (It lands just then.)
	local k = math.clamp(1 + t / DROP, 0, 1)
	local y = 70 * (1 - k * k) + 2.4
	if t > 0 then
		y += math.abs(math.sin(math.min(1, t / 0.7) * math.pi * 2)) * 1.8 * (1 - math.min(1, t / 0.7)) + math.sin(now * 2.4 + spot.X) * 0.25
		if not g.rang then
			g.rang = true
			Effects.sparkle(spot + V(0, 1, 0), Palette.Gold, 6, 8, 0.5)
			Sounds.play("coins", { at = spot, volume = 0.4 })
		end
	end
	-- (It winks before it goes.)
	local left = S.coinStays - t
	local hide = left < 1.6 and math.floor(left * 7) % 2 == 0
	local cf = CF(spot + V(0, y, 0)) * A(0, now * 3 + spot.X, 0)
	for _, p in g.parts do
		p.part.CFrame = cf * p.off
		p.part.Transparency = if hide then 0.7 else 0
	end
	g.pool.Transparency = if t > 0 then 0.6 + 0.15 * math.sin(now * 6) else 0.85
end
local function shower(now: number, on: boolean)
	if on and #loose == 0 then
		-- (Round a battle, not over it: there's enough falling there that can be caught.)
		local random = Random.new(31)
		local near = if place == "home" then 30 else 116
		for _ = 1, if place == "home" then 46 else 34 do
			local a, out = random:NextNumber(0, math.pi * 2), random:NextNumber(near, near + 170)
			table.insert(loose, { part = Kit.cylinder(home(), "Shower", random:NextNumber(1.6, 2.8), 0.4, CF(C), if random:NextNumber() < 0.4 then rgb(255, 232, 130) else Palette.Gold, { material = NEON, shadow = false }), at = C + V(math.sin(a) * out, 0, math.cos(a) * out), fall = random:NextNumber(46, 70), seed = random:NextNumber(0, 120) })
		end
	elseif not on and #loose > 0 then
		for _, p in loose do
			p.part:Destroy()
		end
		table.clear(loose)
	end
	for _, p in loose do
		local y = 120 - (now * p.fall + p.seed) % 120
		p.part.CFrame = CF(p.at + V(0, y, 0)) * A(now * 5 + p.seed, p.seed, 0)
	end
end
-- One of theirs: the server says so.
function ShowView.caught(n: number, kind: string, at: Vector3?)
	had[n .. kind] = true
	if at then
		Effects.coins(at, 9)
		Effects.sparkle(at, Palette.Gold, 12, 14, 0.5)
	end
end

---------------------------------------------------------------------------------------------------
-- All of it
---------------------------------------------------------------------------------------------------
local last = 0 -- how far through it everything has been set going
local playing, before = "", "" -- which one, and the last there was

local function quiet()
	for _, l in lights do
		l.folder:Destroy()
	end
	table.clear(lights)
	for _, g in coins do
		g.folder:Destroy()
	end
	table.clear(coins)
	shower(0, false)
end
-- Wherever this player is, by its name in Shared/Shows.PLACES: it's all built round the middle of that.
function ShowView.place(name: string)
	if name == place then
		return
	end
	local middle = Shows.middle(name)
	if middle ~= C then
		ShowView.clear()
		C = middle
		TitanView.place(C, if name == "home" then nil else ROOM[name] or ROOM.arena)
	else
		-- (One arena for another: it's the same sky over them both.)
		quiet()
		Strikes.clear()
	end
	place = name
	Strikes.most = if name == "home" then 14 else S.Away.strikes
end
function ShowView.where(): string
	return place
end
-- They've gone somewhere else: none of it comes along.
function ShowView.clear()
	quiet()
	Strikes.clear()
	TitanView.clear()
	for _, s in skies do
		s.folder:Destroy()
	end
	table.clear(skies)
	up = nil
	Mood.leave()
	Mood.guest(nil, 0)
	playing = ""
end

-- Which sky there should be, `t` seconds into it, and since when. (It changes in the scene at the start, as he
-- does it.)
local function part(plan: Shows.Plan, t: number): (Shows.Act?, number)
	if t >= S.beat then
		for k, act in plan.acts do
			if t < act.to then
				return act, if k == 1 then S.beat else act.from
			end
		end
	end
	return nil, 0
end
function ShowView.kind(plan: Shows.Plan, t: number): string?
	local act = part(plan, t)
	return if act then act.kind else nil
end

-- `at`: where they're standing; `eye`: where it's seen from. (`plan`: the one for this place.)
local function step(now: number, dt: number, plan: Shows.Plan?, t: number, at: Vector3?, eye: Vector3)
	local over: Shows.Act?, began = nil, 0
	if plan then
		over, began = part(plan, t)
	end
	local want = if over then over.kind else nil
	if want ~= up then
		up = want
		if want then
			rise(want, began, over)
		else
			for _, s in skies do
				s.going = true
			end
		end
	end
	if place == "home" then
		Mood.show(want, dt)
	else
		Mood.guest(want, if place == "domain" then S.Away.domain else S.Away.light)
	end
	turn(now, dt)
	local zero = if plan then Shows.zero(plan) else nil
	for _, s in skies do
		s.t = if s.going then s.t + dt else t - s.began
		if s.live then
			s.live({ now = now, dt = dt, t = s.t, long = if s.act then s.act.to - s.began else S.act, here = smooth(s.here), eye = eye, calm = Effects.calm, place = place, act = s.act, began = s.began, zero = if zero then zero - t else nil })
		end
	end
	TitanView.step(now, plan, t, eye)
	if not plan then
		if playing ~= "" then
			playing = ""
			quiet()
		end
		Strikes.step(now, eye)
		return
	end
	local id = plan.id .. plan.ends
	if playing ~= id then
		playing = id
		last = t
		quiet()
		if before ~= id then
			before = id
			table.clear(had)
		end
	end
	local hushed = Shows.hushed(place)
	local waiting = Shows.waiting(place, at or eye)
	-- (A screen that froze doesn't make up for it all at once.)
	local from = math.max(last, t - 1)
	last = math.max(last, t)
	local rain = false
	for _, act in plan.acts do
		if t < act.from - 3 or t > act.to + S.coinStays then
			continue
		end
		rain = rain or (act.kind == "Gold" and t > act.from and t < act.to)
		for _, light in act.lights do
			local l = lights[light]
			-- (Whoever's waiting sees what lands on the floor as well, but it's not for them.)
			local mine = waiting == (light.wait == true)
			local seen = not hushed and (mine or waiting)
			if seen and t >= light.at and t < light.lands then
				if not l then
					l = shine(light)
					lights[light] = l
				end
				shineStep(l, t, at, mine)
			elseif l then
				l.folder:Destroy()
				lights[light] = nil
			end
			local falls = Strikes.falls(light.kind)
			if seen and light.lands - falls > from and light.lands - falls <= t then
				Strikes.add(light.kind, light.spot, now + (light.lands - t))
				TitanView.fire(light.kind, light.spot)
			end
		end
		for k, l in act.loose do
			local falls = Strikes.falls(l.kind)
			if Effects.calm and k % 2 == 0 then
				continue
			end
			if l.at - falls > from and l.at - falls <= t then
				Strikes.add(l.kind, l.spot, now + (l.at - t))
			end
			if l.at > from and l.at <= t and (l.kind == "Thunder") then
				lit, litAt = if Effects.calm then 0.4 else 1, l.spot
				-- (Nothing takes their eye off the ground while she's about.)
				if place ~= "domain" then
					Mood.flash(if Effects.calm then 0.04 elseif place == "home" then 0.16 else 0.08)
				end
			end
		end
		for n, c in act.coins do
			local g = coins[c]
			if t >= c.at - DROP and t < c.at + S.coinStays and not hushed and waiting == (c.wait == true) and not had[n .. act.kind] then
				if not g then
					g = coin(c.spot)
					coins[c] = g
				end
				coinStep(g, c.spot, t - c.at, now)
			elseif g then
				g.folder:Destroy()
				coins[c] = nil
			end
		end
	end
	shower(now, rain)
	Strikes.step(now, eye)
end
function ShowView.step(now: number, dt: number, plan: Shows.Plan?, t: number, at: Vector3?, eye: Vector3)
	Effects.share = if place == "home" then 1 else S.Away.shake
	step(now, dt, plan, t, at, eye)
	Effects.share = 1
end

-- It has landed on somebody's pet: on the roof over it, and through that on to the pet itself.
function ShowView.struck(kind: string, base: number, stand: CFrame?, now: number)
	local over = Plot.frame(base) * V(0, 26, -50)
	if kind ~= "Chaos" then
		Strikes.add(kind, over, now + Strikes.falls(kind))
		lit, litAt = 1, over
		if stand then
			Strikes.add(kind, stand.Position, now + Strikes.falls(kind) + 0.1, true)
		end
	end
end

-- The nearest light they could stand in, for the way to it on the ground.
function ShowView.nearest(at: Vector3, t: number): (Shows.Light?, number)
	local best: Shows.Light?, gap = nil, math.huge
	for light, l in lights do
		if not l.mine then
			continue
		end
		local far = ((light.spot - at) * V(1, 0, 1)).Magnitude
		-- (Not one they'd be too late for.)
		if far < gap and far / 16 < light.lands - t + 1 then
			best, gap = light, far
		end
	end
	return best, gap
end

return ShowView
