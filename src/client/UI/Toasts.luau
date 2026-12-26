--!strict
-- Short notices that slide in under the top of the screen and go again: money in, a level gained,
-- not enough money.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Look)

local Toasts = {}

type Toast = { frame: Frame, scale: UIScale, age: number, life: number, high: number }
local list: { Toast } = {}
local gui: ScreenGui? = nil
local stage: GuiBase2d? = nil
local small = false
local most = 620 -- as wide as one gets; a longer notice takes two lines
local down = 0 -- how far below their usual place they are

function Toasts.mount(parent: Instance, screen: Vector2)
	small = math.min(screen.X, screen.Y) < 500
	most = math.min(if small then 420 else 620, screen.X - 40)
	if gui then
		gui:Destroy()
		table.clear(list)
	end
	gui, stage = Look.gui(parent, "Toasts", 30)
end

function Toasts.show(text: string, colour: Color3?, icon: ((Instance) -> ())?, life: number?)
	local g = stage
	if not g then
		return
	end
	-- (The same thing twice running just stays up longer.)
	local last = list[#list]
	if last and last.frame:GetAttribute("Text") == text and last.age < last.life then
		last.age = math.min(last.age, 0.3)
		return
	end
	local line = if small then 38 else 50
	local size = if small then 18 else 24
	local long, room = #text * size * 0.56, if icon then line + 34 else (if small then 56 else 72)
	local rows = math.clamp(math.ceil(long * 1.06 / (most - room)), 1, 3)
	local high = line + (rows - 1) * (size + 2)
	local wide = math.min(long + room, most)
	local f = Look.box(g, "Toast", UDim2.fromOffset(wide, high), nil, Look.NIGHTEST, 0.02)
	f.AnchorPoint = Vector2.new(0.5, 0)
	f:SetAttribute("Text", text)
	Look.round(f, if high > line then 16 else -1)
	Look.edge(f, colour or Look.WHITE, 3)
	local scale = Instance.new("UIScale")
	scale.Parent = f
	-- (White words, always: what kind of news it is, the edge and the mark say in their colour.)
	local t = Look.text(f, "Text", size, true, Look.WHITE)
	Look.outline(t, 1.5)
	if not icon then
		-- What kind of news it is: done (a tick), not now (a !), or just news (a spark).
		local across = if small then 22 else 28
		local mark = Look.box(f, "Mark", UDim2.fromOffset(across, across), UDim2.new(0, if small then 9 else 12, 0.5, 0), colour or Look.WHITE)
		mark.AnchorPoint = Vector2.new(0, 0.5)
		Look.round(mark, -1)
		local function stroke(name: string, w: number, h: number, x: number, y: number, turn: number)
			local s = Look.box(mark, name, UDim2.fromScale(w, h), UDim2.fromScale(x, y), if colour == Palette.Red then Look.WHITE else Look.INK)
			s.AnchorPoint = Vector2.new(0.5, 0.5)
			s.Rotation = turn
			Look.round(s, if h > 0.3 and w > 0.3 then 3 else -1)
		end
		if colour == Palette.Red then
			stroke("Top", 0.17, 0.4, 0.5, 0.4, 0)
			stroke("Dot", 0.18, 0.18, 0.5, 0.75, 0)
		elseif colour == Palette.Lime then
			stroke("Short", 0.32, 0.16, 0.35, 0.58, 45)
			stroke("Long", 0.56, 0.16, 0.57, 0.5, -48)
		else
			stroke("Spark", 0.4, 0.4, 0.5, 0.5, 45)
		end
	end
	t.Text = text
	t.TextWrapped = high > line
	t.Size = UDim2.new(1, if icon then -line - 20 else (if small then -48 else -62), 1, 0)
	t.Position = UDim2.fromOffset(if icon then line + 4 else (if small then 34 else 46), 0)
	if icon then
		icon(Look.box(f, "IconBox", UDim2.fromOffset(line, line), UDim2.new(0, 4, 0.5, -line / 2)))
	end
	table.insert(list, { frame = f, scale = scale, age = 0, life = life or math.clamp(1.6 + #text * 0.03, 2.4, 4.5), high = high })
	if #list > 3 then
		list[1].frame:Destroy()
		table.remove(list, 1)
	end
end

-- `under`: how far down the screen the big notice reaches, when there is one. They go below it.
function Toasts.step(dt: number, under: number?)
	for k = #list, 1, -1 do
		local t = list[k]
		t.age += dt
		if t.age > t.life then
			t.frame:Destroy()
			table.remove(list, k)
		end
	end
	local top = if small then 88 else 124
	local want = if under then math.max(0, under + 10 - top) else 0
	down = if #list == 0 then want else down + (want - down) * math.min(1, dt * 14)
	top += down
	for _, t in list do
		local x = math.clamp(t.age / 0.22, 0, 1)
		local off = math.clamp((t.life - t.age) / 0.2, 0, 1)
		t.frame.Position = UDim2.new(0.5, 0, 0, top - (1 - x) ^ 2 * 40 - (1 - off) * 24)
		-- (A small swell as it lands, so it's noticed.)
		t.scale.Scale = (0.8 + 0.2 * x + math.sin(x * math.pi) * 0.07) * (0.85 + 0.15 * off)
		top += t.high + (if small then 6 else 8)
	end
end

return Toasts
