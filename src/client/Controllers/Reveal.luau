--!strict
-- A cocoon opening. The camera comes in close; it rocks, cracks three times with light pouring out,
-- then bursts, and the pet is there. A little over two seconds, and a press skips ahead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Economy = require(ReplicatedStorage.Shared.Economy)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Short = require(ReplicatedStorage.Shared.Short)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Look = require(script.Parent.Parent.UI.Look)
local CocoonView = require(script.Parent.Parent.Views.CocoonView)
local PetView = require(script.Parent.Parent.Views.PetView)

local Reveal = {}

export type Hatched = { nest: number, rarity: string, id: string, uid: number, new: boolean, out: boolean }

local CRACKS = { 0.75, 1.15, 1.5 }
local BURST = 1.95
local MOST = 9 -- it closes by itself after this long

local gui: ScreenGui? = nil
local parts: { [string]: any } = {}
local small = false
local queue: { { e: Hatched, frame: CFrame } } = {}
local running: { e: Hatched, frame: CFrame, age: number, cracked: number, burst: boolean, cocoon: CocoonView.View, pet: PetView.View }? = nil
local from: CFrame? = nil -- where the camera was

-- Set by Controllers/Home: one has started, and it's all over.
Reveal.onStart = function(_e: Hatched) end
Reveal.onDone = function(_e: Hatched) end

function Reveal.mount(parent: Instance, screen: Vector2)
	small = math.min(screen.X, screen.Y) < 500
	local g = Instance.new("ScreenGui")
	g.Name = "Reveal"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 25
	g.Enabled = false
	g.Parent = parent
	gui = g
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
	local foot = Look.box(g, "Foot", UDim2.fromScale(1, 0.46), UDim2.fromScale(0, 0.54), Look.INK)
	local fade = Look.shade(foot, Look.WHITE, Look.WHITE, 90)
	fade.Transparency = NumberSequence.new(1, 0.1)
	parts.foot = foot
	local card = Look.box(g, "Card", UDim2.fromOffset(if small then 460 else 700, if small then 134 else 220), UDim2.new(0.5, 0, 1, if small then -8 else -30))
	card.AnchorPoint = Vector2.new(0.5, 1)
	parts.card = card
	parts.scale = Instance.new("UIScale")
	parts.scale.Parent = card
	parts.name = Look.text(card, "Name", if small then 38 else 62, true)
	Look.outline(parts.name, if small then 4 else 6)
	parts.rarity = Look.text(card, "Rarity", if small then 20 else 30, true)
	parts.rarity.Position = UDim2.fromOffset(0, if small then 40 else 66)
	Look.outline(parts.rarity, 3)
	parts.income = Look.text(card, "Income", if small then 22 else 34, true, Palette.Lime)
	parts.income.Position = UDim2.fromOffset(0, if small then 64 else 104)
	Look.outline(parts.income, 3)
	parts.odds = Look.text(card, "Odds", if small then 14 else 19, true, Look.SOFT)
	parts.odds.Position = UDim2.fromOffset(0, if small then 92 else 148)
	Look.outline(parts.odds, 2)
	parts.go = Look.text(card, "Go", if small then 13 else 17, true, Look.SOFT)
	parts.go.Position = UDim2.fromOffset(0, if small then 112 else 180)
	parts.go.Text = "Press to carry on"
	Look.outline(parts.go, 2)
	local new = Look.box(g, "New", UDim2.fromOffset(if small then 84 else 130, if small then 32 else 48), UDim2.fromScale(0.5, if small then 0.12 else 0.15), Palette.Yellow)
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.Rotation = -6
	Look.round(new, 12)
	Look.edge(new, Look.INK, 3)
	local t = Look.text(new, "Text", if small then 22 else 34, true, Look.INK)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "NEW!"
	parts.new = new
end

local function begin()
	local first = table.remove(queue, 1)
	if not first then
		return
	end
	local stage = Workspace:FindFirstChild("HomeModels") or Workspace
	running = {
		e = first.e,
		frame = first.frame * CFrame.new(Plot.Nests[first.e.nest] or Plot.Nests[1]),
		age = 0,
		cracked = 0,
		burst = false,
		cocoon = CocoonView.make(first.e.rarity, stage),
		pet = PetView.make(first.e.id, stage),
	}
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
	return running ~= nil
end

function Reveal.skip()
	local r = running
	if not r then
		return
	end
	if r.age < BURST then
		r.age = BURST
	elseif r.age > BURST + 0.7 then
		r.age = MOST
	end
end

local function finish(camera: Camera?)
	local r = running
	if not r then
		return
	end
	running = nil
	r.cocoon.built.model:Destroy()
	r.pet.model:Destroy()
	if gui then
		gui.Enabled = false
	end
	Reveal.onDone(r.e)
	if #queue > 0 then
		begin()
	elseif camera then
		camera.CameraType = Enum.CameraType.Custom
		from = nil
	end
end

-- (After the game's own camera has moved for this frame.)
function Reveal.step(now: number, dt: number, camera: Camera?)
	local r = running
	if not r or not gui then
		return
	end
	r.age += dt
	local e, t = r.e, r.age
	local colour, glow = Look.rarity(e.rarity), Palette.Rarity[e.rarity].glow
	local grand = e.rarity == "Epic" or e.rarity == "Legendary" or e.rarity == "Mythic"
	local egg = r.frame * CFrame.new(0, 5.4, 0)
	-- The camera: in from wherever it was, then slowly round.
	if camera then
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			from = camera.CFrame
			camera.CameraType = Enum.CameraType.Scriptable
		end
		local x = math.clamp(t / 0.55, 0, 1)
		x = x * x * (3 - 2 * x)
		local round = math.rad(18 - math.min(t, 8) * 3.5)
		local eye = (r.frame * CFrame.Angles(0, round, 0) * CFrame.new(-12.5 + math.min(t, BURST) * 1.2, 7.6, 0)).Position
		local want = CFrame.lookAt(eye, (r.frame * CFrame.new(0, 3.9, 0)).Position)
		camera.CFrame = if from and #queue >= 0 and t < 0.55 then from:Lerp(want, x) else want
	end
	-- The cocoon: rocking harder and harder, open a little further with each crack.
	for k, at in CRACKS do
		if t >= at and r.cracked < k and t < BURST then
			r.cracked = k
			Sounds.play("crack", { pitch = 0.9 + k * 0.12 })
			Effects.sparkle(egg.Position, glow, 8 * k, 12 + k * 4, 0.6)
			Effects.shake(0.15 * k)
		end
	end
	if t < BURST then
		local rock = (0.03 + r.cracked * 0.05) * math.sin(now * (24 + r.cracked * 8))
		CocoonView.crack(r.cocoon, 0.03 + r.cracked * 0.09 + math.sin(now * 20) * 0.015)
		CocoonView.pose(r.cocoon, egg * CFrame.Angles(rock, now * 0.5, rock * 0.8), now, 1.5 + r.cracked * 1.6)
		PetView.pose(r.pet, r.frame * CFrame.new(0, -400, 0), now, 0)
		parts.flash.BackgroundTransparency = 1
		parts.card.Visible, parts.new.Visible, parts.foot.Visible = false, false, false
		return
	end
	local s = t - BURST
	if not r.burst then
		r.burst = true
		Sounds.play(if grand then "revealBig" else "reveal")
		if grand then
			Sounds.play("fanfare")
		end
		Effects.ring(egg.Position, colour, 26, 0.6)
		Effects.ring(egg.Position, glow, 18, 0.5, CFrame.Angles(math.rad(90), 0, 0))
		Effects.sparkle(egg.Position, glow, if grand then 60 else 34, 26, 1.3)
		Effects.bits(egg.Position, { colour, glow, Palette.White }, if grand then 26 else 14, 30, 0.6, 1.2)
		Effects.shake(if grand then 0.9 else 0.5)
		local pet = Pets.byId[e.id]
		parts.name.Text = pet.name
		parts.rarity.Text = e.rarity
		parts.rarity.TextColor3 = Palette.shade(colour, 0.25)
		parts.income.Text = "Earns " .. Short.money(Economy.petIncome({ uid = 0, id = e.id, level = 1 })) .. " a second"
		local chance = 0
		for _, o in Economy.odds(e.rarity) do
			chance = if o.id == e.id then o.chance else chance
		end
		parts.odds.Text = string.format("%d%% of %s cocoons have one.%s", math.floor(chance * 100 + 0.5), e.rarity, if e.out then "" else " It's resting until there's a stand free.")
	end
	-- The shell flies apart; the pet lands, spins once and settles.
	local fly = math.min(1, s / 0.45)
	CocoonView.crack(r.cocoon, 0.3 + fly * 7)
	CocoonView.pose(r.cocoon, if s < 0.4 then egg else egg * CFrame.new(0, -400, 0), now, 3)
	local hop = math.clamp(s / 0.6, 0, 1)
	local high = math.sin(hop * math.pi) * 3.2
	local face = r.frame * CFrame.new(0, 2.9 + high, 0) * CFrame.Angles(0, math.pi / 2 + (1 - hop) ^ 2 * math.pi * 2, 0)
	PetView.pose(r.pet, face, now, if s < 2 then math.max(0, 1 - s / 2) else 0)
	parts.flash.BackgroundTransparency = math.clamp(s / 0.35, 0, 1)
	local x = math.clamp((s - 0.35) / 0.3, 0, 1) - 1
	parts.card.Visible, parts.foot.Visible = s > 0.35, s > 0.35
	parts.scale.Scale = math.max(0.05, 1 + 2.9 * x ^ 3 + 1.9 * x ^ 2)
	parts.new.Visible = e.new and s > 0.7
	parts.go.TextTransparency = if s > 1.1 then 0.5 - 0.5 * math.abs(math.sin(now * 3)) else 1
	if t >= MOST then
		finish(camera)
	end
end

return Reveal
