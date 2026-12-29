--!strict
-- What the phone's apps film on: a small world of its own in a picture on the screen, and pets that act in
-- it. Nothing in a world like that moves by itself, welds and all, so each part is put where it goes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Pet = require(ReplicatedStorage.Shared.Models.Pet)
local PetView = require(script.Parent.Parent.Views.PetView)

local Set = {}

-- (Told of each pet there is in something as it's put in: Phone/Clips, which gives them their fur.)
Set.met = nil :: ((p: any) -> ())?

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local SOFT: Kit.Look = { shadow = false }

-- Something to film: `wide` is its width over its height.
export type Scene = { frame: ViewportFrame, world: WorldModel, camera: Camera, wide: number }

function Set.scene(parent: Instance, name: string, fov: number, wide: number): Scene
	local v = Instance.new("ViewportFrame")
	v.Name = name
	v.BackgroundTransparency = 1
	v.BorderSizePixel = 0
	v.Size = UDim2.fromScale(1, 1)
	v.Ambient = Color3.fromRGB(168, 170, 184)
	v.LightColor = Color3.fromRGB(255, 248, 234)
	v.LightDirection = V(-0.5, -1, -0.8)
	v:SetAttribute("Aspect", wide)
	local world = Instance.new("WorldModel")
	world.Parent = v
	local camera = Instance.new("Camera")
	camera.FieldOfView = fov
	camera.Parent = v
	v.CurrentCamera = camera
	v.Parent = parent
	return { frame = v, world = world, camera = camera, wide = wide }
end

-- How far back a camera has to be to see something this tall.
function Set.back(high: number, fov: number): number
	return high / 2 / math.tan(math.rad(fov / 2))
end

-- How big each pet is at its own size, measured the once: how high, how far across, and how long.
type Size = { top: number, across: number, long: number }
local sizes: { [string]: Size } = {}
function Set.measure(id: string): Size
	local had = sizes[id]
	if had then
		return had
	end
	local built = Pet.build(id, CF())
	local top, across, long = 0.5, 0.5, 0.5
	for name, joint in built.joints do
		if name ~= "ring" and name ~= "aura" and name ~= "orbit" and name ~= "halo" then
			for _, limb in joint.limbs do
				local p, s = limb.part.CFrame.Position, limb.part.Size
				top = math.max(top, p.Y + s.Y * 0.4)
				long = math.max(long, math.abs(p.Z) + s.Z * 0.4)
				if name ~= "wingL" and name ~= "wingR" then
					across = math.max(across, math.abs(p.X) + s.X * 0.4)
				end
			end
		end
	end
	built.model:Destroy()
	local size = { top = top, across = across, long = long }
	sizes[id] = size
	return size
end

-- A pet in a scene --------------------------------------------------------------------------------------
type Hung = { part: BasePart, weld: Weld, back: CFrame, on: number } -- (`on`: which of the first it hangs from)
type Feather = { part: BasePart, side: number, off: CFrame }
export type Puppet = {
	id: string,
	view: PetView.View,
	size: number,
	first: { Hung }, -- what hangs from its middle...
	second: { Hung }, -- ...and what hangs from one of those
	at: { CFrame }, -- where each of the first is
	feathers: { Feather }, -- small wings, for one that has none of its own
	spot: Vector3, -- ...and where they grow
	beat: number, -- how long since it last beat them
	eyes: Eyes?,
}
-- `off`: from the eyes' own joint; `mid`: the middle of the eye it's part of. `lines`: what shows when they're shut.
export type Eyes = { weld: Weld, parts: { { part: BasePart, off: CFrame, mid: Vector3, size: Vector3 } }, lines: { { part: BasePart, off: CFrame, up: number } }, shut: number }

-- Which of what hangs from its middle this is.
function Set.which(p: Puppet, part: BasePart): number?
	for k, h in p.first do
		if h.part == part then
			return k
		end
	end
	return nil
end
-- `wings`: it's going to fly, so it's lent some if it has none.
function Set.pet(world: Instance, id: string, finish: string?, size: number, wings: boolean?, bare: boolean?): Puppet
	local view = PetView.make(id, nil, finish, { size = size, plain = true })
	local root = view.rig.root
	local p: Puppet = { id = id, view = view, size = size, first = {}, second = {}, at = {}, feathers = {}, spot = Vector3.zero, beat = 9 }
	local welds: { Weld } = {}
	if wings or bare then
		-- (What's drawn on the ground round the finest ones doesn't go flying with them, or roll over.)
		for _, name in { "ring", "aura", "shaft" } do
			local j = view.rig.joints[name]
			local on = if j then j.weld.Part1 else nil
			if on then
				for _, d in view.model:GetDescendants() do
					if d:IsA("Weld") and d.Part0 == on and d.Part1 then
						d.Part1.Transparency = 1
					end
				end
				on.Transparency = 1
			end
		end
	end
	for _, d in view.model:GetDescendants() do
		if d:IsA("Weld") then
			table.insert(welds, d)
			if d.Part0 == root then
				table.insert(p.first, { part = d.Part1 :: BasePart, weld = d, back = d.C1:Inverse(), on = 0 })
			end
		end
	end
	for _, d in welds do
		local on = if d.Part0 == root then nil else Set.which(p, d.Part0 :: BasePart)
		if on then
			table.insert(p.second, { part = d.Part1 :: BasePart, weld = d, back = d.C1:Inverse(), on = on })
		end
	end
	for _, list in { p.first, p.second } do
		for _, h in list do
			h.weld.Parent = nil
			h.part.Anchored = true
		end
	end
	if wings and not view.rig.joints.wingL then
		local m = Set.measure(id)
		p.spot = V(m.across * 0.62, m.top * 0.52, m.long * 0.16) * size
		local s = m.top * size / 3.4
		for _, side in { -1, 1 } do
			for k, f in { { 0.75, 0.16, 0, 1.7, 0.62, 0.22 }, { 0.95, -0.14, 0.34, 1.5, 0.5, 0.18 }, { 0.72, -0.34, 0.62, 1.1, 0.42, 0.16 } } do
				local part: BasePart = Kit.egg(view.model, "Feather", V(f[4], f[6], f[5]) * s, CF(), if k == 1 then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(226, 232, 250), SOFT)
				table.insert(p.feathers, { part = part, side = side, off = CF(V(side * f[1], f[2] * 0.4, f[3]) * s) * A(0, side * (0.14 + k * 0.14), 0) })
			end
		end
	end
	view.model.Parent = world
	if Set.met then
		Set.met(p)
	end
	return p
end

-- Its eyes, so that they can be shut: they go flat, and then there's only a line.
local function eyesOf(p: Puppet): Eyes?
	local j = p.view.rig.joints.eyes
	local which = if j then Set.which(p, j.weld.Part1 :: BasePart) else nil
	if not j or not which then
		return nil
	end
	local eyes: Eyes = { weld = j.weld, parts = {}, lines = {}, shut = 0 }
	local first = p.first[which]
	local all = { { part = first.part, off = first.back } }
	for _, h in p.second do
		if h.on == which then
			table.insert(all, { part = h.part, off = first.back * h.weld.C0 * h.back })
		end
	end
	-- (The biggest on each side is the eye; the rest is in it.)
	local mids: { [number]: { at: Vector3, size: Vector3 } } = {}
	for _, one in all do
		local at, s = one.off.Position, one.part.Size
		local side = if at.X < 0 then -1 else 1
		if one.part.Name == "Eye" and (not mids[side] or s.Y > mids[side].size.Y) then
			mids[side] = { at = at, size = s }
		end
	end
	for _, one in all do
		local mid = mids[if one.off.Position.X < 0 then -1 else 1]
		if mid and one.part.Name ~= "Brow" and one.part.Name ~= "Cheek" and one.part.Name ~= "Blush" then
			table.insert(eyes.parts, { part = one.part, off = one.off, mid = mid.at, size = one.part.Size })
		end
	end
	for side, mid in mids do
		local out = mid.at.Z - mid.size.Z * 0.42
		for k = -4, 4 do
			local x = k / 4
			-- (Curved up in the middle: the way a face is when it's pleased.)
			local part: BasePart = Kit.egg(p.view.model, "Lid", V(mid.size.X * 0.27, mid.size.Y * 0.13, mid.size.X * 0.18), CF(), Color3.fromRGB(38, 28, 40), SOFT)
			table.insert(eyes.lines, { part = part, off = CF(mid.at.X + x * mid.size.X * 0.42, mid.at.Y, out + math.abs(x) ^ 2 * mid.size.Z * 0.16) * A(0, -side * 0.12, -x * 0.75), up = (1 - x * x) * mid.size.Y * 0.2 })
		end
	end
	return eyes
end
-- `by`: 0 open, 1 shut. `glad`: 1 curved up, -1 curved down, as they are asleep.
local function look(p: Puppet, root: CFrame, by: number, glad: number)
	local eyes = p.eyes
	if not eyes then
		return
	end
	local on = root * eyes.weld.C0
	local tall = math.max(0.06, 1 - by)
	for _, e in eyes.parts do
		local at = e.off.Position
		local flat = V(at.X, e.mid.Y + (at.Y - e.mid.Y) * tall, at.Z + by * 0.03)
		e.part.Size = V(e.size.X, math.max(0.05, e.size.Y * tall), e.size.Z)
		e.part.CFrame = if by > 0.9 then CF(0, -90, 0) else on * CF(flat) * e.off.Rotation
	end
	for _, l in eyes.lines do
		local turn = l.off.Rotation
		l.part.CFrame = if by > 0.9 then on * CF(l.off.Position + V(0, l.up * glad, 0)) * (if glad < 0 then turn:Inverse() else turn) else CF(0, -90, 0)
	end
end
function Set.shut(p: Puppet, by: number, glad: number?)
	if not p.eyes then
		p.eyes = eyesOf(p)
	end
	look(p, p.view.rig.root.CFrame, math.clamp(by, 0, 1), glad or 1)
end

-- Puts every part of it where its joints say.
function Set.settle(p: Puppet)
	local root = p.view.rig.root.CFrame
	for k, h in p.first do
		local cf = root * h.weld.C0 * h.back
		p.at[k] = cf
		h.part.CFrame = cf
	end
	for _, h in p.second do
		h.part.CFrame = p.at[h.on] * h.weld.C0 * h.back
	end
end

function Set.pose(p: Puppet, at: CFrame, now: number, joy: number?, you: Vector3?)
	PetView.pose(p.view, at, now, joy, you)
	Set.settle(p)
end

-- On the wing. (`p.beat` back to nought is a beat: down hard, and up again slower.)
function Set.fly(p: Puppet, at: CFrame, now: number, dt: number)
	p.beat += dt
	local b = p.beat
	local lift = if b < 0.09 then 0.95 - 1.75 * (b / 0.09) elseif b < 0.34 then -0.8 + 1.4 * ((b - 0.09) / 0.25) else 0.6 + math.sin(now * 9) * 0.12
	PetView.pose(p.view, at, now, 0.3)
	PetView.flap(p.view, lift)
	Set.settle(p)
	local root = p.view.rig.root.CFrame
	for _, f in p.feathers do
		f.part.CFrame = root * CF(p.spot.X * f.side, p.spot.Y, p.spot.Z) * A(0, 0, f.side * lift) * f.off
	end
end

-- Something it wears, made where it stood when it was built: hung from its head, or from the middle of it.
-- (Before it's first posed, that is.)
function Set.wear(p: Puppet, parts: { BasePart }, joint: string?)
	local j = if joint then p.view.rig.joints[joint] else nil
	local on = if j then j.weld.Part1 :: BasePart else p.view.rig.root
	for _, part in parts do
		local w = Instance.new("Weld")
		w.C0 = on.CFrame:Inverse() * part.CFrame
		local which = if j then Set.which(p, on) else nil
		table.insert(if which then p.second else p.first, { part = part, weld = w, back = CF(), on = which or 0 })
	end
end

-- Things, and people ------------------------------------------------------------------------------------
export type Prop = { parts: { BasePart }, offs: { CFrame }, model: Instance }

-- Anything built round the middle of the world, to be moved about as one, `size` times as big.
function Set.prop(world: Instance, model: Instance, size: number): Prop
	local prop: Prop = { parts = {}, offs = {}, model = model }
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Size = (d.Size * size):Max(Vector3.one * 0.05)
			table.insert(prop.parts, d)
			table.insert(prop.offs, d.CFrame - d.CFrame.Position * (1 - size))
		end
	end
	model.Parent = world
	return prop
end
function Set.move(prop: Prop, at: CFrame)
	for k, part in prop.parts do
		part.CFrame = at * prop.offs[k]
	end
end

-- The soft dark spot under something: nothing in here has a shadow of its own.
function Set.spot(world: Instance, wide: number): BasePart
	return Kit.cylinder(world, "Spot", wide, 0.03, CF(), Color3.fromRGB(20, 22, 50), { shadow = false, fade = 0.76 })
end

-- A toy person, 5 high at their own size, facing -Z. `ears`: what they've come as.
export type Person = { limbs: { { part: BasePart, limb: string, off: CFrame } }, size: number }
export type Pose = { torso: CFrame?, head: CFrame?, armL: CFrame?, armR: CFrame?, legL: CFrame?, legR: CFrame?, tail: CFrame? }
local HIP = 2
local FROM: { [string]: CFrame } = { torso = CF(), head = CF(0, 1.95, 0), armL = CF(-1.36, 1.62, 0), armR = CF(1.36, 1.62, 0), legL = CF(-0.5, 0.05, 0), legR = CF(0.5, 0.05, 0), tail = CF(0, 0.2, 0.5) }
function Set.person(world: Instance, size: number, look: { skin: Color3, top: Color3, legs: Color3, hair: Color3, ears: string?, coat: Color3? }): Person
	local p: Person = { limbs = {}, size = size }
	local m = Kit.model(world, "Person")
	local function add(limb: string, part: BasePart)
		table.insert(p.limbs, { part = part, limb = limb, off = part.CFrame - part.CFrame.Position * (1 - size) })
		part.Size = (part.Size * size):Max(Vector3.one * 0.05)
	end
	add("torso", Kit.block(m, "Torso", V(1.9, 1.9, 0.96), CF(0, 0.95, 0), look.top, SOFT))
	add("torso", Kit.block(m, "Belt", V(1.94, 0.3, 1), CF(0, 0.12, 0), look.legs, SOFT))
	for _, side in { "L", "R" } do
		add("arm" .. side, Kit.block(m, "Sleeve", V(0.82, 0.9, 0.84), CF(0, -0.2, 0), look.top, SOFT))
		add("arm" .. side, Kit.block(m, "Arm", V(0.78, 1.2, 0.8), CF(0, -1.14, 0), look.skin, SOFT))
		add("leg" .. side, Kit.block(m, "Leg", V(0.88, 1.6, 0.9), CF(0, -0.85, 0), look.legs, SOFT))
		add("leg" .. side, Kit.block(m, "Shoe", V(0.92, 0.42, 1.12), CF(0, -1.8, -0.08), Color3.fromRGB(245, 245, 250), SOFT))
	end
	add("head", Kit.cylinder(m, "Head", 1.36, 1.22, CF(0, 0.66, 0), look.skin, SOFT))
	add("head", Kit.egg(m, "Chin", V(1.36, 0.5, 1.36), CF(0, 0.1, 0), look.skin, SOFT))
	add("head", Kit.egg(m, "Hair", V(1.52, 0.96, 1.5), CF(0, 1.2, 0.06), look.hair, SOFT))
	add("head", Kit.egg(m, "Fringe", V(1.2, 0.42, 0.5), CF(0.1, 1.12, -0.52), look.hair, SOFT))
	for _, x in { -0.27, 0.27 } do
		add("head", Kit.egg(m, "Eye", V(0.2, 0.3, 0.1), CF(x, 0.72, -0.66), Color3.fromRGB(28, 26, 44), SOFT))
	end
	add("head", Kit.egg(m, "Mouth", V(0.38, 0.1, 0.1), CF(0, 0.36, -0.66), Color3.fromRGB(120, 48, 56), SOFT))
	local coat = look.coat or look.hair
	if look.ears == "pup" then
		for _, s in { -1, 1 } do
			add("head", Kit.egg(m, "Ear", V(0.42, 1.05, 0.3), CF(s * 0.86, 1.0, 0) * A(0, 0, s * 0.28), coat, SOFT))
		end
		add("head", Kit.egg(m, "Nose", V(0.34, 0.24, 0.22), CF(0, 0.54, -0.7), Color3.fromRGB(28, 26, 44), SOFT))
		add("tail", Kit.egg(m, "Tail", V(0.4, 0.4, 1.5), CF(0, 0.2, 0.55) * A(0.5, 0, 0), coat, SOFT))
	elseif look.ears == "bunny" then
		for _, s in { -1, 1 } do
			add("head", Kit.egg(m, "Ear", V(0.44, 1.7, 0.26), CF(s * 0.38, 2.1, 0) * A(0, 0, -s * 0.14), coat, SOFT))
			add("head", Kit.egg(m, "Inner", V(0.24, 1.2, 0.12), CF(s * 0.38, 2.08, -0.1) * A(0, 0, -s * 0.14), Color3.fromRGB(255, 170, 190), SOFT))
		end
		add("tail", Kit.ball(m, "Tail", 0.7, CF(0, 0.1, 0.2), coat, SOFT))
	end
	return p
end
-- `at`: where their feet are.
function Set.stand(p: Person, at: CFrame, pose: Pose)
	local hips = at * CF(0, HIP * p.size, 0)
	local all: any = pose
	local torso = hips * (all.torso or CF())
	local where: { [string]: CFrame } = {}
	for limb, from in FROM do
		local on = if limb == "legL" or limb == "legR" then hips else torso
		local joint = on * (from - from.Position * (1 - p.size))
		where[limb] = if limb == "torso" then torso else joint * (all[limb] or CF())
	end
	for _, l in p.limbs do
		l.part.CFrame = where[l.limb] * l.off
	end
end
-- Legs and arms on the run. (`s`: how far through it.)
function Set.run(s: number, wide: number): Pose
	local a = math.sin(s) * wide
	return { legL = A(a, 0, 0), legR = A(-a, 0, 0), armL = A(-a * 0.8, 0, 0), armR = A(a * 0.8, 0, 0), torso = A(-wide * 0.14, 0, 0) }
end

-- Drops the lot.
function Set.away(s: Scene?)
	if s then
		s.frame:Destroy()
	end
end

return Set
