--!strict
-- What's inside a cocoon that's opening, against the light: the black shape of one pet after another,
-- with its edge lit, in the middle of a glow. Its drawn picture where there is one (Shared/Art), and the
-- model itself until then. Controllers/Reveal says which and when, and where on the screen the cocoon is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Art = require(ReplicatedStorage.Shared.Art)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pet = require(ReplicatedStorage.Shared.Models.Pet)
local Look = require(script.Parent.Look)

local Shape = {}

local BLACK = Color3.new(0, 0, 0)
local RIM = 1.07 -- how much bigger the lit edge behind it is

-- (A picture or a little 3D view: both are tinted and faded the same way.)
type Drawn = { id: string, frame: Frame, front: any, rim: any }
local holder: Frame? = nil
local size: UIScale? = nil
local glow: any = nil
local ready: { [string]: Drawn } = {}
local now_: Drawn? = nil
local colour = Palette.White
local gild: Color3? = nil
local age, seen, dim = 0, 0, 0
local wide = 300

function Shape.mount(g: GuiBase2d, small: boolean)
	table.clear(ready) -- (what was on the last screen went with it)
	now_ = nil
	wide = if small then 118 else 226
	local h = Look.box(g, "Shape", UDim2.fromOffset(wide, wide), UDim2.fromScale(0.5, 0.42))
	h.AnchorPoint = Vector2.new(0.5, 0.5)
	h.ZIndex = 2
	h.Visible = false
	holder = h
	local s = Instance.new("UIScale")
	s.Parent = h
	size = s
	-- (The light it stands against.)
	local light: any = Art.put(h, "Light", "style Glow")
	if not light then
		light = Look.box(h, "Light", UDim2.fromScale(1, 1), nil, Look.WHITE, 0.4)
		Look.round(light, -1)
	end
	light.AnchorPoint = Vector2.new(0.5, 0.5)
	light.Position, light.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.5, 1.5)
	glow = light
end

local function draw(parent: Instance, id: string): (any, any)
	local rim: any, front: any
	local drawn = Art.put(parent, "Rim", "pet " .. id)
	if drawn then
		rim, front = drawn, Art.put(parent, "Front", "pet " .. id) :: ImageLabel
	else
		local v = Pet.frame(Look.model(parent, "Front", function(world)
			-- (Only the creature itself: what burns and goes round it would hide what shape it is.)
			local joints = Pet.build(id, CFrame.new(), world).joints
			for _, about in { "aura", "orbit", "ring" } do
				local joint = joints[about]
				if joint then
					for _, limb in joint.limbs do
						limb.part:Destroy()
					end
				end
			end
		end, Vector3.new(-2.6, 2.7, -9.4), Vector3.new(0, 1.85, 0), 30))
		-- (The same again, every part of it alight: seen all round the edge of the black one.)
		local lit = v:Clone()
		lit.Name = "Rim"
		for _, p in lit:GetDescendants() do
			if p:IsA("BasePart") then
				p.Material, p.Color, p.Reflectance = Enum.Material.Neon, Palette.White, 0
			end
		end
		lit.Parent = parent
		rim, front = lit, v
	end
	for k, o in { rim, front } do
		o.AnchorPoint, o.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		o.Size = UDim2.fromScale(if k == 1 then RIM else 1, if k == 1 then RIM else 1)
		o.ZIndex = 1 + k
	end
	return rim, front
end

-- Gets one ready before it's wanted, so no frame has to make two of them.
function Shape.prepare(id: string?)
	local h = holder
	if h and id and not ready[id] then
		local f = Look.box(h, "Pet", UDim2.fromScale(1, 1))
		f.ZIndex = 2
		f.Visible = false
		local rim, front = draw(f, id)
		ready[id] = { id = id, frame = f, rim = rim, front = front }
	end
end

-- This one now, against a light of this colour.
function Shape.show(id: string, light: Color3)
	Shape.prepare(id)
	local was = now_
	if was and was.id ~= id then
		was.frame:Destroy()
		ready[was.id] = nil
	end
	local d = ready[id]
	if not d or not holder then
		return
	end
	now_, colour, gild, age, seen, dim = d, light, nil, 0, 1, 0
	d.frame.Visible, holder.Visible = true, true
	d.front.ImageColor3 = BLACK
end
-- What it's made of shows through: gold, or a night sky.
function Shape.gild(light: Color3)
	gild, colour = light, light
	age = 0
end
function Shape.dull()
	dim = 1
end
-- Gone, as whatever it was steps out in full colour.
function Shape.fade()
	seen = math.min(seen, 0.99)
end

function Shape.clear()
	for _, d in ready do
		d.frame:Destroy()
	end
	table.clear(ready)
	now_ = nil
	if holder then
		holder.Visible = false
	end
end

-- `at`: where on the screen; nil if the cocoon isn't on it. `much`: how close it is to opening, 0 to 1.
function Shape.step(now: number, dt: number, at: Vector2?, much: number)
	local h, d = holder, now_
	if not h or not size or not glow or not d then
		return
	end
	age += dt
	if seen < 1 then
		seen -= dt / 0.2
		if seen <= 0 then
			Shape.clear()
			return
		end
	end
	h.Visible = at ~= nil
	if at then
		h.Position = UDim2.fromOffset(at.X, at.Y)
	end
	-- (In at a little over its size, and it never quite keeps still.)
	local x = math.clamp(age / 0.16, 0, 1)
	size.Scale = (1 + 0.2 * (1 - x) ^ 2) * (1 + much * 0.16) * (1 + (1 - seen) * 0.35)
	d.frame.Rotation = math.sin(now * 9) * (1.2 + much * 2.4)
	local lost = 1 - math.clamp(seen, 0, 1)
	d.front.ImageTransparency = lost
	d.rim.ImageTransparency = math.max(lost, dim * 0.8)
	d.rim.ImageColor3 = colour
	local metal = gild
	if metal then
		d.front.ImageColor3 = BLACK:Lerp(metal, math.clamp(age / 0.25, 0, 1) * (0.62 + 0.14 * math.sin(now * 6)))
	end
	local light: any = glow
	local faint = math.clamp(0.14 + dim * 0.6 + lost - much * 0.1 + math.sin(now * 13) * 0.04, 0, 1)
	if light:IsA("ImageLabel") then
		light.ImageColor3, light.ImageTransparency = colour, faint
	else
		light.BackgroundColor3, light.BackgroundTransparency = colour, math.max(0.4, faint)
	end
	light.Size = UDim2.fromScale(1.45 + much * 0.35, 1.45 + much * 0.35)
end

return Shape
