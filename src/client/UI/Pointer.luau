--!strict
-- Orin on the screen itself: he flies to a button, points at it, and says a few words on a little
-- card beside him, with a purple border beating round what he means. Neither's in the way: a press
-- goes through him and through the border to what's under them. It draws only what it's given;
-- Controllers/Tour decides what that is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local OrinView = require(script.Parent.Parent.Views.OrinView)
local Look = require(script.Parent.Look)

local Pointer = {}
Pointer.calm = false

-- `at`, `size`: what he means, on the screen; nil: nothing. `key`: what the button says; nil: there
-- isn't one, only a way to send him off. `clear`: he stands no further left than this.
-- `stop`: his card goes no further right than this, if there's room for it (PLAY's never covered).
export type Ask = { at: Vector2?, size: Vector2?, clear: number?, stop: number?, say: string, key: string?, away: string?, count: string? }

-- Set by Controllers/Tour.
Pointer.onKey = function() end
Pointer.onAway = function() end

local PURPLE = Color3.fromRGB(176, 112, 255)
local LILAC = Color3.fromRGB(214, 190, 255)
local gui: ScreenGui? = nil
local stage: GuiBase2d? = nil
local small, touch = false, false
local room = Vector2.new(1280, 662)
local ring: Frame, wave: Frame, edge: UIStroke, wake: UIStroke
local him: OrinView.Sprite? = nil
local box: Frame -- he's in it
local card: Frame? = nil
local scale: UIScale? = nil
local ask: Ask? = nil
local across = 120

local spot, from, goal = Vector2.zero, Vector2.zero, Vector2.zero -- his middle
local gone, whole = 1, 0.01 -- into a flight, and how long it takes
local age = 0 -- since he got there
local leaving = false

function Pointer.mount(parent: Instance, isTouch: boolean, screen: Vector2)
	Pointer.unmount()
	touch = isTouch
	small = math.min(screen.X, screen.Y) < 500
	across = if small then 128 else 190
	local own, g = Look.gui(parent, "Pointer", 22)
	own.Enabled = false
	gui, stage = own, g
	room = if own.AbsoluteSize.X > 0 then own.AbsoluteSize / Look.scale else screen - Vector2.new(0, 58 / Look.scale)
	wave = Look.box(g, "Wave", UDim2.new())
	Look.round(wave, 18)
	wake = Look.edge(wave, PURPLE, 3)
	ring = Look.box(g, "Ring", UDim2.new())
	Look.round(ring, 17)
	edge = Look.edge(ring, PURPLE, 4)
	for _, f in { wave, ring } do
		f.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	box = Look.box(g, "Him", UDim2.fromOffset(across, across))
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.ZIndex = 5
end
function Pointer.unmount()
	if gui then
		gui:Destroy()
	end
	gui, stage, him, card, scale, ask = nil, nil, nil, nil, nil, nil
end

-- Where he stands for something, and which side of him his card goes: always clear of what he means.
local function places(a: Ask): (Vector2, Vector2, Vector2)
	local w, h = if small then 330 else 460, if small then 72 else 98
	local half = across / 2
	local at, size = a.at, a.size
	if not at or not size then
		local x = room.X / 2 - w / 2
		return Vector2.new(x - 4, room.Y * 0.55), Vector2.new(x + half * 0.72, room.Y * 0.55 - h / 2), Vector2.new(w, h)
	end
	local middle = at + size / 2
	local his: Vector2
	local right: boolean -- his card's on his right
	if size.X > room.X * 0.5 then
		-- (All the way across: from under it, or over it.)
		local under = at.Y + size.Y + half + h * 0.6 < room.Y
		his = Vector2.new(room.X * 0.24, if under then at.Y + size.Y + half * 0.86 else at.Y - half * 0.86)
		right = true
	else
		local free = room.X - (at.X + size.X)
		right = free >= half * 1.6 + w or free > at.X
		his = Vector2.new(if right then math.max(at.X + size.X, a.clear or 0) + half * 0.86 else at.X - half * 0.86, middle.Y)
	end
	his = Vector2.new(his.X, math.clamp(his.Y, half * 0.8, room.Y - half * 0.9))
	local x = if right then his.X + half * 0.72 else his.X - half * 0.72 - w
	if right and a.stop and x + w > a.stop then
		w = math.clamp(a.stop - x, if small then 236 else 380, w)
	end
	return his, Vector2.new(math.clamp(x, 6, room.X - w - 6), math.clamp(his.Y - h / 2, 6, room.Y - h - 8)), Vector2.new(w, h)
end

local function fold()
	if card then
		card:Destroy()
		card, scale = nil, nil
	end
end
local function unfold(a: Ask)
	fold()
	local g = stage
	if not g then
		return
	end
	local _, at, size = places(a)
	local f = Look.box(g, "Card", UDim2.fromOffset(size.X, size.Y), UDim2.fromOffset(at.X + size.X / 2, at.Y + size.Y / 2), Look.WHITE)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.ZIndex = 4
	-- (A press on the card is for the card, not for a button that happens to be under it.)
	f.Active = true
	Look.round(f, if small then 16 else 22)
	Look.shade(f, Color3.fromRGB(104, 66, 196), Color3.fromRGB(56, 34, 120))
	Look.edge(f, LILAC, if small then 2.5 else 3.5)
	local s = Instance.new("UIScale")
	s.Scale = 0.05
	s.Parent = f
	card, scale = f, s
	-- (His hand's on that side.)
	local pad = if at.X > spot.X then (if small then 24 else 34) else (if small then 14 else 20)
	local end_ = if at.X > spot.X then (if small then 10 else 14) else (if small then 30 else 42)
	local key = a.key or a.away
	local bw, bh = if small then 78 else 104, if touch then 44 else 46
	if key then
		local b = Look.button(f, if a.key then "Key" else "Away", UDim2.fromOffset(bw, bh), if a.key then Palette.Lime else Look.VIOLET, key, if small then 17 else 21, function()
			if a.key then
				Pointer.onKey()
			else
				Pointer.onAway()
			end
		end)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -end_, 0.5, -1)
	end
	local wide = size.X - pad - end_ - (if key then bw + 10 else 0)
	local count = a.count
	local t = Look.text(f, "Words", if small then 17 else 22, true)
	t.Text = a.say
	t.TextWrapped = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position = UDim2.fromOffset(pad, if count then (if small then 17 else 24) else 4)
	t.Size = UDim2.fromOffset(wide, size.Y - (if count then (if small then 21 else 30) else 8))
	if count then
		local n = Look.text(f, "Count", if small then 12.5 else 15, true, LILAC)
		n.Text = count
		n.TextXAlignment = Enum.TextXAlignment.Left
		n.Position, n.Size = UDim2.fromOffset(pad, if small then 4 else 7), UDim2.fromOffset(wide, if small then 15 else 19)
	end
end

-- `start`: where he comes from the first time (where he's standing, on the screen).
function Pointer.show(a: Ask, start: Vector2?)
	local g = gui
	if not g then
		return
	end
	if not him then
		him = OrinView.sprite(box)
	end
	if not g.Enabled then
		g.Enabled = true
		spot = start or Vector2.new(room.X * 0.62, room.Y + across)
	end
	leaving = false
	ask = a
	fold()
	from, goal = spot, (places(a))
	gone, whole, age = 0, math.clamp((goal - spot).Magnitude / (if small then 620 else 900), 0.05, 0.8), 0
	if (goal - spot).Magnitude < 6 then
		gone, spot = whole, goal
	end
	Look.sound("pop")
end

-- Off he goes, up and away (or straight out of sight).
function Pointer.hide(quick: boolean?)
	local g = gui
	if not g or not g.Enabled then
		return
	end
	ask = nil
	fold()
	if quick then
		g.Enabled = false
	elseif not leaving then
		leaving = true
		from, goal = spot, Vector2.new(spot.X + across * 0.8, -across)
		gone, whole = 0, 0.55
	end
end
function Pointer.on(): boolean
	return gui ~= nil and gui.Enabled
end
-- Something he does with his hands, once he has them free.
function Pointer.act(name: string)
	if him then
		him.act(name)
	end
end
-- (What he means has moved: a window that was still opening.)
function Pointer.again(at: Vector2, size: Vector2)
	local a = ask
	if a then
		a.at, a.size = at, size
	end
end

function Pointer.step(now: number, dt: number)
	local g, h = gui, him
	if not g or not g.Enabled or not h then
		return
	end
	local a = ask
	local flying = gone < whole
	local way = 0
	if flying then
		gone = math.min(whole, gone + dt)
		local x = gone / whole
		local ease = x * x * (3 - 2 * x)
		local far = (goal - from).Magnitude
		spot = from:Lerp(goal, ease) - Vector2.new(0, math.sin(x * math.pi) * math.min(70, far * 0.16))
		way = math.clamp(math.sin(x * math.pi) * 1.5, 0, 1) * math.clamp(far / 160, 0, 1)
		if gone >= whole then
			if leaving then
				leaving = false
				g.Enabled = false
				return
			end
			if a then
				unfold(a)
			end
		end
	elseif a and not card then
		unfold(a)
	end
	age = if gone < whole then 0 else age + dt
	box.Position = UDim2.fromOffset(spot.X, spot.Y + (if Pointer.calm then 0 else math.sin(now * 2.2) * 3))
	local s = scale
	if s then
		local x = math.clamp(age / 0.24, 0, 1) - 1
		s.Scale = math.max(0.05, 1 + 2.4 * x ^ 3 + 1.4 * x ^ 2)
	end
	local at, size = a and a.at, a and a.size
	ring.Visible, wave.Visible = at ~= nil and size ~= nil, at ~= nil and size ~= nil and not Pointer.calm
	local aim: Vector2? = nil
	if at and size then
		local middle = at + size / 2
		local beat = if Pointer.calm then 0.5 else 0.5 + 0.5 * math.sin(now * 5)
		ring.Position = UDim2.fromOffset(middle.X, middle.Y)
		ring.Size = UDim2.fromOffset(size.X + 8 + beat * 4, size.Y + 8 + beat * 4)
		edge.Thickness = (if small then 3.5 else 5) + beat * 1.5
		edge.Color = PURPLE:Lerp(Look.WHITE, beat * 0.35)
		-- (And one going outwards from it, over and over.)
		local out = (now * 0.9) % 1
		wave.Position = ring.Position
		wave.Size = UDim2.fromOffset(size.X + 10 + out * 30, size.Y + 10 + out * 30)
		wake.Transparency = 0.25 + out * 0.75
		if not flying then
			-- (At the nearest part of it, not always the middle.)
			local near = Vector2.new(math.clamp(spot.X, at.X, at.X + size.X), math.clamp(spot.Y, at.Y, at.Y + size.Y))
			aim = near:Lerp(middle, 0.35) - spot
		end
	end
	local turn = if way > 0.05 then math.sign(goal.X - from.X) elseif aim then math.sign(aim.X) * 0.8 else 0
	h.step(now, dt, way, turn, aim, card ~= nil and age < 0.4 + #(if a then a.say else "") * 0.035)
end

-- (For tests.)
function Pointer.peek(): { [string]: any }
	return { ask = ask, spot = spot, goal = goal, card = card }
end

return Pointer
