--!strict
-- A cocoon opening. The camera comes in close; it rocks, cracks three times with light pouring out,
-- then bursts, and the pet is there. A little over two seconds, and a press skips ahead; then the
-- camera goes back to where it came from. A Legendary one or finer takes its time, and each kind opens in
-- its own way (Views/Films): the three finest on a stage of their own, with the screen going to one
-- colour on the way there and back. And a golden or starlit pet turns before your eyes. A fine one has a
-- button beside its card that sends a picture of it to somebody.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Short = require(ReplicatedStorage.Shared.Short)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Share = require(script.Parent.Parent.Fx.Share)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Look = require(script.Parent.Parent.UI.Look)
local CocoonView = require(script.Parent.Parent.Views.CocoonView)
local Films = require(script.Parent.Parent.Views.Films)
local PetView = require(script.Parent.Parent.Views.PetView)

local Reveal = {}
Reveal.sharing = false -- a picture's being taken of it

export type Hatched = { nest: number, rarity: string, id: string, uid: number, new: boolean, out: boolean, finish: string?, set: string? }

local CRACKS = { 0.75, 1.15, 1.5 }
local BURST = 1.95
local SLOW = { cracks = { 0.8, 1.4, 1.9, 2.3, 2.6 }, burst = 3.1 } -- for a rare one with no film of its own
local TURN = 1.6 -- a golden or starlit pet shows it this long after it's out: time to read what it was
local FANFARE = 0.55 -- the tune comes in as the pet lands, not on top of the burst
local MOST = 7 -- it closes by itself this long after that
local CUT = 0.4 -- off to the stage under the island, for one that has it to itself
local LIFT = 0.45 -- and this long for the screen to clear, there and back

local gui: ScreenGui? = nil
local parts: { [string]: any } = {}
local small = false
local queue: { { e: Hatched, frame: CFrame } } = {}
local running: { e: Hatched, frame: CFrame, age: number, cracked: number, burst: boolean, rise: string, rising: boolean, tune: number?, turned: boolean, show: number, cracks: { number }, bursts: number, cocoon: CocoonView.View, pet: PetView.View, fine: PetView.View?, start: CFrame?, over: boolean, film: Films.Film?, set: Films.Set?, cue: number, veil: number? }? = nil
local dark: ColorCorrectionEffect? = nil
local from: CFrame? = nil -- where the camera was
local BACK = 0.32 -- seconds it takes to go back there
local back: { from: CFrame, to: CFrame, age: number, veil: boolean }? = nil

-- Set by Controllers/Home: one has started, and it's all over.
Reveal.onStart = function(_e: Hatched) end
Reveal.onDone = function(_e: Hatched) end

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

-- What the card says: the pet as it came out, then as it turned.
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

local function begin()
	local first = table.remove(queue, 1)
	if not first then
		return
	end
	local stage = Workspace:FindFirstChild("HomeModels") or Workspace
	local e = first.e
	local show = Pets.show(e.id, nil)
	local slow = show >= 2
	local film = Films.list[e.rarity]
	-- (No pillar of light where there's a sky painted behind it.)
	local how: PetView.How = { lit = true, shaft = if film and film.away then nil else 22 }
	local frame = first.frame * CFrame.new(Plot.Nests[e.nest] or Plot.Nests[1])
	local cocoon, pet = CocoonView.make(e.rarity, stage), PetView.make(e.id, stage, nil, how)
	running = {
		e = first.e,
		turned = false,
		start = nil,
		over = false,
		show = show,
		cracks = if slow then SLOW.cracks else CRACKS,
		bursts = if film then film.burst elseif slow then SLOW.burst else BURST,
		rise = if slow then "riseLong" else "rise",
		rising = false,
		fine = if e.finish then PetView.make(e.id, stage, e.finish, how) else nil,
		frame = frame,
		age = 0,
		cracked = 0,
		burst = false,
		cocoon = cocoon,
		pet = pet,
		film = film,
		set = Films.make(e.rarity, frame * CFrame.new(0, 2.9 - (if film and film.away then Films.DEEP else 0), 0), stage, cocoon, pet),
		cue = 1,
		veil = nil,
	}
	back = nil
	if gui then
		gui.Enabled = true
	end
	Reveal.onStart(first.e)
end

function Reveal.start(e: Hatched, base: CFrame)
	table.insert(queue, { e = e, frame = base })
	if not running then
		begin()
	end
end

function Reveal.running(): boolean
	return running ~= nil or back ~= nil
end

-- The camera's on the stage under the island: what goes with it (the weather) should stay behind.
function Reveal.away(): boolean
	local r = running
	return r ~= nil and r.film ~= nil and r.film.away and r.age >= CUT
end

function Reveal.skip()
	local r = running
	if not r or r.veil or Reveal.sharing then
		return
	end
	if r.age < r.bursts then
		r.age = r.bursts
	elseif r.fine and not r.turned then
		r.age = math.max(r.age, r.bursts + TURN)
	elseif r.age > r.bursts + (if r.fine then TURN else 0) + 0.7 then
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

-- Everything of it off the screen and out of the world, at once.
local function clear()
	local r = running
	if not r then
		return
	end
	running = nil
	Sounds.stop(r.rise)
	if r.set then
		r.set.home:Destroy()
	end
	r.cocoon.built.model:Destroy()
	r.pet.model:Destroy()
	if r.fine then
		r.fine.model:Destroy()
	end
	if dark then
		dark.Enabled = false
	end
	parts.flash.BackgroundTransparency = 1
	parts.veil.BackgroundTransparency = 1
	parts.new.Visible = false
	parts.share.Visible = false
	Reveal.onDone(r.e)
end
local function finish(camera: Camera?)
	local r = running
	if not r then
		return
	end
	local away = r.film ~= nil and r.film.away
	if not away then
		-- (The pet goes off to its stand in a puff.)
		Effects.sparkle((r.frame * CFrame.new(0, 4.4, 0)).Position, PetView.glow(r.e.id, r.e.finish), 22, 16, 0.6)
	elseif camera and from then
		camera.CFrame = from
	end
	clear()
	if #queue > 0 then
		begin()
	else
		Sounds.play("close")
		back = { from = if camera then camera.CFrame else CFrame.new(), to = from or CFrame.new(), age = 0, veil = away }
	end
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
	parts.scale.Scale = math.max(0.02, 1 - (x / 0.5) ^ 2)
	parts.card.Visible = x < 0.5 and not b.veil
	parts.foot.Visible = x < 0.5 and not b.veil
	if camera and from and camera.CameraType == Enum.CameraType.Scriptable then
		camera.CFrame = b.from:Lerp(b.to, x * x * (3 - 2 * x))
	end
	if x >= 1 then
		Reveal.stop(camera)
	end
end

-- It's over, whatever it was in the middle of (they've left home, say).
function Reveal.stop(camera: Camera?)
	if not running and not back then
		return
	end
	clear()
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

-- (After the game's own camera has moved for this frame.)
function Reveal.step(now: number, dt: number, camera: Camera?)
	leave(dt, camera)
	local r = running
	if not r or not gui then
		return
	end
	-- (It waits for a picture of it to be taken.)
	r.age += if Reveal.sharing and r.age > r.bursts then 0 else dt
	local e, t = r.e, r.age
	local colour, glow = Look.rarity(e.rarity), Palette.Rarity[e.rarity].glow
	local grand = Config.Rarities[e.rarity].show >= 1
	local BURST = r.bursts
	local film, set = r.film, r.set
	-- (Where it's happening: over the nest, or on the stage.)
	local there = film ~= nil and film.away and t >= CUT
	local frame = if there then r.frame * CFrame.new(0, -Films.DEEP, 0) else r.frame
	if film and film.away then
		parts.veil.BackgroundColor3 = film.veil
		local on = if t < CUT then t / CUT else 1 - (t - CUT) / LIFT
		if r.veil then
			r.veil += dt
			on = r.veil / (LIFT * 0.6)
		end
		parts.veil.BackgroundTransparency = 1 - math.clamp(on, 0, 1)
	end
	-- (The world goes quiet and dark while a rare one cracks, and comes back with the light.)
	if dark then
		dark.Enabled = r.show >= 2 and not Effects.calm and not there
		local deep = if t < BURST then math.clamp(t / 1.2, 0, 1) else math.clamp(1 - (t - BURST) / 1.6, 0, 1)
		dark.Brightness = -0.16 * deep * (if film and film.deep then film.deep else 1)
		dark.Saturation = if film and film.tint then -0.1 * deep else -0.35 * deep
		dark.TintColor = if film and film.tint then Palette.White:Lerp(film.tint, deep) else Palette.White
	end
	local egg = r.frame * CFrame.new(0, 5.4, 0)
	-- The camera: in from wherever it was, then slowly round.
	if camera then
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			from = from or camera.CFrame
			camera.CameraType = Enum.CameraType.Scriptable
		end
		local start = r.start or camera.CFrame
		r.start = start
		local x = math.clamp(t / 0.55, 0, 1)
		x = x * x * (3 - 2 * x)
		local round = 18 - math.min(t, 8) * 3.5
		local close = 12.5 - math.min(t, BURST) * (2.34 / BURST) + (if r.show >= 3 then math.clamp((t - BURST) / 0.5, 0, 1) * 2.2 else 0)
		local high, look = 7.6, 3.9
		if film and film.eye and there then
			round, close, high, look = film.eye(t)
		end
		local eye = (frame * CFrame.Angles(0, math.rad(round), 0) * CFrame.new(-close, high, 0)).Position
		local want = CFrame.lookAt(eye, (frame * CFrame.new(0, look, 0)).Position)
		camera.CFrame = if t < 0.55 and not there then start:Lerp(want, x) else want
	end
	if film and set then
		-- (What's been skipped over isn't heard all at once.)
		local cue = film.cues[r.cue]
		while cue and t >= cue.at do
			if t - cue.at < 0.3 and t < BURST then
				cue.act(set)
			end
			r.cue += 1
			cue = film.cues[r.cue]
		end
	elseif not r.rising and t < BURST then
		-- (Something coming, all the way up to the burst.)
		r.rising = true
		Sounds.play(r.rise)
	end
	if t < BURST then
		if film and set then
			film.move(set, t, now)
			if film.away and not there then
				-- (Still in its nest, while the screen goes.)
				CocoonView.pose(r.cocoon, egg * CFrame.Angles(0, math.pi / 2, 0), now, 1.5)
			end
		else
			-- The cocoon: rocking harder and harder, open a little further with each crack.
			for k, at in r.cracks do
				if t >= at and r.cracked < k then
					r.cracked = k
					Sounds.play("crack", { pitch = 0.9 + k * 0.12 })
					Effects.sparkle(egg.Position, glow, 8 * k, 12 + k * 4, 0.6)
					Effects.shake(0.15 * k)
					if r.show >= 2 then
						Effects.ring(egg.Position - Vector3.new(0, 2.6, 0), glow, 8 + k * 4, 0.5)
					end
				end
			end
			local rock = (0.03 + r.cracked * 0.05) * math.sin(now * (24 + r.cracked * 8))
			CocoonView.crack(r.cocoon, 0.03 + r.cracked * (0.27 / #r.cracks) + math.sin(now * 20) * 0.015)
			CocoonView.pose(r.cocoon, egg * CFrame.Angles(rock, now * 0.5, rock * 0.8), now, 1.5 + r.cracked * 1.6)
		end
		PetView.pose(r.pet, r.frame * CFrame.new(0, -400, 0), now, 0)
		if r.fine then
			PetView.pose(r.fine, r.frame * CFrame.new(0, -400, 0), now, 0)
		end
		parts.flash.BackgroundTransparency = 1
		parts.card.Visible, parts.new.Visible, parts.foot.Visible, parts.share.Visible = false, false, false, false
		return
	end
	egg = frame * CFrame.new(0, 5.4, 0)
	local s = t - BURST
	if not r.burst then
		r.burst = true
		Sounds.stop(r.rise)
		-- (If there's more to come, the big sounds wait for it.)
		local now_ = grand and not r.fine
		Sounds.play(if now_ then "revealBig" else "reveal")
		-- (Trumpets for every pet: a short call for most, the whole fanfare for the fine ones. If it's about
		-- to turn to gold, they wait for that.)
		r.tune = if r.fine then nil else FANFARE
		if film and set then
			film.open(set)
		end
		Effects.sparkle(egg.Position, glow, if grand then 60 else 34, 26, 1.3)
		if not there then
			-- (On the stage it's quieter than this: the stage does the work.)
			Effects.ring(egg.Position, colour, 26, 0.6)
			Effects.ring(egg.Position, glow, 18, 0.5, CFrame.Angles(math.rad(90), 0, 0))
			Effects.bits(egg.Position, { colour, glow, Palette.White }, if grand then 26 else 14, 30, 0.6, 1.2)
			Effects.shake(if grand then 0.9 else 0.5)
		end
		say(e, nil)
	end
	if r.tune and s >= r.tune then
		r.tune = nil
		Sounds.play(if grand then "fanfare" else "hatch")
	end
	-- Something more about this one: it turns to gold, or to a night sky.
	local fine = r.fine
	if fine and s >= TURN and not r.turned then
		r.turned = true
		local light = PetView.glow(e.id, e.finish)
		Sounds.play("fanfare")
		Effects.ring(egg.Position, light, 30, 0.7)
		Effects.dome(egg.Position, light, 20, 0.6)
		Effects.sparkle(egg.Position, light, 60, 28, 1.4)
		Effects.shake(0.8)
		say(e, e.finish)
	end
	-- The shell flies apart; the pet lands, spins once and settles.
	local fly = math.min(1, s / 0.45)
	local stood: CFrame? = nil
	if film and set then
		stood = film.after(set, s, now)
	else
		CocoonView.crack(r.cocoon, 0.3 + fly * 7)
		CocoonView.pose(r.cocoon, if s < 0.4 then egg else egg * CFrame.new(0, -400, 0), now, 3)
	end
	local hop = math.clamp(s / 0.6, 0, 1)
	local high = math.sin(hop * math.pi) * 3.2
	local face = stood or r.frame * CFrame.new(0, 2.9 + high, 0) * CFrame.Angles(0, math.pi / 2 + (1 - hop) ^ 2 * math.pi * 2, 0)
	local away = r.frame * CFrame.new(0, -400, 0)
	local since = if r.turned then s - TURN else s
	local joy = if since < 2 then math.max(0, 1 - since / 2) else 0
	PetView.pose(r.pet, if r.turned then away else face, now, joy)
	if fine then
		PetView.pose(fine, if r.turned then face else away, now, joy)
	end
	-- (Gentler for whoever has asked for calm, and in the light of the thing itself on the stage.)
	local bright = (if film and not r.turned then film.flash else 1) * (if Effects.calm then 0.35 else 1)
	parts.flash.BackgroundColor3 = if there then glow else Look.WHITE
	parts.flash.BackgroundTransparency = 1 - bright * math.clamp(1 - since / (if there then 0.8 else 0.35), 0, 1)
	local x = math.clamp((s - 0.35) / 0.3, 0, 1) - 1
	parts.card.Visible, parts.foot.Visible = s > 0.35, s > 0.35
	parts.scale.Scale = math.max(0.05, 1 + 2.9 * x ^ 3 + 1.9 * x ^ 2)
	parts.new.Visible = e.new and s > 0.7
	parts.share.Visible = shares and not Reveal.sharing and Pets.show(e.id, e.finish) >= 2 and s > (if fine then TURN else 0) + 1 and r.veil == nil
	parts.go.TextTransparency = if s > 1.1 then 0.5 - 0.5 * math.abs(math.sin(now * 3)) else 1
	if r.over or s >= MOST + (if fine then TURN else 0) then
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
