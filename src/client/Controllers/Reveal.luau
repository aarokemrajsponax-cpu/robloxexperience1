--!strict
-- A cocoon opening. The camera comes in close and the lights go down. Its kind is named, one after
-- another up to its own, with the odds; then the black shapes of what could be in it go by, slower and
-- slower, and stop at the one that is. It's stamped with how lucky that was, and turns to gold or starlight
-- if it's going to. Then it bursts, the pet steps out in full colour with its card, and it flies off to its
-- stand and starts to earn. (What comes when is worked out in Shared/Roll, and never teases.)
-- A press skips ahead at any point. A Legendary one or finer also opens in its own way once its kind has
-- been named (Views/Films): the three finest on a stage of their own, with the screen going to one colour
-- on the way there and back. A fine one has a button beside its card that sends a picture of it to somebody.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Roll = require(ReplicatedStorage.Shared.Roll)
local Short = require(ReplicatedStorage.Shared.Short)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Share = require(script.Parent.Parent.Fx.Share)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Headline = require(script.Parent.Parent.UI.Headline)
local Look = require(script.Parent.Parent.UI.Look)
local Shape = require(script.Parent.Parent.UI.Shape)
local CocoonView = require(script.Parent.Parent.Views.CocoonView)
local Films = require(script.Parent.Parent.Views.Films)
local PetView = require(script.Parent.Parent.Views.PetView)
local Rays = require(script.Parent.Parent.Views.Rays)

local Reveal = {}
Reveal.sharing = false -- a picture's being taken of it

export type Hatched = { nest: number, rarity: string, id: string, uid: number, new: boolean, out: boolean, finish: string?, set: string? }

local FANFARE = 0.55 -- the tune comes in as the pet lands, not on top of the burst
local CLEAR = 0.22 -- the black goes off it, and there it is in full colour
-- How long the card stays up by itself: long enough to read, and longer for something worth looking at.
local STAYS = { usual = 2.9, new = 4.4, fine = 7 }
local CUT = 0.4 -- off to the stage under the island, for one that has it to itself
local LIFT = 0.45 -- and this long for the screen to clear, there and back
local NAMED = 1.5 -- on the stage, its name stays up this long; then there's only the stage
-- Off to its stand: a crouch, over in a curve, and a moment to see it land.
local CROUCH, FLY, STAY = 0.16, 0.74, 0.42
local NIGHT = Color3.fromRGB(5, 4, 9)

local gui: ScreenGui? = nil
local parts: { [string]: any } = {}
local small = false
local queue: { { e: Hatched, frame: CFrame } } = {}
type Skin = { p: BasePart, colour: Color3 }
type Running = {
	e: Hatched,
	frame: CFrame,
	age: number,
	plan: Roll.Plan,
	beat: number, -- the next of its beats
	pulse: number, -- just jumped at one: 1, dying away
	stalled: boolean,
	stamped: boolean,
	burst: boolean,
	rising: boolean,
	tune: number?,
	show: number,
	stays: number,
	cocoon: CocoonView.View,
	pet: PetView.View,
	skin: { Skin }?, -- what it's painted, to come out of the dark
	rays: Rays.Rays,
	face: CFrame, -- where the pet was last drawn
	start: CFrame?,
	over: boolean,
	film: Films.Film?,
	set: Films.Set?,
	egg: CFrame, -- and the cocoon, for one with a film of its own
	cue: number,
	veil: number?,
}
local running: Running? = nil
-- On its way to its stand.
local trip: { e: Hatched, pet: PetView.View, from: CFrame, to: CFrame, eye: Vector3, look: Vector3, age: number, spark: number, down: boolean, gone: boolean, lift: boolean }? = nil
local dark: ColorCorrectionEffect? = nil
local from: CFrame? = nil -- where the camera was
local BACK = 0.32 -- seconds it takes to go back there
local back: { from: CFrame, to: CFrame, age: number, veil: boolean, flown: boolean? }? = nil

-- Set by Controllers/Home: one has started, and it's all over.
Reveal.onStart = function(_e: Hatched) end
Reveal.onDone = function(_e: Hatched) end
-- And this: where it's going to stand, if it's going to.
Reveal.stand = function(_e: Hatched): CFrame?
	return nil
end

-- How dark it is round the edges: 0 not at all, 1 as dark as it gets.
local function dusk(much: number)
	parts.round.Visible = much > 0.01
	for _, side in parts.round:GetChildren() do
		(side :: Frame).BackgroundTransparency = 1 - much
	end
end

function Reveal.mount(parent: Instance, screen: Vector2)
	small = math.min(screen.X, screen.Y) < 500
	if gui then
		gui:Destroy()
	end
	local on, g = Look.gui(parent, "Reveal", 25, true)
	on.Enabled = false
	gui = on
	local touch = Instance.new("TextButton")
	touch.Name = "Next"
	touch.Text = ""
	touch.AutoButtonColor = false
	touch.BackgroundTransparency = 1
	touch.Size = UDim2.fromScale(1, 1)
	touch.Parent = g
	touch.Activated:Connect(Reveal.skip)
	local flash = Look.box(g, "Flash", UDim2.fromScale(1, 1), nil, Look.WHITE, 1)
	flash.ZIndex = 5
	parts.flash = flash
	Shape.mount(g, small)
	Headline.mount(g, screen.X, small)
	-- (Dark all round while it's shut, so there's one thing to look at and the words have something to
	-- stand on: from each side, and more from the top.)
	local round = Look.box(g, "Round", UDim2.fromScale(1, 1))
	round.Visible = false
	for name, x in {
		Top = { UDim2.fromScale(1, 0.5), UDim2.new(), 90, 0.12 },
		Left = { UDim2.fromScale(0.4, 1), UDim2.new(), 0, 0.12 },
		Right = { UDim2.fromScale(0.4, 1), UDim2.fromScale(0.6, 0), 180, 0.12 },
		Under = { UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0.7), 270, 0.2 },
	} :: { [string]: { any } } do
		Look.shade(Look.box(round, name, x[1], x[2], NIGHT), Look.WHITE, Look.WHITE, x[3]).Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, x[4]), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 1) })
	end
	parts.round = round
	dusk(0)
	local veil = Look.box(g, "Veil", UDim2.fromScale(1, 1), nil, Look.INK, 1)
	veil.ZIndex = 6
	parts.veil = veil
	local foot = Look.box(g, "Foot", UDim2.fromScale(1, 0.46), UDim2.fromScale(0, 0.54), Look.INK)
	local fade = Look.shade(foot, Look.WHITE, Look.WHITE, 90)
	fade.Transparency = NumberSequence.new(1, 0.35)
	parts.foot = foot
	-- (What it is, on a card of its own: the name, then how rare and what it earns side by side.)
	local wide, high = if small then 470 else 700, if small then 132 else 206
	local card = Look.box(g, "Card", UDim2.fromOffset(wide, high), UDim2.new(0.5, 0, 1, if small then -10 else -34), Look.WHITE)
	card.AnchorPoint = Vector2.new(0.5, 1)
	Look.round(card, if small then 18 else 26)
	Look.shade(card, Look.NIGHT, Look.NIGHTEST)
	parts.edge = Look.edge(card, Look.VIOLET, if small then 3.5 else 5)
	parts.card = card
	parts.scale = Instance.new("UIScale")
	parts.scale.Parent = card
	parts.name = Look.text(card, "Name", if small then 34 else 54, true)
	parts.name.Position = UDim2.fromOffset(0, if small then 5 else 9)
	Look.outline(parts.name, if small then 3 else 5)
	local pad, gap = if small then 12 else 20, if small then 8 else 12
	local each, tall = (wide - pad * 2 - gap) / 2, if small then 30 else 46
	for k, what in { "Rarity", "Income" } do
		local pill = Look.box(card, what .. "Pill", UDim2.fromOffset(each, tall), UDim2.fromOffset(pad + (k - 1) * (each + gap), if small then 50 else 80), Look.WHITE, if k == 1 then 0 else 0.92)
		Look.round(pill, -1)
		local t = Look.text(card, what, if small then 17 else 25, true, if k == 1 then Look.WHITE else Palette.Lime)
		t.Position, t.Size = pill.Position + UDim2.fromOffset(10, 0), UDim2.fromOffset(each - 20, tall)
		t.ZIndex = 2
		Look.outline(t, 2)
		if k == 1 then
			parts.pill, parts.rarity = pill, t
		else
			parts.income = t
		end
	end
	parts.odds = Look.text(card, "Odds", if small then 14 else 19, true, Look.LILAC)
	parts.odds.Position = UDim2.fromOffset(pad, if small then 85 else 134)
	parts.odds.Size = UDim2.new(1, -pad * 2, 0, if small then 20 else 28)
	parts.go = Look.text(card, "Go", if small then 13 else 17, true, Look.WHITE)
	parts.go.Position = UDim2.fromOffset(0, if small then 106 else 168)
	local new = Look.box(g, "New", UDim2.fromOffset(if small then 84 else 130, if small then 32 else 48), UDim2.new(0.5, wide / 2 - (if small then 26 else 40), 1, -high - (if small then 12 else 38)), Palette.Yellow)
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.Rotation = 7
	new.ZIndex = 3
	Look.round(new, 12)
	Look.edge(new, Look.INK, 3)
	local t = Look.text(new, "Text", if small then 22 else 34, true, Look.INK)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "NEW!"
	parts.new = new
	-- (Beside the card, under a thumb: only for a pet somebody would want to show.)
	local send = Look.button(g, "Share", UDim2.fromOffset(if small then 104 else 150, if small then 46 else 62), Palette.Blue, "Share", if small then 20 else 27, Reveal.share)
	send.AnchorPoint = Vector2.new(0, 1)
	send.Position = UDim2.new(0.5, wide / 2 + (if small then 10 else 18), 1, if small then -12 else -38)
	send.ZIndex = 4
	send.Visible = false
	parts.share = send
	if dark then
		dark:Destroy()
	end
	local d = Instance.new("ColorCorrectionEffect")
	d.Name = "RevealDark"
	d.Enabled = false
	d.Parent = Lighting
	dark = d
end

-- What the card says.
local function say(e: Hatched, finish: string?)
	local pet = Pets.byId[e.id]
	local colour = Look.rarity(pet.rarity)
	local name = Pets.title(e.id, finish)
	parts.name.Text = name
	parts.name.TextSize = math.min(if small then 34 else 54, math.floor((if small then 440 else 660) / (#name * 0.54)))
	parts.name.TextColor3 = if finish then Palette.shade(PetView.glow(e.id, finish), 0.2) else Look.WHITE
	local one = Pets.oneIn(e.id, finish)
	parts.rarity.Text = Pets.tier(pet.rarity) .. (if one then "  ·  1 in " .. Short.count(one) else "")
	Look.deep(parts.pill, colour)
	parts.edge.Color = if finish then PetView.glow(e.id, finish) else colour
	parts.income.Text = "Earns " .. Short.money(Economy.petIncome({ uid = 0, id = e.id, level = 1, finish = finish })) .. " a second"
	local season = Config.Rarities[pet.rarity].season
	local chance = 0
	for _, o in Economy.odds(e.rarity) do
		chance = if o.id == e.id then o.chance else chance
	end
	parts.odds.Text = (
		if finish then string.format("%s%% of pets hatch %s: it earns %d times as much.", tostring(Config.Finishes[finish].chance), string.lower(Config.Finishes[finish].name), Config.Finishes[finish].worth)
		elseif season then "Only from " .. e.rarity .. " cocoons, only in season."
		elseif Config.Rarities[pet.rarity].event then string.format("Only from Vespera. %d%% of her cocoons have one.", math.floor(chance * 100 + 0.5))
		else string.format("%d%% of %s cocoons have one.", math.floor(chance * 100 + 0.5), e.rarity)
	)
	parts.go.Text = (if e.out then "" else "It rests until there's a stand free.  ") .. "Press to carry on"
end

local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end

local function begin()
	local first = table.remove(queue, 1)
	if not first then
		return
	end
	local stage = Workspace:FindFirstChild("HomeModels") or Workspace
	local e = first.e
	local film = Films.list[e.rarity]
	local away = film ~= nil and film.away
	local frame = first.frame * CFrame.new(Plot.Nests[e.nest] or Plot.Nests[1])
	local plan = Roll.plan(e.rarity, e.id, e.uid, e.finish, if film then film.burst else nil, away)
	-- (No pillar of light where there's a sky painted behind it.)
	local cocoon, pet = CocoonView.make(e.rarity, stage), PetView.make(e.id, stage, e.finish, { lit = true, shaft = if away then nil else 22 })
	local set = Films.make(e.rarity, frame * CFrame.new(0, 2.9 - (if away then Films.DEEP else 0), 0), stage, cocoon, pet)
	local skin: { Skin }? = nil
	if not away then
		skin = {}
		for _, d in pet.model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 and d.Material ~= Enum.Material.Neon then
				table.insert(skin :: { Skin }, { p = d :: BasePart, colour = d.Color })
			end
		end
	end
	running = {
		e = e,
		frame = frame,
		age = 0,
		plan = plan,
		beat = 1,
		pulse = 0,
		stalled = false,
		stamped = false,
		burst = false,
		rising = false,
		tune = nil,
		show = Pets.show(e.id, nil),
		stays = if Pets.show(e.id, e.finish) >= 2 then STAYS.fine elseif e.new then STAYS.new else STAYS.usual,
		cocoon = cocoon,
		pet = pet,
		skin = skin,
		rays = Rays.make(stage, Palette.Rarity[plan.beats[1].rarity].glow),
		face = frame,
		start = nil,
		over = false,
		film = film,
		set = set,
		egg = if set then set.egg else frame,
		cue = 1,
		veil = nil,
	}
	back = nil
	Headline.clear()
	Shape.clear()
	Shape.prepare(plan.beats[1].id)
	if gui then
		gui.Enabled = true
	end
	Reveal.onStart(e)
end

function Reveal.start(e: Hatched, base: CFrame)
	table.insert(queue, { e = e, frame = base })
	if not running and not trip then
		begin()
	end
end

function Reveal.running(): boolean
	return running ~= nil or trip ~= nil or back ~= nil
end

-- The camera's on the stage under the island: what goes with it (the weather) should stay behind.
function Reveal.away(): boolean
	local r = running
	return r ~= nil and r.film ~= nil and r.film.away and r.age >= r.plan.own + CUT
end

function Reveal.skip()
	local p = trip
	if p then
		p.age = math.max(p.age, CROUCH + FLY + STAY)
		return
	end
	local r = running
	if not r or r.veil or Reveal.sharing then
		return
	end
	if r.age < r.plan.burst then
		r.age = r.plan.burst
	elseif r.age > r.plan.burst + 0.7 then
		r.over = true
	end
end

-- A picture of it, to somebody: the card stays in it, and what can be pressed doesn't. (Where it can't
-- be done the button's gone for good, and nobody presses it twice.)
local shares = true
function Reveal.share()
	local r = running
	if not r or r.veil or Reveal.sharing then
		return
	end
	Reveal.sharing = true
	Share.now(function()
		parts.share.Visible, parts.go.Visible = false, false
	end, function()
		Reveal.sharing = false
		parts.go.Visible = true
	end, function(ok: boolean)
		shares = shares and ok
	end)
end

-- Everything of it off the screen and out of the world, at once: all but the pet, if it's `off` to its
-- stand (the card goes by itself then).
local function clear(off: boolean?)
	local r = running
	if not r then
		return
	end
	running = nil
	Sounds.stop("rise")
	if r.set then
		r.set.home:Destroy()
	end
	r.cocoon.built.model:Destroy()
	r.rays.part:Destroy()
	Shape.clear()
	if dark then
		dark.Enabled = false
	end
	parts.flash.BackgroundTransparency = 1
	if not off then
		dusk(0)
	end
	parts.new.Visible = false
	parts.share.Visible = false
	if not off then
		Headline.clear()
		parts.veil.BackgroundTransparency = 1
		r.pet.model:Destroy()
		Reveal.onDone(r.e)
	end
end
local function finish(camera: Camera?)
	local r = running
	if not r then
		return
	end
	local away = r.film ~= nil and r.film.away
	if away and camera and from then
		camera.CFrame = from
	end
	-- (Straight on to the next one, if there's another waiting; and nobody who's asked for calm is flown about.)
	local to = if camera and #queue == 0 and r.e.out and not Effects.calm then Reveal.stand(r.e) else nil
	if camera and to then
		local at = if away then r.frame * CFrame.new(0, 2.9, 0) * CFrame.Angles(0, math.pi / 2, 0) else r.face
		if away then
			camera.CFrame = CFrame.lookAt((r.frame * CFrame.new(-11, 7.6, 1)).Position, at.Position + Vector3.new(0, 1, 0))
		end
		clear(true)
		trip = { e = r.e, pet = r.pet, from = at, to = to, eye = camera.CFrame.Position, look = at.Position + Vector3.new(0, 1, 0), age = 0, spark = 0, down = false, gone = false, lift = away }
		local trail = Instance.new("Trail")
		local glow = PetView.glow(r.e.id, r.e.finish)
		for k, y in { 1.1, -0.9 } do
			local a = Instance.new("Attachment")
			a.Name = "Silk" .. k
			a.Position = Vector3.new(0, 1.6 + y, 0)
			a.Parent = r.pet.rig.root
			if k == 1 then
				trail.Attachment0 = a
			else
				trail.Attachment1 = a
			end
		end
		trail.Name = "Silk"
		trail.Color = ColorSequence.new(glow, Palette.White)
		trail.LightEmission, trail.LightInfluence = 0.7, 0
		trail.Lifetime = 0.5
		trail.Transparency = NumberSequence.new(0.25, 1)
		trail.WidthScale = NumberSequence.new(1, 0.15)
		trail.Parent = r.pet.model
		Sounds.play("close")
		return
	end
	if not away then
		-- (The pet goes off to its stand in a puff.)
		Effects.sparkle((r.frame * CFrame.new(0, 4.4, 0)).Position, PetView.glow(r.e.id, r.e.finish), 22, 16, 0.6)
	end
	clear()
	if #queue > 0 then
		begin()
	else
		Sounds.play("close")
		back = { from = if camera then camera.CFrame else CFrame.new(), to = from or CFrame.new(), age = 0, veil = away }
	end
end

-- The card, and what's stamped above it, on their way out. `x`: how far, 0 to 1.
local function putAway(x: number, hidden: boolean)
	if parts.round.Visible then
		dusk(math.min(1 - parts.round.Top.BackgroundTransparency, 0.75 * (1 - x)))
	end
	parts.scale.Scale = math.max(0.02, 1 - x * x)
	parts.card.Visible = x < 1 and not hidden
	parts.foot.Visible = x < 1 and not hidden
end

-- The card away, and the camera back where it was.
local function leave(dt: number, camera: Camera?)
	local b = back
	if not b then
		return
	end
	b.age += dt
	local x = math.clamp(b.age / (if b.veil then LIFT else BACK), 0, 1)
	-- (Back from the stage, the screen clears; the card went while it was covered.)
	parts.veil.BackgroundTransparency = if b.veil then x else 1
	putAway(if b.flown then 1 else math.min(1, x / 0.5), b.veil)
	if camera and from and camera.CameraType == Enum.CameraType.Scriptable then
		camera.CFrame = b.from:Lerp(b.to, ease(x))
	end
	if x >= 1 then
		Reveal.stop(camera)
	end
end

-- Down on its stand: from here on it's the base's own pet, and earning.
local function land(now: number)
	local p = trip
	if not p or p.down then
		return
	end
	p.down = true
	local at, light = p.to.Position, PetView.glow(p.e.id, p.e.finish)
	Sounds.play("settle")
	Sounds.play("coins")
	Effects.ring(at, light, 11, 0.45)
	Effects.sparkle(at + Vector3.new(0, 1, 0), light, 16, 12, 0.6)
	Effects.word("+" .. Short.money(Economy.petIncome({ uid = 0, id = p.e.id, level = 1, finish = p.e.finish })), at + Vector3.new(0, 4.6, 0), Palette.Lime, 40)
	Reveal.onDone(p.e)
end

local function fly(now: number, dt: number, camera: Camera?)
	local p = trip
	if not p then
		return
	end
	if p.down and not p.gone then
		-- (A frame later, when the one that lives there has been put out: never a moment with neither.)
		p.gone = true
		p.pet.model:Destroy()
	end
	local was = p.age
	p.age += dt
	if was < CROUCH and p.age >= CROUCH then
		Sounds.play("hop")
	end
	local x = math.clamp((p.age - CROUCH) / FLY, 0, 1)
	local along = ease(x) * 0.6 + x * 0.4
	local a, c = p.from.Position, p.to.Position
	local top = (a + c) / 2 + Vector3.new(0, 9.5, 0)
	local at = a * (1 - along) ^ 2 + top * 2 * along * (1 - along) + c * along ^ 2
	if not p.down then
		local dip = math.sin(math.clamp(p.age / CROUCH, 0, 1) * math.pi) * 0.55
		-- (Nose up on the way up, and down on the way down.)
		local turn = p.from.Rotation:Lerp(p.to.Rotation, along) * CFrame.Angles(math.sin(x * math.pi * 2) * 0.3, 0, 0)
		PetView.pose(p.pet, CFrame.new(at - Vector3.new(0, dip, 0)) * turn, now, if x > 0 and x < 1 then 0.6 else 0)
		if x > 0 and p.age - p.spark > 0.055 then
			p.spark = p.age
			Effects.sparkle(at + Vector3.new(0, 1.4, 0), PetView.glow(p.e.id, p.e.finish), 4, 5, 0.6)
		end
	end
	if p.lift then
		parts.veil.BackgroundTransparency = math.clamp(p.age / LIFT, 0, 1)
	end
	local gone = math.min(1, p.age / 0.18)
	putAway(gone, p.lift)
	Headline.step(dt, 1 - gone)
	if gone >= 1 then
		Headline.clear()
	end
	if camera then
		-- (In front of the stand by the time it's there, having watched it all the way over.)
		local reach = ease((p.age - 0.05) / (CROUCH + FLY))
		local eye = p.eye:Lerp((p.to * CFrame.new(0, 5.4, -15)).Position, reach)
		camera.CFrame = CFrame.lookAt(eye, p.look:Lerp(at + Vector3.new(0, 1.5, 0), math.min(1, p.age / 0.25)))
	end
	if x >= 1 then
		land(now)
	end
	if p.age >= CROUCH + FLY + STAY then
		if not p.gone then
			p.pet.model:Destroy()
		end
		trip = nil
		parts.veil.BackgroundTransparency = 1
		if #queue > 0 then
			begin()
		else
			back = { from = if camera then camera.CFrame else CFrame.new(), to = from or CFrame.new(), age = 0, veil = false, flown = true }
		end
	end
end

-- It's over, whatever it was in the middle of (they've left home, say).
function Reveal.stop(camera: Camera?)
	if not running and not trip and not back then
		return
	end
	clear()
	local p = trip
	trip = nil
	if p then
		p.pet.model:Destroy()
		if not p.down then
			Reveal.onDone(p.e)
		end
	end
	Headline.clear()
	parts.veil.BackgroundTransparency = 1
	table.clear(queue)
	back = nil
	if gui then
		gui.Enabled = false
	end
	if camera and from then
		camera.CFrame = from
		camera.CameraType = Enum.CameraType.Custom
	end
	from = nil
end

-- Where something is on this screen, in the screen's own measure.
local function onScreen(camera: Camera, at: Vector3): Vector2?
	local p, view = camera.CFrame:PointToObjectSpace(at), camera.ViewportSize
	if p.Z > -1 or view.Y < 1 then
		return nil
	end
	local up = math.tan(math.rad(camera.FieldOfView) / 2) * -p.Z
	return Vector2.new((p.X / (up * view.X / view.Y) + 1) / 2 * view.X, (1 - p.Y / up) / 2 * view.Y) / Look.scale
end

-- One beat of it: another kind, or another shape.
local NOTES = { 0, 2, 4, 7, 9, 12, 14, 16, 19, 21 } -- a scale with no wrong notes in it, going up
local function strike(r: Running, beat: Roll.Beat, k: number)
	local glow = Palette.Rarity[beat.rarity].glow
	local away = r.film ~= nil and r.film.away
	local great = beat.what == "own" and r.show >= 2
	r.pulse = 1
	Rays.tint(r.rays, glow)
	if beat.what == "climb" or beat.what == "own" then
		Headline.say(beat.rarity, beat.one)
	elseif beat.what == "lock" then
		Headline.odds(beat.one)
	end
	if away and beat.what == "own" then
		Shape.clear()
	else
		Shape.show(beat.id, glow)
	end
	local next_ = r.plan.beats[k + 1]
	if next_ and not (away and next_.what == "own") then
		Shape.prepare(next_.id)
	end
	local egg = r.frame * CFrame.new(0, 5.4, 0)
	if great then
		-- (The kind it really is, after stopping short of it.)
		Sounds.play("landBoom", { volume = 0.8 })
		Sounds.play("revealBig", { volume = 0.7 })
		Effects.shake(0.8)
		Effects.punch(0.6)
		if not away then
			Effects.ring(egg.Position, glow, 24, 0.5)
			Effects.sparkle(egg.Position, glow, 30, 22, 0.8)
		end
		return
	end
	Sounds.play("pop", { pitch = 0.9 + k * 0.03 })
	Sounds.play("ding", { pitch = 0.62 * 2 ^ (NOTES[math.min(k, #NOTES)] / 12), volume = if beat.what == "shape" then 0.22 else 0.4 })
	if beat.what == "lock" then
		Sounds.play("crack")
		Effects.sparkle(egg.Position, glow, 20, 18, 0.6)
		Effects.shake(0.35)
		Effects.punch(0.4)
	else
		Effects.sparkle(egg.Position, glow, 5, 14, 0.5)
		Effects.punch(0.16)
	end
end

-- How lucky, and in what finish: each lands by itself.
local function stamp(r: Running)
	local e, plan = r.e, r.plan
	local f = if e.finish then Config.Finishes[e.finish] else nil
	if f then
		local light = PetView.glow(e.id, e.finish)
		Headline.stamp("finish", string.upper(f.name) .. "  x" .. f.worth, light)
		Shape.gild(light)
		Rays.tint(r.rays, light)
		Sounds.play("bloomLit")
		Effects.sparkle((r.frame * CFrame.new(0, 5.4, 0)).Position, light, 26, 20, 0.8)
		if not r.burst then
			Headline.odds(Pets.oneIn(e.id, e.finish))
		end
	end
	if plan.luck > 0 then
		Headline.stamp("luck", Roll.WORDS[plan.luck], Palette.Lime)
	end
	if f or plan.luck > 0 then
		Sounds.play("grip")
		Effects.shake(0.3 + plan.luck * 0.15)
	end
end

-- (After the game's own camera has moved for this frame.)
function Reveal.step(now: number, dt: number, camera: Camera?)
	leave(dt, camera)
	fly(now, dt, camera)
	local r = running
	if not r or not gui then
		return
	end
	local e, plan = r.e, r.plan
	local OWN, BURST = plan.own, plan.burst
	-- (It waits for a picture of it to be taken.)
	r.age += if Reveal.sharing and r.age > BURST then 0 else dt
	local t = r.age
	local film, set = r.film, r.set
	local away = film ~= nil and film.away
	local colour, glow = Look.rarity(e.rarity), Palette.Rarity[e.rarity].glow
	local grand = Config.Rarities[e.rarity].show >= 1
	local own = t - OWN -- since its kind was named: what its own opening goes by
	-- (Where it's happening: over the nest, or on the stage.)
	local there = away and own >= CUT
	local frame = if there then r.frame * CFrame.new(0, -Films.DEEP, 0) else r.frame
	if film and away then
		parts.veil.BackgroundColor3 = film.veil
		local on = if own < CUT then own / CUT else 1 - (own - CUT) / LIFT
		if r.veil then
			r.veil += dt
			on = r.veil / (LIFT * 0.6)
		end
		parts.veil.BackgroundTransparency = 1 - math.clamp(on, 0, 1)
	end
	-- (The world goes quiet and dark while it opens, more so for a rare one, and comes back with the light.)
	if dark then
		dark.Enabled = not Effects.calm and not there
		local deep = if t < BURST then math.clamp(t / 0.6, 0, 1) else math.clamp(1 - (t - BURST) / 1.6, 0, 1)
		local more = if r.show >= 2 then math.clamp(own / 0.4, 0, 1) else 0
		local set_ = film and film.deep or 1
		dark.Brightness = -(0.07 + (0.16 * set_ - 0.07) * more) * deep
		dark.Saturation = -(0.16 + (if film and film.tint then -0.06 else 0.19) * more) * deep
		dark.TintColor = if film and film.tint then Palette.White:Lerp(film.tint, deep * more) else Palette.White
	end
	-- Its beats. (What's been skipped over isn't seen or heard all at once.)
	r.pulse = math.max(0, r.pulse - dt * 4.5)
	local beat = plan.beats[r.beat]
	while beat and t >= beat.at do
		if t < BURST and t - beat.at < 0.2 then
			strike(r, beat, r.beat)
		end
		r.beat += 1
		beat = plan.beats[r.beat]
	end
	if plan.stall and not r.stalled and t >= plan.stall then
		r.stalled = true
		if t < OWN then
			Headline.stall()
			Shape.dull()
			Sounds.play("beat")
		end
	end
	if not r.stamped and t >= plan.stamp then
		r.stamped = true
		stamp(r)
	end
	if away and own > NAMED and t < BURST then
		Headline.fade()
	end
	Headline.step(dt)
	-- The camera: in from wherever it was, then slowly round.
	if camera then
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			from = from or camera.CFrame
			camera.CameraType = Enum.CameraType.Scriptable
		end
		local start = r.start or camera.CFrame
		r.start = start
		local round = 18 - math.min(t, 9) * 3
		-- (Level with it and close while it's shut, the words above it; back and up a little for the pet and its card.)
		local out = ease((t - BURST) / 0.45)
		local close = 10.4 - 1.5 * math.min(1, t / BURST) + out * (1.2 + (if r.show >= 3 then 2.2 else 0))
		local high, look = 6.9 + 0.7 * out, 6.35 - 2.45 * out
		if film and film.eye and there then
			round, close, high, look = film.eye(own)
		end
		local eye = (frame * CFrame.Angles(0, math.rad(round), 0) * CFrame.new(-close, high, 0)).Position
		local want = CFrame.lookAt(eye, (frame * CFrame.new(0, look, 0)).Position)
		camera.CFrame = if t < 0.55 and not there then start:Lerp(want, ease(t / 0.55)) else want
	end
	-- (It swells as it goes, and jumps at every beat: a little nearer whoever's looking, which comes to the same.)
	local built = math.clamp(t / BURST, 0, 1)
	local egg = r.frame * CFrame.new(0, 5.4, 0)
	local toward = if camera then (camera.CFrame.Position - egg.Position).Unit else Vector3.zero
	local near = toward * (built * built * 1.5 + r.pulse * r.pulse * 0.8)
	if film and set and own >= 0 then
		if not away then
			set.egg = r.egg + near
		end
		local cue = film.cues[r.cue]
		while cue and own >= cue.at do
			if own - cue.at < 0.3 and t < BURST then
				cue.act(set)
			end
			r.cue += 1
			cue = film.cues[r.cue]
		end
	elseif not film and not r.rising and t < BURST and t >= math.max(OWN, BURST - 2) then
		-- (Something coming, all the way up to the burst.)
		r.rising = true
		Sounds.play("rise")
	end
	if t < BURST then
		dusk(if there then 0 else ease(t / 0.5))
		local still = r.stalled and own < 0
		if film and set and own >= 0 then
			film.move(set, own, now)
			if away and not there then
				-- (Still in its nest, while the screen goes.)
				CocoonView.pose(r.cocoon, egg * CFrame.Angles(0, math.pi / 2, 0), now, 1.5)
			end
		else
			-- The cocoon: rocking harder and harder, its shell pushed out at every beat, and never quite back.
			local rock = if still then 0 else (0.02 + built * 0.17) * math.sin(now * (22 + built * 26))
			CocoonView.crack(r.cocoon, 0.03 + built * 0.24 + r.pulse * 0.16 + (if still then 0 else math.sin(now * 20) * 0.015))
			CocoonView.pose(r.cocoon, (egg + near) * CFrame.Angles(rock, now * 0.5, rock * 0.8), now, if still then 0.2 else 1.2 + built * 3 + r.pulse * 2.5)
		end
		local core = r.cocoon.rig.root.CFrame.Position
		local lit = t >= plan.beats[1].at and not still and not there
		if camera then
			local out = (core - camera.CFrame.Position).Unit
			Rays.pose(r.rays, CFrame.lookAt(core + out * 2.2, camera.CFrame.Position), if lit then 4.5 + built * 6.5 + r.pulse * 1.6 else 0, now * 0.35, if Effects.calm then 0.5 else 0)
			Shape.step(now, dt, onScreen(camera, core), built)
		end
		PetView.pose(r.pet, r.frame * CFrame.new(0, -400, 0), now, 0)
		-- (A blink of light as it goes past where it seemed to have stopped.)
		local blink = if plan.stall and own >= 0 and own < 0.3 and not away then 0.85 * (1 - own / 0.3) ^ 2 else 0
		parts.flash.BackgroundColor3 = glow:Lerp(Look.WHITE, 0.6)
		parts.flash.BackgroundTransparency = 1 - blink * (if Effects.calm then 0.3 else 1)
		parts.card.Visible, parts.new.Visible, parts.foot.Visible, parts.share.Visible = false, false, false, false
		return
	end
	egg = frame * CFrame.new(0, 5.4, 0)
	local s = t - BURST
	if not r.burst then
		r.burst = true
		Sounds.stop("rise")
		Headline.fade()
		Shape.fade()
		if away then
			Shape.clear()
		end
		Rays.tint(r.rays, PetView.glow(e.id, e.finish))
		Sounds.play(if grand or e.finish then "revealBig" else "reveal")
		-- (Trumpets for every pet: a short call for most, the whole fanfare for the fine ones.)
		r.tune = FANFARE
		if film and set then
			film.open(set)
		end
		local light = PetView.glow(e.id, e.finish)
		Effects.sparkle(egg.Position, light, if grand then 60 else 34, 26, 1.3)
		if not there then
			-- (On the stage it's quieter than this: the stage does the work.)
			Effects.ring(egg.Position, colour, 26, 0.6)
			Effects.ring(egg.Position, light, 18, 0.5, CFrame.Angles(math.rad(90), 0, 0))
			local wraps = Palette.Rarity[e.rarity].wraps
			Effects.silk(egg.Position, { glow, wraps[1], light, wraps[3] or Palette.White }, if grand then 18 else 12)
			Effects.bits(egg.Position, { colour, light, Palette.White }, if grand then 22 else 12, 30, 0.45, 1.2)
			Effects.shake(if grand then 0.9 else 0.5)
		end
		say(e, e.finish)
	end
	if r.tune and s >= r.tune then
		r.tune = nil
		Sounds.play(if grand or e.finish then "fanfare" else "hatch")
	end
	if camera and not away then
		Shape.step(now, dt, onScreen(camera, r.face.Position + Vector3.new(0, 2, 0)), 1)
	end
	-- The shell flies apart; the pet lands, spins once and settles.
	local fly_ = math.min(1, s / 0.45)
	local stood: CFrame? = nil
	if film and set then
		if not away then
			set.egg = r.egg
		end
		stood = film.after(set, s, now)
	else
		CocoonView.crack(r.cocoon, 0.3 + fly_ * 7)
		CocoonView.pose(r.cocoon, if s < 0.4 then egg else egg * CFrame.new(0, -400, 0), now, 3)
	end
	-- (On its feet with a hop; or, for one that never touches the ground, down out of the light like a feather.)
	local floats = Pets.byId[e.id].look.float == true
	local hop = math.clamp(s / (if floats then 1.1 else 0.6), 0, 1)
	local up = if floats then (1 - hop) ^ 2 * 2.6 else math.sin(hop * math.pi) * 3.2
	local face = stood or r.frame * CFrame.new(0, 2.9 + up, 0) * CFrame.Angles(0, math.pi / 2 + (1 - hop) ^ 2 * math.pi * 2, 0)
	r.face = face
	PetView.pose(r.pet, face, now, if s < 2 then math.max(0, 1 - s / 2) else 0)
	if r.skin then
		-- (Out of the black it was seen in.)
		local seen = ease(s / CLEAR)
		for _, x in r.skin do
			x.p.Color = NIGHT:Lerp(x.colour, seen)
		end
		if seen >= 1 then
			r.skin = nil
		end
	end
	-- (Gentler for whoever has asked for calm, and in the light of the thing itself on the stage.)
	local bright = (if film then film.flash else 0.85) * (if Effects.calm then 0.35 else 1)
	parts.flash.BackgroundColor3 = if there then glow else Look.WHITE
	parts.flash.BackgroundTransparency = 1 - bright * math.clamp(1 - s / (if there then 0.8 else 0.35), 0, 1)
	local x = math.clamp((s - 0.35) / 0.3, 0, 1) - 1
	-- (It stays dim round the edges, with the light still behind the pet: up in the flash, and back.)
	dusk(if there then 0 else 0.25 + 0.5 * ease((s - 0.15) / 0.5))
	if camera then
		local middle = face.Position + Vector3.new(0, 1.7, 0)
		local out = (middle - camera.CFrame.Position).Unit
		Rays.pose(r.rays, CFrame.lookAt(middle + out * 2.2, camera.CFrame.Position), if there then 0 else 8.5 * Effects.pop(math.clamp(s / 0.4, 0, 1)), now * 0.25, if Effects.calm then 0.55 else 0.12)
	end
	parts.card.Visible, parts.foot.Visible = s > 0.35, s > 0.35
	parts.scale.Scale = math.max(0.05, 1 + 2.9 * x ^ 3 + 1.9 * x ^ 2)
	parts.new.Visible = e.new and s > 0.7
	parts.share.Visible = shares and not Reveal.sharing and Pets.show(e.id, e.finish) >= 2 and s > 1 and r.veil == nil
	parts.go.TextTransparency = if s > 1.1 then 0.5 - 0.5 * math.abs(math.sin(now * 3)) else 1
	if r.over or s >= r.stays then
		if not there then
			finish(camera)
		elseif not r.veil then
			r.veil = 0
		elseif r.veil >= LIFT * 0.6 then
			finish(camera)
		end
	end
end

return Reveal
