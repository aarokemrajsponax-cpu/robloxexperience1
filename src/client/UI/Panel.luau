--!strict
-- The window every menu opens in: a violet header on a deep violet sheet, over the game, dimmed. One at a
-- time. It pops in, and out again by its cross or by pressing outside it; from one straight to
-- another, only what's in it changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Hud = require(script.Parent.Hud)
local Look = require(script.Parent.Look)

local Panel = {}

export type Window = { name: string, body: Frame, head: Frame, wide: number, high: number, small: boolean }

local gui: ScreenGui? = nil
local stage: GuiBase2d? = nil
local screen = Vector2.new(1280, 720)
local open: { window: Window, scale: UIScale, shade: TextButton, age: number, swap: boolean }? = nil
local GO = 0.13 -- seconds to close
local going: { shade: TextButton, scale: UIScale, age: number }? = nil

Panel.onClose = function() end

function Panel.mount(parent: Instance, size: Vector2)
	if gui then
		gui:Destroy()
	end
	screen = size
	gui, stage = Look.gui(parent, "Panel", 20)
	open, going = nil, nil
end

-- What's in the window that's open: a part of it, by the names on the way down ("Stage/Get").
function Panel.find(path: string): GuiObject?
	local at: Instance? = if open then open.window.body else nil
	for _, name in string.split(path, "/") do
		at = if at then (if name == "Head" then (at.Parent :: Instance):FindFirstChild("Head") else at:FindFirstChild(name)) else nil
	end
	return if at and at:IsA("GuiObject") then at else nil
end
function Panel.current(): string?
	return if open then open.window.name else nil
end

-- `quiet`: something bigger is about to be heard.
function Panel.close(quiet: boolean?)
	local o = open
	if o then
		open = nil
		if going then
			going.shade:Destroy()
		end
		-- (Out of the way at once for anything looking for a menu; it's only the picture that lingers.)
		o.shade.Name = "Going"
		o.shade.Active = false
		going = { shade = o.shade, scale = o.scale, age = 0 }
		if quiet ~= true then
			Look.sound("close")
		end
		Panel.onClose()
	end
end

-- How tall what's pressed in the header is. (44: a thumb.)
function Panel.key(small: boolean): number
	return if small then 44 else 46
end

-- `most`: no taller than this; `across`: no wider.
function Panel.show(name: string, title: string, icon: string, most: number?, across: number?): Window?
	local g = stage
	if not g then
		return nil
	end
	local swap = open ~= nil
	if open then
		open.shade:Destroy()
		open = nil
	end
	Look.sound(if swap then "click" else "open")
	local small = math.min(screen.X, screen.Y) < 500
	local wide, high = math.min(across or 900, screen.X - 28), math.min(most or 580, screen.Y - 58 - (if small then 10 else 14))
	-- (The dimmed game behind it: pressing that closes it too.)
	local shade = Instance.new("TextButton")
	shade.Name = "Shade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = Look.INK
	shade.BackgroundTransparency = if swap then 0.45 else 1
	shade.BorderSizePixel = 0
	shade.Size = UDim2.new(1, 0, 1, 120)
	shade.Position = UDim2.fromOffset(0, -60)
	shade.Parent = g
	shade.Activated:Connect(function()
		if shade.Active then
			Panel.close()
		end
	end)
	local sheet = Instance.new("TextButton") -- (so a press on the window doesn't go through it)
	sheet.Name = "Window"
	sheet.Text = ""
	sheet.AutoButtonColor = false
	sheet.BorderSizePixel = 0
	sheet.BackgroundColor3 = Look.WHITE
	sheet.Size = UDim2.fromOffset(wide, high)
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	sheet.Position = UDim2.new(0.5, 0, 0.5, 0)
	sheet.Parent = shade
	Look.round(sheet, 22)
	Look.shade(sheet, Look.NIGHT, Look.NIGHTEST)
	Look.edge(sheet, Look.INK, 4)
	local scale = Instance.new("UIScale")
	scale.Scale = if swap then 0.96 else 0.1
	scale.Parent = sheet
	local top = if small then 52 else 62 -- (room for a thumb on what's in it)
	local head = Look.box(sheet, "Head", UDim2.new(1, 0, 0, top), nil, Look.WHITE)
	Look.round(head, 20)
	local high_, low = Palette.shade(Look.VIOLET, 0.12), Palette.shade(Look.VIOLET, -0.32)
	Look.shade(head, high_, low)
	-- (Square where it meets the sheet, in the colour it has got to by there.)
	local foot = Look.box(sheet, "Foot", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, top - 22), Look.WHITE)
	foot.ZIndex = 0
	Look.shade(foot, high_:Lerp(low, 1 - 22 / top), low)
	local line = Look.box(sheet, "Line", UDim2.new(1, 0, 0, 3), UDim2.fromOffset(0, top - 3), Look.INK)
	line.ZIndex = 2
	-- (The picture stands up out of the window.)
	local art = top + (if small then 14 else 20)
	local box = Look.box(head, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0, 6, 1, 2))
	box.AnchorPoint = Vector2.new(0, 1)
	box.ZIndex = 3
	Hud.icon(box, icon)
	local t = Look.text(head, "Title", if small then 23 else 32, true)
	t.Text = title
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position = UDim2.fromOffset(art + 12, 0)
	t.Size = UDim2.new(0.5, -art, 1, -4)
	Look.outline(t, 3)
	local cross = Look.button(head, "Close", UDim2.fromOffset(Panel.key(small), Panel.key(small)), Look.BAD, "X", if small then 20 else 26, function()
		Panel.close()
	end)
	cross.AnchorPoint = Vector2.new(1, 0.5)
	cross.Position = UDim2.new(1, -8, 0.5, -2)
	local edge = if small then 10 else 16
	local body = Look.box(sheet, "Body", UDim2.new(1, -edge * 2, 1, -top - edge * 2), UDim2.fromOffset(edge, top + edge))
	local window: Window = { name = name, body = body, head = head, wide = wide - edge * 2, high = high - top - edge * 2, small = small }
	open = { window = window, scale = scale, shade = shade, age = 0, swap = swap }
	return window
end

function Panel.step(dt: number)
	local o = open
	if o and o.age < 0.3 then
		o.age += dt
		if o.swap then
			o.scale.Scale = 1 - 0.04 * (1 - math.clamp(o.age / 0.12, 0, 1)) ^ 2
		else
			local x = math.clamp(o.age / 0.22, 0, 1) - 1
			o.scale.Scale = math.max(0.1, 1 + 2.4 * x ^ 3 + 1.4 * x ^ 2)
			o.shade.BackgroundTransparency = 1 - 0.55 * math.clamp(o.age / 0.2, 0, 1)
		end
	end
	local g = going
	if g then
		g.age += dt
		local x = math.clamp(g.age / GO, 0, 1)
		g.scale.Scale = math.max(0.02, 1 - x * x)
		g.shade.BackgroundTransparency = 0.45 + 0.55 * x
		if x >= 1 then
			g.shade:Destroy()
			going = nil
		end
	end
end

return Panel
