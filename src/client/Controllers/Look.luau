--!strict
-- The few colours, sizes and helpers every bit of screen uses. Placeholders, like the grey blocks:
-- one file to change when there's a theme.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Look = {}

Look.INK = Color3.fromRGB(18, 19, 23)
Look.WHITE = Color3.fromRGB(255, 255, 255)
Look.SOFT = Color3.fromRGB(196, 200, 210)
Look.GOOD = Color3.fromRGB(116, 222, 140)
Look.BAD = Color3.fromRGB(255, 104, 104)

function Look.rarity(name: string): Color3
	local r = Config.Rarities[name]
	return if r then Color3.fromRGB(r.colour[1], r.colour[2], r.colour[3]) else Look.WHITE
end

function Look.font(bold: boolean?): Font
	return Font.new("rbxasset://fonts/families/GothamSSm.json", if bold then Enum.FontWeight.Bold else Enum.FontWeight.Medium)
end

function Look.round(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

function Look.panel(parent: Instance, name: string, transparency: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = Look.INK
	f.BackgroundTransparency = transparency or 0.25
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

function Look.text(parent: Instance, name: string, size: number, bold: boolean?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.FontFace = Look.font(bold)
	t.TextSize = size
	t.TextColor3 = Look.WHITE
	t.Text = ""
	t.Size = UDim2.new(1, 0, 0, size + 6)
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Parent = parent
	return t
end

function Look.outline(t: TextLabel | TextButton, thick: number?)
	local s = Instance.new("UIStroke")
	s.Color = Look.INK
	s.Thickness = thick or 1.5
	s.Transparency = 0.25
	s.Parent = t
end

return Look
