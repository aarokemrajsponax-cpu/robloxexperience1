--!strict
-- Draws a cocoon on every carrier the server has in the round, and brings it to life: it bobs and
-- turns while it's free, sways while it's carried, its core breathes, and what circles it circles. The
-- three grandest each have a life of their own as well. Whoever carries one glows softly in its colour,
-- and leaves a little light behind them as they run.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Cocoon = require(ReplicatedStorage.Shared.Models.Cocoon)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Config = require(ReplicatedStorage.Shared.Config)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Look = require(script.Parent.Parent.UI.Look)
local Rig = require(script.Parent.Rig)
local Shaft = require(script.Parent.Shaft)

local CocoonView = {}
CocoonView.calm = false -- (Settings: fewer sparks)

export type View = {
	built: Cocoon.Built,
	rig: Rig.Rig,
	orbit: { { weld: Weld, o: any } },
	halos: { { weld: Weld, base: CFrame, h: any } },
	rarity: string,
	id: unknown, -- the number the server knows it by, as last drawn
	seed: number,
	at: Vector3?, -- where it was last drawn, free
	held: boolean?, -- somebody has it over their head
	shaft: Shaft.Shaft?, -- the pillar of light over a rare one: you can see it from across the arena
	glints: ParticleEmitter?,
	rate: number, -- of those, a second
	strain: number, -- how near it is to slipping out of somebody's hands, 0 to 1, as drawn
	jolt: number, -- just been hit: 1, dying away
	bar: { gui: BillboardGui, fill: Frame }?, -- somebody picking it up, and how far they've got
	power: number, -- how brightly it shines, for how rare it is: 0 to 1
	range: number, -- how far its light goes, lying there
	aura: Highlight?, -- round whoever has it
	trail: Trail?, -- behind it, when they run
	was: Vector3?, -- where they were the frame before
	pace: number, -- how fast they're going, studs a second
}
-- Behind somebody running with one: how fast that is, and what's too far to have gone in a frame (a portal).
local RUNNING, JUMP = 8, 14
-- The glints that drift off a fine one: how they're pulled, how big, how many a second. (The rest go up
-- gently, more of them the finer it is.)
local DRIFT: { [string]: { pull: number, size: number, rate: number? } } = {
	Mythic = { pull = 2.6, size = 0.32 }, -- up, like embers
	Celestial = { pull = -1, size = 0.32 }, -- down round the moon, like snow
	Secret = { pull = -0.5, size = 0.26, rate = 5 }, -- hardly any: it isn't telling
	Ethereal = { pull = -9, size = 0.24, rate = 7 }, -- drips
	Blessed = { pull = 1.2, size = 0.38, rate = 8 }, -- motes in the morning light
}
local UP: { pull: number, size: number, rate: number? } = { pull = 1.1, size = 0.32 }

-- What each of the three grandest does by itself: moves its own pieces, and says how the whole of it is
-- jogged. `t` is its own clock.
local ALIVE: { [string]: (rig: Rig.Rig, t: number) -> CFrame } = {}
-- (Something in there knocks, twice, every few seconds; and looks out of the keyhole, this way and that.)
function ALIVE.Secret(rig, t)
	local since = t % 6.4
	local knock = math.max(0, 1 - since / 0.2) + math.max(0, 1 - math.abs(since - 0.34) / 0.16)
	for k = 1, 4 do
		Rig.turn(rig, "Latch" .. k, CFrame.Angles(knock * 0.2, 0, 0))
	end
	Rig.turn(rig, "Shackle", CFrame.new(0, knock * 0.1, 0))
	local glance = t * 0.55
	local from, to = math.noise(math.floor(glance) * 5.31, 0.7), math.noise(math.floor(glance + 1) * 5.31, 0.7)
	local x = math.clamp((glance % 1) * 9, 0, 1)
	local shut = (t * 0.27) % 1 < 0.04
	for side = 1, 2 do
		Rig.turn(rig, "Eye" .. side, CFrame.new(math.clamp((from + (to - from) * x) * 0.34, -0.14, 0.14), 0, if shut then 0.2 else 0))
	end
	return CFrame.new(0, knock * 0.12, 0) * CFrame.Angles(knock * 0.05, 0, knock * 0.04)
end
-- (The bead at the tip is always about to part from it.)
function ALIVE.Ethereal(rig, t)
	local pull = 0.5 + 0.5 * math.sin(t * 1.5)
	Rig.turn(rig, "Tip", CFrame.new(0, pull * 0.24, 0))
	return CFrame.new(0, math.sin(t * 1.1) * 0.08, 0)
end
-- (Its wings stir, as if it were asleep.)
function ALIVE.Blessed(rig, t)
	local stir = math.sin(t * 1.3) * 0.07 + math.max(0, math.sin(t * 0.55)) ^ 16 * math.sin(t * 11) * 0.08
	Rig.turn(rig, "WingL", CFrame.Angles(0, stir, 0))
	Rig.turn(rig, "WingR", CFrame.Angles(0, -stir, 0))
	return CFrame.new()
end

-- Who's picking what up: by the cocoon's id, then by who.
type Reach = { from: number, to: number, mine: boolean }
local reaches: { [number]: { [string]: Reach } } = {}

-- One cocoon, ready to be moved by CocoonView.pose.
-- `shaft`: how tall a pillar of light it has, if it's rare enough for one.
function CocoonView.make(rarity: string, parent: Instance, shaft: number?): View
	local built = Cocoon.build(rarity, CFrame.new(), nil)
	local joints: { [string]: { base: CFrame, parts: { BasePart } } } = {}
	for k, h in built.halos do
		joints["halo" .. k] = { base = h.base, parts = h.parts }
	end
	for k, o in built.orbit do
		joints["orbit" .. k] = { base = CFrame.new(), parts = o.parts }
	end
	for k, f in built.facets do
		joints["facet" .. k] = { base = CFrame.new(), parts = f.parts }
	end
	for name, j in built.joints do
		joints[name] = j
	end
	local about = Config.Rarities[rarity]
	local drift = DRIFT[rarity] or UP
	local rate = drift.rate or 2 + (if about then about.show else 0) * 2
	local glints: ParticleEmitter? = nil
	if about and about.show >= 1 then
		local e = Instance.new("ParticleEmitter")
		e.Name = "Glints"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Palette.Rarity[rarity].glow, Palette.White)
		e.LightEmission = 0.9
		e.Lifetime = NumberRange.new(1, 2)
		e.Speed = NumberRange.new(0.2, 0.9)
		e.Acceleration = Vector3.new(0, drift.pull, 0)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, drift.size), NumberSequenceKeypoint.new(1, 0) })
		e.Rate = rate
		e.Parent = Kit.block(built.model, "Glory", Vector3.new(4, 4.8, 4), CFrame.new(), Palette.White, { fade = 1, shadow = false })
		glints = e
	end
	local rig = Rig.bind(built.model, built.core, joints)
	local view: View = { built = built, rig = rig, orbit = {}, halos = {}, rarity = rarity, seed = math.random() * 10, strain = 0, jolt = 0, glints = glints, rate = rate, power = math.clamp(0.2 + (if about then about.order else 1) * 0.14, 0, 1), range = built.light.Range, pace = 0 }
	for k, h in built.halos do
		local j = rig.joints["halo" .. k]
		table.insert(view.halos, { weld = j.weld, base = j.base, h = h })
	end
	for k, o in built.orbit do
		local j = rig.joints["orbit" .. k]
		j.weld.C1 = CFrame.new()
		table.insert(view.orbit, { weld = j.weld, o = o })
	end
	if shaft and about and about.show >= 2 then
		local top = Pets.finest(rarity)
		view.shaft = Shaft.make(built.model, Palette.Rarity[rarity].glow, if top then 7 else 3 + about.show * 0.5, shaft, if top then "strong" else nil)
	end
	built.model.Parent = parent
	return view
end

-- `lit`: how brightly it glows, 1 as normal. Used by the nests too, where it grows as it's about to open.
function CocoonView.pose(view: View, at: CFrame, now: number, lit: number?)
	local alive = ALIVE[view.rarity]
	view.rig.root.CFrame = if alive then at * alive(view.rig, now + view.seed) else at
	if view.glints then
		view.glints.Rate = if CocoonView.calm or view.held then view.rate / 3 else view.rate
	end
	if view.shaft then
		-- (Over somebody's head it starts above the cocoon: they have to see where they're going.)
		Shaft.move(view.shaft, at.Position + Vector3.new(0, if view.held then 2.6 else -3, 0))
	end
	for _, h in view.halos do
		h.weld.C0 = h.base * CFrame.Angles(0, now * h.h.speed, 0)
	end
	for _, x in view.orbit do
		local o = x.o
		if o.swim then
			-- (Round the inside of it, up and down as it goes, nose first.)
			x.weld.C0 = CFrame.Angles(o.tilt, o.turn + now * o.speed, 0) * CFrame.new(0, o.high * math.cos(now * 0.6) + math.sin(now * 1.1 + o.turn) * 0.4, -o.radius) * CFrame.Angles(0, math.pi / 2, 0)
			continue
		end
		x.weld.C0 = CFrame.Angles(o.tilt, o.turn + now * o.speed, 0) * CFrame.new(0, o.high + math.sin(now * 2 + o.turn) * 0.25, -o.radius) * (if o.tumble then CFrame.Angles(now * 1.7, now * 2.1, 0) else CFrame.Angles(0, now * 1.3, 0))
	end
	local breath = 0.5 + 0.5 * math.sin((now + view.seed) * 2.4)
	-- (A Common one glows gently; the rarer it is, the more. And more again over somebody's head.)
	local light = view.built.light
	light.Brightness = (0.5 + view.power) * (0.85 + breath * 0.6) * (if view.held then 1.3 else 1) * (lit or 1)
	light.Range = if view.held then view.range * 1.35 else view.range
	-- (The rarest one smoulders: a slow glow runs round its facets.)
	if view.rarity == "Mythic" or view.rarity == "Celestial" then
		for k, f in view.built.facets do
			local colour = f.colour:Lerp(Palette.Rarity[view.rarity].glow, 0.5 * math.max(0, math.sin(now * 1.8 - k * 0.7)) ^ 3)
			for _, p in f.skin do
				p.Color = colour
			end
		end
	end
end

-- Pushes its facets apart: 0 is shut, 1 is a stud out, and light pours from the gaps.
function CocoonView.crack(view: View, by: number)
	for k, f in view.built.facets do
		Rig.turn(view.rig, "facet" .. k, CFrame.new(f.out * by))
	end
end

local views: { [Instance]: View } = {}
local last = 0

-- The cocoon drawn on a carrier.
function CocoonView.modelOf(part: Instance): Model?
	local view = views[part]
	return if view then view.built.model else nil
end

-- Somebody has begun to pick one up (it takes this long), or isn't any more.
function CocoonView.reach(id: number, who: string, mine: boolean, seconds: number)
	local list = reaches[id] or {}
	reaches[id] = list
	list[who] = { from = os.clock(), to = os.clock() + seconds, mine = mine }
end
function CocoonView.fumble(id: number, who: string)
	if reaches[id] then
		reaches[id][who] = nil
	end
end
-- A blow has landed on whoever has it.
function CocoonView.jolt(id: number)
	-- (Not asked of the cocoon itself: it may have gone since it was last drawn.)
	for _, view in views do
		if view.id == id then
			view.jolt = 1
		end
	end
end

-- The bar over a cocoon that's being picked up: in its own colour if it's you, in red if it's
-- somebody else (whoever's nearest to having it, and you before anyone).
local function reachBar(view: View, id: unknown, free: boolean, part: BasePart, now: number)
	local list = if type(id) == "number" then reaches[id] else nil
	local best: Reach? = nil
	if list then
		for who, r in list do
			if not free or now > r.to + 0.3 then
				list[who] = nil
			elseif not best or (r.mine and not best.mine) or (r.mine == best.mine and r.to < best.to) then
				best = r
			end
		end
	end
	local bar = view.bar
	if not best then
		if bar then
			bar.gui.Enabled = false
		end
		return
	end
	if not bar then
		local gui = Instance.new("BillboardGui")
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Name = "Reach"
		gui.Size = UDim2.fromOffset(104, 16)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.MaxDistance = 90
		gui.Adornee = part
		local back = Look.box(gui, "Back", UDim2.new(1, -8, 1, -6), UDim2.fromOffset(4, 3), Look.INK, 0.1)
		Look.round(back, -1)
		Look.edge(back, Look.INK, 2.5)
		local fill = Look.box(back, "Fill", UDim2.fromScale(0, 1), nil, Look.WHITE)
		Look.round(fill, -1)
		gui.Parent = view.built.model
		bar = { gui = gui, fill = fill }
		view.bar = bar
	end
	if bar then
		bar.gui.Enabled = true
		bar.fill.Size = UDim2.fromScale(math.clamp((now - best.from) / math.max(0.05, best.to - best.from), 0.06, 1), 1)
		bar.fill.BackgroundColor3 = if best.mine then Look.rarity(view.rarity) else Look.BAD
	end
end

-- The glow round whoever has it, and the light behind them as they run. Both belong to the cocoon that's drawn,
-- so they're gone when it is, whatever became of whoever had it.
local function carried(view: View, holder: Model?, now: number, dt: number)
	local power, colour = view.power, Palette.Rarity[view.rarity].glow
	local aura = view.aura
	-- (Not on somebody who's slipped away behind a decoy; and it makes way for the blink of a blow.)
	local shown = holder ~= nil and holder:GetAttribute("Decoy") == nil and holder:FindFirstChild("Blink") == nil
	if shown and not aura then
		local new = Instance.new("Highlight")
		new.Name = "Aura"
		new.FillColor, new.OutlineColor = colour, Palette.shade(colour, 0.35)
		new.DepthMode = Enum.HighlightDepthMode.Occluded
		new.Parent = view.built.model
		view.aura = new
		aura = new
	end
	if aura then
		aura.Enabled = shown
		if shown then
			local breath = if CocoonView.calm then 0 else 0.5 + 0.5 * math.sin(now * 2.4)
			aura.Adornee = holder
			aura.FillTransparency = 0.94 - power * (0.1 + 0.08 * breath)
			aura.OutlineTransparency = 0.72 - power * (0.3 + 0.16 * breath)
		end
	end
	-- (How far they've gone, and not the cocoon: that shakes about.)
	local root = if holder then holder:FindFirstChild("HumanoidRootPart") else nil
	local was, at = view.was, if root and root:IsA("BasePart") then root.CFrame.Position else nil
	view.was = at
	local gone = if was and at then (at - was).Magnitude else 0
	local trail = view.trail
	if gone > JUMP then
		-- (Through a portal: no line of light right across the arena.)
		view.pace = 0
		if trail then
			trail:Clear()
		end
	elseif dt > 0 then
		view.pace += (gone / dt - view.pace) * math.min(1, dt * 10)
	end
	local running = shown and not CocoonView.calm and gone <= JUMP and view.pace > RUNNING
	if running and not trail then
		local new = Instance.new("Trail")
		new.Name = "Wake"
		for k = 0, 1 do
			local a = Instance.new("Attachment")
			a.Name = if k == 0 then "WakeTop" else "WakeFoot"
			a.Position = Vector3.new(0, if k == 0 then 1.1 else -1.1, 0)
			a.Parent = view.built.core
			if k == 0 then
				new.Attachment0 = a
			else
				new.Attachment1 = a
			end
		end
		new.FaceCamera = true
		new.Color = ColorSequence.new(Palette.shade(colour, 0.3), colour)
		new.Lifetime = 0.35 + power * 0.3
		new.MinLength = 0.4
		new.LightEmission, new.LightInfluence = 0.6, 0
		new.Transparency = NumberSequence.new(0.78 - power * 0.3, 1)
		new.WidthScale = NumberSequence.new(1, 0.25)
		new.Parent = view.built.model
		trail, view.trail = new, new
	end
	if trail then
		trail.Enabled = running
	end
end

-- Not in the arena any more: none of its cocoons is drawn. (Nothing moves them from here on, so one that was
-- over somebody's head as they went home would hang in the air for good where they came in.)
function CocoonView.away()
	for part, view in views do
		view.built.model:Destroy()
		views[part] = nil
	end
	table.clear(reaches)
end

-- `fighters`: everyone in it, to find whoever has each.
function CocoonView.step(now: number, fighters: { Model }?)
	local folder = Workspace:FindFirstChild("Cocoons")
	if not folder then
		return
	end
	local dt = math.clamp(now - last, 0, 0.1)
	last = now
	for part, view in views do
		if part.Parent ~= folder then
			view.built.model:Destroy()
			views[part] = nil
		end
	end
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") then
			local view = views[part]
			if not view then
				local stage = Workspace:FindFirstChild("CocoonModels")
				if not stage then
					stage = Instance.new("Folder")
					stage.Name = "CocoonModels"
					stage.Parent = Workspace
				end
				view = CocoonView.make(tostring(part:GetAttribute("Rarity")), stage :: Instance, 70)
				views[part] = view
			end
			local t = now + view.seed
			local at = part.CFrame
			local held = part:GetAttribute("State") == "held"
			view.id = part:GetAttribute("Id")
			view.held = held
			reachBar(view, view.id, not held, part, now)
			local holder: Model? = nil
			if held and fighters then
				local who = part:GetAttribute("Holder")
				for _, m in fighters do
					if m:GetAttribute("Fighter") == who then
						holder = m
					end
				end
			end
			carried(view, holder, t, dt)
			view.jolt = math.max(0, view.jolt - dt * 3.2)
			if held then
				view.at = at.Position
				-- (The looser it's held the more it struggles: you can see across the arena whose is about to go.)
				local grip = part:GetAttribute("Grip")
				local strain = if type(grip) == "number" then 1 - math.clamp(grip / 100, 0, 1) else 0
				view.strain += (strain - view.strain) * math.min(1, dt * 8)
				local wild = view.strain * 0.2 + view.jolt * 0.28
				at *= CFrame.new(0, -view.jolt * 0.5, 0) * CFrame.Angles(math.sin(t * 5) * 0.05 + math.sin(t * 23) * wild * 0.7, 0, math.sin(t * 4) * 0.08 + math.sin(t * 19) * wild)
			else
				view.strain = 0
				-- (Dropped, or pulled by a magnet: it glides there.)
				local was = view.at or at.Position
				local new = was:Lerp(at.Position, math.min(1, dt * 11))
				view.at = new
				at = CFrame.new(new + Vector3.new(0, math.sin(t * 2) * 0.35, 0)) * CFrame.Angles(0, t * 0.8, math.sin(t * 1.3) * 0.05)
			end
			CocoonView.pose(view, at, t, nil)
		end
	end
end

return CocoonView
