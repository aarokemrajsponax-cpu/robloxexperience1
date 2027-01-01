--!strict
-- The way up. A glass tube comes down over the nest, and the cocoon's shot up it: out of the base and through one
-- realm after another, wearing each of them as it goes, with a luck gate at the top of every one. Nobody knows how
-- many there'll be: a gate is another realm. Then it hangs there, turns over, and comes all the way down again on
-- fire. (Shared/Climb says which realms; Views/Realms is what's in them; Controllers/Reveal does this first and
-- opens the cocoon after.)
--
-- None of it's where anybody could walk into it: it's a stage a long way over the island, on this screen only, and
-- one realm at a time is on it. The cocoon and whoever's looking move, and the realm stands still, so what it costs
-- is only what's in the picture.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Climb = require(ReplicatedStorage.Shared.Climb)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Buzz = require(script.Parent.Parent.Fx.Buzz)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Spare = require(script.Parent.Parent.Spare)
local Ascent = require(script.Parent.Parent.UI.Ascent)
local Look = require(script.Parent.Parent.UI.Look)
local CocoonView = require(script.Parent.CocoonView)
local Mood = require(script.Parent.Mood)
local RealmKit = require(script.Parent.RealmKit)
local Realms = require(script.Parent.Realms)
local Swell = require(script.Parent.Swell)

local Ride = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE = Palette.White

local OVER = 1700 -- how far over the base the stage is
local HIGH = 150 -- a realm, from its foot to its gate
local SIZE = 1.9 -- how many times its own size the cocoon is up there
local TUBE = 0.95 -- seconds in the tube
local EACH = { first = 1.35, usual = 1.12, last = 1.5, step = 0.46 } -- in a realm; the last it gets to; and in a dimension
local HANG = 0.62 -- at the top, before it turns over
local DROP = { each = 0.27, most = 2, last = 0.34 } -- coming down: a realm, all of it at most, and the last of it
local LINES = 18
local RINGS = 4 -- of light, running up the tube
local AWAY = CF(0, -440, 0)

type Leg = { kind: "tube" | "up" | "step" | "top" | "hang" | "down", name: string, long: number, gate: number }
type Stage = { realm: RealmKit.Realm, scene: RealmKit.Scene }
export type Ride = {
	home: Folder,
	base: CFrame, -- the base it's in
	stage: CFrame, -- the foot of every realm
	nest: number,
	cocoon: CocoonView.View,
	egg: Swell.Swell,
	legs: { Leg },
	k: number,
	t: number, -- in this leg, in seconds
	age: number,
	pace: number,
	rarity: string,
	luck: { gates: number, times: number, boost: number? },
	plan: Climb.Plan,
	stages: { [string]: Stage },
	on: Stage?,
	skin: { { p: BasePart, colour: Color3, material: Enum.Material, bright: number, lit: boolean } },
	worn: string,
	light: Mood.Light,
	sky: { part: BasePart, gui: SurfaceGui, fade: UIGradient, disc: { Frame }, stars: { Frame }, bands: { Frame } }?,
	lines: { { p: BasePart, at: Vector3, fast: number } },
	beam: BasePart?, core: BasePart?,
	gate: { BasePart }, sign: TextLabel?, gateAt: CFrame?,
	fire: { BasePart },
	tube: { BasePart },
	eye: Vector3?, look: Vector3,
	at: Vector3, -- where the cocoon is
	asked: number,
	gone: number, -- gates so far
	bright: number, -- a flash it would like: taken by whoever draws it
	landed: boolean,
}

local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end

---------------------------------------------------------------------------------------------------
-- Making it
---------------------------------------------------------------------------------------------------

-- `gates`, `times`, `boost`: what the server used (Shared/Luck). `short`: only a taste of it.
function Ride.make(rarity: string, id: string, luck: { gates: number, times: number, boost: number? }, base: CFrame, nest: number, home: Folder, cocoon: CocoonView.View, egg: Swell.Swell, pace: number, short: boolean?): Ride
	local plan = Climb.plan(rarity, id, luck.gates, short)
	local legs: { Leg } = { { kind = "tube", name = "", long = TUBE, gate = 0 } }
	for k, name in plan.road do
		local last = k == #plan.road and k > 1
		table.insert(legs, { kind = "up", name = name, long = (if k == 1 then EACH.first elseif last then EACH.last else EACH.usual) * (Realms.get(name).long or 1), gate = k })
	end
	for k, name in plan.ladder do
		table.insert(legs, { kind = "step", name = name, long = EACH.step * (if k == #plan.ladder then 1.9 else 1) * (Realms.get(name).long or 1), gate = 0 })
	end
	if plan.top then
		table.insert(legs, { kind = "top", name = plan.top, long = 2.6 * (Realms.get(plan.top).long or 1), gate = 0 })
	else
		table.insert(legs, { kind = "hang", name = legs[#legs].name, long = HANG, gate = 0 })
	end
	local each = math.min(DROP.each, DROP.most / #plan.down)
	for k, name in plan.down do
		table.insert(legs, { kind = "down", name = name, long = if k == #plan.down then DROP.last else each, gate = 0 })
	end
	local r: Ride = {
		home = home, base = base, stage = base * CF(0, OVER, 0) * A(0, math.pi, 0), nest = nest, cocoon = cocoon, egg = egg,
		legs = legs, k = 1, t = 0, age = 0, pace = pace, rarity = rarity, luck = luck, plan = plan, stages = {}, on = nil, skin = {}, worn = "",
		light = Realms.get(plan.road[1]).light, sky = nil, lines = {}, beam = nil, core = nil, gate = {}, sign = nil, gateAt = nil, fire = {}, tube = {},
		eye = nil, look = Vector3.zero, at = Vector3.zero, asked = 0, gone = 0, bright = 0, landed = false,
	}
	cocoon.plain = true -- (it isn't its own colours it's wearing)
	for _, d in cocoon.built.model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			local _, _, bright = d.Color:ToHSV()
			table.insert(r.skin, { p = d, colour = d.Color, material = d.Material, bright = bright, lit = d.Material == Enum.Material.Neon })
		end
	end
	return r
end

-- The sky: one wall behind everything, that's always straight ahead of whoever's looking.
local DEEP = 430
local function wall(r: Ride)
	local part = Kit.block(r.home, "Sky", V(2000, 1000, 1), AWAY, WHITE, { shadow = false, fade = 1 }) -- (only what is painted on it is seen)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Paint"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(1000, 500)
	gui.LightInfluence = 0
	gui.MaxDistance = 2000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local paint = Look.box(gui, "Sky", UDim2.fromScale(1, 1), nil, WHITE)
	local fade = Look.shade(paint, WHITE, WHITE, 90)
	local bands, stars, disc = {}, {}, {}
	for k = 1, 2 do
		-- (A sash of light, leaning across it.)
		local b = Look.box(gui, "Band", UDim2.fromScale(1.5, 0.5), UDim2.fromScale(0.5, if k == 1 then 0.34 else 0.62), WHITE)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Rotation = if k == 1 then -24 else -17
		local soft = Look.shade(b, WHITE, WHITE, 90)
		soft.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) })
		b.ZIndex = 2
		bands[k] = b
	end
	local random = Random.new(7)
	for k = 1, 90 do
		local size = if k % 9 == 0 then 4.5 elseif k % 3 == 0 then 2.6 else 1.6
		local s = Look.box(gui, "Star", UDim2.fromOffset(size, size), UDim2.fromScale(random:NextNumber(0.14, 0.86), random:NextNumber(0.04, 0.96)), WHITE, if k % 4 == 0 then 0.35 else 0)
		Look.round(s, -1)
		s.ZIndex = 3
		stars[k] = s
	end
	for k = 1, 4 do
		local d = Look.box(gui, "Disc", UDim2.new(), nil, WHITE, ({ 0.88, 0.76, 0.55, 0 })[k])
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		Look.round(d, -1)
		d.ZIndex = 3 + k
		disc[k] = d
	end
	gui.Parent = part
	r.sky = { part = part :: BasePart, gui = gui, fade = fade, disc = disc, stars = stars, bands = bands }
end
local function paint(r: Ride, sky: RealmKit.Sky)
	local w = r.sky
	if not w then
		return
	end
	w.fade.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, sky.top), ColorSequenceKeypoint.new(0.3, sky.top:Lerp(sky.mid, 0.3)), ColorSequenceKeypoint.new(0.56, sky.mid), ColorSequenceKeypoint.new(0.86, sky.low), ColorSequenceKeypoint.new(1, sky.low) })
	for k, s in w.stars do
		s.Visible = k <= (sky.stars or 0)
	end
	for k, b in w.bands do
		local c = sky.bands and sky.bands[k]
		b.Visible = c ~= nil
		if c then
			b.BackgroundColor3 = c
		end
	end
	local about = sky.disc
	for k, d in w.disc do
		d.Visible = about ~= nil
		if about then
			-- (The wall's a good deal bigger than what's seen of it: this is where it is on the screen.)
			local seen = 0.61
			local size = about.size * seen * 500 * ({ 2.1, 1.6, 1.25, 1 })[k]
			d.Size = UDim2.fromOffset(size, size)
			d.Position = UDim2.fromScale(0.5 + (about.x - 0.5) * seen * 0.86, 0.5 + (about.y - 0.5) * seen)
			d.BackgroundColor3 = if k == 4 then about.colour else about.ring or about.colour
		end
	end
end

-- Everything that goes with the cocoon, whichever realm it's in.
local function tackle(r: Ride)
	wall(r)
	local random = Random.new(3)
	for k = 1, LINES do
		local turn, out = k * 2.4, 7 + random:NextNumber(0, 24)
		table.insert(r.lines, { p = Kit.block(r.home, "Line", V(0.24, 22, 0.24), AWAY, WHITE, { material = Enum.Material.Neon, shadow = false, fade = 0.3 }) :: BasePart, at = V(math.sin(turn) * out, random:NextNumber(-60, 60), math.cos(turn) * out), fast = random:NextNumber(150, 240) })
	end
	r.beam = Kit.cylinder(r.home, "Beam", 5.6, 190, AWAY, WHITE, { material = Enum.Material.Neon, shadow = false, fade = 0.72 })
	r.core = Kit.cylinder(r.home, "Beam", 1.9, 190, AWAY, WHITE, { material = Enum.Material.Neon, shadow = false, fade = 0.15 })
	-- (A gate: sixteen bars of light, and a thinner ring of them inside.)
	for _, p in Kit.ring(r.home, "Gate", 25, 2.2, 2, CF(), { WHITE }, 16, RealmKit.LIT) do
		table.insert(r.gate, p)
	end
	for _, p in Kit.ring(r.home, "Gate", 18.6, 0.7, 0.7, CF(), { WHITE }, 16, RealmKit.LIT) do
		table.insert(r.gate, p)
	end
	local board = Instance.new("BillboardGui")
	board.Name = "Sign"
	board.Size = UDim2.fromScale(26, 11)
	board.StudsOffsetWorldSpace = V(0, 10, 0)
	board.LightInfluence = 0
	board.MaxDistance = 400
	board.Adornee = r.gate[1]
	local sign = Look.text(board, "Times", 80, true, WHITE)
	sign.Size = UDim2.fromScale(1, 1)
	sign.TextScaled = true
	Look.outline(sign, 6)
	board.Parent = r.gate[1]
	r.sign = sign
	-- (Fire, for the way down: flames inside flames.)
	for k = 1, 5 do
		table.insert(r.fire, Kit.egg(r.home, "Fire", V(15 - k * 2.2, 44 - k * 6.4, 15 - k * 2.2), AWAY, WHITE, { material = Enum.Material.Neon, shadow = false, fade = if k == 5 then 0 else 0.5 }) :: BasePart)
	end
	-- (And the tube itself, over the nest.)
	local glass = Kit.cylinder(r.home, "Glass", 9, 60, AWAY, Color3.fromRGB(190, 236, 255), { material = Enum.Material.Glass, shadow = false, fade = 0.72, shine = 0.2 })
	table.insert(r.tube, glass)
	for _ = 1, RINGS * 10 do
		table.insert(r.tube, Kit.block(r.home, "Hoop", V(3.3, 0.55, 0.5), AWAY, Palette.Rarity[r.rarity].main, RealmKit.LIT))
	end
end

-- A realm, made out of sight a few parts a frame. nil until it's whole. (`now_`: it's wanted this instant.)
local function ready(r: Ride, name: string, now_: boolean?): Stage?
	local has = r.stages[name]
	if has then
		return has
	end
	local function make(): Stage
		local realm = Realms.get(name)
		local home = Instance.new("Folder")
		home.Name = name
		local scene: RealmKit.Scene = { home = home, base = r.stage, high = HIGH, random = Random.new(#name * 7 + string.byte(name)), turners = {}, things = {} }
		realm.build(scene)
		return { realm = realm, scene = scene }
	end
	local made = if now_ then make() else Spare.make("realm " .. name, make)
	if made then
		r.stages[name] = made
	end
	return made
end

local function wear(r: Ride, name: string, skin: RealmKit.Skin?)
	if r.worn == name then
		return
	end
	r.worn = name
	for _, x in r.skin do
		if skin then
			x.p.Color = if x.lit then skin.glow else skin.edge:Lerp(skin.wrap, math.clamp(x.bright * 1.25 - 0.2, 0, 1))
			x.p.Material = if x.lit then Enum.Material.Neon else skin.material or x.material
		else
			x.p.Color, x.p.Material = x.colour, x.material
		end
	end
end

---------------------------------------------------------------------------------------------------
-- What happens
---------------------------------------------------------------------------------------------------

local function enter(r: Ride)
	local leg = r.legs[r.k]
	if not leg or leg.kind == "tube" then
		return
	end
	local st = ready(r, leg.name, true) :: Stage
	if r.on ~= st then
		if r.on then
			r.on.scene.home.Parent = nil
		end
		st.scene.home.Parent = r.home
		r.on = st
		paint(r, st.realm.sky)
		r.light = st.realm.light
		for _, l in r.lines do
			l.p.Color = st.realm.lines
		end
		if r.beam and r.core then
			r.beam.Color, r.core.Color = st.realm.lines, st.realm.lines:Lerp(WHITE, 0.6)
		end
	end
	r.eye = nil
	wear(r, leg.name, st.realm.skin)
	if leg.kind == "up" or leg.kind == "step" or leg.kind == "top" then
		Ascent.realm(st.realm.name, st.realm.lines)
		if st.realm.sound then
			Sounds.play(st.realm.sound.name, { pitch = st.realm.sound.pitch, volume = st.realm.sound.volume })
		end
	end
	if leg.kind == "up" then
		local colour = Ascent.LUCKS[math.clamp(leg.gate, 1, #Ascent.LUCKS)]
		r.gateAt = r.stage * CF(0, HIGH, 0) * A(0.5, 0, 0)
		for _, p in r.gate do
			p.Color = if p.Size.Z > 1 then colour else WHITE
		end
		for k, p in r.gate do
			local of = if k <= 16 then 25 else 18.6
			p.CFrame = (r.gateAt :: CFrame) * A(0, (k - 1) / 16 * math.pi * 2, 0) * CF(0, 0, of / 2)
		end
		if r.sign then
			r.sign.Text, r.sign.TextColor3 = "x9", colour
		end
	else
		r.gateAt = nil
		for _, p in r.gate do
			p.CFrame = AWAY
		end
	end
	if leg.kind == "hang" then
		Sounds.play("beat", { pitch = 0.6 })
		Ascent.hide("realm")
	elseif leg.kind == "down" and r.legs[r.k - 1].kind ~= "down" then
		Sounds.stop("riseLong")
		Sounds.play("comet", { pitch = 0.9 })
		Ascent.hide("realm")
	end
end

-- Out of the top of one leg, and into the next.
local function onward(r: Ride)
	local leg = r.legs[r.k]
	if leg.kind == "up" then
		-- Through the gate.
		r.gone += 1
		local k = r.gone
		Ascent.luck(if k == #r.plan.road then r.luck.times else 9 ^ k, k)
		Sounds.play("ding", { pitch = ({ 0.7, 0.79, 0.88, 1.05, 1.18, 1.4, 1.57, 1.76 })[math.clamp(k, 1, 8)], volume = 0.8 })
		Sounds.play("landBoom", { pitch = 1.3 - k * 0.05, volume = 0.3 + k * 0.05 })
		r.bright = math.max(r.bright, 0.4 + k * 0.05)
		Effects.shake(0.3 + k * 0.1)
		Effects.punch(0.5 + k * 0.08)
		Buzz.now(0.3 + k * 0.08, 0.1)
	elseif leg.kind == "step" then
		Sounds.play("ding", { pitch = 0.6 + (r.k % 12) * 0.12, volume = 0.5 })
		r.bright = math.max(r.bright, 0.16)
		Effects.punch(0.5)
	elseif leg.kind == "tube" then
		Sounds.play("riseLong", { pitch = 1.05 })
		r.bright = 0.7
		Effects.punch(1)
	elseif leg.kind == "down" then
		Sounds.play("swish", { pitch = 0.8 + (r.k % 5) * 0.1, volume = 0.6 })
		Effects.shake(0.35)
	elseif leg.kind == "hang" or leg.kind == "top" then
		r.bright = 0.5
		Effects.shake(0.8)
	end
	r.k, r.t = r.k + 1, 0
	enter(r)
end

-- A press: on to the next of it, at once.
function Ride.press(r: Ride)
	r.asked = math.min(r.asked + 1, 2)
end
-- All of it.
function Ride.skip(r: Ride)
	r.k = #r.legs + 1
end
function Ride.done(r: Ride): boolean
	return r.k > #r.legs
end
-- Which part it's in, and how far through that it is, for tests and pictures.
function Ride.at(r: Ride): (string, number, string)
	local leg = r.legs[r.k]
	return if leg then leg.kind else "done", if leg then math.clamp(r.t / leg.long, 0, 1) else 1, if leg then leg.name else ""
end

-- Where whoever's looking is, for a shot, from the cocoon.
local SHOTS: { [string]: (x: number, now: number) -> (Vector3, Vector3) } = {
	side = function(x, now)
		return V(-5 + x * 10, -2 - x * 3, -22 + math.sin(now * 1.3)), V(0, 2.5, 0)
	end,
	under = function(x, now)
		return V(6 * math.cos(now * 0.9), -19 - x * 4, -12), V(0, 7, 0)
	end,
	over = function(x, _)
		return V(4 - x * 6, 15 + x * 3, -16), V(0, -3, 0)
	end,
	front = function(x, now)
		return V(math.sin(now) * 2, 1, -25 + x * 6), V(0, 1, 0)
	end,
}

-- A frame. Hands back where whoever's looking is, or nil while it's still the base they're looking at (the veil's
-- on its way down).
function Ride.step(r: Ride, now: number, dt: number): CFrame?
	if Ride.done(r) then
		return nil
	end
	r.age += dt
	local leg = r.legs[r.k]
	if not r.sky and leg.kind == "tube" then
		tackle(r)
	end
	-- (What's next, made before it's needed; and the one after that.)
	for n = r.k, math.min(r.k + 2, #r.legs) do
		local name = r.legs[n].name
		if name ~= "" and not r.stages[name] and not ready(r, name) then
			break
		end
	end
	r.t += dt * r.pace
	if r.asked > 0 and r.t > 0.1 then
		r.asked -= 1
		r.t = math.max(r.t, leg.long)
	end
	while r.t >= leg.long do
		local over = math.min(r.t - leg.long, 0.05)
		onward(r)
		if Ride.done(r) then
			return nil
		end
		leg = r.legs[r.k]
		r.t = over
	end
	local x = math.clamp(r.t / leg.long, 0, 1)
	local colour = Palette.Rarity[r.rarity].glow
	local shaking = V(math.noise(now * 9, 1) * 0.5, math.noise(now * 9, 2) * 0.5, math.noise(now * 9, 3) * 0.5)

	if leg.kind == "tube" then
		-- In the base: the glass comes down over the nest, rings of light run up it, and it's gone.
		local nest = r.base * CF(Plot.Nests[r.nest] or Plot.Nests[1])
		local down = ease(x / 0.3)
		local go = math.max(0, (x - 0.62) / 0.38)
		for k, p in r.tube do
			if k == 1 then
				p.CFrame = nest * CF(0, 30 + 62 * (1 - down), 0) * A(0, 0, math.pi / 2)
			else
				-- (Ten bars to a ring; and the rings run up it, quicker and quicker.)
				local n, bar = (k - 2) // 10, (k - 2) % 10
				p.CFrame = nest * CF(0, (n * 30 / RINGS + r.age * 9 + r.t * r.t * 30) % 30 + 62 * (1 - down), 0) * A(0, bar / 10 * math.pi * 2, 0) * CF(0, 0, 4.9)
			end
		end
		local high = 3.2 + ease((x - 0.3) / 0.25) * 1.2 + go * go * 46
		local shiver = math.max(0, (x - 0.3)) * (1 - go) * 0.3
		r.at = V(0, high, 0)
		CocoonView.pose(r.cocoon, nest * CF(math.sin(now * 61) * shiver, high, math.cos(now * 53) * shiver) * A(0, now * (4 + x * 16), 0), now, 2 + x * 3)
		if x > 0.3 and x - dt * r.pace / leg.long <= 0.3 then
			Sounds.play("settle")
			Effects.shake(0.3)
			Effects.ring((nest * CF(0, 0.6, 0)).Position, colour, 16, 0.4)
		end
		if go > 0 then
			Effects.shake(0.25)
		end
		local eye = nest * CFrame.new(-15 + x * 3, 4.4 - x * 1.4, 6 - x * 4)
		return CFrame.lookAt(eye.Position + shaking * 0.2, (nest * CF(0, 4.5 + math.min(go * 30, 16), 0)).Position)
	end

	local st = r.on
	if not st then
		enter(r)
		st = r.on
	end
	local s, realm = (st :: Stage).scene, (st :: Stage).realm
	for _, p in r.tube do
		p.CFrame = AWAY
	end
	RealmKit.step(s, now)
	local falling = leg.kind == "down"
	-- (A realm has its own way through it only on the way up: at the very top it hangs in the middle of it, and
	-- coming down it goes past everything backwards.)
	local own = not falling and leg.kind ~= "hang"
	if realm.step then
		realm.step(s, if own then x elseif falling then 1 - x else 0.5 + x * 0.1, now)
	end

	-- Where it is.
	local place: CFrame
	if realm.path and own then
		place = r.stage * realm.path(s, x, now)
	elseif falling then
		place = r.stage * CF(math.sin(now * 7) * 0.8, HIGH * (1 - x) + 4, math.cos(now * 6) * 0.8) * A(math.pi + math.sin(now * 8) * 0.2, now * 9, 0)
	elseif leg.kind == "hang" then
		-- (Up the last of it, slower and slower; and over.)
		local up = 1 - (1 - math.min(1, x * 1.5)) ^ 2
		place = r.stage * CF(0, HIGH * 0.5 + up * 11, 0) * A(math.pi * ease((x - 0.55) / 0.4), now * 2, 0)
	else
		-- (Fast out of one gate, slow enough in the middle to look about, and fast into the next.)
		local y = x + 0.11 * math.sin(x * math.pi * 2)
		if leg.kind == "step" then
			y = 0.3 + x * 0.3
		end
		place = r.stage * CF(math.sin(now * 3) * 0.7, HIGH * y, math.cos(now * 2.3) * 0.7) * A(math.sin(now * 5) * 0.12, now * 5, math.cos(now * 4) * 0.12)
	end
	Swell.to(r.egg, SIZE)
	CocoonView.pose(r.cocoon, place, now, 2.4)
	r.at = place.Position

	-- What goes with it.
	local beam, core = r.beam, r.core
	if beam and core then
		local lit = leg.kind == "up" or leg.kind == "step" and realm.path == nil
		local wide = 1 + 0.14 * math.sin(now * 40)
		local under = if lit then CF(r.at - V(0, 97, 0)) * A(0, 0, math.pi / 2) else AWAY
		beam.CFrame, core.CFrame = under, under
		beam.Size, core.Size = V(190, 5.6 * wide, 5.6 * wide), V(190, 1.9 * wide, 1.9 * wide)
	end
	local moving, to = {}, {}
	local rush = if falling then -1.7 elseif leg.kind == "hang" or leg.kind == "top" then 0.1 else 1
	for _, l in r.lines do
		local y = (l.at.Y - r.age * l.fast * rush) % 120 - 60
		table.insert(moving, l.p)
		table.insert(to, CF(r.at + r.stage:VectorToWorldSpace(V(l.at.X, y, l.at.Z))))
	end
	for k, p in r.fire do
		table.insert(moving, p)
		-- (It streams up off it, and never lies still.)
		local lick = 1 + 0.16 * math.sin(now * (23 + k * 7) + k)
		table.insert(to, if falling then CF(r.at + V(math.sin(now * 31 + k) * 0.7, 15 - k * 2.1 + lick * 1.6, math.cos(now * 27 + k) * 0.7)) else AWAY)
		if falling then
			p.Color = ({ Color3.fromRGB(255, 70, 20), Color3.fromRGB(255, 120, 24), Color3.fromRGB(255, 170, 40), colour, WHITE })[k]
		end
	end
	Workspace:BulkMoveTo(moving, to, Enum.BulkMoveMode.FireCFrameChanged)

	-- How high that is.
	local here = r.stage:PointToObjectSpace(r.at)
	if leg.kind == "up" then
		Ascent.level(Climb.height(Climb.metres(leg.gate, x)), 0.5)
	elseif leg.kind ~= "hang" then
		Ascent.level(nil, 0.5)
	end

	-- Whoever's looking.
	local eye: Vector3, look: Vector3
	if realm.view and own then
		eye, look = realm.view(s, x, now, here)
	elseif falling then
		-- (From over it, going down with it.)
		eye, look = here + V(5, 9, -24), here + V(0, 1, 0)
	elseif leg.kind == "hang" then
		eye, look = here + V(-3, 5 * x, -21 + 4 * x), here
	else
		local a, b = SHOTS[realm.shot](x, now)
		eye, look = here + a, here + b
	end
	local cam = CFrame.lookAt((r.stage * CF(eye + shaking * (if falling then 0.7 else 0.3))).Position, (r.stage * CF(look)).Position)
	local sky = r.sky
	if sky then
		sky.part.CFrame = cam * CF(0, 0, -DEEP) * A(0, math.pi, 0)
	end
	return cam
end

-- It's its own colours again, its own size, and everything of this is put away.
function Ride.clear(r: Ride)
	wear(r, "own", nil)
	r.cocoon.plain = nil
	for _, st in r.stages do
		st.scene.home:Destroy()
	end
	table.clear(r.stages)
	for _, p in r.gate do
		p:Destroy()
	end
	for _, list in { r.fire, r.tube } do
		for _, p in list do
			p:Destroy()
		end
	end
	for _, l in r.lines do
		l.p:Destroy()
	end
	if r.beam and r.core then
		r.beam:Destroy()
		r.core:Destroy()
	end
	if r.sky then
		r.sky.part:Destroy()
		r.sky = nil
	end
	Sounds.stop("riseLong")
	Ascent.level(nil, 0.5)
	Ascent.hide("realm")
end

return Ride
