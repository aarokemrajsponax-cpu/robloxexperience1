--!strict
-- A cocoon opening. It isn't shown to you: you're there, out on the grass in front of your own base, on your own
-- screen only, and it's you that breaks it open.
--   ride   a glass tube comes down over its nest, and it's shot up it: out of the base, through one realm after
--          another with a luck gate at the top of each, and all the way down again on fire (Views/Ride).
--   hush   it comes down on the grass in front of you, three times as tall as you are. A heartbeat.
--   shell  a press is a crack (each comes by itself after a second or so, and holding on does it too): a piece of
--          it flies past you, light comes out, and the light goes up a kind, to what it is and never past it.
--   eye    for a Rare or finer: everything stops. Something looks out, about, and at you.
--   rise   the world goes, and there's only the shape of it with the light behind: bigger with every blow, and the
--          odds of it climbing to exactly what they are (Views/Finale).
--   out    it bursts, and the pet's there, as big as a house. It roars; the wind of it puts you back a step.
--   yours  it sees you, and comes tumbling down to its own size, into your hands or to your side; and there's
--          its card.
-- Then you're back where you were, at once, and it trots in and up on its stand and starts to earn. A press moves
-- it on, whatever it's doing. What's in it was decided on the server before any of this: Shared/Roll works out
-- what that looks like, and never teases. What the finest do of their own is in Views/Films, the shell in
-- Views/Shell, and what somebody else on the island sees of it in Views/Afar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Luck = require(ReplicatedStorage.Shared.Luck)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Roll = require(ReplicatedStorage.Shared.Roll)
local Short = require(ReplicatedStorage.Shared.Short)
local Buzz = require(script.Parent.Parent.Fx.Buzz)
local Calls = require(script.Parent.Parent.Fx.Calls)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Share = require(script.Parent.Parent.Fx.Share)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Ascent = require(script.Parent.Parent.UI.Ascent)
local Headline = require(script.Parent.Parent.UI.Headline)
local Look = require(script.Parent.Parent.UI.Look)
local Spare = require(script.Parent.Parent.Spare)
local CocoonView = require(script.Parent.Parent.Views.CocoonView)
local Double = require(script.Parent.Parent.Views.Double)
local Films = require(script.Parent.Parent.Views.Films)
local Finale = require(script.Parent.Parent.Views.Finale)
local Mood = require(script.Parent.Parent.Views.Mood)
local PetView = require(script.Parent.Parent.Views.PetView)
local Ride = require(script.Parent.Parent.Views.Ride)
local Shell = require(script.Parent.Parent.Views.Shell)
local Swell = require(script.Parent.Parent.Views.Swell)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

local Reveal = {}
Reveal.sharing = false -- a picture's being taken of it

export type Hatched = { nest: number, rarity: string, id: string, uid: number, new: boolean, out: boolean, finish: string?, set: string?, no: number?, size: string?, luck: { gates: number, times: number, boost: number? }? }

-- Where it happens: out in front of the base, on the avenue, looking back at the house (from the base's own frame).
local LAWN = CF(0, 0, 11) * A(0, math.pi, 0)
-- (From there on: -Z is towards whoever's looking, and the house is behind.)
local BIG = 3.1 -- how many times its own size the cocoon swells to
local MIDDLE = 2.45 -- how high its middle is then, in its own size
local YOU = V(3.3, 0, -10.6) -- where you stand
local LOWER = 0.16 -- into the dark, and in front of its nest by the end of it
local DROP = 0.2 -- out of the sky and down on the grass
local FROM = 110 -- ...from as high as this
local HUSH = { 0.95, 0.62, first = 0.5 } -- how long till the first crack can come: the first time, and after that
local WAIT = { 1.5, 1, first = 0.55 } -- a crack by itself
local GAP = 0.17 -- no two cracks nearer than this
local HELD = 0.36 -- ...and holding on, one as often as that
local TUMBLE = 0.72
-- How long the card stays up by itself: long enough to read, and longer for something worth looking at.
local STAYS = { usual = 1.6, first = 3.2, new = 3.4, fine = 6 }
local DIP = 0.14 -- the screen's dark for this long on the way back...
local LIFT = 0.26 -- ...and clears in this
local USED = 3 -- once they've seen so many, it doesn't dawdle
-- (Somebody's very first is quick; so's a plain one, for somebody who's seen a few; and each of a row's quicker again.)
local PACE = { first = 1.3, told = 1.05, plain = 1.25, row = 0.25, most = 1.9 }
local ROW = 14 -- seconds: another within this is one more in a row, and a little quicker
-- In at the door and up on its stand.
local CROUCH, FLY = 0.05, 1
local NIGHT = Color3.fromRGB(5, 4, 12)

type Next = { e: Hatched, frame: CFrame, words: string? } -- (`words`: it's somebody's first, and what's said at the end of it)
local gui: ScreenGui? = nil
local parts: { [string]: any } = {}
local small = false
local fits = 1 -- how much smaller the card is than it's made
local queue: { Next } = {}
type Running = {
	e: Hatched,
	base: CFrame, -- the base it's at
	at: CFrame, -- the grass it's on
	first: boolean, -- somebody's very first
	plan: Roll.Plan,
	film: Films.Film,
	stage: "ride" | "hush" | "shell" | "eye" | "rise" | "out" | "yours" | "back",
	t: number, -- in that
	age: number, -- since it began
	pace: number,
	built: number,
	home: Folder,
	ride: Ride.Ride?,
	finale: Finale.Finale?,
	cocoon: CocoonView.View?,
	egg: Swell.Swell?,
	shell: Shell.Shell?,
	pet: PetView.View?,
	body: Swell.Swell?,
	set: Films.Set?,
	you: Double.Double?,
	sun: BasePart?, -- a light from where you're looking, so it isn't only a shape
	hid: { BasePart },
	cracks: number,
	since: number, -- the last of them
	asked: number, -- presses that came too soon
	beat: number, -- a heartbeat: 1, and dying away
	next: number, -- the one after
	flashed: number,
	bright: number,
	roared: boolean,
	blown: number, -- when that was...
	met: boolean, -- its eye's met yours
	landed: boolean,
	down: number, -- ...and when it was down here
	burst: number?, -- when it opened (by the clock)
	sky: number, -- how much of its own colour the sky has: 0 to 1
	grown: number, -- how many times its own size it is, out there
	back: number, -- how far behind the cocoon it stands
	far: number, -- how far off that is seen from
	face: CFrame, -- where the pet was last drawn
	stays: number,
	hit: boolean, -- it's down on the grass
	eye: Vector3?,
	look: Vector3,
	tune: number?,
	light: Mood.Light?,
}
local running: Running? = nil
-- On their way in to their stands.
type Trip = { e: Hatched, pet: PetView.View, base: CFrame, to: CFrame, age: number, spark: number, hop: number, down: boolean }
local trips: { Trip } = {}
local from: CFrame? = nil -- where the camera was
local veil = 0 -- how dark the screen is, still clearing: 0 to 1
local seen = 0 -- how many they've opened since they came
local row, last = 0, -math.huge -- how many in a row, and when the last was over
local held = false -- a finger on it
local down = false -- ...and what it has already done

-- Set by Controllers/Home: one has started, and it's all over.
Reveal.onStart = function(_e: Hatched) end
Reveal.onDone = function(_e: Hatched) end
-- And this: where it's going to stand, if it's going to.
Reveal.stand = function(_e: Hatched): CFrame?
	return nil
end
-- Who's opening it. (tests/look.luau has its own.)
Reveal.who = function(): Model?
	local me = Players.LocalPlayer :: Player?
	return if me then me.Character else nil
end

-- What the card says.
-- Everything it has on, in one word: its finish and its size (Pets.coat).
local function coat(e: Hatched): string?
	return Pets.coat({ finish = e.finish, size = e.size })
end
local function say(e: Hatched)
	local pet, finish = Pets.byId[e.id], coat(e)
	local shine, _, size = Pets.split(finish)
	local colour = Look.rarity(pet.rarity)
	local name = Pets.title(e.id, finish)
	parts.name.Text = name
	parts.name.TextSize = math.min(if small then 34 else 54, math.floor((if small then 440 else 660) / (#name * 0.54)))
	parts.name.TextColor3 = if size then Palette.shade(Config.Sizes[size].colour, 0.1) elseif finish then Palette.shade(PetView.glow(e.id, finish), 0.2) else Look.WHITE
	local boost = if e.luck then e.luck.boost else nil
	local one = Pets.oneIn(e.id, finish, boost)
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
		if size then string.format("%s of %s cocoons%s come out %s: it earns x%s.", Luck.percent(Luck.odds(e.rarity, boost)[size]), e.rarity, if boost then " with x" .. Short.exact(boost) .. " luck" else "", string.upper(size), tostring(Config.Sizes[size].worth))
		elseif shine then string.format("%s%% of pets hatch %s: it earns %d times as much.", tostring(Config.Finishes[shine].chance), string.lower(Config.Finishes[shine].name), Config.Finishes[shine].worth)
		elseif season then "Only from " .. e.rarity .. " cocoons, only in season."
		elseif Config.Rarities[pet.rarity].event then string.format("Only from Vespera. %d%% of her cocoons have one.", math.floor(chance * 100 + 0.5))
		else string.format("%d%% of %s cocoons have one.", math.floor(chance * 100 + 0.5), e.rarity)
	)
	parts.noText.Text = if e.no then "#" .. Short.exact(e.no) .. " EVER" else ""
	parts.go.Text = (if e.out then "" else "It rests until there's a stand free.  ") .. "Press to carry on"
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
	parts.touch = touch
	-- (As it goes down, not as it comes up: it has to feel like you did it. Activated is for whatever has no down
	-- of its own, a gamepad say.)
	touch.InputBegan:Connect(function(input: InputObject)
		local by = input.UserInputType
		if by == Enum.UserInputType.MouseButton1 or by == Enum.UserInputType.Touch then
			held, down = true, true
			Reveal.skip()
		end
	end)
	touch.InputEnded:Connect(function(input: InputObject)
		local by = input.UserInputType
		if by == Enum.UserInputType.MouseButton1 or by == Enum.UserInputType.Touch then
			held = false
		end
	end)
	touch.Activated:Connect(function()
		held = false
		if not down then
			Reveal.skip()
		end
		down = false
	end)
	local flash = Look.box(g, "Flash", UDim2.fromScale(1, 1), nil, Look.WHITE, 1)
	flash.ZIndex = 5
	parts.flash = flash
	Headline.mount(g, screen.X, small)
	Ascent.mount(g, screen.X, small)
	local cover = Look.box(g, "Veil", UDim2.fromScale(1, 1), nil, NIGHT, 1)
	cover.ZIndex = 9
	parts.veil = cover
	-- (What to do, for whoever hasn't done it before; and the one line there is at the end of somebody's first.)
	for name, about in { Tap = { if small then 40 else 66, if small then -18 else -56 }, Line = { if small then 30 else 52, if small then -26 else -64 } } :: { [string]: { number } } do
		local words = Look.text(g, name, about[1], true, if name == "Tap" then Look.WHITE else Palette.Yellow)
		words.AnchorPoint = Vector2.new(0.5, 1)
		words.Position = UDim2.new(0.5, 0, 1, about[2])
		words.ZIndex = 7
		words.Visible = false
		Look.outline(words, if small then 4 else 6)
		local scale = Instance.new("UIScale")
		scale.Parent = words
		parts[name], parts[name .. "Scale"] = words, scale
	end
	local foot = Look.box(g, "Foot", UDim2.fromScale(1, 0.46), UDim2.fromScale(0, 0.54), Look.INK)
	local fade = Look.shade(foot, Look.WHITE, Look.WHITE, 90)
	fade.Transparency = NumberSequence.new(1, 0.35)
	parts.foot = foot
	-- (What it is, on a card of its own: the name, then how rare and what it earns side by side.)
	local wide, high = if small then 470 else 700, if small then 154 else 240
	-- (On a phone held upright there isn't room for all of that: the same card, smaller.)
	fits = math.min(1, (screen.X - 14) / wide)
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
	-- (What it's for.)
	parts.does = Look.text(card, "Does", if small then 18 else 26, true, Palette.Yellow)
	parts.does.Position = UDim2.fromOffset(0, if small then 106 else 164)
	parts.does.Text = "UNLEASH it in your next battle!"
	Look.outline(parts.does, 2)
	parts.go = Look.text(card, "Go", if small then 12 else 16, true, Look.WHITE)
	parts.go.Position = UDim2.fromOffset(0, if small then 131 else 204)
	local new = Look.box(g, "New", UDim2.fromOffset(if small then 84 else 130, if small then 32 else 48), UDim2.new(0.5, (wide / 2 - (if small then 26 else 40)) * fits - (if fits < 1 then 14 else 0), 1, -high * fits - (if small then 12 else 38)), Palette.Yellow)
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.Rotation = 7
	new.ZIndex = 3
	Look.round(new, 12)
	Look.edge(new, Look.INK, 3)
	local t = Look.text(new, "Text", if small then 22 else 34, true, Look.INK)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "NEW!"
	parts.new = new
	-- (The other corner: which one of its kind this is, in the whole world. Only the finest have a number.)
	local no = Look.box(g, "Number", UDim2.fromOffset(if small then 116 else 176, if small then 32 else 48), UDim2.new(0.5, if fits < 1 then 0 else -(wide / 2 - (if small then 44 else 66)), 1, -high * fits - (if small then 12 else 38)), Look.INK)
	no.AnchorPoint = Vector2.new(0.5, 0.5)
	no.Rotation = if fits < 1 then 0 else -5
	no.ZIndex = 3
	Look.round(no, 12)
	Look.edge(no, Palette.Yellow, 3)
	parts.noText = Look.text(no, "Text", if small then 20 else 30, true, Palette.Yellow)
	parts.noText.Size = UDim2.fromScale(1, 1)
	parts.no = no
	-- (Beside the card, under a thumb: only for a pet somebody would want to show.)
	local send = Look.button(g, "Share", UDim2.fromOffset(if small then 104 else 150, if small then 46 else 62), Palette.Blue, "Share", if small then 20 else 27, Reveal.share)
	send.AnchorPoint = Vector2.new(0, 1)
	send.Position = UDim2.new(0.5, wide / 2 + (if small then 10 else 18), 1, if small then -12 else -38)
	if screen.X / 2 < wide / 2 + send.Size.X.Offset + 20 then
		-- (No room beside it: over it.)
		send.Position = UDim2.new(0.5, -wide / 2 * fits, 1, -high * fits - 24)
	end
	send.ZIndex = 4
	send.Visible = false
	parts.share = send
	-- (Straight to the end of the way up, for whoever's seen enough of it.)
	local leap = Look.button(g, "Leap", UDim2.fromOffset(if small then 84 else 128, if small then 38 else 54), Look.VIOLET, "Skip", if small then 18 else 26, function()
		Reveal.leap()
	end)
	leap.AnchorPoint = Vector2.new(1, 1)
	leap.Position = UDim2.new(1, if small then -14 else -34, 1, if small then -12 else -34)
	leap.ZIndex = 9
	leap.Visible = false
	parts.leap = leap
	-- (Another size of screen, in the middle of one.)
	parts.card.Visible, parts.foot.Visible, parts.new.Visible, parts.no.Visible = false, false, false, false
	if running then
		on.Enabled = true
		say(running.e)
	end
end

local function ease(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end
local function to(r: Running, stage: any)
	r.stage, r.t = stage, 0
end
-- A flash of the whole screen: never so many that they'd run together (three in a second is too many).
local function blaze(r: Running, much: number)
	if r.age - r.flashed > 0.42 then
		r.flashed, r.bright = r.age, much * (if Effects.calm then 0.3 else 1)
	end
end

---------------------------------------------------------------------------------------------------
-- Setting it out
---------------------------------------------------------------------------------------------------

-- How far a pet reaches in front of its feet, at its own size; and how far off you have to be to see all of it,
-- from the ground, looking up as steeply as TILT. (Not what only goes round it. `shape`: how wide the screen is
-- for its height.)
local TILT = math.tan(math.rad(20))
local LEAN = 0.09
local TOP = math.tan(math.rad(20 + 29)) -- (the top of a 70 degree view, and a little to spare)
local function reach(pet: PetView.View, shape: number): (number, number)
	local front, far = 1, 1
	for _, d in pet.model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.5 and d.Material ~= Enum.Material.Neon then
			-- (As it is with its head down and roaring.)
			local p, big = (A(-LEAN, 0, 0) * CF(d.CFrame.Position)).Position, math.min(d.Size.X, d.Size.Y, d.Size.Z) / 2
			front = math.max(front, big - p.Z)
			far = math.max(far, (p.Y + big + pet.float * 1.3) / TOP - p.Z, (math.abs(p.X) + big) / (0.6 * shape) - p.Z)
		end
	end
	return front, far
end

-- (One thing a frame: a pet's a lot of parts, and so is a cocoon, and so are they. All of it's there long before
-- it's needed, out of sight.)
local BUILT = 3
local function build(r: Running, camera: Camera?)
	local e, home = r.e, r.home
	r.built += 1
	if r.built == 1 then
		local cocoon = CocoonView.make(e.rarity, home)
		local look = Pets.byId[e.id].look
		local eyes: Shell.Eyes? = nil
		if r.plan.eye and not r.film.stare then
			eyes = { fur = look.fur, iris = look.iris or Palette.Rarity[e.rarity].glow, slit = look.snout == "cat" or look.snout == "dragon" }
		end
		r.shell = Shell.make(cocoon, home, BIG, eyes)
		r.cocoon, r.egg = cocoon, Swell.cocoon(cocoon)
		r.ride = Ride.make(e.rarity, e.id, e.luck or { gates = 1, times = 9 }, r.base, e.nest, home, cocoon, r.egg :: Swell.Swell, r.pace, r.first or row > 0)
	elseif r.built == 2 then
		local pet = PetView.make(e.id, home, coat(e), { lit = true })
		pet.glad = os.clock() -- (it doesn't jump up at the sight of you till it's down here with you)
		r.pet, r.body = pet, Swell.pet(pet)
		local shape = if camera and camera.ViewportSize.Y > 1 then camera.ViewportSize.X / camera.ViewportSize.Y else 1.7
		local front, far = reach(pet, shape)
		-- (As tall as its kind is; or a little less, if there isn't the room out there to see all of it.)
		-- (And the bigger it came out, the higher it is over you.)
		local tall = r.plan.high * (1 + 0.55 * (Pets.scale(coat(e)) - 1))
		r.grown = math.min(tall / pet.top, 50 / math.max(0.1, far - front))
		r.back = math.max(0, front * r.grown - 5)
		r.far = math.max(far * r.grown, 21.5 + r.back) -- (and never so near that you're in the way)
		PetView.pose(pet, CF(0, -440, 0), 0, 0)
	else
		r.set = Films.make(e.rarity, r.at, home, r.cocoon :: CocoonView.View, r.shell :: Shell.Shell, r.pet :: PetView.View)
		local who = Reveal.who()
		r.you = Double.make(who, home)
		if r.you and who then
			-- (And whoever it's a copy of isn't seen meanwhile.)
			for _, d in who:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(r.hid, d)
				end
			end
		end
		local lamp = Kit.block(home, "Sun", V(0.2, 0.2, 0.2), r.at * CF(9, 13, -24), Palette.White, { fade = 1, shadow = false })
		Kit.light(lamp, Palette.White, 0, 60)
		r.sun = lamp
	end
end

local function begin(dark: boolean)
	local about = table.remove(queue, 1)
	if not about then
		return
	end
	local e, frame, words = about.e, about.frame, about.words
	local now = os.clock()
	row = if now - last < ROW or dark then row + 1 else 0
	local home = Instance.new("Folder")
	home.Name = "Hatching"
	home.Parent = Workspace:FindFirstChild("HomeModels") or Workspace
	local told = seen >= USED
	seen += 1
	running = {
		e = e, base = frame, at = frame * LAWN, first = words ~= nil,
		plan = Roll.plan(e.rarity, e.id, coat(e), words ~= nil), film = Films.of(e.rarity),
		stage = "ride", t = 0, age = 0, pace = math.min(PACE.most, (if words then PACE.first elseif told and Config.Rarities[e.rarity].order <= 2 then PACE.plain elseif told then PACE.told else 1) + row * PACE.row),
		built = 0, home = home, ride = nil, finale = nil, cocoon = nil, egg = nil, shell = nil, pet = nil, body = nil, set = nil, you = nil, sun = nil, hid = {},
		cracks = 0, since = 0, asked = 0, beat = 0, next = 0.1, flashed = -1, bright = 0, roared = false, blown = 0, met = false, landed = false, down = 0, burst = nil, sky = 0,
		grown = 1, back = 0, far = 30, face = frame,
		stays = if words then 1.1 elseif Pets.show(e.id, coat(e)) >= 2 then STAYS.fine elseif not told then STAYS.first elseif e.new then STAYS.new else STAYS.usual,
		hit = false, eye = nil, look = Vector3.zero, tune = nil, light = nil,
	}
	Headline.clear()
	Ascent.begin()
	held = false
	if gui then
		gui.Enabled = true
		parts.touch.Visible = true
		parts.Line.Text = words or ""
	end
	Reveal.onStart(e)
end

function Reveal.start(e: Hatched, base: CFrame)
	table.insert(queue, { e = e, frame = base })
	if not running then
		begin(false)
	end
end

-- Somebody's very first, the one they've only just stolen back: three quick cracks whatever's in it, about four
-- and a half seconds (and under seven if they never touch it), no card, no money, and one line of words at the
-- end ("Biscuit Pup is yours!" if there's none given). It's out on the same grass and ends the same way as any
-- other, with onStart and onDone called and the pet on its way to its stand.
--   e      what the server said, all of it
--   base   the frame of their base
function Reveal.first(e: Hatched, base: CFrame, words: string?)
	table.insert(queue, { e = e, frame = base, words = words or (Pets.title(e.id, coat(e)) .. " is yours!") })
	if not running then
		begin(false)
	end
end

-- Its number in the world has come, a moment after it hatched: on the card, if that's still to be seen.
function Reveal.number(uid: number, no: number)
	for _, n in queue do
		if n.e.uid == uid then
			n.e.no = no
		end
	end
	local r = running
	if r and r.e.uid == uid then
		r.e.no = no
		parts.noText.Text = "#" .. Short.exact(no) .. " EVER"
	end
end

-- Straight to the end of the way up.
function Reveal.leap()
	if running and running.ride then
		Ride.skip(running.ride)
	end
end

function Reveal.running(): boolean
	return running ~= nil
end
-- How far it's got: which part of it, how long it's been in that, and how many cracks there are.
function Reveal.at(): (string?, number, number)
	local r = running
	if not r then
		return nil, 0, 0
	end
	return r.stage, r.t, r.cracks
end

---------------------------------------------------------------------------------------------------
-- What happens
---------------------------------------------------------------------------------------------------

local function crack(r: Running, now: number, eye: Vector3)
	local shell, set, cocoon = r.shell, r.set, r.cocoon
	if not shell or not set or not cocoon then
		return
	end
	local of = #r.plan.lights
	r.cracks += 1
	r.since, r.beat, r.next = 0, 1, 0.5
	local k = r.cracks
	local final = k == of
	local light = Palette.Rarity[r.plan.lights[k]].glow
	Shell.tint(shell, light)
	if not r.film.own then
		Shell.crack(shell, k, of, now, if final then 4 elseif k == 1 then 1 else 2)
	end
	r.film.crack(set, k, of)
	local at = cocoon.rig.root.CFrame.Position
	local toward = (eye - at).Unit
	Sounds.play("crack", { pitch = 0.8 + k * 0.1 })
	Sounds.play("landBoom", { pitch = 1.1 + k * 0.08, volume = 0.25 + k * 0.12 })
	Effects.bits(at + toward * 5, { Palette.Rarity[r.e.rarity].wraps[1], light, Palette.Rarity[r.e.rarity].wraps[2] }, 5 + k * 3, 24, 0.8, 1)
	Effects.sparkle(at + toward * 5, light, 10 + k * 8, 26, 0.7)
	Effects.shake(0.3 + k * 0.14)
	Effects.punch(0.35 + k * 0.15)
	Effects.kick(toward, 0.3)
	Buzz.now(0.3 + k * 0.15, 0.12)
	r.bright = 0
	blaze(r, 0.2 + k * 0.08)
	parts.flash.BackgroundColor3 = light:Lerp(Look.WHITE, 0.5)
	if final then
		to(r, "eye")
		if r.plan.eye and not r.film.stare then
			Shell.wake(shell)
		end
	end
end

-- It opens.
local function burst(r: Running, now: number)
	local shell, set, e = r.shell, r.set, r.e
	if not shell or not set then
		return
	end
	to(r, "out")
	r.burst = now
	local colour, light = Look.rarity(e.rarity), PetView.glow(e.id, coat(e))
	local at = (r.at * CF(0, MIDDLE * BIG, 0)).Position
	local fine = r.plan.eye
	Shell.burst(shell, now)
	r.film.open(set)
	Sounds.stop("rise")
	Sounds.play(if fine or coat(e) then "revealBig" else "reveal")
	Sounds.play("landBoom", { pitch = 0.8, volume = 0.7 })
	r.flashed = -1
	r.eye = nil -- (and with the flash you're far enough off to see all of it)
	blaze(r, r.film.flash)
	parts.flash.BackgroundColor3 = Look.WHITE
	if r.film.flash > 0 then
		Effects.hoop((r.at * CF(0, 0.5, 0)).Position, light, 60, 0.7)
		Effects.sparkle(at, light, if fine then 60 else 36, 40, 1.2)
		Effects.silk(at, { light, Palette.Rarity[e.rarity].wraps[1], colour, Palette.White }, if fine then 16 else 10)
		Effects.bits(at, { colour, light, Palette.White }, if fine then 20 else 12, 44, 0.9, 1.3)
		Effects.shake(if fine then 1 else 0.7)
		Effects.punch(0.8)
		Buzz.now(1, 0.3)
	end
end

-- It says hello: and everything in front of it finds out.
local function roar(r: Running)
	local e = r.e
	r.roared, r.blown = true, r.age
	Calls.call(e.id, true)
	local light = PetView.glow(e.id, coat(e))
	local foot = (r.at * CF(0, 0.6, r.back * 0.5)).Position
	-- (As far as whoever's looking, and not through them.)
	Effects.hoop(foot, Palette.White, r.far * 1.2, 0.9)
	Effects.hoop(foot, light, r.far * 1.7, 1.2)
	Effects.dust((r.at * CF(YOU.X, 0, YOU.Z)).Position, 9)
	Effects.shake(0.5 + r.plan.high * 0.012)
	Effects.rumble(0.35 + r.plan.high * 0.012, math.min(1.1, r.plan.stands * 0.5))
	Buzz.now(0.9, 0.35)
	-- (A fine one, or a big one: pillars of light all round it, one after another.)
	local about, sized = Config.Rarities[e.rarity], if e.size then Config.Sizes[e.size].order else 0
	local pillars = if r.first then 0 elseif about.order >= 5 or about.event or sized >= 3 then 9 elseif r.plan.eye or sized >= 1 then 5 else 0
	for k = 1, pillars do
		task.delay(k * 0.07, function()
			local a = k / pillars * math.pi * 2
			local p = foot + V(math.cos(a), 0, math.sin(a)) * (16 + k % 2 * 7)
			Effects.streak(p, p + V(0, 90, 0), if k % 2 == 0 then light else Palette.White, 2.6, 0.6)
			Effects.hoop(p, light, 9, 0.4)
		end)
	end
	if r.first then
		return
	end
	Headline.say(e.rarity, if about.chance > 0 then Pets.cocoonIn(e.rarity) else nil)
	local f = if e.finish then Config.Finishes[e.finish] else nil
	local big = if e.size then Config.Sizes[e.size] else nil
	if big then
		Headline.stamp("finish", string.upper(e.size :: string) .. (if f then " " .. string.upper(f.name) else "") .. "  x" .. big.worth * (if f then f.worth else 1), big.colour)
	elseif f then
		Headline.stamp("finish", string.upper(f.name) .. "  x" .. f.worth, light)
	end
	if r.plan.luck > 0 then
		Headline.stamp("luck", Roll.WORDS[r.plan.luck], Palette.Lime)
	end
	-- (And then exactly how rare this one is.)
	r.tune = r.t + 0.3
end

-- Down here with you.
local function land(r: Running)
	local e, pet = r.e, r.pet
	r.landed, r.down = true, r.age
	if not pet then
		return
	end
	local at, light = r.face.Position + V(0, 1.5, 0), PetView.glow(e.id, coat(e))
	Sounds.play("settle")
	Calls.call(e.id, false)
	Sounds.play(if r.plan.eye or coat(e) then "fanfare" else "hatch")
	Effects.sparkle(at, light, 26, 14, 0.8)
	Effects.ring(at - V(0, 1.2, 0), light, 9, 0.4)
	Buzz.now(0.3, 0.08)
	pet.glad = -math.huge -- (and now it's seen you)
	if r.first then
		return
	end
	say(e)
end

-- All of it out of the world and off the screen, at once. `keep`: but not the pet.
local function clear(keep: boolean?)
	local r = running
	if not r then
		return
	end
	running = nil
	last = os.clock()
	held = false
	Sounds.stop("rise")
	if r.ride then
		Ride.clear(r.ride)
	end
	if r.finale then
		Finale.clear(r.finale)
	end
	if r.shell then
		Shell.clear(r.shell)
	end
	Double.drop(r.you)
	if keep and r.pet then
		r.pet.model.Parent = Workspace:FindFirstChild("HomeModels") or Workspace
	end
	r.home:Destroy()
	for _, p in r.hid do
		p.LocalTransparencyModifier = 0
	end
	if r.light then
		Mood.filmed()
	end
	Headline.clear()
	Ascent.clear()
	parts.flash.BackgroundTransparency = 1
	for _, name in { "card", "foot", "new", "share", "leap", "Tap", "Line" } do
		parts[name].Visible = false
	end
end

-- Its owner's again: the camera, and the pet off to its stand.
local function finish(camera: Camera?)
	local r = running
	if not r then
		return
	end
	local e, pet = r.e, r.pet
	local stand = if #queue == 0 and e.out and pet then Reveal.stand(e) else nil
	if stand then
		-- (Its own size exactly, however it got here.)
		if r.body and pet then
			Swell.to(r.body, 1)
		end
	end
	clear(stand ~= nil)
	if #queue > 0 then
		Reveal.onDone(e)
		begin(true)
		return
	end
	if camera and from then
		camera.CFrame = from
		camera.CameraType = Enum.CameraType.Custom
	end
	from = nil
	veil = 1
	parts.touch.Visible = false
	Sounds.play("close")
	if stand and pet then
		local trail = Instance.new("Trail")
		for k, y in { 1.1, -0.9 } do
			local a = Instance.new("Attachment")
			a.Name = "Silk" .. k
			a.Position = V(0, 1.6 + y, 0)
			a.Parent = pet.rig.root
			if k == 1 then
				trail.Attachment0 = a
			else
				trail.Attachment1 = a
			end
		end
		trail.Name = "Silk"
		trail.Color = ColorSequence.new(PetView.glow(e.id, coat(e)), Palette.White)
		trail.LightEmission, trail.LightInfluence = 0.7, 0
		trail.Lifetime = 0.5
		trail.Transparency = NumberSequence.new(0.25, 1)
		trail.WidthScale = NumberSequence.new(1, 0.15)
		trail.Parent = pet.model
		table.insert(trips, { e = e, pet = pet, base = r.base, to = stand, age = 0, spark = 0, hop = 0, down = false })
	else
		Reveal.onDone(e)
	end
end

-- In at the door, over the floor, and up on its stand: from there on it's the base's own pet, and earning.
local function trot(now: number, dt: number)
	for k = #trips, 1, -1 do
		local p = trips[k]
		if p.down then
			-- (A frame after the one that lives there has been put out: never a moment with neither.)
			p.pet.model:Destroy()
			table.remove(trips, k)
			continue
		end
		p.age += dt
		local x = math.clamp((p.age - CROUCH) / FLY, 0, 1)
		local door, stand = p.base * V(0, Plot.FLOOR, -21), p.to.Position
		local inside = p.base:PointToObjectSpace(stand)
		local under = p.base * V(inside.X * 0.75, Plot.FLOOR, math.min(-30, inside.Z + 12))
		local at: Vector3
		local ahead: Vector3
		if x < 0.55 then
			local n = x / 0.55
			at, ahead = door:Lerp(under, n), under - door
		else
			-- (And up.)
			local n = (x - 0.55) / 0.45
			local top = (under + stand) / 2 + V(0, 6.5, 0)
			at = under * (1 - n) ^ 2 + top * 2 * n * (1 - n) + stand * n ^ 2
			ahead = stand - under
			if p.hop == 0 then
				p.hop = 1
				Sounds.play("hop")
			end
		end
		local flat = V(ahead.X, 0, ahead.Z)
		local face = if flat.Magnitude > 0.1 then CFrame.lookAt(Vector3.zero, flat) else p.to.Rotation
		PetView.pose(p.pet, CF(at) * face:Lerp(p.to.Rotation, ease((x - 0.7) / 0.3)), now, if x > 0 and x < 1 then 0.7 else 0)
		if p.age - p.spark > 0.07 and x < 1 then
			p.spark = p.age
			Effects.sparkle(at + V(0, 1.4, 0), PetView.glow(p.e.id, coat(p.e)), 3, 5, 0.6)
		end
		if x >= 1 then
			p.down = true
			local light = PetView.glow(p.e.id, coat(p.e))
			Sounds.play("settle")
			Sounds.play("coins")
			Effects.ring(stand, light, 11, 0.45)
			Effects.sparkle(stand + V(0, 1, 0), light, 16, 12, 0.6)
			Effects.word("+" .. Short.money(Economy.petIncome({ uid = 0, id = p.e.id, level = 1, finish = coat(p.e) })), stand + V(0, 4.6, 0), Palette.Lime, 40)
			Reveal.onDone(p.e)
		end
	end
end

-- A press. It always moves it on: a crack; whatever's looking at you; the giant, down here; and off.
function Reveal.skip()
	local r = running
	if not r or Reveal.sharing then
		return
	end
	if r.stage == "ride" then
		if r.ride then
			Ride.press(r.ride)
		end
	elseif r.stage == "rise" then
		if r.finale then
			Finale.press(r.finale)
		end
	elseif r.stage == "hush" or r.stage == "shell" then
		r.asked = math.min(r.asked + 1, 2)
	elseif r.stage == "eye" then
		if r.t > 0.4 then
			r.t = 99
		end
	elseif r.stage == "out" then
		-- (Not in the first half second: somebody hammering on the shell wants to see what's in it.)
		if r.t > 0.6 then
			r.t = 99
		end
	elseif r.stage == "yours" then
		if r.t < TUMBLE then
			r.t = TUMBLE
		elseif r.t > TUMBLE + 0.35 then
			r.t = 99
		end
	end
end

-- A picture of it, to somebody: the card stays in it, and what can be pressed doesn't. (Where it can't
-- be done the button's gone for good, and nobody presses it twice.)
local shares = true
function Reveal.share()
	local r = running
	if not r or r.stage ~= "yours" or Reveal.sharing then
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

-- Left in the middle of it, or somebody else wants the screen: everything as it was, at once.
function Reveal.stop(camera: Camera?)
	if not running and #trips == 0 and veil == 0 and #queue == 0 then
		return
	end
	local r = running
	clear()
	table.clear(queue)
	for _, p in trips do
		p.pet.model:Destroy()
		if not p.down then
			Reveal.onDone(p.e)
		end
	end
	table.clear(trips)
	veil = 0
	parts.veil.BackgroundTransparency = 1
	parts.touch.Visible = false
	if gui then
		gui.Enabled = false
	end
	if camera and from then
		camera.CFrame = from
		camera.CameraType = Enum.CameraType.Custom
	end
	from = nil
	if r then
		Reveal.onDone(r.e)
	end
end

---------------------------------------------------------------------------------------------------
-- A frame of it
---------------------------------------------------------------------------------------------------

-- How big it is as it comes out, and where its feet are (from the grass it's on), `t` after the shell went.
local COMES = { up = 0.34, down = 0.75, water = 0.8, dark = 0.7 }
local function coming(r: Running, t: number): (number, Vector3)
	local long = COMES[r.film.come]
	local x = math.clamp(t / long, 0, 1)
	local high = r.plan.high
	if r.film.come == "up" then
		-- (Out of the shell, from the size of that: past what it is, and back.)
		local small = MIDDLE * 1.6 * BIG / high
		return small + (1 - small) * Effects.pop(x), V(0, (1 - ease(x)) * 3, r.back * ease(x))
	elseif r.film.come == "down" then
		-- (On its wings.)
		local left = (1 - x) ^ 2
		return 0.55 + 0.45 * ease(x * 1.4), V(0, left * high * 0.75, r.back + left * 8)
	elseif r.film.come == "water" then
		-- (Straight up out of it, higher than it'll stand, and down again.)
		local up = -high * 1.02 * (1 - x) ^ 2 + math.sin(x * math.pi) * high * 0.24
		return 1, V(0, if x >= 1 then 0 else up, r.back)
	end
	-- (Out of the dark it was standing in, a step nearer.)
	return 1, V(0, 0, r.back + 11 * (1 - ease(x)))
end

-- Where whoever's looking is, and what at (from the grass it's on). `shape`: how wide the screen is for its height.
local function view(r: Running, shape: number, small_: boolean): (Vector3, Vector3, number)
	if r.stage == "yours" or r.stage == "back" then
		local near = if shape < 1 then 11.5 else 8.6
		local pet = r.pet
		-- (Two of them, over the card.)
		local tall = if pet then pet.top else 2
		near += math.max(0, tall - 4) * 0.8 + (if small_ then 1.4 else 0)
		local mid = YOU + V(if small_ then 0 else -1.9 - tall * 0.16, 0, 0)
		if r.first then
			return mid + V(-1.4, 2.6, -near), mid + V(0, 2.5, 0), 11 -- (there's no card to keep clear of)
		end
		return mid + V(-1.4, 3, -near), mid + V(0, (if small_ then 3.4 else 1) - (if small and shape > 1 then 0.9 else 0), 0), 11
	elseif r.stage == "out" then
		-- (All of it, from down here where you are.)
		return V(-1.5 - r.far * 0.03, 2, r.back - r.far - r.t * 0.5), V(0, 2 + r.far * TILT, r.back), 7
	end
	-- (Close, and lower than your own eyes; nearer with every crack.)
	local near = 1 - 0.8 ^ (r.cracks * 1.2)
	local far = (if shape < 1 then 26 else 22.5) - near * 7
	local eye = r.stage == "eye"
	if eye and r.film.gaze then
		-- (It's looking down at you from up there.)
		return V(0.4, 1.8, -25), V(0, 6.5 + 9 * ease((r.t - 0.35) / 0.5), 0), 8
	end
	local up = MIDDLE * BIG
	if eye and r.plan.eye and not r.film.stare then
		-- (Right up to it.)
		return V(-0.7, 6.4, -15.5), V(0, up + 1.9, 0), 8
	end
	return V(-0.6 - near * 1.2, 2.2 + near * 0.9, -far), V(0.5, up * 0.92, 0), if eye then 6 else 5
end

local GAPS = { 0.86, 0.6, 0.44, 0.34 } -- between heartbeats, by how many cracks there are

local function holding(): boolean
	return held or UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space)
end

local function hint(r: Running, now: number)
	local label = parts.Tap :: TextLabel
	local on = (r.stage == "shell" or (r.stage == "hush" and r.t > DROP)) and (seen <= USED or r.first)
	label.Visible = on
	if on then
		local told, by = pcall(function()
			return UserInputService:GetLastInputType()
		end)
		label.Text = if told and by == Enum.UserInputType.Gamepad1 then "PRESS A!" elseif small or told and by == Enum.UserInputType.Touch then "TAP IT!" else "CLICK IT!"
		parts.TapScale.Scale = 1 + 0.08 * math.sin(now * 9) + 0.16 * r.beat
	end
end

-- Down on the grass.
local function hit(r: Running)
	r.hit = true
	Ascent.landed()
	local light = Palette.Rarity[r.e.rarity].glow
	local foot = (r.at * CF(0, 0.6, 0)).Position
	Sounds.play("crash", { pitch = 0.8 })
	Sounds.play("landBoom", { pitch = 0.65, volume = 0.9 })
	Effects.hoop(foot, Palette.White, 46, 0.5)
	Effects.hoop(foot, light, 74, 0.8)
	Effects.dust(foot, 15)
	Effects.bits(foot + V(0, 1, 0), { Palette.Leaf, Palette.Leaf:Lerp(Palette.Ink, 0.5), light }, 16, 40, 1, 1.1)
	Effects.streak(foot, foot + V(0, FROM, 0), light, 5, 0.35)
	Effects.shake(1)
	Effects.punch(1)
	Buzz.now(1, 0.3)
	blaze(r, 0.55)
	parts.flash.BackgroundColor3 = light:Lerp(Look.WHITE, 0.6)
end

-- The way up, and down again (Views/Ride): nothing else happens till that's over.
local function ride(r: Running, now: number, dt: number, camera: Camera?)
	local on = r.ride
	if on and r.age >= LOWER then
		local cam = Ride.step(on, now, dt)
		if on.bright > 0 then
			r.bright = 0
			blaze(r, on.bright)
			parts.flash.BackgroundColor3 = Look.WHITE
			on.bright = 0
		end
		local kind = Ride.at(on)
		if kind ~= "tube" and kind ~= "done" then
			r.light = on.light
			Mood.film(on.light)
		end
		if cam and camera then
			if camera.CameraType ~= Enum.CameraType.Scriptable then
				from = from or camera.CFrame
				camera.CameraType = Enum.CameraType.Scriptable
			end
			camera.CFrame = cam
		end
		if Ride.done(on) then
			Ride.clear(on)
			r.ride = nil
			to(r, "hush")
		end
	end
	if r.pet then
		PetView.pose(r.pet, CF(0, -440, 0), now, 0)
	end
	if r.you then
		Double.pose(r.you, CF(0, -440, 0), now, 0, 0, 0)
	end
	r.bright = math.max(0, r.bright - dt * 2.4)
	parts.flash.BackgroundTransparency = 1 - r.bright
	parts.Tap.Visible = false
	parts.leap.Visible = r.ride ~= nil and r.age > 0.5 and not r.first
	Ascent.step(dt)
end

-- The shape of it, and the odds going up (Views/Finale); and then it opens.
local function rise(r: Running, now: number, dt: number, camera: Camera?)
	local f = r.finale :: Finale.Finale
	local cam = Finale.step(f, now, dt * r.pace)
	if f.bright > 0 then
		blaze(r, f.bright)
		parts.flash.BackgroundColor3 = Look.WHITE
		f.bright = 0
	end
	r.light = f.light
	Mood.film(f.light)
	if camera then
		camera.CFrame = cam
	end
	if r.cocoon then
		CocoonView.pose(r.cocoon, CF(0, -440, 0), now, 0)
	end
	r.bright = math.max(0, r.bright - dt * 2.4)
	parts.flash.BackgroundTransparency = 1 - r.bright
	Ascent.step(dt)
	if Finale.done(f) then
		Finale.clear(f)
		r.finale = nil
		r.flashed = -1
		burst(r, now)
	end
end

local function play(r: Running, now: number, dt: number, camera: Camera?)
	local e, plan, film = r.e, r.plan, r.film
	-- (It waits for its pieces to be there, and for a picture of it to be taken.)
	local wait = Reveal.sharing or (r.built < BUILT and r.stage == "hush")
	if r.built < BUILT then
		build(r, camera)
	end
	local step = if wait then 0 else dt
	local pace = r.pace
	r.t += step * (if r.stage == "yours" and r.t > TUMBLE then 1 else pace)
	r.age += step
	r.since += step * pace
	r.beat = math.max(0, r.beat - dt * 3.4)
	local cocoon, egg, shell, pet, body, set = r.cocoon, r.egg, r.shell, r.pet, r.body, r.set
	if not cocoon or not egg or not shell or not pet or not body or not set then
		-- (The first frame or two: the screen's only just going.)
		if cocoon then
			CocoonView.pose(cocoon, CF(0, -440, 0), now, 1)
		end
		r.age = math.min(r.age, LOWER * 0.9) -- (and it waits for them)
		return
	end
	if r.stage == "ride" then
		ride(r, now, step, camera)
		return
	elseif r.stage == "rise" then
		rise(r, now, step, camera)
		if r.stage == "rise" then
			return
		end
	end
	-- (What comes after the last crack, made while they're still at it.)
	if r.stage == "shell" and not r.finale and not r.first and (row == 0 or plan.eye) then
		r.finale = Spare.make("finale", function(): Finale.Finale
			return Finale.make(e.rarity, Pets.oneIn(e.id, coat(e), if e.luck then e.luck.boost else nil), e.size, r.base, r.home, pet, body)
		end)
	end
	local eyeAt = if camera then camera.CFrame.Position else (r.at * CF(0, 3, -22)).Position
	local usual = if seen <= 1 or r.first then 1 else 2

	-- What's next.
	if r.stage == "hush" and r.t >= (if r.first then HUSH.first else HUSH[usual]) then
		to(r, "shell")
		r.since = 0
	end
	if r.stage == "shell" then
		local own = r.since >= if r.first then WAIT.first else WAIT[usual]
		local asked = r.asked > 0 and (r.cracks == 0 or r.since >= GAP * pace)
		local on = holding() and r.since >= HELD * pace
		if own or asked or on then
			r.asked = math.max(0, r.asked - 1)
			crack(r, now, eyeAt)
		end
	elseif r.stage == "eye" then
		local long = if film.stare or plan.eye then film.look elseif film.own then 0.9 else 0.2
		if r.first then
			long = math.min(long, 0.3)
		end
		if r.t >= long then
			if r.finale then
				Ascent.hide("luck")
				Finale.begin(r.finale)
				to(r, "rise")
			else
				burst(r, now)
			end
		end
	elseif r.stage == "out" then
		if not r.roared and r.t >= COMES[film.come] * 0.85 then
			roar(r)
		end
		if r.t >= COMES[film.come] + plan.stands then
			if not r.roared then
				roar(r)
			end
			to(r, "yours")
			Headline.fade()
			Sounds.play("hop")
		end
	elseif r.stage == "yours" then
		if not r.landed and r.t >= TUMBLE then
			land(r)
		end
		if r.t >= TUMBLE + r.stays then
			to(r, "back")
		end
	end
	if r.stage == "back" and r.t >= DIP then
		finish(camera)
		return
	end
	if r.tune and r.stage == "out" and r.t >= r.tune then
		r.tune = nil
		Headline.odds(Pets.oneIn(e.id, coat(e), if e.luck then e.luck.boost else nil))
	end

	-- The light of it.
	local evening, glow = film.night, PetView.glow(e.id, coat(e))
	local out = r.stage == "out" or r.stage == "yours" or r.stage == "back"
	r.sky = math.clamp(r.sky + (if out then step * 2.4 else 0), 0, 1)
	do
		r.light = if r.sky > 0 then Mood.mix(evening, Films.sky(evening, film.tone or glow), ease(r.sky)) else evening
		Mood.film(r.light :: Mood.Light)
	end

	-- The beating of it.
	if r.stage == "hush" or r.stage == "shell" then
		r.next -= step * pace
		if r.next <= 0 then
			r.next = GAPS[math.min(#GAPS, r.cracks + 1)]
			r.beat = 1
			Sounds.play("beat", { pitch = 0.8 + r.cracks * 0.1, volume = 0.6 + r.cracks * 0.12 })
			Buzz.now(0.12, 0.06)
		end
	end

	-- The cocoon: down out of the sky, three times as big as you.
	local stir = r.beat * r.beat
	if not (out and shell.gone) then
		local high = if r.stage == "hush" then FROM * math.max(0, 1 - r.t / DROP) else 0
		if high == 0 and not r.hit then
			hit(r)
		end
		local size = BIG
		Swell.to(egg, size)
		set.size = egg.by
		local cracks = r.cracks
		local quiet = r.stage == "eye"
		-- (Shaking to get out; and not a breath, once something's looking.)
		local rock = if quiet or out then 0 else (0.012 + cracks * 0.014) * math.sin(now * 31) + 0.05 * stir * math.sin(now * 12)
		local moved = film.move(set, r.age, now, cracks, r.since)
		local near = V(0, stir * 0.35, -stir * (0.35 + cracks * 0.12))
		-- (Flat with the blow of it, and back.)
		local sunk = if r.stage == "hush" then math.max(0, 1 - (r.t - DROP) / 0.3) * 1.1 * math.cos((r.t - DROP) * 24) else 0
		local root = r.at * moved * CF(V(0, MIDDLE * size + high - (if high > 0 then 0 else sunk), 0) + near) * A(rock * 0.5, rock * 0.7, rock)
		if high > 0 then
			CocoonView.pose(cocoon, root, now, 3)
		else
			Shell.step(shell, root, now, dt, stir, cracks, quiet, eyeAt)
		end
		if quiet then
			if film.stare then
				film.stare(set, r.t, now)
			elseif plan.eye then
				-- (It opens a crack; it opens. One side, the other; and there you are.)
				local wide = 0.3 * ease(r.t / 0.12) + 0.7 * ease((r.t - 0.2) / 0.16)
				local aside = ease((r.t - 0.22) / 0.1) - 2 * ease((r.t - 0.4) / 0.1) + ease((r.t - 0.58) / 0.08)
				local awe = ease((r.t - 0.68) / 0.08)
				Shell.stare(shell, math.min(1, wide) * (0.86 + 0.14 * awe), aside, awe)
				if awe > 0 and not r.met then
					r.met = true
					Sounds.play("beat", { pitch = 1.3 })
				end
			end
		end
	end

	-- What was in it.
	local top = pet.top / body.by
	local tiny = top < 3 and Pets.byId[e.id].look.float ~= true
	if r.stage == "out" then
		local by, at = coming(r, r.t)
		Swell.to(body, r.grown * by)
		local since = r.t - COMES[film.come] * 0.85
		-- (Leaning into it as it roars; and then it's seen you, down there.)
		local lean = LEAN * ease(since / 0.12) * (1 - ease((since - 0.4) / 0.3))
		r.face = r.at * CF(at) * A(-lean, 0, 0)
		local fly = film.come == "down" or film.come == "water"
		PetView.pose(pet, r.face, now, if since < 0.55 and fly then 0.7 else 0.15, if since > 0.55 then (r.at * CF(YOU + V(0, 4, 0))).Position else nil)
		if since < 0.7 then
			-- (Everything it's got, out wide.)
			PetView.flap(pet, 0.5 + 0.5 * math.sin(now * 9))
		end
		film.after(set, r.t, now)
	elseif r.stage == "yours" or r.stage == "back" then
		local x = if r.stage == "back" then 1 else math.clamp(r.t / TUMBLE, 0, 1)
		-- (Down to its own size in the air, over and over, and there.)
		local to_ = YOU + (if tiny then V(0, 5.6, -0.3) else V(-2.7 - math.min(top, 5) * 0.4, 0, -0.9))
		local go = V(0, 0, r.back):Lerp(to_, ease(x)) + V(0, math.sin(x * math.pi) * (2 + plan.high * 0.08), 0)
		Swell.to(body, r.grown + (1 - r.grown) * ease(math.min(1, x * 1.18)))
		-- (Turning over about its middle, not about its feet.)
		local spin = CF(0, pet.top / 2, 0) * A(-math.pi * 4 * ease(x), 0, 0) * CF(0, -pet.top / 2, 0)
		local since = r.age - r.down
		local glad = if r.landed and since < 1.2 then math.max(0, 1 - since) else 0
		local lean = if r.landed and not tiny then 0.16 * ease((since - 0.35) / 0.2) * (1 - ease((since - 1.1) / 0.3)) * (0.75 + 0.25 * math.sin(now * 7)) else 0
		r.face = r.at * CF(go) * (if x < 1 then spin else A(0, if tiny then 0 else -0.35, -lean))
		-- (You, first; and then whoever's looking.)
		PetView.pose(pet, r.face, now, if x < 1 then 0.5 else glad, if x < 1 then nil elseif since < 1.1 then (r.at * CF(YOU + V(-0.8, 4, -4))).Position else eyeAt)
		film.after(set, r.burst and (now - r.burst) or r.t, now)
	else
		PetView.pose(pet, CF(0, -440, 0), now, 0)
	end

	-- And you.
	local you = r.you
	if you then
		for _, p in r.hid do
			p.LocalTransparencyModifier = 1
		end
		local since = if r.roared then r.age - r.blown else -1
		local slide = if since >= 0 then ease(since / 0.32) else 0
		local bent = if since >= 0 then ease(since / 0.1) * (1 - ease((since - 0.35) / 0.3)) else 0
		local turned = if r.stage == "yours" or r.stage == "back" then ease(r.t / 0.4) else 0
		local shield = math.max(if r.stage == "eye" and r.t < 0.25 then 0.4 else 0, stir * math.min(1, r.cracks * 0.4), if r.stage == "out" and r.t < 0.8 then 1 else 0)
		local feet = YOU + V(0, 0, if r.stage == "out" then -2.6 * slide else -2.6 * slide * (1 - turned))
		local stood = r.at * CF(feet) * A(0, 0.3 + math.pi, 0)
		local faced = r.at * CF(feet) * A(0, if tiny then 0 else 0.22, 0)
		Double.pose(you, stood:Lerp(faced, turned), now, shield * (1 - turned), if tiny then ease((turned - 0.3) / 0.7) else 0, bent)
	end
	-- (A light from where you're looking from, soft, so that none of it's only a shape.)
	local sun = r.sun
	if sun then
		local light = sun:FindFirstChildOfClass("PointLight")
		if light then
			local shown = if r.stage == "eye" and film.stare then 0.12 elseif r.stage == "out" then 1.5 elseif out then 2.2 else 1.1 + stir * 0.7
			light.Brightness = shown
			if out then
				local high = plan.high
				sun.CFrame = if r.stage == "out" then r.at * CF(9, high * 0.55, r.back - math.max(16, high * 0.7)) else r.at * CF(YOU + V(-3, 5, -9))
				light.Color = Palette.White:Lerp(glow, 0.2)
			end
		end
	end

	-- Whoever's looking.
	if camera then
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			from = from or camera.CFrame
			camera.CameraType = Enum.CameraType.Scriptable
		end
		do
			local port = camera.ViewportSize
			local eye, look, quick = view(r, if port.Y > 1 then port.X / port.Y else 1.7, tiny)
			local was = r.eye
			local k = 1 - math.exp(-dt * quick)
			if was then
				r.eye, r.look = was:Lerp(eye, k), r.look:Lerp(look, k)
			else
				r.eye, r.look = eye + V(0, 0, -3), look
			end
			camera.CFrame = CFrame.lookAt((r.at * CF(r.eye :: Vector3)).Position, (r.at * CF(r.look)).Position)
		end
	end

	-- And what's on the screen.
	r.bright = math.max(0, r.bright - dt * (if out then 2.6 else 2))
	parts.flash.BackgroundTransparency = 1 - r.bright
	Headline.step(dt)
	Ascent.step(dt)
	parts.leap.Visible = false
	hint(r, now)
	local on = r.stage == "yours" and r.landed and not r.first
	local s = if r.landed then r.age - r.down else 0
	parts.card.Visible, parts.foot.Visible = on, on
	parts.new.Visible = on and e.new and s > 0.35
	parts.no.Visible = on and e.no ~= nil and s > 0.35
	parts.share.Visible = on and shares and not Reveal.sharing and Pets.show(e.id, coat(e)) >= 2 and s > 0.5
	parts.go.TextTransparency = if s > 0.7 then 0.5 - 0.5 * math.abs(math.sin(now * 3)) else 1
	parts.scale.Scale = math.max(0.05, Effects.pop(math.clamp(s / 0.26, 0, 1))) * fits
	local line = r.first and r.landed
	parts.Line.Visible = line
	if line then
		parts.LineScale.Scale = math.max(0.05, Effects.pop(math.clamp(s / 0.26, 0, 1)))
	end
end

function Reveal.step(now: number, dt: number, camera: Camera?)
	trot(now, dt)
	local r = running
	if r and gui then
		play(r, now, dt, camera)
	end
	r = running
	-- (Dark for a blink between here and there, so that nothing's seen to jump.)
	local dark = 0
	if r and r.stage == "back" then
		dark = r.t / DIP
	elseif r and r.stage == "ride" and r.age < LOWER then
		dark = ease(r.age / LOWER * 1.15)
		veil = 1
	elseif veil > 0 then
		veil = math.max(0, veil - dt / LIFT)
		dark = ease(veil)
	elseif not r and gui and gui.Enabled then
		gui.Enabled = false
	end
	if gui then
		parts.veil.BackgroundTransparency = 1 - math.clamp(dark, 0, 1)
	end
end

return Reveal
