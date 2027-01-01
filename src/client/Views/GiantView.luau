--!strict
-- Unleashed (Config.Unleash): somebody's own pet leaps out of them, grows as tall as a house in three jumps, rears up,
-- roars, and comes down with a stomp that cracks the floor and sends a wave out across the arena. Then it goes about
-- with them, does the one thing only its kind can (Views/SignatureView), and bounds after whoever has a cocoon and slams
-- its paw down on them; and at the end it's a pet again, trotting off home.
--
-- When all of that happens comes from the server's clock (the fighter's Unleashed attribute says when it ends), so
-- every screen has it at the same moment. It's this screen's own, and nothing in it can be bumped into.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Room = require(ReplicatedStorage.Shared.Room)
local Signature = require(ReplicatedStorage.Shared.Signature)
local Blast = require(script.Parent.Parent.Fx.Blast)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local PetView = require(script.Parent.PetView)
local SignatureView = require(script.Parent.SignatureView)

local U = Config.Unleash
local GiantView = {}
GiantView.few = false -- (a phone: fewer stones)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local TAU, NEON = math.pi * 2, Enum.Material.Neon
local WHITE = Palette.White
local SMALL = 1.15 -- its size as it leaps out
local GROW = { 0.2, 0.33, 0.46 } -- when each jump in size comes...
local SHARE = { 0.4, 0.68, 1 } -- ...and how much of a giant it is after it
local ROAR = 0.5 -- it rears up
local HOME = 1.5 -- seconds it takes to go, once it's a pet again
local FAST = 40 -- studs a second, at the most

type Paw = { at: Vector3, from: Vector3, began: number, lands: number, hit: boolean }
type Giant = {
	model: Model, -- whose it is
	mine: boolean,
	pet: string, coat: string?, colour: Color3, rank: number,
	full: number, -- its size, when it's grown
	view: PetView.View, size: number,
	born: number, spot: Vector3, stage: number, roared: boolean, stomped: boolean,
	at: Vector3, face: number, joy: number, strode: number,
	paw: Paw?,
	sign: SignatureView.Cast?,
	leaving: number?,
	mark: { BasePart }, -- how far the stomp will reach
	aura: { root: BasePart, parts: { BasePart } }?,
	shine: { light: Highlight, till: number }?, -- all one colour, for a beat
	faint: boolean,
}
local here: { [Model]: Giant } = {}

local folder: Folder? = nil
local function stage(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Unleashed"
	new.Parent = Workspace
	folder = new
	return new
end

-- What it glows with: its coat's colour, or else its rarity's, deep enough to be seen on a pale floor.
function GiantView.colour(id: string, coat: string?): Color3
	local finish, mutation = Pets.split(coat)
	local pet = Pets.byId[id]
	return if mutation then Palette.Mutation[mutation].main elseif finish then PetView.glow(id, coat) elseif pet and pet.rarity ~= "Common" then Palette.Rarity[pet.rarity].main else Palette.Orange
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function floor(x: number, z: number, from: number): number
	local y, shut = Room.ground(x, z)
	return if shut then from else y
end
local function flat(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end

-- What's left on the floor ---------------------------------------------------------------------------------

-- Things that lie about for a while and sink away: cracks, and the stones thrown up round them.
type Scar = { born: number, life: number, model: Model, step: (age: number, left: number) -> () }
local scars: { Scar } = {}
local DARK = Color3.fromRGB(44, 34, 58)
local STONE = { Color3.fromRGB(176, 160, 186), Color3.fromRGB(128, 110, 146), Color3.fromRGB(92, 78, 114) }

local random = Random.new()
-- Cracks running out from a point, lit from below to begin with. `reach`: how far they go.
function GiantView.crack(at: Vector3, colour: Color3, reach: number, lines: number, life: number)
	local m = Instance.new("Model")
	m.Name = "Cracks"
	local lit: { BasePart }, dark: { BasePart } = {}, {}
	for k = 1, lines do
		local a = (k + random:NextNumber(-0.25, 0.25)) / lines * TAU
		local p = at
		local long = reach * random:NextNumber(0.7, 1)
		for n = 1, 3 do
			local turn = a + random:NextNumber(-0.42, 0.42)
			local to = p + V(math.sin(turn), 0, math.cos(turn)) * long * (0.42 - n * 0.05)
			to = V(to.X, floor(to.X, to.Z, p.Y), to.Z)
			-- (Over a step it stops: a crack doesn't hang in the air.)
			if math.abs(to.Y - p.Y) > 1.6 then
				break
			end
			local gap = to - p
			local wide = (1.5 - n * 0.36) * reach / 14
			local cf = CFrame.lookAt(p + gap / 2 + V(0, 0.07 + n * 0.01, 0), to + V(0, 0.07 + n * 0.01, 0))
			table.insert(dark, Kit.block(m, "Crack", V(wide, 0.1, gap.Magnitude + wide * 0.4), cf, DARK, { shadow = false }))
			table.insert(lit, Kit.block(m, "Glow", V(wide * 0.5, 0.12, gap.Magnitude + wide * 0.2), cf * CF(0, 0.03, 0), colour, { material = NEON, shadow = false }))
			p = to
		end
	end
	m.Parent = stage()
	table.insert(scars, {
		born = os.clock(), life = life, model = m,
		step = function(age: number, left: number)
			local cool, gone = math.clamp(age / 1.8, 0, 1), 1 - math.clamp(left / 0.7, 0, 1)
			for _, p in lit do
				p.Transparency = cool
			end
			for _, p in dark do
				p.Transparency = gone
			end
		end,
	})
end

-- Slabs of the floor, thrown up on end in a ring round it, that settle back in the end.
local function slabs(at: Vector3, far: number, count: number, high: number, life: number)
	local m = Instance.new("Model")
	m.Name = "Slabs"
	local list: { { part: Part, from: CFrame, to: CFrame, late: number } } = {}
	for k = 1, count do
		local a = (k + random:NextNumber(-0.3, 0.3)) / count * TAU
		local r = far * random:NextNumber(0.86, 1.14)
		local x, z = at.X + math.sin(a) * r, at.Z + math.cos(a) * r
		local y = floor(x, z, at.Y)
		if math.abs(y - at.Y) < 5 then
			local tall = high * random:NextNumber(0.6, 1.15)
			local p = Kit.block(m, "Slab", V(tall * random:NextNumber(0.6, 1), tall, tall * 0.34), CF(), if k % 3 == 0 then STONE[1] elseif k % 3 == 1 then STONE[2] else STONE[3], { shadow = false })
			-- (Leaning out, away from what threw it up.)
			local to = CF(x, y + tall * 0.18, z) * A(0, a, 0) * A(random:NextNumber(0.5, 0.95), random:NextNumber(-0.4, 0.4), 0)
			p.CFrame = to - V(0, tall * 1.2, 0)
			table.insert(list, { part = p, from = to - V(0, tall * 1.2, 0), to = to, late = r / 130 })
		end
	end
	m.Parent = stage()
	local done = false
	table.insert(scars, {
		born = os.clock(), life = life, model = m,
		step = function(age: number, left: number)
			if left < 0.8 then
				for _, s in list do
					s.part.CFrame = s.from:Lerp(s.to, smooth(left / 0.8))
				end
			elseif not done then
				done = age > 0.6
				for _, s in list do
					s.part.CFrame = s.from:Lerp(s.to, math.min(1.12, Effects.pop(math.clamp((age - s.late) / 0.3, 0, 1))))
				end
			end
		end,
	})
end

-- The wave: a low wall of light and dust that runs out over the floor, up steps and down them, to `far`.
function GiantView.wave(at: Vector3, colour: Color3, far: number, life: number)
	local count = if GiantView.few then 26 else 38
	local m = Instance.new("Model")
	m.Name = "Wave"
	local bars: { BasePart } = {}
	for k = 1, count do
		bars[k] = Kit.block(m, "Bar", V(1, 1, 1), CF(at), colour, { material = NEON, shadow = false })
	end
	m.Parent = stage()
	table.insert(scars, {
		born = os.clock(), life = life, model = m,
		step = function(age: number)
			local t = math.clamp(age / life, 0, 1)
			local r = 3 + (far - 3) * (1 - (1 - t) ^ 1.7)
			local high = 0.3 + 3.4 * math.sin(math.min(1, t * 4) * math.pi / 2) * (1 - t)
			for k, p in bars do
				local a = k / count * TAU
				local x, z = at.X + math.sin(a) * r, at.Z + math.cos(a) * r
				local y = floor(x, z, p.CFrame.Position.Y)
				p.Size = V(TAU * r / count * 1.06, high, 0.5 + 1.6 * (1 - t))
				p.CFrame = CF(x, y + high * 0.42, z) * A(0, a, 0) * A(-0.5, 0, 0)
				p.Transparency = 0.2 + 0.8 * t * t
			end
		end,
	})
end

-- How hard this screen feels something, by how far off it is.
local function near(at: Vector3): number
	local camera = Workspace.CurrentCamera
	return if camera then math.clamp(1.25 - (camera.CFrame.Position - at).Magnitude / 90, 0, 1) else 0
end

-- The foot comes down. (The rarer the giant, the more goes up with it.)
local function stomp(g: Giant, at: Vector3)
	local colour, rank = g.colour, g.rank
	local much, reach, big = near(at), U.reach[rank], rank / 10
	Sounds.play("landBoom", { at = at, pitch = 0.74 - big * 0.2 })
	Sounds.play("crumble", { at = at, pitch = 0.9 - big * 0.2 })
	Effects.burst(at + V(0, 3, 0), WHITE, 40, 12)
	Effects.dome(at, WHITE, 13, 0.16)
	Effects.hoop(at + V(0, 2, 0), colour, reach * 2, 0.5)
	Effects.dust(at, 18)
	Effects.dust(at, 34)
	Effects.bits(at + V(0, 1, 0), { STONE[1], STONE[2], colour }, if GiantView.few then 10 else 14 + rank, 46, 1.3, 1.2)
	Effects.sparkle(at + V(0, 2, 0), colour, 40, 40, 0.9)
	GiantView.crack(at, colour, reach * 0.95, if GiantView.few then 7 else 10, 4.5)
	slabs(at, 12.5, if GiantView.few then 9 else 15, 4.4 + big * 2, 3.8)
	GiantView.wave(at, colour, 74, 0.95)
	local show = Blast.show(os.clock())
	Blast.star(show, 0, 0.36, at + V(0, 5, 0), 26 + rank * 3, 10, colour)
	if rank >= 5 then
		Blast.pillar(show, 0, 0.6, at, 4 + rank * 0.6, 60, WHITE, colour)
	end
	Effects.shake((0.9 + big * 0.5) * much)
	Effects.rumble((0.5 + big * 0.5) * much, 0.6)
	Effects.punch(much)
end

-- A paw: the same, but smaller.
local function slam(g: Giant, at: Vector3)
	local much, reach, big = near(at), U.swipeReach[g.rank], g.rank / 10
	Sounds.play("landBoom", { at = at, pitch = 1.08 - big * 0.24 })
	Effects.dome(at, g.colour, reach * 2, 0.3)
	Effects.dust(at, 12)
	Effects.dust(at, 18)
	Effects.hoop(at + V(0, 0.4, 0), WHITE, reach * 2.6, 0.35)
	Effects.bits(at + V(0, 1, 0), { Palette.Cream, Palette.Sand, g.colour }, 5 + g.rank // 2, 26, 0.8, 0.8)
	GiantView.crack(at, g.colour, reach * 1.1, 6, 2.4)
	local show = Blast.show(os.clock())
	Blast.star(show, 0, 0.3, at + V(0, 2.5, 0), 15 + g.rank * 1.6, 10, g.colour)
	Effects.shake((0.45 + big * 0.35) * much)
end

-- The pet ----------------------------------------------------------------------------------------------------

-- How big it has to be to be this tall; though one that's all wings isn't made as wide as the arena.
local WIDE = 25
local known: { [string]: { top: number, wide: number } } = {}
local function sizeOf(id: string, coat: string?, view: PetView.View): number
	local k = known[id]
	if not k then
		local wide = 1
		for _, d in view.model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				local p = view.rig.root.CFrame:PointToObjectSpace(d.CFrame.Position)
				wide = math.max(wide, math.abs(p.X) * 2, math.abs(p.Z) * 2)
			end
		end
		k = { top = view.top / view.size, wide = wide / view.size }
		known[id] = k
	end
	-- (A bigger pet makes a bigger giant, to look at: a twentieth for every size up.)
	local words: any, sizes: any = table.pack(Pets.split(coat)), (Config :: any).Sizes
	local about = if sizes and words[3] then sizes[words[3]] else nil
	local grown = 1 + 0.05 * (if about then tonumber(about.order) or 0 else 0)
	return math.min(U.tall[Signature.rank(id)] / k.top, WIDE / k.wide) * grown
end

local function dress(g: Giant, size: number)
	g.view.model:Destroy()
	g.size = size
	g.view = PetView.make(g.pet, stage(), g.coat, { size = size, plain = size > 3 })
	g.view.model.Name = "Giant"
	for _, d in g.view.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = false
			d.CanQuery = false
		end
	end
	g.faint = false
end

-- Marked on the floor before it lands: how far it'll reach. (It lights up all the way round as it's about to.)
local function mark(at: Vector3, colour: Color3, reach: number): { BasePart }
	local parts: { BasePart } = {}
	local count = 44
	for k = 1, count do
		local a = k / count * TAU
		local x, z = at.X + math.sin(a) * reach, at.Z + math.cos(a) * reach
		local y, shut = Room.ground(x, z)
		if not shut then
			table.insert(parts, Kit.block(stage(), "Mark", V(TAU * reach / count * 0.72, 0.16, 1), CF(x, y + 0.12, z) * A(0, a, 0), colour, { material = NEON, fade = 1, shadow = false }))
		end
	end
	return parts
end

-- The blaze round whoever's giant it is: tongues of light going round and up them, over a ring on the floor.
local TONGUES = 9
local function blaze(colour: Color3): { root: BasePart, parts: { BasePart } }
	local m = Kit.model(stage(), "Blaze")
	local root = Kit.block(m, "Root", V(0.2, 0.2, 0.2), CF(), colour, { fade = 1, shadow = false })
	Kit.light(root, colour, 1.4, 16)
	local parts: { BasePart } = {}
	for k = 1, TONGUES do
		parts[k] = Kit.egg(m, "Tongue", V(1, 3, 1), CF(), if k % 3 == 0 then WHITE else colour, { material = NEON, fade = 0.5, shadow = false })
	end
	parts[TONGUES + 1] = Kit.cylinder(m, "Pool", 7, 0.14, CF(), colour, { material = NEON, fade = 0.78, shadow = false })
	return { root = root, parts = parts }
end
local function burn(aura: { root: BasePart, parts: { BasePart } }, feet: Vector3, now: number, power: number)
	aura.root.CFrame = CF(feet + V(0, 3, 0))
	for k = 1, TONGUES do
		local t = (now * 1.5 + k * 0.37) % 1
		local a = k / TONGUES * TAU + now * 3.4
		local r = 2.8 + 0.5 * math.sin(k * 2.1) - t * 0.9
		local tall = (1.4 + 3.4 * math.sin(t * math.pi)) * power
		aura.parts[k].Size = V(0.66 * (1 - t * 0.6), tall, 0.4) * math.max(0.05, power)
		aura.parts[k].CFrame = CF(feet + V(math.sin(a) * r, 0.6 + t * 4.4, math.cos(a) * r)) * A(0, a, 0) * A(-0.22, 0, 0)
		aura.parts[k].Transparency = 0.45 + 0.55 * t * t
	end
	local pool = aura.parts[TONGUES + 1]
	local wide = (6.6 + 0.7 * math.sin(now * 9)) * power
	pool.Size = V(0.14, wide, wide)
	pool.CFrame = CF(feet + V(0, 0.12, 0)) * A(0, 0, math.pi / 2)
end

-- What it was in the middle of won't happen now. (If it has all landed, what's left of it may burn out.)
local function call(g: Giant)
	local sign = g.sign
	if sign and os.clock() - sign.show.began < sign.plan.long then
		SignatureView.stop(sign)
	end
	g.sign = nil
end
local function drop(g: Giant)
	call(g)
	g.view.model:Destroy()
	for _, p in g.mark do
		p:Destroy()
	end
	table.clear(g.mark)
	local aura = g.aura
	if aura and aura.root.Parent then
		aura.root.Parent:Destroy()
	end
	g.aura = nil
end

local function lookOf(root: BasePart): Vector3
	local l = flat(root.CFrame.LookVector)
	return if l.Magnitude > 0.05 then l.Unit else V(0, 0, -1)
end

-- Where it wants to be: out in front of whoever it's with and to one side, where they can see it and still see
-- past it; or right beside them, if they've something to guard.
local function beside(root: BasePart, guards: boolean): Vector3
	local look = lookOf(root)
	local right = V(-look.Z, 0, look.X)
	local feet = root.CFrame.Position - V(0, 3, 0)
	return feet + look * (if guards then 6 else 12) + right * (if guards then 8 else 10)
end

local function begin(model: Model, root: BasePart, pet: string, coat: string?, born: number, mine: boolean): Giant
	local colour, rank = GiantView.colour(pet, coat), Signature.rank(pet)
	local view = PetView.make(pet, stage(), coat, { size = SMALL })
	local feet = root.CFrame.Position - V(0, 3, 0)
	local look = lookOf(root)
	local right = V(-look.Z, 0, look.X)
	local spot = feet + look * 17 + right * 5
	local g: Giant = {
		model = model, mine = mine, pet = pet, coat = coat, colour = colour, rank = rank,
		full = sizeOf(pet, coat, view), view = view, size = SMALL,
		born = born, spot = V(spot.X, floor(spot.X, spot.Z, feet.Y), spot.Z), stage = 0, roared = false, stomped = false,
		-- (Side on to whoever it belongs to: they're the one it most has to be a sight for.)
		at = feet, face = math.atan2(-look.X, -look.Z) - 2.45, joy = 0.7, strode = 0,
		paw = nil, sign = nil, leaving = nil, mark = mark(feet, colour, U.reach[rank]), aura = blaze(colour), faint = false,
	}
	Sounds.play("swish", { at = feet, pitch = 1.3 })
	Effects.dome(feet + V(0, 3, 0), WHITE, 12, 0.25)
	return g
end

-- Between the camera and this player it's all but clear: they have to see where they are.
local function clear(g: Giant, camera: Vector3?, own: Vector3?)
	local faint = false
	if camera and own and g.stage == 3 then
		local middle = g.at + V(0, g.view.top * 0.45, 0)
		local way = own - camera
		local x = math.clamp((middle - camera):Dot(way) / math.max(0.01, way:Dot(way)), 0, 1)
		faint = x > 0.02 and x < 0.96 and (camera + way * x - middle).Magnitude < g.view.top * 0.42
	end
	if faint ~= g.faint then
		g.faint = faint
		for _, d in g.view.model:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = if faint then 0.78 else 0
			end
		end
	end
end

-- One of them, for a frame. False once it has gone.
local function live(g: Giant, now: number, dt: number, root: BasePart?, camera: Vector3?, own: Vector3?): boolean
	local t = now - g.born
	local feet = if root then root.CFrame.Position - V(0, 3, 0) else g.at
	local view = g.view
	local cf: CFrame
	local joy = 0

	local leaving = g.leaving
	if leaving then
		-- Small again with a pop, and off home at a trot.
		local s = now - leaving
		if g.stage > 0 then
			g.stage = 0
			dress(g, SMALL)
			Effects.dome(g.at + V(0, 4, 0), WHITE, 16, 0.25)
			Effects.sparkle(g.at + V(0, 4, 0), g.colour, 26, 22, 0.7)
			Effects.dust(g.at, 10)
			Sounds.play("shieldEnd", { at = g.at, pitch = 0.8 })
			g.joy = 1
		end
		if s > HOME then
			Effects.dust(g.at, 4)
			return false
		end
		local way = V(-math.sin(g.face), 0, -math.cos(g.face))
		if s > 0.45 then
			local x, z = g.at.X + way.X * 15 * dt, g.at.Z + way.Z * 15 * dt
			g.at = V(x, floor(x, z, g.at.Y), z)
		end
		cf = CF(g.at + V(0, if s < 0.4 then math.sin(s / 0.4 * math.pi) * 3 else 0, 0)) * A(0, g.face, 0)
		PetView.pose(g.view, cf, now, if s < 0.45 then 1 else 0.7)
		return true
	end

	-- Out it leaps, growing as it goes...
	for k, when in GROW do
		if t >= when and g.stage < k then
			g.stage = k
			dress(g, SMALL + (g.full - SMALL) * SHARE[k])
			view = g.view
			-- (Joining half way through, it has done all that.)
			if t < U.rise then
				local middle = g.spot + V(0, view.top * 0.5, 0)
				Effects.dome(middle, if k == 2 then g.colour else WHITE, view.top * 1.25, 0.24)
				Effects.hoop(g.spot + V(0, 0.4, 0), g.colour, 10 + k * 9, 0.4)
				Effects.dust(g.spot, 7 + k * 6)
				Effects.shake((0.2 + k * 0.14) * near(g.spot))
				Sounds.play("landBoom", { at = g.spot, pitch = 1.7 - k * 0.25, volume = 0.35 + k * 0.16 })
			end
		end
	end
	if t < U.rise then
		local x = smooth(t / GROW[2])
		local hop = math.sin(math.clamp(t / GROW[2], 0, 1) * math.pi) * 7
		-- ...up on its toes with a roar, and down.
		local rear = smooth((t - ROAR + 0.12) / 0.2) * (1 - smooth((t - U.rise + 0.13) / 0.13))
		g.at = feet:Lerp(g.spot, x)
		local grown = 0
		for k, when in GROW do
			-- (Each jump in size overshoots, and settles.)
			grown += if t > when then math.exp(-(t - when) * 16) * math.sin((t - when) * 30) * 0.6 else 0
		end
		cf = CF(g.at + V(0, hop + rear * g.view.top * 0.12 + grown, 0)) * A(0, g.face, 0) * A(rear * 0.42, 0, 0)
		if t >= ROAR and not g.roared then
			g.roared = true
			local head = g.spot + V(0, g.view.top * 0.8, 0)
			Sounds.play("titanRoar", { at = head, pitch = 1.25 - math.min(0.4, g.view.top * 0.018) })
			local way = CFrame.lookAt(V(), flat(cf.LookVector)).Rotation * A(math.pi / 2, 0, 0)
			for k = 0, 1 do
				Effects.hoop(head + flat(cf.LookVector) * (5 + k * 6), g.colour, 16 + k * 12, 0.5 + k * 0.12, way)
			end
		end
		for k, p in g.mark do
			local lit = math.clamp(t / 0.35 * #g.mark - k + 1, 0, 1)
			p.Transparency = 1 - lit * (0.75 + 0.25 * math.sin(t * 24))
		end
	else
		if not g.stomped then
			g.stomped = true
			g.roared = true
			for _, p in g.mark do
				p:Destroy()
			end
			table.clear(g.mark)
			if t < U.rise + 0.5 then
				g.at = g.spot
				stomp(g, g.spot)
			else
				local to = if root then beside(root, false) else g.at
				g.at = V(to.X, floor(to.X, to.Z, feet.Y), to.Z)
			end
		end
		local paw = g.paw
		local sign = g.sign
		local signed: CFrame? = nil
		if sign then
			signed, joy = SignatureView.pose(sign, now, g.view.top)
			if not signed then
				g.sign = nil
			end
		end
		local guards = g.model:GetAttribute("Holding") ~= nil
		if signed then
			cf = signed
			g.at = V(cf.X, floor(cf.X, cf.Z, g.at.Y), cf.Z)
			local way = cf.LookVector
			g.face = math.atan2(-way.X, -way.Z)
		elseif paw and now < paw.lands + 0.3 then
			-- Back on its haunches, and over it goes.
			local x = math.clamp((now - paw.began) / (paw.lands - paw.began), 0, 1)
			local gap = flat(paw.at - paw.from)
			local way = if gap.Magnitude > 0.1 then gap.Unit else V(-math.sin(g.face), 0, -math.cos(g.face))
			local stand = paw.at - way * g.size * 1.5
			local over = smooth((x - 0.3) / 0.7)
			local to = paw.from:Lerp(stand, over)
			g.at = V(to.X, floor(to.X, to.Z, g.at.Y), to.Z)
			g.face = math.atan2(-way.X, -way.Z)
			local crouch, fly = math.sin(math.clamp(x / 0.35, 0, 1) * math.pi), math.sin(over * math.pi)
			local down = if x >= 1 then 1 - math.clamp((now - paw.lands) / 0.3, 0, 1) else 0
			cf = CF(g.at + V(0, fly * 7 - crouch * g.view.top * 0.05, 0)) * A(0, g.face, 0) * A(fly * 0.34 - down * 0.2, 0, 0)
			joy = 0.2
			if x >= 1 and not paw.hit then
				paw.hit = true
				slam(g, paw.at)
			end
		else
			g.paw = nil
			local to = if root then beside(root, guards) else g.at
			local gap = flat(to - g.at)
			if gap.Magnitude > 60 then
				g.at = to
				gap = V()
			end
			-- (It lets them turn round without running rings round them.)
			local pull = math.max(0, gap.Magnitude - (if guards then 1.5 else 4))
			local go = if gap.Magnitude > 0.1 then gap.Unit * math.min(FAST * dt, pull * math.min(1, dt * 5)) else V()
			local x, z = g.at.X + go.X, g.at.Z + go.Z
			local y = floor(x, z, g.at.Y)
			g.at = V(x, g.at.Y + (y - g.at.Y) * math.min(1, dt * 12), z)
			local speed = go.Magnitude / math.max(dt, 1e-3)
			g.joy += (math.clamp(speed / 20, 0.12, 0.7) - g.joy) * math.min(1, dt * 7)
			joy = g.joy
			-- (Standing about, it's turned in towards what they're looking at, where they can see its face.)
			local look = if speed > 3 then go elseif root then A(0, 0.95, 0) * lookOf(root) else V(-math.sin(g.face), 0, -math.cos(g.face))
			local turn = (math.atan2(-look.X, -look.Z) - g.face + math.pi) % TAU - math.pi
			g.face += turn * math.min(1, dt * 7)
			cf = CF(g.at) * A(0, g.face, 0)
			-- Every step's felt.
			if speed > 5 and now - g.strode > 0.34 then
				g.strode = now
				Effects.dust(g.at, 9)
				Effects.shake(0.16 * near(g.at))
				Sounds.play("landBoom", { at = g.at, pitch = 1.35, volume = 0.28 })
			end
		end
	end
	PetView.pose(g.view, cf, now, joy)
	local aura = g.aura
	if aura then
		burn(aura, feet, now, smooth(t / 0.3) * (0.8 + 0.2 * smooth((U.rise + U.time[g.rank] - t) / 1)))
	end
	local shine = g.shine
	if shine and now >= shine.till then
		shine.light:Destroy()
		g.shine = nil
	end
	clear(g, camera, own)
	return true
end

-- A paw's on its way down (the server's "swipe"): it bounds over there. The mark on the floor is where it lands.
function GiantView.swipe(model: Model, at: Vector3, warn: number)
	local g = here[model]
	if not g or g.leaving then
		return
	end
	local now = os.clock()
	g.paw = { at = at, from = g.at, began = now, lands = now + warn, hit = false }
	local colour, reach = if g.mine then g.colour else Palette.Red, U.swipeReach[g.rank]
	local m = Instance.new("Model")
	m.Name = "PawMark"
	local disc = Kit.cylinder(m, "Fill", 1, 0.12, CF(at + V(0, 0.2, 0)), colour, { material = NEON, fade = 0.45, shadow = false })
	Kit.ring(m, "Edge", reach * 2, 0.5, 0.2, CF(at + V(0, 0.2, 0)), { colour }, 22, { material = NEON, shadow = false })
	m.Parent = stage()
	table.insert(scars, {
		born = now, life = warn, model = m,
		step = function(age: number)
			local w = math.max(0.4, reach * 2 * math.clamp(age / warn, 0, 1))
			disc.Size = V(0.12, w, w)
		end,
	})
	Sounds.play("swish", { at = at, pitch = 0.7 })
end

-- Its own attack (the server's "sign"): from here it's Views/SignatureView's, till it's done.
function GiantView.sign(model: Model, at: Vector3, look: Vector3, seed: number, points: { Vector3 }?)
	local g = here[model]
	if not g or g.leaving then
		return
	end
	local function spot(): Vector3
		return g.at
	end
	local function shine(colour: Color3, seconds: number)
		if g.view.model.Parent and not Effects.calm then
			local h = Instance.new("Highlight")
			h.Name = "Shine"
			h.FillColor, h.OutlineColor = colour, Palette.Ink
			h.FillTransparency, h.OutlineTransparency = 0, 0
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Parent = g.view.model
			g.shine = { light = h, till = os.clock() + seconds }
		end
	end
	g.sign = SignatureView.begin(g.rank, at, look, seed, points, g.at, { spot = spot, top = g.view.top, shine = shine }, os.clock())
end

-- `fighters`: everybody in the round; `own`: this player's character.
function GiantView.step(now: number, serverNow: number, dt: number, fighters: { Model }, own: Model?, camera: Vector3?)
	for _, model in fighters do
		local ends, pet = model:GetAttribute("Unleashed"), model:GetAttribute("Pet")
		local root = model:FindFirstChild("HumanoidRootPart")
		if type(ends) == "number" and ends > serverNow and type(pet) == "string" and root and root:IsA("BasePart") then
			local g = here[model]
			if g and g.leaving then
				drop(g)
				here[model] = nil
			end
			if not here[model] then
				local bits = string.split(pet, ":")
				if Pets.byId[bits[1]] then
					here[model] = begin(model, root, bits[1], if bits[2] and bits[2] ~= "" then bits[2] else nil, now - (serverNow - (ends - U.rise - U.time[Signature.rank(bits[1])])), model == own)
				end
			end
		end
	end
	local ownRoot = if own then own:FindFirstChild("HumanoidRootPart") else nil
	local mine = if ownRoot and ownRoot:IsA("BasePart") then ownRoot.CFrame.Position else nil
	for model, g in here do
		local ends = model:GetAttribute("Unleashed")
		if not g.leaving and (model.Parent == nil or type(ends) ~= "number" or ends <= serverNow) then
			g.leaving = now
			call(g)
			for _, p in g.mark do
				p:Destroy()
			end
			table.clear(g.mark)
			local aura = g.aura
			if aura and aura.root.Parent then
				aura.root.Parent:Destroy()
			end
			g.aura = nil
		end
		local root = model:FindFirstChild("HumanoidRootPart")
		if not live(g, now, dt, if root and root:IsA("BasePart") then root else nil, camera, mine) then
			drop(g)
			here[model] = nil
		end
	end
	Blast.few = GiantView.few
	SignatureView.step(now, dt, camera, mine)
	for i = #scars, 1, -1 do
		local s = scars[i]
		local age = now - s.born
		if age >= s.life then
			s.model:Destroy()
			table.remove(scars, i)
		else
			s.step(age, s.life - age)
		end
	end
end

-- Whether there's one out, and this player's own.
function GiantView.of(model: Model?): boolean
	local g = if model then here[model] else nil
	return g ~= nil and g.leaving == nil
end

function GiantView.clear()
	for _, g in here do
		drop(g)
	end
	table.clear(here)
	for _, s in scars do
		s.model:Destroy()
	end
	table.clear(scars)
	SignatureView.clear()
end

return GiantView
