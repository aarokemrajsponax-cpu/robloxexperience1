--!strict
-- The window every menu opens in: a navy header on a pale sheet, over the game, dimmed. One at a
-- time. It pops in, and closes by its cross or by pressing outside it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Hud = require(script.Parent.Hud)
local Look = require(script.Parent.Look)

local Panel = {}

export type Window = { name: string, body: Frame, head: Frame, wide: number, high: number, small: boolean }

local gui: ScreenGui? = nil
local screen = Vector2.new(1280, 720)
local open: { window: Window, scale: UIScale, shade: TextButton, age: number }? = nil

Panel.onClose = function() end

function Panel.mount(parent: Instance, size: Vector2)
	screen = size
	local g = Instance.new("ScreenGui")
	g.Name = "Panel"
	g.ResetOnSpawn = false
	g.DisplayOrder = 20
	g.Parent = parent
	gui = g
end

function Panel.current(): string?
	return if open then open.window.name else nil
end

function Panel.close()
	local o = open
	if o then
		open = nil
		o.shade:Destroy()
		Look.sound("close")
		Panel.onClose()
	end
end

-- `most`: no taller than this.
function Panel.show(name: string, title: string, icon: string, colour: Color3, most: number?): Window?
	local g = gui
	if not g then
		return nil
	end
	if open then
		open.shade:Destroy()
		open = nil
	end
	Look.sound("open")
	local small = math.min(screen.X, screen.Y) < 500
	local wide, high = math.min(900, screen.X - 28), math.min(most or 580, screen.Y - 58 - 14)
	-- (The dimmed game behind it: pressing that closes it too.)
	local shade = Instance.new("TextButton")
	shade.Name = "Shade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = Look.INK
	shade.BackgroundTransparency = 0.45
	shade.BorderSizePixel = 0
	shade.Size = UDim2.new(1, 0, 1, 120)
	shade.Position = UDim2.fromOffset(0, -60)
	shade.Parent = g
	shade.Activated:Connect(Panel.close)
	local sheet = Instance.new("TextButton") -- (so a press on the window doesn't go through it)
	sheet.Name = "Window"
	sheet.Text = ""
	sheet.AutoButtonColor = false
	sheet.BorderSizePixel = 0
	sheet.BackgroundColor3 = Color3.fromRGB(236, 238, 246)
	sheet.Size = UDim2.fromOffset(wide, high)
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	sheet.Position = UDim2.new(0.5, 0, 0.5, 0)
	sheet.Parent = shade
	Look.round(sheet, 22)
	Look.edge(sheet, Look.INK, 4)
	local scale = Instance.new("UIScale")
	scale.Parent = sheet
	local top = if small then 44 else 60
	local head = Look.box(sheet, "Head", UDim2.new(1, 0, 0, top), nil, colour)
	Look.round(head, 20)
	local foot = Look.box(head, "Foot", UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 1, -22), colour)
	foot.ZIndex = 0
	local line = Look.box(sheet, "Line", UDim2.new(1, 0, 0, 4), UDim2.fromOffset(0, top - 4), Palette.shade(colour, -0.28))
	line.ZIndex = 2
	local box = Look.box(head, "IconBox", UDim2.fromOffset(top + 4, top + 4), UDim2.fromOffset(10, -4))
	Hud.icon(box, icon)
	local t = Look.text(head, "Title", if small then 22 else 32, true)
	t.Text = title
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position = UDim2.fromOffset(top + 22, 0)
	t.Size = UDim2.new(0.5, 0, 1, 0)
	Look.outline(t, 3)
	local cross, x = Look.button(head, "Close", UDim2.fromOffset(top - 10, top - 10), Look.BAD, "X", if small then 20 else 28, Panel.close)
	cross.AnchorPoint = Vector2.new(1, 0.5)
	cross.Position = UDim2.new(1, -8, 0.5, 0)
	local _ = x
	local edge = if small then 10 else 16
	local body = Look.box(sheet, "Body", UDim2.new(1, -edge * 2, 1, -top - edge * 2), UDim2.fromOffset(edge, top + edge))
	local window: Window = { name = name, body = body, head = head, wide = wide - edge * 2, high = high - top - edge * 2, small = small }
	open = { window = window, scale = scale, shade = shade, age = 0 }
	return window
end

function Panel.step(dt: number)
	local o = open
	if o and o.age < 0.3 then
		o.age += dt
		local x = math.clamp(o.age / 0.22, 0, 1) - 1
		o.scale.Scale = math.max(0.1, 1 + 2.4 * x ^ 3 + 1.4 * x ^ 2)
		o.shade.BackgroundTransparency = 1 - 0.55 * math.clamp(o.age / 0.2, 0, 1)
	end
end

return Panel
