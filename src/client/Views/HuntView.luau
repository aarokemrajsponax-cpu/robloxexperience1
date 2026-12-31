--!strict
-- What there is to find in a show (Shared/Hunts), drawn: pumpkins that turn to look at you, presents on
-- parachutes, letters with wings, turkeys and raccoons that run for it. A soft light on the ground under each, a
-- tall one over the golden one, and how many of a full basket this player has. Where they all are comes from the
-- plan; who has caught what is the server's (Services/Hunting), and this only shows it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Find = require(ReplicatedStorage.Shared.Models.Find)
local Hunts = require(ReplicatedStorage.Shared.Hunts)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Shows = require(ReplicatedStorage.Shared.Shows)
local Short = require(ReplicatedStorage.Shared.Short)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Look = require(script.Parent.Parent.UI.Look)
local Spare = require(script.Parent.Parent.Spare)
local PetView = require(script.Parent.PetView)
local Rig = require(script.Parent.Rig)
local Shaft = require(script.Parent.Shaft)

local S = Config.Shows
local HuntView = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local NEON = Enum.Material.Neon
local WHITE = Palette.White
local COMES, GOES = 0.35, 0.45 -- how long one takes to pop up, and to go
local RACCOON = 1.15 -- how big they are
local FAR = 170 -- past this one's only moved every third frame
-- (These turn to whoever's looking: their faces are on the front.)
local FACES = { Pumpkins = true, Letters = true, Clovers = true }

-- (Its parts, however they're moved: `built` part by part, `pet` by its joints.)
type Thing = { hunt: string, gold: boolean, look: number, model: Model, built: Find.Built?, pet: PetView.View?, high: number, discs: { Part }, shaft: Shaft.Shaft?, scale: number, folded: number }
type Out = { thing: Thing, landed: boolean, steps: number, last: Vector3?, pace: number, seen: number, key: number, name: string }
local out: { [Hunts.Find]: Out } = {}
local spare: { Thing } = {} -- made already, and used again
local had: { [string]: boolean } = {} -- (act:number) theirs
local count = 0
local playing = ""
local root: Folder? = nil

local function home(): Folder
	local f = root
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Hunt"
	new.Parent = Workspace
	root = new
	return new
end
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

---------------------------------------------------------------------------------------------------
-- How many they have
---------------------------------------------------------------------------------------------------
local stage: GuiBase2d? = nil
local gui: ScreenGui? = nil
local small = false
type Tally = { frame: Frame, scale: UIScale, text: TextLabel, fill: Frame, hunt: string, popped: number }
local tally: Tally? = nil

function HuntView.mount(parent: Instance, screen: Vector2)
	if gui then
		gui:Destroy()
	end
	tally = nil
	gui, stage = Look.gui(parent, "Hunt", 3)
	small = math.min(screen.X, screen.Y) < 500
end

local function untally()
	local t = tally
	if t then
		t.frame:Destroy()
		tally = nil
	end
end
-- "3 of 8", with one of them beside it, and a line under it that fills up. (Just below what there is to do: UI/HomeHud.)
local function tallied(hunt: string, now: number)
	local on = stage
	if not on then
		return
	end
	local t = tally
	if not t or t.hunt ~= hunt then
		untally()
		local high = if small then 34 else 46
		local wide = if small then 112 else 150
		local f = Look.box(on, "Basket", UDim2.fromOffset(wide, high), UDim2.new(0.5, 0, 0, if small then 92 else 132), Look.NIGHTEST, 0.25)
		f.AnchorPoint = Vector2.new(0.5, 0)
		Look.round(f, -1)
		local scale = Instance.new("UIScale")
		scale.Parent = f
		local pic = Look.box(f, "Picture", UDim2.fromOffset(high * 1.24, high * 1.24), UDim2.new(0, high * 0.5, 0.5, 0))
		pic.AnchorPoint = Vector2.new(0.5, 0.5)
		HuntView.picture(pic, hunt)
		local text = Look.text(f, "Count", if small then 17 else 23, true)
		text.Size, text.Position = UDim2.new(1, -high * 1.1 - 10, 1, -4), UDim2.fromOffset(math.floor(high * 1.1), 0)
		Look.outline(text, 2)
		local line = Look.box(f, "Line", UDim2.new(1, -high * 1.4 - 8, 0, 3), UDim2.new(0, math.floor(high * 1.25), 1, if small then -7 else -9), Look.WHITE, 0.8)
		Look.round(line, -1)
		local fill = Look.box(line, "Fill", UDim2.fromScale(0, 1), nil, S.Hunts[hunt].colour)
		Look.round(fill, -1)
		t = { frame = f, scale = scale, text = text, fill = fill, hunt = hunt, popped = -math.huge }
		tally = t
	end
	local it = t :: Tally
	local most = S.basket.many
	it.text.Text = if count > most then count .. " found" else count .. " of " .. most
	it.text.TextColor3 = if count >= most then Palette.Gold else WHITE
	it.fill.Size = UDim2.fromScale(math.min(1, count / most), 1)
	if count > 0 then
		it.popped = now
	end
end
-- One of them, for a card or a button.
function HuntView.picture(parent: Instance, hunt: string): ViewportFrame
	return Look.model(parent, "Find", function(world)
		if hunt == "Raccoons" then
			PetView.make("raccoon", world, nil, nil)
		else
			local b = Find.build(hunt, false, 1)
			for _, p in b.pieces do
				if p.joint == "chute" then
					p.part:Destroy()
				end
			end
			b.model.Parent = world
		end
	end, V(-4, 4.6, -13), V(0, if hunt == "Raccoons" then 1.7 else 2.4, 0), 24)
end

---------------------------------------------------------------------------------------------------
-- One of them
---------------------------------------------------------------------------------------------------
local function make(hunt: string, gold: boolean, look: number): Thing
	local about = S.Hunts[hunt]
	local colour = if gold then Palette.Gold else about.colour
	local model: Model, built: Find.Built?, pet: PetView.View?
	local high = 0
	if hunt == "Raccoons" then
		local view = PetView.make("raccoon", nil, if gold then "Gold" else nil, { size = RACCOON, plain = true })
		for _, p in Find.bag(view.model, view.rig.root.CFrame, RACCOON, gold) do
			Rig.hang(view.rig.root, p)
		end
		for _, d in view.model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CastShadow = false
			end
		end
		model, pet, high = view.model, view, view.top + 1.4
	else
		local b = Find.build(hunt, gold, look)
		model, built, high = b.model, b, b.high
	end
	model.Name = hunt
	local discs = {
		Kit.cylinder(model, "Ring", 1, 0.1, CF(0, -400, 0), colour, { material = NEON, fade = 0.78, shadow = false }),
		Kit.cylinder(model, "Ring", 1, 0.12, CF(0, -400, 0), if gold then Color3.fromRGB(255, 240, 180) else colour, { material = NEON, fade = 0.6, shadow = false }),
	}
	local shaft: Shaft.Shaft? = nil
	if gold then
		-- (Seen from anywhere.)
		shaft = Shaft.make(model, Palette.Gold, 5, 70, "strong")
		local e = Instance.new("ParticleEmitter")
		e.Name = "Sparks"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Palette.Gold, WHITE)
		e.LightEmission = 0.9
		e.Lifetime = NumberRange.new(0.6, 1.2)
		e.Speed = NumberRange.new(2, 5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
		e.Rate = 16
		e.Parent = discs[2]
	end
	if hunt == "Pumpkins" then
		Kit.light(discs[1], colour, 1.4, 12)
	end
	return { hunt = hunt, gold = gold, look = look, model = model, built = built, pet = pet, high = high, discs = discs, shaft = shaft, scale = -1, folded = 0 }
end

local function take(hunt: string, find: Hunts.Find): Thing?
	local look = if hunt == "Raccoons" or hunt == "Turkeys" or hunt == "Pumpkins" or hunt == "Letters" or hunt == "Clovers" then 0 else find.seed % 4
	for k, thing in spare do
		if thing.hunt == hunt and thing.gold == find.gold and thing.look == look then
			return table.remove(spare, k)
		end
	end
	return Spare.make("find " .. hunt .. look .. tostring(find.gold), function(): Thing
		return make(hunt, find.gold, look)
	end)
end
local function back(find: Hunts.Find, o: Out)
	out[find] = nil
	o.thing.model.Parent = nil
	table.insert(spare, o.thing)
end

local moving: { BasePart }, to: { CFrame } = {}, {} -- (all of them are moved at once)
local function move(p: BasePart, cf: CFrame)
	table.insert(moving, p)
	table.insert(to, cf)
end

-- How each part that moves by itself does. `run`: 0 standing, 1 flat out. `up`: still in the air.
local function turned(hunt: string, joint: string, now: number, steps: number, run: number, up: boolean): CFrame
	local side = if string.sub(joint, -1) == "L" then -1 else 1
	if hunt == "Letters" then
		return A(0, side * 0.25, side * (0.2 + math.sin(now * (if up then 11 else 5)) * (if up then 0.55 else 0.35)))
	elseif joint == "head" then
		-- (It pecks at the air with every step.)
		return CF(0, 0, -math.abs(math.sin(steps)) * 0.35 * run) * A(math.sin(now * 1.7) * 0.08 * (1 - run), math.sin(now * 0.9) * 0.5 * (1 - run), 0)
	elseif joint == "tail" then
		return A(-0.12 * run, 0, math.sin(now * 2.2) * 0.05 + math.sin(steps) * 0.07 * run)
	elseif joint == "wingL" or joint == "wingR" then
		return A(0, 0, side * (0.05 + (0.55 + math.sin(now * 24) * 0.5) * run))
	elseif joint == "legL" or joint == "legR" then
		return A(math.sin(steps) * side * 0.8 * run, 0, 0)
	end
	return CFrame.identity
end

local function pose(o: Out, find: Hunts.Find, t: number, now: number, dt: number, eye: Vector3)
	local thing = o.thing
	local hunt = thing.hunt
	local about = S.Hunts[hunt]
	local place = Hunts.place(hunt, find, t)
	local spot = place.Position
	local up = t < find.at
	-- Up out of the ground (or out of nowhere, high up), and away again.
	local since = t - find.at + about.falls
	local s = (if since < COMES then Effects.pop(math.max(0, since / COMES)) else 1) * smooth((find.to - t) / GOES)
	-- (It winks before it goes.)
	local left = find.to - t
	local hide = left < 1.8 and left > GOES and math.floor(left * 6) % 2 == 0
	local last = o.last
	if last and dt > 0 then
		local gone = (spot - last).Magnitude
		o.steps += gone * 1.1
		o.pace += (math.clamp(gone / dt / 12, 0, 1) - o.pace) * math.min(1, dt * 9)
	end
	o.last = spot
	local key = o.key
	local facing = if FACES[hunt] and (V(eye.X, spot.Y, eye.Z) - spot).Magnitude > 0.1 then CFrame.lookAt(spot, V(eye.X, spot.Y, eye.Z)) else place
	local ground = facing
	if hunt == "Letters" then
		facing = facing * CF(0, 0.5 + math.sin(now * 2 + key) * 0.35, 0) * A(0, 0, math.sin(now * 1.6 + key) * (if up then 0.3 else 0.1))
	elseif hunt == "Clovers" then
		facing = facing * A(0, math.sin(now * 1.3 + key) * 0.35, math.sin(now * 1.9 + key) * 0.09)
	elseif hunt == "Pumpkins" or hunt == "Eggs" then
		-- (Every so often it can't keep still.)
		local x = (now * 0.45 + key * 0.37) % 1
		local shake = if x < 0.32 then math.sin(x / 0.32 * math.pi) else 0
		facing = facing * CF(0, shake * math.abs(math.sin(now * 13)) * 0.45, 0) * A(0, 0, math.sin(now * 13) * 0.16 * shake)
	elseif hunt == "Gifts" and not up then
		local x = (now * 0.5 + key * 0.37) % 1
		facing = facing * CF(0, if x < 0.3 then math.sin(x / 0.3 * math.pi) * 0.9 else 0, 0)
	elseif hunt == "Turkeys" then
		facing = facing * CF(0, math.abs(math.sin(o.steps)) * 0.3 * o.pace, 0) * A(-0.1 * o.pace, 0, math.sin(o.steps) * 0.1 * o.pace)
	end
	local pet, built = thing.pet, thing.built
	if pet then
		PetView.pose(pet, facing * CF(0, -(1 - math.min(1, s)) * thing.high, 0), now, 0.2 + 0.5 * o.pace, nil)
	elseif built then
		local size = if hide then s * 0.82 else s
		if math.abs(size - thing.scale) > 0.004 then
			thing.scale = size
			for _, p in built.pieces do
				p.part.Size = (p.size * math.max(size, 0.02)):Max(Vector3.one * 0.05)
			end
		end
		-- (A parachute that's done its job folds up on top.)
		local fold = if built.joints.chute then smooth((t - find.at) / 0.7) else 0
		local joints: { [string]: CFrame } = {}
		for name, at in built.joints do
			joints[name] = CF(at.Position * size) * at.Rotation * (if name == "chute" then CF(0, -4.5 * fold, 0) else turned(hunt, name, now + key, o.steps, o.pace, up))
		end
		for _, p in built.pieces do
			local off = if size == 1 then p.off else p.off - p.off.Position * (1 - size)
			move(p.part, facing * (if p.joint then joints[p.joint] * off else off))
			if fold ~= thing.folded and p.joint == "chute" then
				p.part.Transparency = p.fade + (1 - p.fade) * fold
			end
		end
		thing.folded = fold
	end
	-- What's under it: bigger as it comes down.
	local near = if up then 0.35 + 0.65 * math.clamp(1 - (find.at - t) / about.falls, 0, 1) else 1
	local pulse = math.sin(now * 4 + key) * 0.06
	local foot = V(ground.Position.X, if up then find.spot.Y else ground.Position.Y, ground.Position.Z)
	for k, d in thing.discs do
		local wide = (if k == 1 then about.reach * 1.5 else 4.4) * near * math.max(0.05, math.min(1, s))
		if math.abs(d.Size.Y - wide) > 0.05 then
			d.Size = V(d.Size.X, wide, wide)
		end
		d.Transparency = (if k == 1 then 0.8 else 0.62) + pulse
		move(d, CF(foot + V(0, 0.02 + k * 0.03, 0)) * A(0, 0, math.pi / 2))
	end
	if thing.shaft then
		move(thing.shaft.part, CF(foot))
	end
	if not up and not o.landed then
		o.landed = true
		if t - find.at < 1 then
			Effects.dust(foot, 6)
			Effects.sparkle(foot + V(0, 1.5, 0), if find.gold then Palette.Gold else about.colour, if find.gold then 24 else 8, 10, 0.6)
			Sounds.play(if find.gold then "bloomLit" else "pop", { at = foot, volume = if find.gold then 1 else 0.6 })
		end
	end
end

---------------------------------------------------------------------------------------------------
-- All of it
---------------------------------------------------------------------------------------------------
local function id(a: number, n: number): string
	return a .. ":" .. n
end

-- They've gone somewhere it can't be seen from.
function HuntView.clear()
	for find, o in out do
		o.thing.model:Destroy()
		out[find] = nil
	end
	for _, thing in spare do
		thing.model:Destroy()
	end
	table.clear(spare)
	untally()
end

local frame, before = 0, 0
-- Once a frame. `plan`: the show as it is wherever this player is; `t`: how far into it; `at`: where they're
-- standing; `eye`: where it's seen from.
function HuntView.step(now: number, plan: Shows.Plan?, t: number, at: Vector3?, eye: Vector3)
	if not plan then
		if playing ~= "" then
			playing, count = "", 0
			table.clear(had)
			HuntView.clear()
		end
		return
	end
	if playing ~= plan.id .. plan.seed then
		playing, count = plan.id .. plan.seed, 0
		table.clear(had)
	end
	frame += 1
	local dt = math.clamp(now - before, 0, 0.1)
	before = now
	table.clear(moving)
	table.clear(to)
	local on: string? = nil
	for a, act in plan.acts do
		local hunt = act.hunt
		if not hunt or t < act.from or t > act.to then
			continue
		end
		on = hunt
		local falls = S.Hunts[hunt].falls
		for n, find in act.finds do
			if t < find.at - falls or t >= find.to or had[id(a, n)] then
				continue
			end
			local o = out[find]
			if not o then
				local thing = take(hunt, find)
				if not thing then
					continue
				end
				thing.model.Parent = home()
				o = { thing = thing, landed = false, steps = 0, last = nil, pace = 0, seen = 0, key = find.seed % 20, name = id(a, n) }
				out[find] = o
			end
			local it = o :: Out
			it.seen = frame
			if (Hunts.place(hunt, find, t).Position - eye).Magnitude < FAR or (frame + n) % 3 == 0 then
				pose(it, find, t, now, dt, eye)
			end
		end
	end
	for find, o in out do
		if o.seen ~= frame then
			back(find, o)
		end
	end
	if #moving > 0 then
		Workspace:BulkMoveTo(moving, to, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local c = tally
	if on and (not c or c.hunt ~= on) then
		tallied(on, now)
		c = tally
	elseif not on and c then
		untally()
		c = nil
	end
	if c then
		local x = math.clamp((now - c.popped) / 0.35, 0, 1)
		c.scale.Scale = if Effects.calm then 1 else 1 + math.sin(x * math.pi) * 0.22
	end
end

-- One of theirs: the server says so. `at`: where they are.
function HuntView.found(e: any, at: Vector3?)
	local about = S.Hunts[e.hunt]
	if not about or type(e.count) ~= "number" then
		return
	end
	local name = id(e.act, e.n)
	had[name] = true
	count = e.count
	local spot = at
	for _, o in out do
		if o.name == name and o.last then
			spot = o.last + V(0, 1.5, 0)
		end
	end
	local colour = if e.gold then Palette.Gold else about.colour
	if spot then
		Effects.ring(spot - V(0, 1, 0), colour, if e.gold then 26 else 13, 0.45)
		Effects.bits(spot + V(0, 1, 0), { colour, WHITE, Palette.shade(colour, -0.2) }, if e.gold then 20 else 9, if e.gold then 26 else 16, 0.45, 0.8)
		Effects.sparkle(spot + V(0, 1, 0), colour, if e.gold then 40 else 14, 16, 0.8)
		Effects.word(if e.gold then string.upper(about.gold) .. "!" else "+" .. Short.money(e.amount), spot + V(0, 4, 0), colour, if e.gold then 40 else 32)
	end
	tallied(e.hunt, os.clock())
	Sounds.play("pop", { pitch = 1.1 + (e.count % 8) * 0.05 })
	Sounds.play(if e.gold then "revealBig" elseif e.count == S.basket.many then "fanfare" else "coins", { volume = 0.8 })
end

return HuntView
