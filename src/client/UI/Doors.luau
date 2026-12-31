--!strict
-- The elevator's doors, across the whole screen: they shut, you travel, they open.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Look)

local Doors = {}

local SHUT, OPEN = 0.5, 0.55
local LEAST = 1.15 -- from starting to shut to starting to open: time to read where you're going
local gui: ScreenGui? = nil
local left: Frame, right: Frame, title: TextLabel, small: TextLabel, arrows: { Frame }
local at = 0 -- 0 open, 1 shut
local want = 0
local since = 0
local up = true
local due = false -- there: they open as soon as they've been shut long enough
local patient = false -- something's slow, and they've been told what
Doors.onOpen = function() end -- (set by Home: they've just begun to)

function Doors.mount(parent: Instance)
	if gui then
		gui:Destroy()
	end
	local screen, g = Look.gui(parent, "Doors", 50, true)
	screen.Enabled = false
	gui = screen
	local function door(name: string, side: number): Frame
		local f = Look.box(g, name, UDim2.fromScale(0.5, 1), UDim2.fromScale(if side < 0 then -0.5 else 1, 0), Palette.shade(Palette.Slate, -0.2))
		Look.shade(f, Look.WHITE, Color3.fromRGB(170, 174, 200))
		f.Active = true -- (a press stops here: not on what's behind it, which nobody can see)
		local lip = Look.box(f, "Lip", UDim2.new(0, 8, 1, 0), if side < 0 then UDim2.new(1, -8, 0, 0) else nil, Palette.Glow)
		lip.BackgroundTransparency = 0
		for k = 1, 3 do
			local line = Look.box(f, "Panel", UDim2.new(1, -70, 0.26, 0), UDim2.new(0, 35, 0.04 + (k - 1) * 0.32, 0), Palette.Slate, 0.2)
			Look.round(line, 18)
			Look.edge(line, Palette.SlateLight, 3)
		end
		return f
	end
	left, right = door("Left", -1), door("Right", 1)
	title = Look.text(g, "Title", 44, true)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.5)
	title.ZIndex = 5
	Look.outline(title, 5)
	small = Look.text(g, "Small", 16, true, Look.LILAC)
	small.AnchorPoint = Vector2.new(0.5, 1)
	small.Position = UDim2.new(0.5, 0, 1, -34)
	small.ZIndex = 5
	small.Text = ""
	Look.outline(small, 2)
	arrows = {}
	for k = 1, 3 do
		local a = Look.box(g, "Arrow" .. k, UDim2.fromOffset(64, 34))
		a.AnchorPoint = Vector2.new(0.5, 0.5)
		a.ZIndex = 5
		for _, s in { -1, 1 } do
			local bar = Look.box(a, "Bar", UDim2.fromOffset(38, 12), UDim2.new(0.5, s * 13, 0.5, 0), Palette.Yellow)
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Rotation = s * 40
			bar.ZIndex = 5
			Look.round(bar, 6)
		end
		arrows[k] = a
	end
end

function Doors.shut(text: string, goingUp: boolean)
	want, since, up, due, patient = 1, 0, goingUp, false, false
	if title then
		title.Text = text
		small.Text = ""
	end
	if gui then
		gui.Enabled = true
	end
end
-- Shut from the first moment, while the game loads.
-- (`note`: small, along the bottom.)
function Doors.begin(text: string, note: string?)
	Doors.shut(text, true)
	small.Text = note or ""
	at, since = 1, -4 -- (more time than usual for whatever is still loading)
end
-- Still shut, and this is why.
function Doors.wait(text: string)
	if want == 1 and not patient then
		patient = true
		title.Text = text
	end
end
function Doors.open()
	due, patient = true, false
end
-- Is there nothing but doors to see?
function Doors.covered(): boolean
	return at > 0.97
end
function Doors.shutting(): boolean
	return want == 1
end

function Doors.step(dt: number)
	local g = gui
	if not g or not g.Enabled then
		return
	end
	since += dt
	if due and want == 1 and (since >= LEAST or since < 0) then
		want, due = 0, false
		Doors.onOpen()
	end
	at = math.clamp(at + (if want == 1 then dt / SHUT else -dt / OPEN), 0, 1)
	local x = at * at * (3 - 2 * at)
	left.Position = UDim2.fromScale(-0.5 + x * 0.5, 0)
	right.Position = UDim2.fromScale(1 - x * 0.5, 0)
	title.TextTransparency = 1 - math.clamp((at - 0.7) / 0.3, 0, 1)
	small.TextTransparency = title.TextTransparency
	for k, a in arrows do
		local t = (since * 1.6 + k / 3) % 1
		a.Rotation = if up then 0 else 180
		a.Position = UDim2.new(0.5, 0, 0.5, (if up then -1 else 1) * (50 + t * 70))
		for _, bar in a:GetChildren() do
			if bar:IsA("Frame") then
				bar.BackgroundTransparency = 1 - math.clamp((at - 0.7) / 0.3, 0, 1) * math.sin(t * math.pi)
			end
		end
	end
	-- (Whatever happens, nobody is left behind shut doors.)
	if want == 1 and since > 6 and not patient then
		want = 0
		Doors.onOpen()
	end
	if at == 0 and want == 0 then
		g.Enabled = false
	end
end

return Doors
