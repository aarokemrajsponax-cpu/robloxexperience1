--!strict
-- The marks that say "this one": a ring beating round the button to press next, with an arrow hopping over
-- it, and an arrow at the edge of the screen that points at whatever's off it. All in the one yellow, like
-- the arrows on the ground (Views/Trail), so that wherever somebody new sees it, it means the same thing.
-- And, over the thing itself, the key to press for it, like the ones every Roblox game has.
-- It draws only what it's given.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Look = require(script.Parent.Look)

local Cue = {}
Cue.calm = false

local YELLOW = Color3.fromRGB(255, 212, 60)
Cue.YELLOW = YELLOW -- (UI/Glow's as well)

-- An arrow pointing down, `size` high, drawn with three thick strokes on three thicker dark ones. Turn it by
-- its Rotation. (Its middle is its middle: AnchorPoint is set for that.)
function Cue.arrow(parent: Instance, name: string, size: number): Frame
	local f = Look.box(parent, name, UDim2.fromOffset(size, size))
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	local thick, rim = size * 0.2, size * 0.075
	local arm = size * 0.56
	for layer = 1, 2 do
		local grow = if layer == 1 then rim * 2 else 0
		local colour = if layer == 1 then Look.INK else YELLOW
		local shaft = Look.box(f, "Shaft", UDim2.fromOffset(thick + grow, size * 0.72 + grow), UDim2.fromScale(0.5, 0.42), colour)
		shaft.AnchorPoint = Vector2.new(0.5, 0.5)
		shaft.ZIndex = layer
		Look.round(shaft, -1)
		for _, s in { -1, 1 } do
			local bar = Look.box(f, "Head", UDim2.fromOffset(thick + grow, arm + grow), UDim2.new(0.5, s * (arm - thick) / 2 * 0.7071, 0.86, -(arm - thick) / 2 * 0.7071 - thick * 0.1), colour)
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Rotation = s * 45
			bar.ZIndex = layer
			Look.round(bar, -1)
		end
	end
	return f
end

---------------------------------------------------------------------------------------------------
-- On a button
---------------------------------------------------------------------------------------------------
type Mark = { ring: Frame, edge: UIStroke, wave: Frame, wake: UIStroke, arrow: Frame, size: number }
local marks: { [GuiObject]: Mark } = setmetatable({}, { __mode = "k" }) :: any

local function make(button: GuiObject, size: number, round: boolean): Mark
	local rings: { Frame }, edges: { UIStroke } = {}, {}
	for k = 1, 2 do
		local r = Look.box(button, if k == 1 then "CueRing" else "CueWave", UDim2.new(1, 12, 1, 12), UDim2.fromScale(0.5, 0.5))
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.ZIndex = 8
		Look.round(r, if round then -1 else 20)
		rings[k], edges[k] = r, Look.edge(r, YELLOW, if k == 1 then size * 0.1 else size * 0.07)
	end
	local a = Cue.arrow(button, "CueArrow", size)
	a.ZIndex = 9
	return { ring = rings[1], edge = edges[1], wave = rings[2], wake = edges[2], arrow = a, size = size }
end

-- Every frame, for a button that may want it. `side`: which side of it the arrow's on ("top", unless there's
-- something there). `round`: a round button.
function Cue.on(button: GuiObject, on: boolean, now: number, small: boolean, side: ("top" | "left" | "right" | "none")?, round: boolean?)
	local m = marks[button]
	if not on then
		if m and m.ring.Visible then
			m.ring.Visible, m.wave.Visible, m.arrow.Visible = false, false, false
		end
		return
	end
	if not m then
		m = make(button, if small then 40 else 58, round == true)
		marks[button] = m
	end
	local mark = m :: Mark
	local beat = if Cue.calm then 0.5 else 0.5 + 0.5 * math.sin(now * 6)
	mark.ring.Visible, mark.wave.Visible, mark.arrow.Visible = true, not Cue.calm, side ~= "none"
	mark.ring.Size = UDim2.new(1, 10 + beat * 7, 1, 10 + beat * 7)
	mark.edge.Color = YELLOW:Lerp(Look.WHITE, beat * 0.4)
	-- (And one going outwards from it, over and over.)
	local out = (now * 1.1) % 1
	mark.wave.Size = UDim2.new(1, 14 + out * 34, 1, 14 + out * 34)
	mark.wake.Transparency = 0.15 + out * 0.85
	-- (The arrow drops onto it and springs back up.)
	local hop = if Cue.calm then 4 else math.abs(math.sin(now * 5)) * (if small then 9 else 14)
	local far = mark.size * 0.5 + 9 + hop
	if side == "left" then
		mark.arrow.Position, mark.arrow.Rotation = UDim2.new(0, -far, 0.5, 0), -90
	elseif side == "right" then
		mark.arrow.Position, mark.arrow.Rotation = UDim2.new(1, far, 0.5, 0), 90
	else
		mark.arrow.Position, mark.arrow.Rotation = UDim2.new(0.5, 0, 0, -far), 0
	end
end
-- (For tests, and for whoever draws round it.) Is this button marked now?
function Cue.marked(button: GuiObject): boolean
	local m = marks[button]
	return m ~= nil and m.ring.Visible
end

---------------------------------------------------------------------------------------------------
-- At the edge of the screen
---------------------------------------------------------------------------------------------------
local gui: ScreenGui? = nil
local pin: Frame? = nil
local arrow: Frame? = nil
local small = false
local room = Vector2.new(1280, 662)
local seen = 0 -- how much of it is there, 0 to 1
local spot = Vector2.new(0, 0)

function Cue.mount(parent: Instance, screen: Vector2)
	Cue.unmount()
	small = math.min(screen.X, screen.Y) < 500
	local own, g = Look.gui(parent, "Cue", 4)
	gui = own
	room = if own.AbsoluteSize.X > 0 then own.AbsoluteSize / Look.scale else screen - Vector2.new(0, 58 / Look.scale)
	local size = if small then 54 else 78
	local p = Look.box(g, "Edge", UDim2.fromOffset(size, size), nil, Look.INK, 0.35)
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.Visible = false
	Look.round(p, -1)
	Look.edge(p, YELLOW, if small then 2.5 else 3.5)
	pin = p
	local a = Cue.arrow(p, "Arrow", size * 0.66)
	a.Position = UDim2.fromScale(0.5, 0.5)
	arrow = a
	seen = 0
end
function Cue.unmount()
	if gui then
		gui:Destroy()
	end
	gui, pin, arrow = nil, nil, nil
end

-- Where on the screen's edge, and which way round, for a place in the world. nil: it can be seen, so it
-- needs no arrow. (Worked out from the camera, so that it can be checked without a game running.)
function Cue.aim(camera: CFrame, fov: number, view: Vector2, at: Vector3): (Vector2?, number)
	local p = camera:PointToObjectSpace(at)
	local up = math.tan(math.rad(fov) / 2)
	local across = up * view.X / math.max(1, view.Y)
	if p.Z < -1 then
		local x, y = p.X / (across * -p.Z), p.Y / (up * -p.Z)
		if math.abs(x) < 0.94 and y < 0.92 and y > -0.9 then
			return nil, 0
		end
	end
	-- (What's behind them is round to one side: never "up", and "down" only when it's right behind.)
	local dx, dy = p.X, -p.Y * 0.6
	if p.Z > -1 then
		dy = math.max(0, p.Z) * (if math.abs(p.X) < p.Z * 0.4 then 1 else 0.15)
	end
	local way = Vector2.new(dx, dy)
	way = if way.Magnitude < 0.01 then Vector2.new(0, 1) else way.Unit
	-- (Out along it from the middle, to a box a little inside the edges.)
	local box = Vector2.new(0.93, 0.62)
	local k = math.min(if math.abs(way.X) > 0.001 then box.X / math.abs(way.X) else math.huge, if math.abs(way.Y) > 0.001 then box.Y / math.abs(way.Y) else math.huge)
	return Vector2.new(way.X * k, way.Y * k), math.deg(math.atan2(way.Y, way.X))
end

-- Every frame. `at`: what it's to point at; nil: nothing.
function Cue.edge(now: number, dt: number, camera: Camera?, at: Vector3?)
	local p, a = pin, arrow
	if not p or not a then
		return
	end
	local to: Vector2?, turn = nil, 0
	if camera and at then
		to, turn = Cue.aim(camera.CFrame, camera.FieldOfView, camera.ViewportSize, at)
	end
	seen = math.clamp(seen + (if to then dt else -dt) * 7, 0, 1)
	p.Visible = seen > 0.02
	if to then
		spot = Vector2.new((to.X + 1) / 2 * room.X, (to.Y + 1) / 2 * room.Y)
		local out = if Cue.calm then 0 else math.abs(math.sin(now * 5)) * (if small then 5 else 8)
		local r = math.rad(turn)
		p.Position = UDim2.fromOffset(spot.X + math.cos(r) * out, spot.Y + math.sin(r) * out)
		-- (Drawn pointing down.)
		a.Rotation = turn - 90
	end
	if p.Visible then
		local size = (if small then 54 else 78) * (0.4 + 0.6 * seen)
		p.Size = UDim2.fromOffset(size, size)
	end
end
-- (For tests.)
function Cue.edging(): boolean
	return pin ~= nil and pin.Visible
end

---------------------------------------------------------------------------------------------------
-- Over the thing itself: which key, and what it does
---------------------------------------------------------------------------------------------------
type Tag = { part: BasePart, gui: BillboardGui, box: Frame, key: TextLabel, cap: Frame, word: TextLabel, scale: UIScale, says: string, age: number }
local tag: Tag? = nil

local function tagged(): Tag
	local part = Kit.block(Workspace, "CueTag", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, -440, 0), YELLOW, { fade = 1, shadow = false })
	local g = Instance.new("BillboardGui")
	g.Name = "Tag"
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Size = UDim2.fromOffset(260, 60)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Adornee = part
	g.Parent = part
	local box = Look.box(g, "Box", UDim2.fromOffset(200, 48), UDim2.fromScale(0.5, 0.5), Look.INK, 0.12)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	Look.round(box, 14)
	Look.edge(box, YELLOW, 3)
	local cap = Look.box(box, "Cap", UDim2.fromOffset(40, 36), UDim2.new(0, 6, 0.5, 0), Look.WHITE)
	cap.AnchorPoint = Vector2.new(0, 0.5)
	Look.round(cap, 9)
	Look.edge(cap, Look.INK, 2)
	local key = Look.text(cap, "Key", 22, true, Look.INK)
	key.Size = UDim2.fromScale(1, 1)
	local word = Look.text(box, "Word", 25, true, YELLOW)
	word.TextXAlignment = Enum.TextXAlignment.Left
	local scale = Instance.new("UIScale")
	scale.Parent = box
	return { part = part, gui = g, box = box, key = key, cap = cap, word = word, scale = scale, says = "", age = 0 }
end

-- Every frame. `at`: where it hangs; nil: nowhere.
function Cue.tag(now: number, dt: number, at: Vector3?, key: string?, word: string?)
	local t = tag
	if not at or not key or not word then
		if t and t.gui.Enabled then
			t.gui.Enabled = false
			t.says = ""
		end
		return
	end
	if not t or not t.part.Parent then
		t = tagged()
		tag = t
	end
	local on = t :: Tag
	on.gui.Enabled = true
	on.part.CFrame = CFrame.new(at)
	local says = key .. word
	if says ~= on.says then
		on.says, on.age = says, 0
		on.key.Text, on.word.Text = key, word
		local cap = math.max(38, Look.wide(key, 22, true) + 18)
		local wide = Look.wide(word, 25, true) + 6
		on.cap.Size = UDim2.fromOffset(cap, 36)
		on.word.Position, on.word.Size = UDim2.fromOffset(cap + 16, 0), UDim2.new(0, wide, 1, 0)
		on.box.Size = UDim2.fromOffset(cap + wide + 28, 48)
	end
	on.age += dt
	on.scale.Scale = (if on.age < 0.18 then 0.4 + on.age / 0.18 * 0.7 elseif on.age < 0.26 then 1.1 - (on.age - 0.18) / 0.08 * 0.1 else 1) * (if Cue.calm then 1 else 1 + math.max(0, math.sin(now * 6)) * 0.07)
	-- (The key goes down and comes back up, as somebody's finger would do it.)
	on.cap.Position = UDim2.new(0, 6, 0.5, if not Cue.calm and now * 1.6 % 1 < 0.22 then 3 else 0)
end
-- (For tests.) What it says now.
function Cue.tagSays(): string?
	local t = tag
	return if t and t.gui.Enabled then t.key.Text .. " " .. t.word.Text else nil
end

return Cue
