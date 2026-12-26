--!strict
-- While Roblox's own menu is open (which is how anybody leaves): the one thing worth knowing on the way
-- out, in the empty strip along the top. Their pets go on earning while they're away, so it's worth
-- coming back. (The one rainbow in the game.)

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Look = require(script.Parent.Look)

local Goodbye = {}
Goodbye.calm = false -- (the colours stay where they are)
Goodbye.WORDS = "YOU EARN MONEY FROM PETS OFFLINE"

local gui: ScreenGui? = nil
local words: TextLabel, colours: UIGradient, stroke: UIStroke
local laid = ""

local STEPS = 10
local function rainbow(shift: number): ColorSequence
	local keys = {}
	for k = 0, STEPS do
		table.insert(keys, ColorSequenceKeypoint.new(k / STEPS, Color3.fromHSV((k / STEPS * 0.92 - shift) % 1, 0.72, 1)))
	end
	return ColorSequence.new(keys)
end

function Goodbye.mount(parent: Instance)
	if gui then
		gui:Destroy()
	end
	local g = Instance.new("ScreenGui")
	g.Name = "Goodbye"
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = 60
	-- (Laid out in the part of the top strip that Roblox's own buttons leave free, whatever the screen.)
	g.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	g.Enabled = false
	local t = Instance.new("TextLabel")
	t.Name = "Words"
	t.BackgroundTransparency = 1
	t.FontFace = Look.font(true)
	t.TextColor3 = Look.WHITE
	t.Text = Goodbye.WORDS
	t.Size = UDim2.fromScale(1, 1)
	t.Parent = g
	stroke = Look.outline(t, 4)
	colours = Instance.new("UIGradient")
	colours.Color = rainbow(0)
	colours.Parent = t
	g.Parent = parent
	gui, words, laid = g, t, ""
end

-- As big as the strip lets it be: on one line, or on two if that's bigger. (Capitals leave the top
-- and the foot of a line empty, so a line can be a little higher than the strip.)
function Goodbye.fit(wide: number, high: number): (string, number)
	local one = math.min(high * 1.12, wide / Look.wide(Goodbye.WORDS, 1, true))
	local a, b = "YOU EARN MONEY", "FROM PETS OFFLINE"
	local two = math.min(high * 0.56, wide / math.max(Look.wide(a, 1, true), Look.wide(b, 1, true)))
	return if two > one * 1.15 then a .. "\n" .. b else Goodbye.WORDS, math.floor(math.max(one, two))
end

function Goodbye.step(now: number)
	local g = gui
	if not g then
		return
	end
	local on = GuiService.MenuIsOpen == true and Config.Economy.awayShare > 0
	if g.Enabled ~= on then
		g.Enabled = on
	end
	if not on then
		return
	end
	local strip = g.AbsoluteSize
	local key = string.format("%d %d", strip.X, strip.Y)
	if key ~= laid and strip.X > 60 and strip.Y > 16 then
		laid = key
		local text, size = Goodbye.fit(strip.X - 24, strip.Y)
		words.Text, words.TextSize = text, size
		stroke.Thickness = math.clamp(size * 0.1, 2, 6)
	end
	if not Goodbye.calm then
		colours.Color = rainbow(now * 0.12)
	end
end

return Goodbye
