--!strict
-- A closer look: the picture of a pet, a weapon or a pair of wings, as the thing itself in 3D. Drag it to
-- turn it round; let go and it goes on turning, slowly. Only ever one at a time, and it's still there, and
-- still turned the way they left it, when the menu it's in is drawn again.

local Look = require(script.Parent.Look)

local Turner = {}

type Build = (world: WorldModel) -> ()
type Live = {
	key: string,
	view: ViewportFrame,
	camera: Camera,
	middle: Vector3,
	far: number,
	turn: number, -- round it, in radians
	tip: number, -- and from how high
	spin: number, -- how fast it's going round by itself
	held: Vector3?, -- where the finger or the mouse was, while it's held
	turned: boolean, -- they've found out how
}
local live: Live? = nil

local LENS, IDLE, EACH = 28, 0.45, 0.011 -- `EACH`: a turn, for each dot dragged

local function aim(l: Live)
	local from = CFrame.new(l.middle) * CFrame.Angles(0, l.turn, 0) * CFrame.Angles(-l.tip, 0, 0) * Vector3.new(0, 0, -l.far)
	l.camera.CFrame = CFrame.lookAt(from, l.middle)
end

-- Far enough back that nothing's cut off, however it's turned.
local function make(key: string, build: Build): Live
	local view = Look.model(Instance.new("Folder"), "Closer", build, Vector3.new(0, 0, -10), Vector3.zero, LENS)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	local spots: { Vector3 } = {}
	for _, p in view:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local half = p.Size / 2
			for k = 0, 7 do
				local at = p.CFrame * Vector3.new(if k % 2 == 0 then half.X else -half.X, if k // 2 % 2 == 0 then half.Y else -half.Y, if k // 4 == 0 then half.Z else -half.Z)
				low, high = low:Min(at), high:Max(at)
				table.insert(spots, at)
			end
		end
	end
	local middle = if #spots > 0 then (low + high) / 2 else Vector3.zero
	local across = 0.5
	for _, at in spots do
		across = math.max(across, (at - middle).Magnitude)
	end
	local l: Live = {
		key = key,
		view = view,
		camera = view:FindFirstChildOfClass("Camera") :: Camera,
		middle = middle,
		far = across * 0.94 / math.sin(math.rad(LENS / 2)),
		turn = 0.27,
		tip = 0.09,
		spin = IDLE,
		held = nil,
		turned = false,
	}
	aim(l)
	return l
end

-- Puts the live one into this box, in place of the picture that's in it.
local function put(l: Live, box: GuiObject)
	for _, c in box:GetChildren() do
		if c:IsA("GuiObject") and c.Name ~= "Turn" then
			c.Visible = c.Name == "Back"
		end
	end
	-- (Bigger than a little picture was: it has nothing round it to keep clear of.)
	local more = if box.Size.Y.Scale == 0 and box.Size.Y.Offset < 90 then 1.25 else 1.04
	l.view.ZIndex = 3
	l.view.AnchorPoint = Vector2.new(0.5, 0.5)
	l.view.Position = UDim2.fromScale(0.5, 0.5)
	l.view.Size = UDim2.fromScale(more, more)
	l.view.Parent = box
	local pad = box:FindFirstChild("Turn")
	local tag = pad and pad:FindFirstChild("Tag")
	if tag and tag:IsA("GuiObject") then
		tag.Visible = false
	end
end

-- What's in `box` can be turned from now on. `key`: what it is, so the same thing is known again. `small`: on a phone.
-- `bare`: nothing said about it (there are others beside it that say so). (Something called "Back" in the box is
-- only there while it's in 3D: to cover a picture that's behind the box.)
function Turner.add(box: GuiObject, key: string, small: boolean, build: Build, bare: boolean?)
	local pad = Instance.new("TextButton")
	pad.Name = "Turn"
	pad.Text = ""
	pad.AutoButtonColor = false
	pad.BackgroundTransparency = 1
	pad.Size = UDim2.fromScale(1, 1)
	pad.ZIndex = 8
	pad.Parent = box
	if not bare then
		local wide, high = if small then 28 else 36, if small then 18 else 22
		local tag = Look.box(pad, "Tag", UDim2.fromOffset(wide, high), UDim2.new(0, 4, 1, -4), Look.NIGHTEST, 0.3)
		tag.AnchorPoint = Vector2.new(0, 1)
		Look.round(tag, -1)
		Look.edge(tag, Look.LIGHT, 1, 0.5)
		local t = Look.text(tag, "Says", if small then 12 else 14, true)
		t.Size = UDim2.fromScale(1, 1)
		t.Text = "3D"
	end
	pad.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		local l = live
		if not l or l.key ~= key then
			Look.sound("click")
			Turner.clear()
			l = make(key, build)
			live = l
			put(l :: Live, box)
		end
		(l :: Live).held = input.Position
	end)
	pad.InputChanged:Connect(function(input: InputObject)
		local l = live
		local was = if l and l.key == key then l.held else nil
		if l and was and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local by = input.Position - was
			l.held = input.Position
			l.turn -= by.X * EACH
			l.tip = math.clamp(l.tip + by.Y * EACH * 0.7, -0.5, 1)
			l.spin = math.clamp(-by.X * EACH * 30, -7, 7)
			l.turned = l.turned or by.Magnitude > 2
			aim(l)
		end
	end)
	pad.InputEnded:Connect(function(input: InputObject)
		local l = live
		if l and l.key == key and l.held and input.UserInputType ~= Enum.UserInputType.Keyboard then
			l.held = nil
		end
	end)
	local l = live
	if l and l.key == key and not l.view:FindFirstAncestorOfClass("ScreenGui") then
		put(l, box)
	end
end

-- The menu it's in is about to be drawn again: take it out first...
function Turner.keep()
	if live then
		live.view.Parent = nil
	end
end
-- ...and if nothing there wanted it back, it's finished with.
function Turner.tidy()
	if live and live.view.Parent == nil then
		Turner.clear()
	end
end
function Turner.clear()
	local l = live
	live = nil
	if l then
		-- (The picture it was in place of.)
		local box = l.view.Parent
		l.view:Destroy()
		if box then
			for _, c in box:GetChildren() do
				if c:IsA("GuiObject") then
					c.Visible = c.Name ~= "Back"
				end
			end
			local pad = box:FindFirstChild("Turn")
			local tag = pad and pad:FindFirstChild("Tag")
			if tag and tag:IsA("GuiObject") then
				tag.Visible = true
			end
		end
	end
end
function Turner.on(): string?
	return if live then live.key else nil
end

function Turner.step(dt: number)
	local l = live
	if not l or l.held then
		return
	end
	-- (The push they gave it dies away, down to a slow turn the same way.)
	local to = if l.spin < 0 then -IDLE else IDLE
	l.spin += (to - l.spin) * math.min(1, dt * 2.6)
	l.turn = (l.turn + l.spin * dt) % (math.pi * 2)
	aim(l)
end

return Turner
