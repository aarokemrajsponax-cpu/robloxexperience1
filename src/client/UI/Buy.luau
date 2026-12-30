--!strict
-- What's sold for Robux, wherever it's offered: always the same gold button, so nobody has to wonder which
-- kind of money something takes. Every so often a light passes over it. The one thing on a page that's most
-- worth a look has a soft edge that breathes as well, and never more than that one, or none of them would
-- stand out. It says what it costs, what it does, and nothing else: no clocks, no "was", no hurry.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Hud = require(script.Parent.Hud)
local Look = require(script.Parent.Look)

local Buy = {}
Buy.calm = false -- (nothing moves: the edge stays lit)
Buy.GOLD = Color3.fromRGB(255, 168, 28)
local LIGHT, FOOT = Color3.fromRGB(255, 222, 92), Color3.fromRGB(240, 134, 14)
local GLOW = Color3.fromRGB(255, 226, 120)

local EVERY = 5 -- seconds from one light passing to the next
local PASS = 0.95 -- how long it takes to go over
local BREATH = 2.6 -- seconds, out and in again

-- (What moves on the screens that are up. One whose screen has gone is let go of.)
type Glint = { on: Frame, band: UIGradient, wait: number }
type Halo = { on: Frame, rings: { UIStroke } }
type Turn = { on: Frame, speed: number }
local glints: { Glint } = {}
local halos: { Halo } = {}
local turns: { Turn } = {}

local function radius(o: GuiObject): UDim
	local c = o:FindFirstChildOfClass("UICorner")
	return if c then c.CornerRadius else UDim.new(0, 14)
end

-- A light that passes over something now and then. `k`: which one along it is, so that a row of them is
-- gone over from left to right. `faint`: over a picture, where less will do.
function Buy.glint(o: GuiObject, k: number?, faint: boolean?)
	local f = Look.box(o, "Glint", UDim2.fromScale(1, 1), nil, Look.WHITE, if faint then 0.72 else 0.42)
	f.ZIndex = 4
	f.Visible = false
	local c = Look.round(f, 14)
	c.CornerRadius = radius(o)
	local band = Look.shade(f, Look.WHITE, Look.WHITE, 18)
	band.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.36, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.58, 0.35),
		NumberSequenceKeypoint.new(0.64, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	table.insert(glints, { on = f, band = band, wait = ((k or 1) - 1) * 0.16 })
end

-- A soft edge round it that breathes. (Three rings, one outside the other, each fainter than the last.)
local RINGS = { { 2.5, 0.05, 0.4 }, { 3, 0.55, 0.3 }, { 4, 0.8, 0.16 } } -- how thick, and how clear: at its brightest, and so much more at its faintest
function Buy.halo(o: GuiObject, out: number?)
	local f = Look.box(o, "Halo", UDim2.fromScale(1, 1))
	f.ZIndex = 0
	local rings = {}
	local off = out or 2.5
	for k, r in RINGS do
		local ring = Look.box(f, "Ring" .. k, UDim2.new(1, off * 2, 1, off * 2), UDim2.fromOffset(-off, -off))
		local c = Look.round(ring, 14)
		c.CornerRadius = radius(o) + UDim.new(0, off)
		table.insert(rings, Look.edge(ring, GLOW, r[1], r[2] + r[3] / 2))
		off += r[1]
	end
	table.insert(halos, { on = f, rings = rings })
end

-- Light behind the one thing on a page, turning slowly.
function Buy.rays(parent: Instance, size: number, at: UDim2, colour: Color3)
	table.insert(turns, { on = Look.beams(parent, "Rays", size, at, colour, 7), speed = 7 })
end

local function gild(b: TextButton)
	b.BackgroundColor3 = Palette.shade(FOOT, -0.42)
	local face = b:FindFirstChild("Face") :: Frame
	local g = face:FindFirstChildOfClass("UIGradient") :: UIGradient
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, LIGHT),
		ColorSequenceKeypoint.new(0.52, Buy.GOLD),
		ColorSequenceKeypoint.new(1, FOOT),
	})
end

-- The button itself, with the price on it. `first`: the one on the page that breathes. `mark`: with Roblox's
-- own mark in front of it. (Its words stand where they would on any other: Look.button.)
function Buy.button(parent: Instance, name: string, size: UDim2, text: string, high: number, press: () -> (), k: number?, first: boolean?): (TextButton, TextLabel)
	local b, t = Look.button(parent, name, size, Buy.GOLD, text, high, press)
	gild(b)
	Look.robux(t)
	Buy.glint(b:FindFirstChild("Face") :: Frame, k)
	if first then
		Buy.halo(b)
	end
	return b, t
end

-- The same thing out in the game, by what it's for: its picture, its name, what it does, and the price.
-- `Buy.price` says what's on it.
export type Offer = { button: TextButton, price: TextLabel, plate: Frame, own: boolean? }
function Buy.offer(parent: Instance, name: string, icon: string, title: string, line: string, size: Vector2, small: boolean, press: () -> ()): Offer
	local b, face = Look.brick(parent, name, UDim2.fromOffset(size.X, size.Y), Buy.GOLD, press)
	gild(b)
	-- (Standing up out of it, bigger than the button's high.)
	local art = size.Y * 1.16
	local box = Look.box(face, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0, if small then 0 else 2, 1, 0))
	box.AnchorPoint = Vector2.new(0, 1)
	Hud.icon(box, icon)
	local left, right = art + (if small then 4 else 8), if small then 74 else 98
	local mid = (size.Y - 5) / 2
	local n = Look.text(face, "Title", if small then 18 else 24, true)
	n.Text = title
	n.TextXAlignment = Enum.TextXAlignment.Left
	n.Position, n.Size = UDim2.fromOffset(left, mid - (if small then 19 else 26)), UDim2.fromOffset(size.X - left - right - 6, if small then 22 else 29)
	Look.outline(n, 2.5)
	local l = Look.text(face, "Line", if small then 12 else 15, true)
	l.Text = line
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Position, l.Size = UDim2.fromOffset(left, mid + (if small then 2 else 3)), UDim2.fromOffset(size.X - left - right - 6, if small then 16 else 20)
	Look.outline(l, 1.5)
	-- (The price on a dark plate of its own: it's the first thing anybody ought to be able to read.)
	local plate = Look.box(face, "Plate", UDim2.new(0, right - 8, 1, -14), UDim2.new(1, -8, 0.5, 0), Look.INK, 0.25)
	plate.AnchorPoint = Vector2.new(1, 0.5)
	Look.round(plate, 10)
	local p = Look.text(plate, "Price", if small then 18 else 24, true)
	p.Size = UDim2.fromScale(1, 1)
	Buy.glint(face)
	Buy.halo(b)
	return { button = b, price = p, plate = plate }
end
-- `own`: they've one already, so it's only to be used.
function Buy.price(o: Offer, text: string, own: boolean)
	if o.price.Text == text and o.own == own then
		return
	end
	o.own = own
	local mark = o.plate:FindFirstChild("Robux")
	if mark then
		mark:Destroy()
	end
	-- (Paid for already: green, like everything else that only wants pressing.)
	if own then
		Look.paint(o.button, Palette.Lime)
	else
		gild(o.button)
	end
	o.price.Position = UDim2.new()
	o.price.Text = text
	Look.settle(o.price)
	if not own then
		Look.robux(o.price)
	end
end

-- (One that's been taken off the screen has nothing over it any more.)
local function gone(list: { any })
	for k = #list, 1, -1 do
		if list[k].on.Parent == nil then
			table.remove(list, k)
		end
	end
end
function Buy.step(now: number)
	gone(glints)
	gone(halos)
	gone(turns)
	for _, g in glints do
		local x = ((now - g.wait) % EVERY) / PASS
		local on = x < 1 and not Buy.calm
		g.on.Visible = on
		if on then
			g.band.Offset = Vector2.new(-0.8 + 1.6 * x, 0)
		end
	end
	local much = if Buy.calm then 0.7 else 0.5 - 0.5 * math.cos(now * math.pi * 2 / BREATH)
	for _, h in halos do
		for k, r in RINGS do
			h.rings[k].Transparency = r[2] + r[3] * (1 - much)
		end
	end
	if not Buy.calm then
		for _, t in turns do
			t.on.Rotation = now * t.speed % 360
		end
	end
end
-- (For whoever's checking that none are kept: how many things are being moved.)
function Buy.count(): number
	return #glints + #halos + #turns
end

return Buy
