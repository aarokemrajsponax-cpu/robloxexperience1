--!strict
-- Short notices that slide in under the top of the screen and go again: money in, a level gained,
-- not enough money.

local Look = require(script.Parent.Look)

local Toasts = {}

type Toast = { frame: Frame, age: number, life: number, high: number }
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
	local line = if small then 32 else 42
	local size = if small then 16 else 21
	local long, room = #text * size * 0.56, if icon then line + 30 else 34
	local rows = math.clamp(math.ceil(long * 1.06 / (most - room)), 1, 3)
	local high = line + (rows - 1) * (size + 2)
	local wide = math.min(long + room, most)
	local f = Look.box(g, "Toast", UDim2.fromOffset(wide, high), nil, Look.INK, 0.08)
	f.AnchorPoint = Vector2.new(0.5, 0)
	f:SetAttribute("Text", text)
	Look.round(f, if high > line then 16 else -1)
	Look.edge(f, colour or Look.WHITE, 2.5)
	local t = Look.text(f, "Text", size, true, colour)
	t.Text = text
	t.TextWrapped = high > line
	t.Size = UDim2.new(1, if icon then -line - 20 else -24, 1, 0)
	t.Position = UDim2.fromOffset(if icon then line + 2 else 12, 0)
	if icon then
		icon(Look.box(f, "IconBox", UDim2.fromOffset(line, line), UDim2.new(0, 4, 0.5, -line / 2)))
	end
	table.insert(list, { frame = f, age = 0, life = life or 2.4, high = high })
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
		t.frame.Position = UDim2.new(0.5, 0, 0, top - (1 - x) ^ 2 * 60 - (1 - off) * 30)
		top += t.high + (if small then 6 else 8)
	end
end

return Toasts
