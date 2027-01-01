--!strict
-- The screen during a round: the clock, one line saying what to do, who has each cocoon, your health
-- and grip, and your buttons with their cooldowns. It only draws what it's given (Main works out the
-- rest), so it can be drawn and checked without a game running.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cocoon = require(ReplicatedStorage.Shared.Models.Cocoon)
local Art = require(ReplicatedStorage.Shared.Art)
local Config = require(ReplicatedStorage.Shared.Config)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Icon = require(ReplicatedStorage.Shared.Models.Icon)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Short = require(ReplicatedStorage.Shared.Short)
local Try = require(ReplicatedStorage.Shared.Try)
local Weapon = require(ReplicatedStorage.Shared.Models.Weapon)
local Cue = require(script.Parent.Cue)
local Glow = require(script.Parent.Glow)
local Look = require(script.Parent.Look)

local Hud = {}

export type Slot = { id: number, rarity: string, state: string, holder: string?, mine: boolean, last: string?, lastMine: boolean? }
export type Win = { rarity: string, name: string?, mine: boolean }
export type Best = { kind: string, name: string, mine: boolean, n: number }
-- (`held`: seconds altogether; `longest`: the longest one go; `steals`: straight out of somebody's hands.)
export type Did = { hits: number, outs: number, held: number, steals: number, longest: number }
-- What the round brought nearer: the goal of the day's that's nearest to done.
export type Toward = { line: string, icon: string, did: number, most: number, pay: string }
-- A cocoon taken with next to no time left: who by and who from (either of them "You").
export type Steal = { left: number, who: string, whom: string, rarity: string }
export type View = {
	phase: string,
	left: number, -- seconds until the phase ends
	playing: boolean, -- in this round, rather than watching it
	ready: number?, -- waiting for the next one, out of...
	here: number?, -- ...everyone who could be
	votes: number?, -- to start without waiting any longer, out of...
	need: number?, -- ...how many it takes
	voted: boolean?, -- one of them's yours
	cocoons: { Slot },
	holding: { rarity: string, grip: number, settled: number }?, -- grip 0 to 100; settled: % tighter
	near: string?, -- the rarity of a cocoon close enough to pick up
	weapon: string,
	health: number, -- 0 to 100
	out: number?, -- knocked out: seconds until you're back
	cooldowns: { [string]: { left: number, of: number } }, -- by button: Hit, Shove, Boost
	boosting: boolean,
	abilities: { { name: string, left: number, of: number, on: boolean } }?, -- one to a button ("" for none)
	power: { name: string, left: number }?,
	caught: { name: string, left: number }?, -- somebody's Freeze or Glitch has you
	extra: number?, -- Extra Times you have, while one can be used
	extended: boolean?, -- one has been, this round
	old: boolean?, -- they've been in enough of these to know what to do
	teach: boolean?, -- somebody to hit, and they've never swung at anyone: say how
	results: { Win }?,
	pay: number?, -- what the round paid
	staying: string?, -- who else is playing again
	again: string?, -- the button for another round; nil once it's been pressed
	best: { Best }?, -- who was best at what, this round
	did: Did?, -- what you did in it
	toward: Toward?,
	new: { rarity: string, new: number, all: number }?, -- (of the pets in the cocoon you won, how many you haven't found)
	steal: Steal?, -- the late steal that decided a cocoon, if there was one
	told: { kind: string, who: string, n: number }?, -- who did best out of the round's surprise ("You", or a name)
	over: boolean?, -- time's up, and the results are a moment away
	storm: boolean?, -- it's a Cocoon Storm's round
	twist: string?, -- what's different about this round (Config.Twists)
	surprise: { kind: string, left: number? }?, -- what's happening in the middle of it (Config.Surprises), and how much of that is left, from 1 to 0
	round: number?,
	trying: string?, -- what's sold for Robux that they're trying, this round only
	comeback: number?, -- how much stronger they are this round, in hundredths, for having lost and lost
	rivals: number?, -- how good the computer players are: a step of Config.Skill.rungs
	place: { title: string, line: string }?, -- the arena it's in
	say: { text: string, hot: boolean }?, -- something worth knowing just now (Controllers/Tension)
	hunted: number?, -- how close somebody is to the cocoon in your hands, 0 to 1, and on which side, -1 to 1
	huntedSide: number?,
	after: number?, -- how many of them are
	named: boolean?, -- a show's name is up, where the cocoons go (Controllers/ShowAway)
	court: boolean?, -- facing Vespera: no clock and no cocoons, only you and your buttons (BossHud has the rest)
	bare: boolean?, -- ...and just now nothing at all: a film, or how it ended
	practice: boolean?, -- at home, with the raccoon (Controllers/Practice): only the count, and the two buttons there's a use for
	keep: boolean?, -- there's nowhere to put down what they're holding (the raccoon's after it: Controllers/Practice)
	dropping: number?, -- how far they've got with putting it down, from 0 to 1
	under: number?, -- how far down the screen a banner reaches, if one's up: the count goes under it
	guide: { text: string, hot: boolean, button: string?, clock: boolean? }?, -- for somebody new: what to do this very moment, and which button does it (Controllers/Coach). `clock`: it's the time to watch
	first: boolean?, -- their very first battle
	unleash: Unleash?, -- the pet that comes out as a giant, and how full their meter is
}
-- `charge`: 0 to 1. `wants`: it's been pressed, with two giants out already, and is next. `left`: seconds more it's
-- out, of `of`.
export type Unleash = { pet: string, coat: string?, charge: number, wants: boolean, left: number, of: number }

local gui: ScreenGui? = nil
local parts: { [string]: any } = {}
local touch, small = false, false
local lastCount = -1
local flash, bump, countAge, cardAge = 0, 0, 1, 1
local flashSide = 0 -- which side it came from: -1 left, 1 right
local healthShown = 1
local introAge = 0
local news: { { row: Frame, age: number } } = {}
local paid = 0 -- what the round paid, as it counts up
local screenHigh = 720
local cardFits = 1 -- how big the results are, so that the longest of them still stands on the screen
local FEED = 4.5 -- seconds a line of news stays
local CALL = 1.9 -- and the big call across the screen
local callAge = math.huge
local callHigh = false -- it's in the place of the line and the cocoons, for as long as it's up
local dropLook = false -- the grab button's dressed as the one that puts it down
local covered = false
local told: Steal? = nil -- what it says
local screenWide = 1280
-- (Roblox's chat is in the bottom right corner of a computer: five keys, and the results, stop short of it.)
local KEY = 68
local CARD = 380

-- Set by Main: a button on the screen was pressed or let go.
-- (`finger`: which one, on a touch screen.)
Hud.onButton = function(_name: string, _down: boolean, _finger: InputObject?) end

-- What an ability's button says under it.
local SHORT: { [string]: string } = { Repel = "Repel", Magnet = "Magnet", Wind = "Wind", Shield = "Shield", Grip = "Grip", Helper = "Helper", Guard = "Guard", Freeze = "Freeze", Glitch = "Glitch", Hop = "Hop", Hook = "Grapple", Trap = "Trap", Swap = "Swap", Comet = "Comet" }
-- And what the big one does.
local DOES: { [string]: string } = { Bat = "Swing", Slap = "Slap", Glove = "Punch", Moon = "Slash", Storm = "Smash", Pillow = "Fluff", Trout = "Splat", Lolly = "Whack", Anchor = "Smash", Wand = "Zap", Scepter = "Bash", Loot = "Bonk" }

-- What the button that swings this says.
function Hud.does(weapon: string): string
	return DOES[weapon] or "Bonk"
end

local function clock(seconds: number, final: boolean): string
	-- (The last ten go by in tenths: that's what a steal is measured in.)
	if final then
		return string.format("%.1f", math.max(0, seconds))
	end
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end
local function pop(t: number): number
	local x = math.clamp(t, 0, 1) - 1
	return 1 + 2.9 * x ^ 3 + 1.9 * x ^ 2
end

-- Each a drawn picture (Shared/Art), or in 3D until that has been uploaded.
export type Picture = ViewportFrame | ImageLabel
local weaponIcon
local function icon(parent: Instance, kind: string): Picture
	if Config.Weapons[kind] then
		return weaponIcon(parent, kind)
	end
	return Art.put(parent, "Icon", "icon " .. kind) or Look.model(parent, "Icon", function(world)
		Icon.build(kind, world)
	end, Vector3.new(0, 0, -6), Vector3.zero, 26)
end
function weaponIcon(parent: Instance, kind: string): Picture
	return Art.put(parent, "Icon", "weapon " .. kind) or Look.model(parent, "Icon", function(world)
		Weapon.build(kind, CFrame.Angles(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(-38)) * CFrame.new(0, -1.9, 0), world)
	end, Vector3.new(0, 0, -11), Vector3.zero, 30)
end
Hud.icon, Hud.weaponIcon = icon, weaponIcon

local function eggIcon(parent: Instance, rarity: string): Picture
	return Art.put(parent, "Egg", "cocoon " .. rarity) or Look.model(parent, "Egg", function(world)
		Cocoon.build(rarity, CFrame.new(), world)
	end, Vector3.new(0, 0.6, -16), Vector3.new(0, 0.2, 0), 24)
end
Hud.eggIcon = eggIcon
-- (Set by UI/Menus: a pet's picture.)
Hud.pet = function(_parent: Instance, _id: string, _dark: boolean?, _finish: string?): Picture?
	return nil
end

local PRESS = Palette.Orange -- the one that lets their pet out
local ASLEEP = Color3.fromRGB(96, 84, 150) -- ...while it's still filling
local petSize = 78 -- how big that is
local STRIKE = Color3.fromRGB(62, 50, 122) -- behind whatever they hit with: every weapon shows up on it

-- One cocoon and who has it.
local function chip(parent: Instance, k: number): Frame
	local f = Look.box(parent, "Cocoon" .. k, UDim2.new(), nil, Look.NIGHTEST, 0.06)
	f.LayoutOrder = k
	f.Size = UDim2.fromOffset(if small then 132 else 168, if small then 28 else 36)
	Look.round(f, -1)
	Look.edge(f, Look.WHITE, 2.5)
	local who = Look.text(f, "Who", if small then 14 else 17, true)
	who.Position = UDim2.new(0, if small then 29 else 40, 0, 0)
	who.Size = UDim2.new(1, if small then -33 else -48, 1, 0)
	who.TextXAlignment = Enum.TextXAlignment.Left
	return f
end

-- A round button (phones and tablets) or a square key (computers): a picture, what it does, and a
-- shade that drains away as it comes back.
local function button(parent: Instance, name: string, size: number, colour: Color3, key: string?): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.Size = UDim2.fromOffset(size, size)
	b.BackgroundColor3 = Palette.shade(colour, -0.38)
	b.BorderSizePixel = 0
	b.Parent = parent
	local corner = if key then 16 else -1
	Look.round(b, corner)
	Look.edge(b, Look.INK, 3)
	local face = Look.box(b, "Face", UDim2.new(1, 0, 1, -5), nil, Look.WHITE)
	Look.round(face, corner)
	Look.shade(face, Palette.shade(colour, 0.25), colour)
	local picture = Look.box(face, "Picture", UDim2.fromScale(0.86, 0.86), UDim2.fromScale(0.07, if key then 0.03 else -0.01))
	local _ = picture
	-- (A thin light rim, so it stands out against anything behind it.)
	local rim = Look.box(face, "Rim", UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3))
	Look.round(rim, if key then 13 else -1)
	Look.edge(rim, Look.WHITE, 1.5, 0.45)
	local cover = Look.box(face, "Cover", UDim2.fromScale(1, 0), UDim2.fromScale(0, 1), Look.INK, 0.4)
	cover.AnchorPoint = Vector2.new(0, 1)
	Look.round(cover, corner)
	local wait_ = Look.text(face, "Wait", math.floor(size * 0.4), true)
	wait_.Size = UDim2.fromScale(1, 1)
	Look.outline(wait_, 2.5)
	local does = Look.text(b, "Does", if small then 14 else 16, true)
	does.AnchorPoint = Vector2.new(0.5, 1)
	does.Position = UDim2.new(0.5, 0, 1, if key then 2 else 5)
	does.Size = UDim2.new(1, 24, 0, 18)
	does.TextTruncate = Enum.TextTruncate.None
	Look.outline(does, 3)
	if key then
		local cap = Look.box(b, "Key", UDim2.fromOffset(math.max(24, 11 + #key * 9), 22), UDim2.fromOffset(-7, if #key > 1 then -18 else -14), Look.WHITE)
		Look.round(cap, 7)
		Look.edge(cap, Look.INK, 2)
		local letter = Look.text(cap, "Letter", 14, true, Look.INK)
		letter.Size = UDim2.fromScale(1, 1)
		letter.Text = key
		cap.ZIndex = 10 -- (over the ring that says "this one": UI/Cue)
	end
	b.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			face.Position = UDim2.fromOffset(0, 4)
			Hud.onButton(name, true, input)
		end
	end)
	b.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			face.Position = UDim2.new()
			Hud.onButton(name, false, input)
		end
	end)
	return b
end

-- Another colour on a button.
local function paint(b: TextButton, colour: Color3)
	b.BackgroundColor3 = Palette.shade(colour, -0.38)
	local shade = (b :: any).Face:FindFirstChildOfClass("UIGradient")
	if shade then
		shade.Color = ColorSequence.new(Palette.shade(colour, 0.25), colour)
	end
end

-- Swaps a button's picture.
local function picture(b: TextButton, what: string, make: (Instance) -> ())
	local holder = (b :: any).Face.Picture :: Frame
	if holder:GetAttribute("What") ~= what then
		holder:ClearAllChildren()
		holder:SetAttribute("What", what)
		make(holder)
	end
end

local function cool(b: TextButton, c: { left: number, of: number }?)
	local face = (b :: any).Face
	local left = if c then c.left else 0
	face.Cover.Size = UDim2.fromScale(1, if c and left > 0.05 then math.clamp(left / c.of, 0, 1) else 0)
	face.Wait.Text = if left > 0.95 then tostring(math.ceil(left)) else ""
end

local function meter(parent: Instance, name: string, wide: number, high: number): (Frame, Frame, Frame)
	local back = Look.box(parent, name, UDim2.fromOffset(wide, high), nil, Look.INK, 0.1)
	Look.round(back, -1)
	Look.edge(back, Look.INK, 3)
	-- (What was just lost, for a moment, behind what's left.)
	local lost = Look.box(back, "Lost", UDim2.fromScale(1, 1), nil, Look.WHITE, 0.1)
	Look.round(lost, -1)
	local fill = Look.box(back, "Fill", UDim2.fromScale(1, 1), nil, Look.WHITE)
	Look.round(fill, -1)
	Look.shade(fill, Color3.fromRGB(255, 255, 255), Color3.fromRGB(196, 196, 214))
	return back, fill, lost
end

function Hud.mount(parent: Instance, isTouch: boolean, screen: Vector2)
	touch, dropLook = isTouch, false
	small = math.min(screen.X, screen.Y) < 500
	screenWide, screenHigh = screen.X, screen.Y - 58 / Look.scale -- (all but Roblox's own strip along the top)
	table.clear(news)
	local on, g = Look.gui(parent, "Fight", 5)
	gui = on

	-- Being hit: the sides flash.
	for k, name in { "FlashLeft", "FlashRight" } do
		local f = Look.box(g, name, UDim2.fromScale(0.22, 1), UDim2.fromScale(if k == 1 then 0 else 0.78, 0), Look.BAD, 1)
		f.ZIndex = 0
		local fade = Look.shade(f, Look.WHITE, Look.WHITE, if k == 1 then 0 else 180)
		fade.Transparency = NumberSequence.new(0, 1)
		parts[name] = f
	end

	-- The clock, the line and the cocoons, top middle.
	-- (Kept in `parts`: there's no clock where Vespera is.)
	local top = Look.box(g, "Top", UDim2.new(1, -20, 0, 190), UDim2.new(0.5, 0, 0, if small then 2 else 6))
	top.AnchorPoint = Vector2.new(0.5, 0)
	parts.top = top
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, if small then 5 else 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = top
	local face = Look.box(top, "Clock", UDim2.fromOffset(if small then 92 else 128, if small then 34 else 48), nil, Look.WHITE)
	face.LayoutOrder = 1
	Look.round(face, -1)
	Look.shade(face, Look.NIGHT, Look.NIGHTEST)
	parts.clockFace = face
	parts.clockEdge = Look.edge(face, Look.WHITE, 3)
	parts.clockFace = face
	parts.clock = Look.text(face, "Time", if small then 24 else 33, true)
	parts.clock.Size = UDim2.fromScale(1, 1)
	parts.clockScale = Instance.new("UIScale")
	parts.clockScale.Parent = face
	-- (What's different about this round stays beside the clock.)
	local high = if small then 26 else 34
	local twist = Look.box(face, "Twist", UDim2.fromOffset(if small then 118 else 158, high), UDim2.new(1, if small then 10 else 14, 0.5, 0), Look.NIGHTEST, 0.08)
	twist.AnchorPoint = Vector2.new(0, 0.5)
	twist.Visible = false
	Look.round(twist, -1)
	Look.edge(twist, Look.GOLD, 2)
	-- (While a surprise is on, it says that instead, and how long there is to go.)
	parts.twistLeft = Look.box(twist, "Left", UDim2.fromScale(0, 1), nil, Look.GOLD, 0.62)
	Look.round(parts.twistLeft, -1)
	local art = Look.box(twist, "Art", UDim2.fromOffset(high + 4, high + 4), UDim2.new(0, 0, 0.5, 0))
	art.AnchorPoint = Vector2.new(0, 0.5)
	parts.twistName = Look.text(twist, "Name", if small then 13 else 17, true, Color3.fromRGB(255, 226, 150))
	parts.twistName.Position = UDim2.fromOffset(high + 6, 0)
	parts.twistName.Size = UDim2.new(1, -high - 14, 1, 0)
	parts.twistName.TextXAlignment = Enum.TextXAlignment.Left
	parts.twist, parts.twistArt = twist, art
	-- An Extra Time, if they have one: the other side of it. (Pressed twice: they paid for it.)
	local pill = if small then 96 else 124
	local extra = Instance.new("TextButton")
	extra.Name = "Extra"
	extra.Text = ""
	extra.AutoButtonColor = false
	extra.AnchorPoint = Vector2.new(1, 0.5)
	extra.Position = UDim2.new(0, if small then -10 else -14, 0.5, 0)
	extra.Size = UDim2.fromOffset(pill, 48) -- (as tall as a thumb: the pill in it is what's seen)
	extra.BackgroundTransparency = 1
	extra.Visible = false
	extra.Parent = face
	local shell = Look.box(extra, "Pill", UDim2.new(1, 0, 0, high + 2), UDim2.fromScale(0, 0.5), Palette.shade(Palette.Purple, -0.1))
	shell.AnchorPoint = Vector2.new(0, 0.5)
	Look.round(shell, -1)
	Look.edge(shell, Look.WHITE, 2)
	local watch = Look.box(shell, "Art", UDim2.fromOffset(high, high), UDim2.new(0, 2, 0.5, 0))
	watch.AnchorPoint = Vector2.new(0, 0.5)
	icon(watch, "Time")
	parts.extraText = Look.text(shell, "Name", if small then 13 else 17, true)
	parts.extraText.Position = UDim2.fromOffset(high + 4, 0)
	parts.extraText.Size = UDim2.new(1, -high - 12, 1, 0)
	parts.extra, parts.extraAt = extra, -math.huge
	extra.Activated:Connect(Hud.extra)
	local row = Look.box(top, "Cocoons", UDim2.new(1, 0, 0, if small then 28 else 36))
	row.LayoutOrder = 3
	local across = Instance.new("UIListLayout")
	across.FillDirection = Enum.FillDirection.Horizontal
	across.HorizontalAlignment = Enum.HorizontalAlignment.Center
	across.Padding = UDim.new(0, if small then 5 else 9)
	across.SortOrder = Enum.SortOrder.LayoutOrder
	across.Parent = row
	parts.row = row
	parts.rowPad = Instance.new("UIPadding")
	parts.rowPad.Parent = row
	parts.chips = {}
	-- (What to do now: straight under the clock, and louder than who has what.)
	parts.line = Look.text(top, "Line", if small then 20 else 28, true)
	parts.line.LayoutOrder = 2
	parts.line.ZIndex = 0 -- (its glow goes behind the clock and the cocoons)
	Look.round(parts.line, -1)
	parts.lineEdge = Look.edge(parts.line, Look.INK, if small then 2 else 3)
	parts.lineGlow = Glow.box(parts.line, small, if small then 2 else 3)
	parts.lineScale = Instance.new("UIScale")
	parts.lineScale.Parent = parts.line

	-- Waiting for a round: start it now, alone with the computer players, or as a vote.
	local start, front = Look.brick(top, "Start", UDim2.fromOffset(if small then 176 else 236, if small then 52 else 68), Palette.Lime, Hud.start)
	start.LayoutOrder = 4
	start.Visible = false
	parts.startText = Look.text(front, "Does", if small then 20 else 28, true)
	parts.startText.Position = UDim2.fromOffset(0, if small then 3 else 4)
	parts.startText.Size = UDim2.new(1, 0, 0, if small then 24 else 32)
	Look.outline(parts.startText, if small then 2 else 3)
	parts.startLine = Look.text(front, "Line", if small then 13 else 17, true, Palette.Cream)
	parts.startLine.Position = UDim2.fromOffset(0, if small then 26 else 35)
	parts.startLine.Size = UDim2.new(1, 0, 0, if small then 17 else 22)
	Look.outline(parts.startLine, 2)
	parts.start = start

	-- Counting in and counting out, large.
	local big = Look.text(g, "Big", if small then 72 else 90, true)
	big.AnchorPoint = Vector2.new(0.5, 0.5)
	big.Position = UDim2.new(0.5, 0, 0, if small then 150 else 236)
	big.Size = UDim2.fromOffset(520, 140)
	big.TextTruncate = Enum.TextTruncate.None
	big.Visible = false
	Look.outline(big, if small then 4 else 6)
	-- (Roblox stops letters growing at a TextSize of 100: a scale takes them past it.)
	parts.bigScale = Instance.new("UIScale")
	parts.bigScale.Parent = big
	parts.big = big

	-- The big call, for the biggest thing that can happen: right across the screen, where the count was,
	-- above everybody's heads. (Its ends fade out, so it lies on the view rather than cutting it in two.)
	local call = Look.box(g, "Call", UDim2.new(1, 0, 0, if small then 66 else 104), UDim2.new(0.5, 0, 0, if small then 146 else 226), Look.WHITE)
	call.AnchorPoint = Vector2.new(0.5, 0.5)
	call.Visible = false
	call.ZIndex = 3
	parts.callShade = Look.shade(call, Look.NIGHT, Look.NIGHTEST, 0)
	parts.callShade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.08), NumberSequenceKeypoint.new(0.8, 0.08), NumberSequenceKeypoint.new(1, 1) })
	parts.callRules = {}
	for k = 0, 1 do
		local rule = Look.box(call, "Rule", UDim2.new(1, 0, 0, if small then 3 else 4), UDim2.fromScale(0, k), Look.WHITE)
		rule.AnchorPoint = Vector2.new(0, 0.5)
		local fade = Look.shade(rule, Look.WHITE, Look.WHITE, 0)
		fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) })
		parts.callRules[k + 1] = rule
	end
	local words = Look.box(call, "Words", UDim2.new(0, if small then 480 else 760, 1, 0), UDim2.fromScale(0.5, 0.5))
	words.AnchorPoint = Vector2.new(0.5, 0.5)
	parts.callScale = Instance.new("UIScale")
	parts.callScale.Parent = words
	parts.callEgg = Look.box(words, "Art", UDim2.fromOffset(if small then 72 else 118, if small then 72 else 118))
	parts.callEgg.AnchorPoint = Vector2.new(1, 0.5)
	parts.callTitle = Look.text(words, "Title", if small then 31 else 52, true, Palette.Yellow)
	parts.callTitle.Position = UDim2.fromOffset(0, if small then 3 else 5)
	Look.outline(parts.callTitle, if small then 3 else 4)
	parts.callLine = Look.text(words, "Line", if small then 15 else 22, true)
	parts.callLine.Position = UDim2.fromOffset(0, if small then 40 else 66)
	Look.outline(parts.callLine, if small then 2 else 2.5)
	parts.call = call

	-- As a round begins: which arena, and what's different this time, under the count.
	local intro = Look.box(g, "Intro", UDim2.fromOffset(if small then 420 else 620, if small then 96 else 146), UDim2.new(0.5, 0, 0, if small then 196 else 306))
	intro.AnchorPoint = Vector2.new(0.5, 0)
	intro.Visible = false
	parts.introScale = Instance.new("UIScale")
	parts.introScale.Parent = intro
	parts.introRound = Look.text(intro, "Round", if small then 14 else 19, true, Color3.fromRGB(255, 226, 150))
	Look.outline(parts.introRound, 2)
	parts.introPlace = Look.text(intro, "Place", if small then 27 else 44, true)
	parts.introPlace.Position = UDim2.fromOffset(0, if small then 16 else 22)
	Look.outline(parts.introPlace, if small then 3 else 4)
	local card_ = Look.box(intro, "Twist", UDim2.fromOffset(if small then 360 else 500, if small then 46 else 66), UDim2.new(0.5, 0, 0, if small then 50 else 78), Look.NIGHTEST, 0.08)
	card_.AnchorPoint = Vector2.new(0.5, 0)
	Look.round(card_, if small then 14 else 18)
	Look.edge(card_, Look.GOLD, 2.5)
	parts.introArt = Look.box(card_, "Art", UDim2.fromOffset(if small then 52 else 76, if small then 52 else 76), UDim2.new(0, 4, 0.5, -2))
	parts.introArt.AnchorPoint = Vector2.new(0, 0.5)
	local after = if small then 60 else 88
	parts.introTwist = Look.text(card_, "Name", if small then 19 else 27, true, Color3.fromRGB(255, 226, 150))
	parts.introTwist.Position = UDim2.fromOffset(after, if small then 2 else 5)
	parts.introLine = Look.text(card_, "Line", if small then 13 else 17, true)
	parts.introLine.Position = UDim2.fromOffset(after, if small then 24 else 36)
	for _, t in { parts.introTwist, parts.introLine } do
		t.Size = UDim2.new(1, -after - 12, 0, t.TextSize + 6)
		t.TextXAlignment = Enum.TextXAlignment.Left
	end
	parts.introPlain = Look.text(intro, "Line", if small then 16 else 21, true, Look.SOFT)
	parts.introPlain.Position = UDim2.fromOffset(0, if small then 49 else 76)
	Look.outline(parts.introPlain, 2)
	parts.intro, parts.introCard = intro, card_

	-- What's just happened, down the left: who knocked out whom.
	local feed = Look.box(g, "Feed", UDim2.fromOffset(if small then 214 else 330, 120), if small then UDim2.fromOffset(12, 106) else UDim2.new(0, 14, 0.44, 0))
	parts.feed = feed

	-- Health, and grip above it while you hold something: bottom middle. (On a phone or tablet, a
	-- little left of that: clear of the fourth ability's button.)
	local wide = if small then 210 else 300
	local aside = if touch then math.min(0, screenWide / 2 - (if small then 337 else 466) - wide / 2) else 0
	local you = Look.box(g, "You", UDim2.fromOffset(wide, 80), UDim2.new(0.5, aside, 1, if touch then (if small then -8 else -26) else -108))
	you.AnchorPoint = Vector2.new(0.5, 1)
	parts.you = you
	local health, healthFill, healthLost = meter(you, "Health", wide, if small then 16 else 22)
	parts.health = health
	health.AnchorPoint = Vector2.new(0, 1)
	health.Position = UDim2.fromScale(0, 1)
	parts.healthFill, parts.healthLost = healthFill, healthLost
	parts.healthText = Look.text(health, "Number", if small then 13 else 16, true)
	parts.healthText.Size = UDim2.fromScale(1, 1)
	Look.outline(parts.healthText, 2)
	local heart = Look.box(health, "Heart", UDim2.fromOffset(if small then 30 else 42, if small then 30 else 42), UDim2.new(0, if small then -12 else -18, 0.5, 0))
	heart.AnchorPoint = Vector2.new(0, 0.5)
	heart.ZIndex = 2
	icon(heart, "Heart")
	local hold = Look.box(you, "Holding", UDim2.fromOffset(wide, if small then 38 else 50))
	hold.AnchorPoint = Vector2.new(0, 1)
	hold.Position = UDim2.new(0, 0, 1, if small then -22 else -32)
	hold.Visible = false
	parts.hold = hold
	parts.holdName = Look.text(hold, "Name", if small then 15 else 19, true)
	parts.holdName.TextXAlignment = Enum.TextXAlignment.Left
	parts.holdName.Position = UDim2.fromOffset(4, 0)
	Look.outline(parts.holdName, 2.5)
	parts.gripWord = Look.text(hold, "Grip", if small then 14 else 17, true)
	parts.gripWord.TextXAlignment = Enum.TextXAlignment.Right
	parts.gripWord.Position = UDim2.fromOffset(-4, 0)
	Look.outline(parts.gripWord, 2.5)
	local grip, gripFill, gripLost = meter(hold, "Bar", wide, if small then 13 else 18)
	grip.AnchorPoint = Vector2.new(0, 1)
	grip.Position = UDim2.fromScale(0, 1)
	parts.gripFill, parts.gripLost = gripFill, gripLost
	parts.power = Look.text(you, "Power", if small then 14 else 17, true)
	parts.power.AnchorPoint = Vector2.new(0.5, 1)
	parts.power.Position = UDim2.new(0.5, 0, 0, if small then 8 else -2)
	Look.outline(parts.power, 2.5)

	-- The buttons: under a thumb on a phone or tablet, in a row of keys on a computer.
	parts.buttons = {}
	if touch then
		local jump = if small then 95 else 170
		local function at(name: string, size: number, right: number, bottom: number, colour: Color3)
			local b = button(g, name, size, colour, nil)
			b.AnchorPoint = Vector2.new(1, 1)
			b.Position = UDim2.new(1, -right, 1, -bottom)
			parts.buttons[name] = b
		end
		at("Hit", if small then 82 else 100, jump + 12, if small then 18 else 96, STRIKE)
		at("Grab", if small then 66 else 80, if small then 20 else 66, if small then 104 else 222, Palette.Lime)
		at("Boost", if small then 66 else 80, jump + (if small then 104 else 124), if small then 18 else 96, Palette.Sky)
		-- (The four abilities go round the outside of those, in an arc.)
		at("Ability1", if small then 56 else 74, jump + (if small then 16 else 22), if small then 112 else 218, Palette.Purple)
		at("Ability2", if small then 56 else 74, jump + (if small then 82 else 108), if small then 108 else 208, Palette.Purple)
		at("Ability3", if small then 56 else 74, jump + (if small then 148 else 194), if small then 92 else 182, Palette.Purple)
		at("Ability4", if small then 56 else 74, jump + (if small then 178 else 214), if small then 26 else 96, Palette.Purple)
	else
		local keys = Look.box(g, "Keys", UDim2.new(1, 0, 0, 78), UDim2.new(0.5, 0, 1, -14))
		keys.AnchorPoint = Vector2.new(0.5, 1)
		local along = Instance.new("UIListLayout")
		along.FillDirection = Enum.FillDirection.Horizontal
		along.HorizontalAlignment = Enum.HorizontalAlignment.Center
		along.VerticalAlignment = Enum.VerticalAlignment.Bottom
		along.Padding = UDim.new(0, 10)
		along.SortOrder = Enum.SortOrder.LayoutOrder
		along.Parent = keys
		parts.keys = keys
		for k, b in { { "Grab", "E", Palette.Lime }, { "Hit", "Click", STRIKE }, { "Boost", "Q", Palette.Sky }, { "Ability1", "1", Palette.Purple }, { "Ability2", "2", Palette.Purple }, { "Ability3", "3", Palette.Purple }, { "Ability4", "4", Palette.Purple } } :: { { any } } do
			local made = button(keys, b[1], KEY, b[3], b[2])
			made.LayoutOrder = k
			parts.buttons[b[1]] = made
		end
	end
	-- (And the biggest of all: their own pet. Over Grab, where the thumb goes next; or at the end of the keys.)
	do
		petSize = if small then 78 else 92
		local b: any = button(g, "Unleash", petSize, PRESS, if touch then nil else "R")
		b.AnchorPoint = if touch then Vector2.new(1, 1) else Vector2.new(0, 1)
		b.Position = if small then UDim2.new(1, -16, 1, -182) elseif touch then UDim2.new(1, -60, 1, -318) else UDim2.new(0.5, 0, 1, -14)
		b.ZIndex = 2
		Look.shade(b.Face, Look.WHITE, Look.WHITE)
		b.Does.ZIndex = 10 -- (over the ring)
		parts.buttons.Unleash = b
		parts.unleashShine = Look.beams(g, "Shine", petSize * 2.3, UDim2.new(), Palette.Yellow, 7)
		parts.unleashShine.Visible = false
		parts.unleashLooks = ""
	end
	picture(parts.buttons.Boost, "Boost", function(h)
		icon(h, "Boost")
	end)
	parts.buttons.Boost.Does.Text = "Boost"

	-- Knocked out.
	local out = Look.box(g, "Out", UDim2.new(1, 0, 1, 70), UDim2.fromOffset(0, -70), Look.DEEP, 0.45) -- (behind the top bar too)
	out.Visible = false
	out.ZIndex = 4
	local face_ = Look.box(out, "Face", UDim2.fromOffset(if small then 90 else 130, if small then 90 else 130), UDim2.fromScale(0.5, 0.4))
	face_.AnchorPoint = Vector2.new(0.5, 0.5)
	icon(face_, "Skull")
	local said = Look.text(out, "Said", if small then 28 else 40, true)
	said.AnchorPoint = Vector2.new(0.5, 0)
	said.Position = UDim2.new(0.5, 0, 0.4, if small then 50 else 74)
	said.Text = "Knocked out!"
	Look.outline(said, 4)
	parts.outSoon = Look.text(out, "Soon", if small then 18 else 24, true, Palette.Yellow)
	parts.outSoon.AnchorPoint = Vector2.new(0.5, 0)
	parts.outSoon.Position = UDim2.new(0.5, 0, 0.4, if small then 86 else 122)
	Look.outline(parts.outSoon, 3)
	parts.out = out
	-- Caught in ice, or glitched: what, and for how long.
	parts.caught = Look.text(g, "Caught", if small then 26 else 40, true)
	parts.caught.AnchorPoint = Vector2.new(0.5, 0.5)
	parts.caught.Position = UDim2.fromScale(0.5, if small then 0.6 else 0.64)
	parts.caught.Size = UDim2.fromOffset(400, if small then 34 else 50)
	parts.caught.Visible = false
	Look.outline(parts.caught, 3)

	-- The results, in the middle.
	local card = Look.box(g, "Results", UDim2.fromOffset(if small then 600 else CARD, 100), UDim2.new(0.5, 0, 0.5, if small then 6 else 36), Look.WHITE) -- (low enough for the prize on top of it to clear the clock)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Visible = false
	card.ZIndex = 3
	Look.round(card, 24)
	Look.shade(card, Look.NIGHT, Look.NIGHTEST)
	parts.cardEdge = Look.edge(card, Look.INK, 5)
	parts.cardScale = Instance.new("UIScale")
	parts.cardScale.Parent = card
	parts.card = card
	-- (A phone is short and wide: the prize goes on the left there, and the list on the right.)
	local half = if small then UDim.new(0, 280) else UDim.new(1, 0)
	-- (What they won stands on a stage of its own colour, with light turning behind it.)
	local stage = Look.box(card, "Stage", UDim2.fromOffset(if small then 268 else CARD - 24, if small then 156 else 168), UDim2.fromOffset(12, 12), Look.WHITE)
	stage.ClipsDescendants = true
	Look.round(stage, 16)
	parts.stage = stage
	parts.beams = Look.beams(stage, "Beams", if small then 330 else 620, if small then UDim2.fromOffset(128, 30) else UDim2.new(0.5, 0, 0, 20), Look.WHITE, 7)
	parts.title = Look.text(card, "Title", if small then 22 else 34, true)
	Look.outline(parts.title, if small then 2.5 else 3.5)
	parts.title.Position = UDim2.fromOffset(0, if small then 72 else 112)
	parts.title.Size = UDim2.new(half, UDim.new(0, if small then 28 else 40))
	parts.sub = Look.text(card, "Sub", if small then 14 else 17, false, Look.WHITE)
	parts.sub.Position = UDim2.fromOffset(0, if small then 99 else 150)
	parts.sub.Size = UDim2.new(half, UDim.new(0, if small then 18 else 22))
	parts.prize = Look.box(card, "Prize", UDim2.fromOffset(if small then 124 else 190, if small then 124 else 190))
	parts.prize.AnchorPoint = Vector2.new(0.5, 0.5)
	parts.prize.Position = if small then UDim2.fromOffset(140, 22) else UDim2.new(0.5, 0, 0, 24)
	parts.rows = {}
	parts.pay = Look.text(card, "Pay", if small then 19 else 25, true, Look.bright(Palette.Lime))
	Look.outline(parts.pay, 2.5)
	parts.did = Look.text(card, "Did", if small then 13 else 16, false, Look.WHITE)
	local bh, bw = if small then 48 else 54, if small then 276 else (CARD - 42) / 2
	parts.againButton, parts.againText = Look.button(card, "Again", UDim2.fromOffset(bw, bh), Palette.Lime, "Play again", if small then 17 else 20, function()
		Hud.onButton("Again", true)
	end)
	parts.homeButton, parts.homeText = Look.button(card, "Home", UDim2.fromOffset(bw, bh), Palette.Blue, "Go home", if small then 17 else 20, function()
		Hud.onButton("Home", true)
	end)
	parts.againButton.Position = UDim2.new(0, 16, 1, -bh - 12)
	if not touch then
		local cap = Look.box(parts.againButton, "Key", UDim2.fromOffset(24, 22), UDim2.fromOffset(-7, -10), Look.WHITE)
		Look.round(cap, 7)
		Look.edge(cap, Look.INK, 2)
		cap.ZIndex = 10
		local letter = Look.text(cap, "Letter", 14, true, Look.INK)
		letter.Size = UDim2.fromScale(1, 1)
		letter.Text = "E"
	end
	parts.homeButton.Position = UDim2.new(1, -16 - bw, 1, -bh - 12)

	-- Going home early: top left, and it asks twice.
	local sure = 0
	local leave, does = nil :: any, nil :: any
	leave, does = Look.button(g, "Leave", UDim2.fromOffset(if small then 84 else 112, 48), Palette.SlateLight, "Leave", if small then 15 else 19, function()
		if os.clock() - sure < 3 then
			sure = 0
			Hud.onButton("Home", true)
		else
			sure = os.clock()
		end
	end)
	leave.Position = UDim2.fromOffset(10, 6)
	parts.leave, parts.leaveText = leave, does
	parts.leaveSure = function(): boolean
		return os.clock() - sure < 3
	end
	healthShown, lastCount = 1, -1
	callAge, told = math.huge, nil
end

-- Two lines right across the screen, and the cocoon they're about. `low`: near the bottom, under whoever
-- everybody's looking at.
local function band(title: string, colour: Color3, line: string, rarity: string, low: boolean)
	told, callAge, callHigh = nil, 0, false
	parts.callTitle.TextSize = if small then 31 else 52
	parts.call.Position = if low then UDim2.new(0.5, 0, 1, if small then -62 else -118) else UDim2.new(0.5, 0, 0, if small then 146 else 226)
	parts.callTitle.Text, parts.callTitle.TextColor3 = title, colour
	parts.callLine.Text, parts.callLine.TextColor3 = line, Look.WHITE
	for _, rule in parts.callRules do
		rule.BackgroundColor3 = Look.rarity(rarity)
	end
	parts.callEgg:ClearAllChildren()
	eggIcon(parts.callEgg, rarity)
	-- (The cocoon stands just left of the words, however long they are.)
	local wide = math.max(Look.wide(title, parts.callTitle.TextSize, true), Look.wide(line, parts.callLine.TextSize, true))
	parts.callEgg.Position = UDim2.new(0.5, -wide / 2 - (if small then 4 else 8), 0.5, 0)
end

-- "STOLEN AT 0.4!" Two at once: the one you were in, or else the finer cocoon.
local function at(s: Steal): string
	return string.format("%.1f", s.left)
end
function Hud.call(s: Steal)
	if not parts.call then
		return
	end
	local old = told
	if old and callAge < 0.3 then
		local a, b = if s.who == "You" or s.whom == "You" then 99 else Config.Rarities[s.rarity].order, if old.who == "You" or old.whom == "You" then 99 else Config.Rarities[old.rarity].order
		if b > a then
			return
		end
	end
	band("STOLEN AT " .. at(s) .. "!", if s.whom == "You" then Color3.fromRGB(255, 120, 104) else Palette.Yellow, s.who .. " took it from " .. (if s.whom == "You" then "you!" else s.whom .. "!"), s.rarity, false)
	told = s
end
-- Time's up: the same band, for whoever kept the finest one. (A steal just then is the better story.)
function Hud.kept(who: string, rarity: string)
	if not parts.call or callAge < CALL then
		return
	end
	local mine = who == "You"
	band(if mine then "YOU KEPT IT!" else "TIME'S UP!", if mine then Palette.Yellow else Look.WHITE, if mine then "The " .. rarity .. " cocoon is yours!" else who .. " kept the " .. rarity .. " cocoon!", rarity, true)
end
-- Somebody's let their pet out: who, what, and what to do about it. (Up under the clock, and by itself: what they've
-- to look at is standing in the middle of the screen.)
function Hud.giant(title: string, line: string, pet: string, coat: string?, colour: Color3)
	if not parts.call then
		return
	end
	band(title, colour, line, "Common", false)
	callHigh = true
	parts.callLine.TextColor3 = if string.sub(line, 1, 4) == "RUN!" then Color3.fromRGB(255, 120, 104) else Look.WHITE
	parts.call.Position = UDim2.new(0.5, 0, 0, if small then 82 else 128)
	for _, rule in parts.callRules do
		rule.BackgroundColor3 = colour
	end
	-- (The longest names there are, right across a phone.)
	local most = math.min(screenWide - (if small then 190 else 260), Look.wide(title, if small then 31 else 52, true))
	parts.callTitle.TextSize = math.floor((if small then 31 else 52) * most / Look.wide(title, if small then 31 else 52, true))
	parts.callEgg.Position = UDim2.new(0.5, -math.max(most, Look.wide(line, if small then 15 else 22, true)) / 2 - (if small then 4 else 8), 0.5, 0)
	parts.callEgg:ClearAllChildren()
	Hud.pet(parts.callEgg, pet, false, coat)
end
-- How much longer there's one to read.
function Hud.calling(): number
	return math.max(0, CALL - callAge)
end

-- A line of news: `who` did it to `whom` (either of them "You").
-- "Start now" (or E, while it's there). Says whether it was.
function Hud.start(): boolean
	if not parts.start or not parts.start.Visible then
		return false
	elseif not parts.start:GetAttribute("Done") then
		parts.start:SetAttribute("Done", true) -- (until the server says so)
		Hud.onButton("Start", true)
	end
	return true
end

-- The Extra Time button (or T): asks first, then does it.
function Hud.extra()
	if not parts.extra or not parts.extra.Visible then
		return
	end
	if os.clock() - parts.extraAt < 3 then
		parts.extraAt = -math.huge
		Hud.onButton("Extra", true)
	else
		parts.extraAt = os.clock()
		Look.sound("press")
	end
end

function Hud.news(who: string, whom: string, mine: boolean)
	local feed = parts.feed
	if not feed then
		return
	end
	local high = if small then 20 else 27
	while #news >= (if small then 2 else 4) do
		news[1].row:Destroy()
		table.remove(news, 1)
	end
	local row = Look.box(feed, "News", UDim2.new(1, 0, 0, high), nil, Look.INK, if mine then 0.25 else 0.5)
	Look.round(row, if small then 7 else 9)
	if mine then
		Look.edge(row, Look.GOLD, 1.5)
	end
	local size = if small then 13 else 16
	local a = Look.text(row, "Who", size, true, if who == "You" then Palette.Yellow else Look.WHITE)
	a.Size, a.Position, a.TextXAlignment = UDim2.new(0.5, -high * 0.6 - 6, 1, 0), UDim2.fromOffset(6, 0), Enum.TextXAlignment.Right
	a.Text = who
	local face = Look.box(row, "Face", UDim2.fromOffset(high + 2, high + 2), UDim2.fromScale(0.5, 0.5))
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	icon(face, "Skull")
	local b = Look.text(row, "Whom", size, true, if whom == "You" then Palette.Yellow else Look.SOFT)
	b.Size, b.Position, b.TextXAlignment = UDim2.new(0.5, -high * 0.6 - 6, 1, 0), UDim2.new(0.5, high * 0.6, 0, 0), Enum.TextXAlignment.Left
	b.Text = whom
	table.insert(news, { row = row, age = 0 })
end

-- What you did, in a few words.
local function deeds(d: Did): string
	local bits = { d.hits .. (if d.hits == 1 then " hit" else " hits"), d.steals .. (if d.steals == 1 then " steal" else " steals") }
	if d.longest > 0 then
		table.insert(bits, "Longest hold " .. d.longest .. " s")
	end
	return table.concat(bits, "   ·   ")
end
-- Nothing won: what they were good at in it, and what would have made the difference. Only what's true.
local function lesson(d: Did?): string
	if not d or d.hits + d.steals + d.longest + d.outs == 0 then
		return "Grab one, and hold on until zero."
	elseif d.longest >= 10 then
		return "You held one for " .. d.longest .. " s. Hold it at zero, and it's yours!"
	elseif d.steals > 0 then
		return (if d.steals == 1 then "You stole one!" else "You stole " .. d.steals .. "!") .. " Now hold one until zero."
	elseif d.outs > 0 then
		return (if d.outs == 1 then "You knocked one out!" else "You knocked out " .. d.outs .. "!") .. " Grab what they drop."
	end
	return "Hit whoever's holding one. They drop it!"
end
local STAYING = Color3.fromRGB(150, 240, 160)
local BEST: { [string]: string } = { held = "Longest hold", hits = "Most hits", outs = "Most KOs" }

local function drawResults(wins: { Win }?, best: { Best }?, d: Did?, steal: Steal?, told_: { kind: string, who: string, n: number }?, toward: Toward?, new: { rarity: string, new: number, all: number }?)
	local card: Frame = parts.card
	card.Visible = wins ~= nil
	cardAge = 0
	for _, r in parts.rows do
		r:Destroy()
	end
	table.clear(parts.rows)
	parts.prize:ClearAllChildren()
	parts.sub.TextColor3 = Look.WHITE
	paid = 0
	if not wins then
		return
	end
	local mine: string? = nil
	local got = 0
	for _, w in wins do
		if w.mine then
			mine = w.rarity
		end
		if w.name then
			got += 1
		end
	end
	if mine then
		eggIcon(parts.prize, mine)
		parts.prize.Size = UDim2.fromOffset(if small then 124 else 190, if small then 124 else 190)
		parts.title.Text = if Config.Rarities[mine].season or Config.Rarities[mine].event then mine .. " cocoon!" elseif Config.Rarities[mine].show >= 2 then Short.one(string.upper(mine), true) .. " COCOON!" else "You won a cocoon!"
		parts.title.TextColor3 = Look.WHITE
		parts.sub.Text = Pets.tier(mine) .. ". " .. (if new and new.rarity == mine and new.new > 0 then new.new .. " of " .. new.all .. " pets new to you!" else "There's a pet inside.")
		if steal and steal.who == "You" then
			parts.title.Text = "STOLEN AT " .. at(steal) .. "!"
			parts.sub.Text = "Straight out of " .. steal.whom .. (if string.sub(steal.whom, -1) == "s" then "' hands." else "'s hands.")
		end
		parts.cardEdge.Color = Look.rarity(mine)
	else
		icon(parts.prize, "Grab")
		parts.prize.Size = UDim2.fromOffset(if small then 92 else 144, if small then 92 else 144)
		-- (Not "so close" to somebody who never had one.)
		local held = d ~= nil and d.longest > 0
		parts.title.Text = if held then "So close!" else "Next time!"
		parts.title.TextColor3 = Look.WHITE
		parts.sub.Text = lesson(d)
		if steal and steal.whom == "You" then
			parts.title.Text = "Robbed at " .. at(steal) .. "!"
			parts.sub.Text = "Next round, get it back."
		end
		parts.cardEdge.Color = Look.VIOLET
	end
	local tone = if mine then Look.rarity(mine) else Look.VIOLET
	Look.deep(parts.stage, tone)
	parts.beams.Visible = mine ~= nil
	for _, b in parts.beams:GetChildren() do
		(b :: Frame).BackgroundColor3 = Look.bright(tone)
	end
	-- (Capitals are wide: a long one's made smaller to fit.)
	parts.title.TextSize = math.min(if small then 22 else 34, math.floor(((if small then 280 else CARD) - 28) / (#parts.title.Text * (if mine and Config.Rarities[mine].show >= 2 then 0.68 else 0.56))))
	-- (The way on is the loud one: home with what they've won, or straight back in.)
	Look.paint(parts.homeButton, if mine then Palette.Lime else Palette.Blue)
	Look.paint(parts.againButton, if mine then Palette.Blue else Palette.Lime)
	parts.homeText.Text = if mine then "Open it at home" else "Go home"
	parts.homeText.TextSize = if small then 17 else 20
	local high = if small then 26 elseif #wins > 5 then 27 else 32
	local from = if small then 14 else 186
	for k, w in wins do
		local f = Look.box(card, "Win" .. k, UDim2.new(1, if small then -308 else -40, 0, high - 4), UDim2.new(0, if small then 292 else 20, 0, from + (k - 1) * high), if w.mine then Look.rarity(w.rarity) else Look.WHITE, if w.mine then 0.5 else 0.92)
		Look.round(f, 10)
		local egg = Look.box(f, "EggBox", UDim2.fromOffset(high + 4, high + 4), UDim2.new(0, 4, 0.5, 0))
		egg.AnchorPoint = Vector2.new(0, 0.5)
		eggIcon(egg, w.rarity)
		local rarity = Look.text(f, "Rarity", if small then 14 else 17, true, if w.mine then Look.WHITE else Look.bright(Look.rarity(w.rarity)))
		rarity.Position = UDim2.fromOffset(high + 14, 0)
		rarity.Size = UDim2.new(0.5, 0, 1, 0)
		rarity.TextXAlignment = Enum.TextXAlignment.Left
		rarity.Text = w.rarity
		local who = Look.text(f, "Who", if small then 14 else 17, true, if w.mine then Look.WHITE else Look.LILAC)
		who.Position = UDim2.fromScale(0.45, 0)
		who.Size = UDim2.new(0.55, -14, 1, 0)
		who.TextXAlignment = Enum.TextXAlignment.Right
		who.Text = if w.mine then "You" else (w.name or "Nobody")
		table.insert(parts.rows, f)
	end
	-- Who was best at what: one small plaque each.
	local most = if best then #best else 0
	local listed = from + #wins * high
	-- (One line for what everybody will be talking about: a steal at the end, unless it's in your title
	-- already, or else who did best out of the surprise. On a phone a long list of cocoons leaves no room.)
	local line: string? = nil
	if steal and steal.who ~= "You" and steal.whom ~= "You" then
		line = steal.who .. " robbed " .. steal.whom .. " at " .. at(steal) .. "!"
	elseif told_ and told_.kind == "Crown" then
		line = told_.who .. " won the crown! +$" .. told_.n
	elseif told_ then
		line = told_.who .. " hit the golden moth most: " .. told_.n .. "!"
	end
	if line and not (small and #wins > 5) then
		-- (Two long names are smaller, and on two rows if that would be too small to read.)
		local size, room = if small then 13 else 16, (if small then 292 else CARD - 40) - 16
		local rows = if room / (#line * 0.56) < 11 then 2 else 1
		local tall = (if small then 22 else 28) + (rows - 1) * (if small then 14 else 18)
		local f = Look.box(card, "Steal", UDim2.new(1, if small then -308 else -40, 0, tall), UDim2.fromOffset(if small then 292 else 20, listed + 1), Look.GOLD)
		Look.round(f, 10)
		local said = Look.text(f, "Said", if rows > 1 then size - 1 else math.min(size, math.floor(room / (#line * 0.56))), true, Look.INK)
		said.TextWrapped = rows > 1
		said.Position, said.Size = UDim2.fromOffset(8, 0), UDim2.new(1, -16, 1, 0)
		said.Text = line
		table.insert(parts.rows, f)
		listed += tall + 4
	end
	if best and most > 0 then
		local tall = if small then 34 else 46
		local x0, across = if small then 292 else 20, if small then 292 else CARD - 40
		local wide = (across - (most - 1) * 6) / most
		for k, b in best do
			local f = Look.box(card, "Best" .. k, UDim2.fromOffset(wide, tall), UDim2.fromOffset(x0 + (k - 1) * (wide + 6), listed + 3), if b.mine then Look.GOLD else Look.WHITE, if b.mine then 0 else 0.92)
			Look.round(f, 10)
			local what = Look.text(f, "What", if small then 13 else 14, false, if b.mine then Look.INK else Look.LILAC)
			what.Position = UDim2.fromOffset(0, if small then 1 else 4)
			what.Text = BEST[b.kind] or b.kind
			local who = Look.text(f, "Who", if small then 13 else 16, true, if b.mine then Look.INK else Look.WHITE)
			who.Position, who.Size = UDim2.fromOffset(5, if small then 15 else 20), UDim2.new(1, -10, 0, if small then 18 else 22)
			who.Text = (if b.mine then "You" else b.name) .. "  " .. b.n .. (if b.kind == "held" then " s" else "")
			table.insert(parts.rows, f)
		end
		listed += tall + 8
	end
	local y = if small then math.max(166, listed) else listed + 24
	parts.pay.Position = UDim2.fromOffset(0, if small then 116 else y - 22)
	parts.did.Position = UDim2.fromOffset(0, if small then 142 else y + 7)
	parts.did.Size = UDim2.new(if small then UDim.new(0, 280) else UDim.new(1, 0), UDim.new(0, if small then 18 else 22))
	parts.pay.Size = UDim2.new(if small then UDim.new(0, 280) else UDim.new(1, 0), UDim.new(0, if small then 26 else 32))
	-- How near today's next goal is: on a phone under what you did, on a computer over the buttons.
	local more = 0
	if toward then
		local wide, tall = if small then 260 else CARD - 40, if small then 44 else 54
		more = if small then math.max(0, 166 + tall - y) else tall + 10
		local f = Look.box(card, "Toward", UDim2.fromOffset(wide, tall), UDim2.fromOffset(if small then 14 else 20, if small then 164 else y + 38), Look.WHITE, 0.9)
		Look.round(f, 12)
		local art = Look.box(f, "IconBox", UDim2.fromOffset(tall - 8, tall - 8), UDim2.fromOffset(4, 4))
		icon(art, toward.icon)
		-- (What it is, right across; how far along it is under that, with what it pays.)
		local left, foot = tall + 2, if small then 21 else 28
		local what = Look.text(f, "Line", math.min(if small then 14 else 17, math.floor((wide - left - 8) / (#toward.line * 0.54))), true)
		what.Position, what.Size = UDim2.fromOffset(left, if small then 4 else 6), UDim2.new(1, -left - 8, 0, if small then 18 else 22)
		what.TextXAlignment = Enum.TextXAlignment.Left
		what.Text = toward.line
		local done = toward.did >= toward.most
		local pay = Look.text(f, "Pay", if small then 14 else 17, true, Look.bright(Palette.Lime))
		pay.Position, pay.Size = UDim2.new(1, if small then -66 else -82, 0, foot), UDim2.fromOffset(if small then 58 else 74, if small then 19 else 22)
		pay.TextXAlignment = Enum.TextXAlignment.Right
		pay.Text = if done then "Done!" elseif toward.pay == "" then "" else "+" .. toward.pay
		local n = Look.text(f, "Count", if small then 13 else 16, true, Look.LILAC)
		n.Position, n.Size = UDim2.new(1, if small then -112 else -140, 0, foot), UDim2.fromOffset(if small then 44 else 54, if small then 19 else 22)
		n.Text = toward.did .. "/" .. toward.most
		local back = Look.box(f, "Bar", UDim2.new(1, -left - (if small then 114 else 142), 0, if small then 10 else 13), UDim2.fromOffset(left, foot + 5), Look.INK, 0.4)
		Look.round(back, -1)
		local fill = Look.box(back, "Fill", UDim2.fromScale(math.clamp(toward.did / toward.most, 0, 1), 1), nil, if done then Palette.Lime else Palette.Sky)
		Look.round(fill, -1)
		fill.Visible = toward.did > 0
		table.insert(parts.rows, f)
	end
	local tall = y + more + (if small then 70 else 110)
	card.Size = UDim2.fromOffset(if small then 600 else CARD, tall)
	-- (Room over it for the prize, which stands on its top edge.)
	local over = if small then 20 else 62
	cardFits = math.min(1, (screenHigh - over - 8) / tall)
	local low = if small then 6 elseif tall > 515 then (over - 8) / 2 else 36
	card.Position = UDim2.new(0.5, 0, 0.5, low)
end

-- The one line that says what to do; and whether it's this very moment.
function Hud.lineFor(v: View): (string, boolean)
	if v.phase == "Break" then
		local ready, here = v.ready or 0, v.here or 0
		if (v.votes or 0) >= (v.need or 1) then
			return "Here we go!", false
		elseif ready >= here then
			return if here > 1 then "Everyone's here! Get ready!" else "Get ready!", false
		end
		return ready .. " of " .. here .. " players ready. More players, faster start!", false
	elseif not v.playing then
		return if v.phase == "Results" then "" else "You're in the next round", false
	elseif v.phase == "Fight" and v.left <= Config.Round.finalTime and not v.out and not v.court and not v.practice and not (v.guide and v.guide.button) and not (v.holding and v.holding.grip <= 45) then
		-- (The last ten seconds: there's only one thing to know, and it's which side of it you're on.)
		if v.say and v.say.hot then
			return v.say.text, true
		elseif v.holding then
			local n = v.after or 0
			return if n > 1 then n .. " of them after you! HOLD ON!" elseif n == 1 then "Somebody's after you! HOLD ON!" else "HOLD ON!", true
		end
		for _, o in v.cocoons do
			if o.state ~= "held" then
				return "There's a loose one! GRAB IT!", true
			end
		end
		return "Last chance! Hit whoever's got one!", true
	elseif v.guide and not v.out then
		-- (News that won't wait goes over a hint that isn't about a button: "The ring's closing!", "Mia wants your cocoon!")
		if v.say and v.say.hot and v.guide.button == nil then
			return v.say.text, true
		end
		return v.guide.text, v.guide.hot
	elseif v.phase == "Look" then
		return if v.old then "" else "Pick a cocoon to go for!", false
	elseif v.phase == "Fight" and not v.out then
		if v.holding then
			if v.holding.grip <= 45 then
				return if touch then "Slipping! Tap to shove them off!" else "Slipping! Click to shove them off!", true
			end
			if v.say then
				return v.say.text, v.say.hot
			end
			return if v.old then "" else "Hold it till the clock hits 0!", not v.old
		elseif v.near and not v.old then
			return if touch then "Tap Grab!" else "Press E to grab it!", true
		end
		if v.teach then
			return if touch then "Tap the big button to swing!" else "Click to swing!", true
		end
		if v.say then
			return v.say.text, v.say.hot
		elseif v.old then
			return "", false
		end
		for _, o in v.cocoons do
			if o.state ~= "held" then
				return "Grab a cocoon!", false
			end
		end
		return "Hit a holder to shake it loose!", false
	end
	return "", false
end

-- A line in two, broken where the longer half is shortest; and how wide that is.
local function halves(line: string, size: number): (string, number)
	local best, wide = line, Look.wide(line, size, true)
	for at in string.gmatch(line, "() ") do
		local cut = at :: any
		local a, b = string.sub(line, 1, cut - 1), string.sub(line, cut + 1)
		local more = math.max(Look.wide(a, size, true), Look.wide(b, size, true))
		if more < wide then
			best, wide = a .. "\n" .. b, more
		end
	end
	return best, wide
end

-- That line, on the screen. `now`: it's this very moment; `tip`: it's for somebody who's still finding out how
-- it's played, and then nothing's plainer: dark letters on solid yellow, in the glowing box. Whoever knows gets
-- light on dark, and the glow only for what won't wait.
local function sayLine(line: string, now: boolean, tip: boolean, practice: boolean, dt: number)
	local t = parts.line :: TextLabel
	t.Visible = line ~= ""
	if line ~= "" and (parts.lineSays ~= line or parts.lineTip ~= tip or parts.linePractice ~= practice) then
		parts.lineSays, parts.lineTip, parts.linePractice = line, tip, practice
		-- (Right across a phone it would run into Leave: smaller, then, and over two lines before it's too small to read.)
		local size = if small then (if tip then 24 else 22) else (if tip then 35 else 31)
		local ends, tall, rows = if small then 32 else 50, if small then 10 else 9, 1
		local most = screenWide - 2 * (if small and not practice then 100 + Glow.reach(true) else 30) - ends
		local says, wide = line, Look.wide(line, size, true)
		if wide > most and size * most / wide < 16 then
			size, rows = 17, 2
			says, wide = halves(line, size)
		end
		if wide > most then
			size, wide = math.floor(size * most / wide), most
		end
		t.TextSize = size
		t.Size = UDim2.fromOffset(math.ceil(wide) + ends, size * rows + tall)
		t.Text = says
	end
	t.BackgroundColor3, t.BackgroundTransparency = if tip then Glow.YELLOW else Look.NIGHTEST, if tip then 0 else 0.08
	t.TextColor3 = if tip then Look.INK elseif now then Glow.YELLOW else Look.WHITE
	parts.lineEdge.Color = if now and not tip then Glow.YELLOW else Look.INK
	parts.lineScale.Scale = Glow.step(parts.lineGlow, dt, line, if now then 1 elseif tip then 0.85 else 0)
end

-- The pet waiting to be let out. It wakes as the meter fills: the shade on it sinks, and once it's full the button's
-- half as big again and beating, with light turning behind it.
local full, grew = false, 0
local function unleashed(b: any, u: Unleash?, dt: number)
	b.Visible = u ~= nil
	local was = full
	full = u ~= nil and u.charge >= 1 and u.left <= 0
	grew = if full and not was then 0 else grew + dt
	if not u then
		parts.unleashShine.Visible = false
		return
	end
	local looks = u.pet .. ":" .. (u.coat or "")
	if parts.unleashLooks ~= looks then
		parts.unleashLooks = looks
		b:SetAttribute("Level", nil)
		local holder = b.Face.Picture :: Frame
		holder.Size, holder.Position = UDim2.fromScale(1.1, 1.1), UDim2.fromScale(-0.05, -0.2)
		holder:ClearAllChildren()
		Hud.pet(holder, u.pet, false, u.coat)
	end
	local lit = full or u.left > 0
	local level = math.floor(math.clamp(if u.left > 0 then u.left / u.of elseif full then 1 else u.charge, 0, 1) * 100)
	if b:GetAttribute("Level") ~= level or b:GetAttribute("Lit") ~= lit then
		b:SetAttribute("Level", level)
		b:SetAttribute("Lit", lit)
		b.BackgroundColor3 = Palette.shade(if lit then PRESS else ASLEEP, -0.38)
		b.UIStroke.Color = if lit then Look.WHITE else Look.INK
		-- (Filling from the bottom, like a glass.)
		local top, low, line = Palette.shade(ASLEEP, -0.25), PRESS, math.clamp(1 - level / 100, 0.002, 0.996)
		b.Face:FindFirstChildOfClass("UIGradient").Color = if level >= 100
			then ColorSequence.new(Palette.shade(PRESS, 0.3), PRESS)
			else ColorSequence.new({ ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(line, top), ColorSequenceKeypoint.new(line + 0.002, Palette.Yellow), ColorSequenceKeypoint.new(1, low) })
		local face = b.Face.Picture:FindFirstChild("Pet")
		if face then
			face.ImageColor3 = if lit then Look.WHITE else Color3.fromRGB(168, 160, 196)
		end
	end
	local face = b.Face
	face.Wait.Text = if u.left > 0 then tostring(math.ceil(u.left)) else ""
	b.Does.Text = if u.wants then "You're next!" elseif full then "UNLEASH!" else "Unleash"
	b.Does.TextSize = (if small then 14 else 16) + (if full and not u.wants then (if small then 3 else 5) else 0)
	b.Does.TextColor3 = if full then Palette.Yellow else Look.WHITE
	local size = petSize * (if full then (1.18 + 0.05 * math.sin(bump * 8)) * math.max(0.6, pop(math.min(1, 0.5 + grew / 0.4))) else 1)
	b.Size = UDim2.fromOffset(size, size)
	if not touch then
		-- (At the end of the keys, however many there are.)
		local keys = 3
		for k = 1, Config.Slots do
			keys += if parts.buttons["Ability" .. k].Visible then 1 else 0
		end
		b.Position = UDim2.new(0.5, (keys * (KEY + 10) - 10) / 2 + 14, 1, -14)
	end
	local shine = parts.unleashShine
	shine.Visible = full
	if full then
		local half = size / 2
		shine.Position = b.Position + UDim2.fromOffset(if touch then -half else half, -half)
		shine.Rotation = bump * 40
	end
end

function Hud.update(v: View, step: number?)
	if not gui then
		return
	end
	local dt = step or 1 / 60
	local court = v.court == true
	local fighting = v.phase == "Fight"
	local practice = v.practice == true
	parts.top.Visible = not court
	-- (At home the stars have the top of the screen.)
	parts.top.Position = UDim2.new(0.5, 0, 0, if practice then (if small then 50 else 72) elseif small then 2 else 6)
	local final = fighting and not court and v.left <= Config.Round.finalTime
	parts.clock.Text = clock(v.left, final)
	-- (And it beats, harder as they run out.)
	local beat = if final and v.left > 0 then math.max(0, 1 - (math.ceil(v.left) - v.left) * 3) else 0
	parts.clockScale.Scale = 1 + beat * beat * (0.08 + 0.12 * (1 - v.left / Config.Round.finalTime))
	parts.clockFace.Visible = not practice and not (v.phase == "Results" and v.results and (small or parts.card.Size.Y.Offset > 515)) -- (the prize stands there)
	parts.clock.TextColor3 = if final then Palette.Yellow else Look.WHITE
	parts.clockEdge.Color = if final then Look.BAD else Look.WHITE
	local line, now = Hud.lineFor(v)
	sayLine(if v.over or (callHigh and callAge < CALL) then "" else line, now, not v.old and v.playing and (v.phase == "Look" or fighting), practice, dt)
	-- (Not once it's about to begin anyway.)
	local votes, need = v.votes or 0, v.need or 1
	local start = v.phase == "Break" and not court and votes < need and v.left > 4
	if start ~= parts.start.Visible then
		parts.start.Visible = start
		parts.start:SetAttribute("Done", nil)
	end
	if start then
		local mine = v.voted == true or parts.start:GetAttribute("Done") == true
		if parts.start:GetAttribute("Mine") ~= mine then
			parts.start:SetAttribute("Mine", mine)
			Look.paint(parts.start, if mine then Palette.SlateLight else Palette.Lime)
		end
		local alone = need == 1
		parts.startText.Text = if mine then "VOTED!" elseif alone then "START NOW" else "VOTE TO START"
		parts.startLine.Text = if alone then (if touch then "Tap to fight bots" else "Press E to fight bots") else votes .. " of " .. need .. " votes" .. (if touch or mine then "" else "  (E)")
	end

	-- What's different about this round.
	local storm = v.storm == true and not court
	-- (The storm has the card to itself in a plain round. With a twist as well, it's told above the arena's name.)
	local changed: { name: string, line: string, icon: string }? = if v.twist and not court then Config.Twists[v.twist] elseif storm then Config.Storm else nil
	local now_ = if v.surprise and fighting and not court then Config.Surprises[v.surprise.kind] else nil
	local lent = v.trying ~= nil and not court
	local beside = now_ or changed or (if lent then { name = "Free try", icon = "Gift" } else nil)
	parts.twist.Visible = beside ~= nil and (v.phase == "Look" or fighting)
	parts.twistLeft.Size = UDim2.fromScale(if now_ and v.surprise then v.surprise.left or 0 else 0, 1)
	if beside and parts.twist:GetAttribute("Name") ~= beside.name then
		parts.twist:SetAttribute("Name", beside.name)
		parts.twistName.Text = beside.name
		parts.twistArt:ClearAllChildren()
		icon(parts.twistArt, beside.icon)
	end
	if changed and parts.introCard:GetAttribute("Name") ~= changed.name then
		parts.introCard:SetAttribute("Name", changed.name)
		parts.introTwist.Text, parts.introLine.Text = changed.name, changed.line
		parts.introArt:ClearAllChildren()
		icon(parts.introArt, changed.icon)
	end
	-- What there is to know as it begins, under the count: in with a pop, and out just before STEAL.
	local opening = v.phase == "Look" and v.playing and v.left > 0.5 and v.place ~= nil and not v.bare
	introAge = if opening then introAge + dt else 0
	parts.intro.Visible = opening
	if opening and v.place then
		local arrived = math.clamp(introAge / 0.45, 0, 1)
		parts.introScale.Scale = math.max(0.05, pop(arrived)) * math.clamp((v.left - 0.5) / 0.15, 0.05, 1)
		local rung = Config.Skill.rungs[v.rivals or 0]
		-- (Nobody's told theirs are the easy ones.)
		parts.introRound.Text = "Round " .. (v.round or 1) .. (if lent then "   ·   FREE TRY: " .. Try.name(v.trying :: string) .. ", this round only" elseif storm and v.twist then "   ·   " .. Config.Storm.name .. "!" elseif v.comeback then string.format("   ·   COMEBACK! You're %d%% stronger", v.comeback) elseif rung and rung.pay > 0 then string.format("   ·   %s rivals: +%d%% money", rung.name, rung.pay * 100 + 0.5) else "")
		parts.introPlace.Text = v.place.title
		if v.first then
			-- (What it's all about, and not what the place is called.)
			parts.introRound.Text, parts.introPlace.Text = "Your first battle", "GRAB A COCOON!"
		end
		parts.introCard.Visible = changed ~= nil
		parts.introPlain.Visible = changed == nil
		parts.introPlain.Text = if v.first then "Hold it till the clock hits 0, like with the raccoon!" else v.place.line
	end
	-- The news: each line fades after a few seconds.
	parts.feed.Visible = fighting and not court and not final
	for k = #news, 1, -1 do
		local n = news[k]
		n.age += dt
		if n.age > FEED or not fighting then
			n.row:Destroy()
			table.remove(news, k)
		end
	end
	for k, n in news do
		local x = math.clamp(n.age / 0.2, 0, 1) - 1
		local out = math.clamp((n.age - FEED + 0.3) / 0.3, 0, 1)
		n.row.Position = UDim2.fromOffset((x * x - out) * -40, (k - 1) * (if small then 23 else 31))
	end

	-- Who has each cocoon. (A lot of them: each a little narrower.)
	parts.row.Visible = not practice and (v.phase == "Look" or fighting) and not (callHigh and callAge < CALL) and not v.named
	local between = if small then 5 else 9
	-- (A phone's row stops short of the big button, when there are so many that it would reach it.)
	local spare_ = if small and touch and #v.cocoons > 4 then 96 else 0
	parts.rowPad.PaddingRight = UDim.new(0, spare_)
	local chipWide = math.floor(math.min(if small then 132 else 168, (screenWide - 40 - spare_) / math.max(1, #v.cocoons) - between))
	for k = 1, math.max(#v.cocoons, #parts.chips) do
		local o = v.cocoons[k]
		local f = parts.chips[k]
		if o and not f then
			f = chip(parts.row, k)
			parts.chips[k] = f
		end
		if f then
			f.Visible = o ~= nil
			f.Size = UDim2.fromOffset(chipWide, if small then 28 else 36)
			if o then
				if f:GetAttribute("Rarity") ~= o.rarity then
					f:SetAttribute("Rarity", o.rarity)
					local old = f:FindFirstChild("EggBox")
					if old then
						old:Destroy()
					end
					local egg = Look.box(f, "EggBox", UDim2.fromOffset(if small then 34 else 46, if small then 34 else 46), UDim2.new(0, -5, 0.5, 0))
					egg.AnchorPoint = Vector2.new(0, 0.5)
					eggIcon(egg, o.rarity)
					f.UIStroke.Color = Look.rarity(o.rarity)
				end
				-- (Dropped: whoever held it last still has it, until someone picks it up.)
				local claim = o.state == "loose" and o.last ~= nil
				f.Who.Text = if o.mine then "You!" elseif o.state == "held" then (o.holder or "") elseif claim then "Last: " .. (if o.lastMine then "you" else o.last or "") else o.rarity
				-- (A long name is made smaller to fit.)
				local wide = f.Size.X.Offset - (if small then 36 else 48)
				f.Who.TextSize = math.clamp(math.floor(wide / (math.max(1, #f.Who.Text) * 0.56)), 12, if small then 14 else 17)
				f.Who.TextColor3 = if o.mine then Palette.Yellow elseif o.state == "held" then Look.WHITE else Look.bright(Look.rarity(o.rarity))
				f.BackgroundTransparency = if o.mine then 0 else 0.2
			end
		end
	end

	-- Three, two, one, go; and the last ten.
	countAge += dt
	local count: string? = nil
	if v.over or (final and v.left <= 0) then
		count = "TIME!"
	elseif v.phase == "Look" and v.left <= 3 and v.left > 0 then
		count = tostring(math.ceil(v.left))
	elseif final then
		count = tostring(math.max(0, math.ceil(v.left)))
	elseif fighting and not court and not practice and v.left > Config.Round.fightTime - 0.9 and not v.extended then
		count = "STEAL!"
	end
	callAge += dt
	local calling = callAge < CALL and not court and not v.bare and v.results == nil and (fighting or v.phase == "Results")
	parts.call.Visible = calling
	if calling then
		-- (It opens like a pair of doors, and the words land in it.)
		local open = math.min(math.clamp(callAge / 0.1, 0, 1), math.clamp((CALL - callAge) / 0.14, 0, 1))
		parts.call.Size = UDim2.new(1, 0, 0, math.max(2, (if small then 66 else 104) * open))
		parts.callScale.Scale = math.max(0.05, if callAge < 0.34 then 1 + 0.7 * (1 - math.clamp((callAge - 0.04) / 0.16, 0, 1)) ^ 2 else 1) * math.max(0.05, open)
	end
	-- (A steal at the very end is read instead of TIME!, not just before a glimpse of it.)
	covered = v.over == true and (covered or calling)
	local clear = if v.under then v.under + (if small then 44 else 56) else 0
	parts.big.Position = UDim2.new(0.5, 0, 0, math.max(if small then 150 else 236, clear))
	parts.big.Visible = count ~= nil and not calling and not covered and (v.playing or final or v.over == true)
	if count then
		local key = if count == "STEAL!" then 99 elseif count == "TIME!" then 98 else tonumber(count) or 0
		if key ~= lastCount then
			lastCount = key
			countAge = 0
			parts.big.TextColor3 = if final then (if key <= 3 then Look.BAD else Palette.Yellow) elseif key == 99 then Palette.Lime elseif key == 98 then Palette.Yellow else Look.WHITE
		end
		parts.big.Text = count
		-- (The last ten get bigger as there are fewer of them.)
		local late = if final and not v.over then 1 + 0.5 * (1 - v.left / Config.Round.finalTime) else 1
		parts.bigScale.Scale = (if small then 1 else 1.3) * late * math.max(0.05, pop(countAge / 0.28))
	else
		lastCount = -1
	end

	-- You: health, grip, any power.
	local canPlay = fighting and v.playing and not v.bare
	parts.you.Visible = v.playing and not v.bare and (fighting or v.phase == "Look")
	parts.health.Visible = not practice
	local h = math.clamp(v.health / 100, 0, 1)
	healthShown += (h - healthShown) * math.min(1, dt * 5)
	parts.healthFill.Size = UDim2.fromScale(h, 1)
	parts.healthFill.BackgroundColor3 = if h > 0.5 then Palette.Lime elseif h > 0.25 then Palette.Yellow else Palette.Red
	parts.healthLost.Size = UDim2.fromScale(math.max(h, healthShown), 1)
	parts.healthText.Text = tostring(math.ceil(v.health))
	local hold = if canPlay then v.holding else nil
	parts.hold.Visible = hold ~= nil
	if hold then
		local g = math.clamp(hold.grip / 100, 0, 1)
		parts.holdName.Text = hold.rarity
		parts.holdName.TextColor3 = Look.bright(Look.rarity(hold.rarity))
		parts.gripWord.Text = if hold.settled > 0 then string.format("Grip +%d%%", hold.settled) else "Grip"
		parts.gripWord.TextColor3 = if hold.settled > 0 then Palette.Yellow else Look.WHITE
		parts.gripFill.Size = UDim2.fromScale(g, 1)
		parts.gripFill.BackgroundColor3 = if g > 0.4 then Palette.Sky else Look.BAD
		parts.gripLost.Size = UDim2.fromScale(math.max(g, parts.gripLost.Size.X.Scale + (g - parts.gripLost.Size.X.Scale) * math.min(1, dt * 5)), 1)
	end
	local power = if canPlay then v.power else nil
	parts.power.Visible = power ~= nil and hold == nil
	if power then
		local about = Config.Arena.powers[power.name]
		parts.power.Text = string.format("%s  %d", if about then about.line else power.name, math.ceil(power.left))
		parts.power.TextColor3 = Palette.Yellow
	end

	-- What the buttons do right now.
	local ready = canPlay and not v.out
	if touch then
		for _, b in parts.buttons do
			b.Visible = ready
		end
	else
		parts.keys.Visible = ready
	end
	local bs = parts.buttons
	-- (With a cocoon in their hands it's another button altogether, in another colour, and it's always there.)
	local drop = hold ~= nil and not v.keep
	bs.Grab.Visible = if hold then ready and drop else not court and (ready or not touch) -- (nothing to pick up there)
	bs.Grab.Does.Text = if drop then "Hold to drop" else "Grab"
	picture(bs.Grab, if drop then "Drop" else "Grab", function(p)
		icon(p, if drop then "Drop" else "Grab")
	end)
	if dropLook ~= drop then
		dropLook = drop
		paint(bs.Grab, if drop then Palette.Orange else Palette.Lime)
	end
	bs.Grab.Face.Cover.Size = UDim2.fromScale(1, if drop then math.clamp(v.dropping or 0, 0, 1) else 0)
	bs.Hit.Does.Text = if hold then "Shove" else Hud.does(v.weapon)
	picture(bs.Hit, if hold then "Shove" else v.weapon, function(p)
		if hold then
			icon(p, "Shove")
		else
			weaponIcon(p, v.weapon)
		end
	end)
	cool(bs.Hit, if hold then v.cooldowns.Shove else nil)
	cool(bs.Boost, v.cooldowns.Boost)
	bs.Boost.Visible = not practice and (ready or not touch)
	for k = 1, Config.Slots do
		local b, a = bs["Ability" .. k], if v.abilities then v.abilities[k] else nil
		local about = if a then Config.Abilities[a.name] else nil
		b.Visible = about ~= nil and (ready or not touch)
		if a and about then
			b.Does.Text = SHORT[a.name] or about.name
			picture(b, a.name, function(p)
				icon(p, about.icon)
			end)
			cool(b, { left = a.left, of = a.of })
			-- (Lit while it lasts.)
			b.UIStroke.Color = if a.on then Palette.Yellow else Look.INK
			b.UIStroke.Thickness = if a.on then 5 else 3
		end
	end
	bump += dt
	unleashed(bs.Unleash, if ready and not court and not practice then v.unleash else nil, dt)
	-- (The grab button breathes when there's something to grab.)
	local wants = v.near ~= nil and not hold
	local base = if touch then (if small then 66 else 80) else KEY
	local grown = base * (if wants then 1.08 + math.sin(bump * 9) * 0.05 else 1)
	bs.Grab.Size = UDim2.fromOffset(grown, grown)
	-- (Whoever's new is shown which one it is: a ring round it, and which key it is in the line at the top.)
	local press = if ready and v.guide then v.guide.button else nil
	for name, b in bs do
		Cue.on(b, press == name or (name == "Unleash" and full), bump, small, if press == "Unleash" and name == press then (if touch then "left" else "top") else "none", touch) -- (a ring, and no arrow: but for the one that matters most)
	end
	Cue.on(parts.clockFace, v.guide ~= nil and v.guide.clock == true and not v.bare, bump, small, "none", true)

	flash = math.max(0, flash - dt * 2.6)
	-- (Somebody coming for what you're holding: the same edges, fainter, and breathing.)
	local hunted, from = (v.hunted or 0) * (0.3 + 0.08 * math.sin(bump * 7)), v.huntedSide or 0
	parts.FlashLeft.BackgroundTransparency = 1 - math.max(flash * 0.55 * math.clamp(1 - flashSide, 0.15, 1), hunted * math.clamp(1 - from, 0.15, 1))
	parts.FlashRight.BackgroundTransparency = 1 - math.max(flash * 0.55 * math.clamp(1 + flashSide, 0.15, 1), hunted * math.clamp(1 + from, 0.15, 1))
	parts.out.Visible = canPlay and v.out ~= nil
	local by = if canPlay and not v.out then v.caught else nil
	parts.caught.Visible = by ~= nil
	if by then
		parts.caught.Text = (if by.name == "Freeze" then "Frozen " else "Glitched ") .. math.max(1, math.ceil(by.left))
		parts.caught.TextColor3 = if by.name == "Freeze" then Color3.fromRGB(186, 230, 255) else Color3.fromRGB(206, 170, 255)
	end
	local spare = v.extra or 0
	parts.extra.Visible = spare > 0 and not v.bare and not court
	parts.extraText.Text = if os.clock() - parts.extraAt < 3 then "Use one?" else "+" .. Config.Extra.seconds .. " s  x" .. spare
	if v.out then
		parts.outSoon.Text = string.format("Back in %d", math.max(1, math.ceil(v.out - 0.25)))
	end

	if v.results ~= parts.shown then
		parts.shown = v.results
		drawResults(v.results, v.best, v.did, v.steal, v.told, v.toward, v.new)
	end
	if v.results then
		-- (It counts up, once the card has landed.)
		if v.pay and cardAge > 0.4 then
			paid = math.min(v.pay, paid + math.max(1, v.pay) * dt / 0.7)
		end
		-- (Tougher rivals pay more, and it says so once it's counted up.)
		local rung = Config.Skill.rungs[v.rivals or 0]
		parts.pay.Text = if v.pay then "+" .. Short.money(math.floor(paid + 0.5)) .. (if rung and rung.pay > 0 and paid >= v.pay then string.format("   (rivals +%d%%)", rung.pay * 100 + 0.5) else "") else ""
		-- (Somebody's staying: worth knowing before you choose.)
		if v.staying and cardAge > 1.6 then
			parts.sub.Text, parts.sub.TextColor3 = v.staying, STAYING
		end
		parts.did.Text = if v.did then deeds(v.did) else ""
		parts.againButton.Visible, parts.homeButton.Visible = v.playing, v.playing
		parts.againText.Text = v.again or "You're in!"
	end
	parts.leave.Visible = v.results == nil and not v.bare and not practice
	parts.leaveText.Text = if parts.leaveSure() then "Sure?" else "Leave"
	cardAge += dt
	parts.cardScale.Scale = math.max(0.05, pop(cardAge / 0.35)) * cardFits
	parts.beams.Rotation = cardAge * 9
end

function Hud.show(on: boolean)
	if gui then
		gui.Enabled = on
	end
end

-- `side`: where it came from, -1 (left) to 1 (right); nothing for all round.
function Hud.hurt(strength: number?, side: number?)
	flash = math.min(1, flash + (strength or 0.6))
	flashSide = side or 0
end

function Hud.unmount()
	if gui then
		gui:Destroy()
		gui = nil
	end
	table.clear(parts)
end

return Hud
