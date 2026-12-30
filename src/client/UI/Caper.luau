--!strict
-- What's over the picture while the raccoon makes an entrance (Controllers/Bandit and Practice): the black edges of a
-- film, lines of speed round the outside, and his name, slammed on.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Look)

local Caper = {}

local LINES = 26
local SLAM = 0.15 -- his name, from far too big down to its size
local EDGE = 0.105 -- of the height, top and bottom

local gui: ScreenGui? = nil
local top: Frame, bottom: Frame, card: Frame, size: UIScale
local lines: { Frame } = {}
local random = Random.new(3)
local wide, high = 1280, 720
local named, going = -1, -1 -- since his name came; since it began to go (-1: it hasn't)
local shut, want = 0, 0 -- the black edges, 0 to 1
local rush, flick = 0, 0

-- (`title` and `under`: what's slammed on, if it isn't his name.)
function Caper.mount(parent: Instance, screen: Vector2, title: string?, under: string?)
	local called, does = title or "BANDIT RACCOON", under or "COCOON THIEF"
	Caper.clear()
	local g, stage = Look.gui(parent, "Caper", 40, true)
	gui = g
	wide, high = screen.X / Look.scale, screen.Y / Look.scale
	local small = math.min(wide, high) < 500
	table.clear(lines)
	for k = 1, LINES do
		local f = Look.box(stage, "Line" .. k, UDim2.fromOffset(4, 100), nil, Look.WHITE)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Visible = false
		lines[k] = f
	end
	top = Look.box(stage, "Top", UDim2.fromScale(1, 0), nil, Color3.new(0, 0, 0))
	bottom = Look.box(stage, "Bottom", UDim2.fromScale(1, 0), UDim2.fromScale(0, 1), Color3.new(0, 0, 0))
	bottom.AnchorPoint = Vector2.new(0, 1)
	-- His name, low on the left, on a slant.
	local tall = if small then 52 else 104
	card = Look.box(stage, "Card", UDim2.fromOffset(Look.wide(called, tall, true) + 20, tall * 1.75), UDim2.new(0, 64, 1 - EDGE, if small then -14 else -26))
	card.AnchorPoint = Vector2.new(0, 1)
	card.Rotation = -4
	card.Visible = false
	size = Instance.new("UIScale")
	size.Parent = card
	local name = Look.text(card, "Name", tall, true)
	name.Size = UDim2.new(1, 0, 0, tall)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = called
	Look.outline(name, if small then 4 else 8)
	local h = tall * 0.56
	local tag = Look.box(card, "Tag", UDim2.fromOffset(Look.wide(does, h * 0.74, true) + h * 0.9, h), UDim2.fromOffset(0, tall * 1.08), Palette.Yellow)
	Look.round(tag, if small then 6 else 10)
	Look.edge(tag, Look.INK, if small then 3 else 5)
	local line = Look.text(tag, "Line", h * 0.74, true, Look.INK)
	line.Size = UDim2.fromScale(1, 1)
	line.Text = does
	named, going, shut, want, rush, flick = -1, -1, 0, 0, 0, 0
end

-- The edges of a film: on, or on their way off.
function Caper.edges(on: boolean)
	want = if on then 1 else 0
end
-- His name.
function Caper.name()
	named, going = 0, -1
end
function Caper.unname()
	if named >= 0 and going < 0 then
		going = 0
	end
end
-- How fast it all goes by, 0 to 1.
function Caper.rush(much: number)
	rush = much
end

function Caper.step(dt: number)
	if not gui then
		return
	end
	shut += math.clamp(want - shut, -dt / 0.22, dt / 0.12)
	local x = shut * shut * (3 - 2 * shut)
	top.Size, bottom.Size = UDim2.fromScale(1, EDGE * x), UDim2.fromScale(1, EDGE * x)
	if named >= 0 then
		named += dt
		local t = named / SLAM
		local s = if t < 1 then 2.6 - 1.7 * t * t else 1 - 0.1 * math.max(0, 1 - (named - SLAM) / 0.1)
		local slide = 0
		if going >= 0 then
			going += dt
			slide = math.min(1, going / 0.16) ^ 2
		end
		size.Scale = math.max(0.05, s)
		-- (It lands hard enough to shake.)
		local jolt = math.max(0, 1 - math.max(0, named - SLAM) / 0.18) * (if t < 1 then 0 else 7)
		card.Position = UDim2.new(0, 64 + random:NextNumber(-jolt, jolt) - slide * wide * 0.9, 1 - EDGE, (if high < 500 then -14 else -26) + random:NextNumber(-jolt, jolt))
		card.Visible = slide < 1
	end
	flick -= dt
	if flick <= 0 then
		-- (Somewhere else a couple of dozen times a second: they're lines somebody drew, not things.)
		flick = 0.04
		local far = math.sqrt(wide * wide + high * high) / 2
		for k, f in lines do
			f.Visible = rush > 0.05
			if f.Visible then
				local a = (k + random:NextNumber(-0.4, 0.4)) / LINES * math.pi * 2
				local long = far * random:NextNumber(0.2, 0.42) * (0.5 + rush * 0.5)
				local out = far * 1.02 - long / 2
				f.Size = UDim2.fromOffset(random:NextNumber(2, 7), long)
				f.Position = UDim2.new(0.5, math.cos(a) * out, 0.5, math.sin(a) * out)
				f.Rotation = math.deg(a) + 90
				f.BackgroundTransparency = 1 - rush * random:NextNumber(0.35, 0.75)
			end
		end
	end
end

function Caper.clear()
	if gui then
		gui:Destroy()
		gui = nil
	end
end

return Caper
