--!strict
-- The sky behind everywhere a cocoon goes (Views/Ride, Views/Finale): one wall, painted, that's always straight
-- ahead of whoever's looking. (Only what's painted on it is seen, and no light falls on it: it's exactly the
-- colours it's given, on any phone.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Parent.UI.Look)
local RealmKit = require(script.Parent.RealmKit)

local Backdrop = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE = Palette.White
local AWAY = CF(0, -440, 0)
local DEEP = 430 -- how far behind everything it is

export type Backdrop = { part: BasePart, fade: UIGradient, disc: { Frame }, stars: { Frame }, bands: { Frame } }

-- `home`: what it's put in.
function Backdrop.make(home: Instance): Backdrop
	local part = Kit.block(home, "Sky", V(2000, 1000, 1), AWAY, WHITE, { shadow = false, fade = 1 }) -- (only what is painted on it is seen)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Paint"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(1000, 500)
	gui.LightInfluence = 0
	gui.MaxDistance = 2000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local paint = Look.box(gui, "Sky", UDim2.fromScale(1, 1), nil, WHITE)
	local fade = Look.shade(paint, WHITE, WHITE, 90)
	local bands, stars, disc = {}, {}, {}
	for k = 1, 2 do
		-- (A sash of light, leaning across it.)
		local b = Look.box(gui, "Band", UDim2.fromScale(1.5, 0.5), UDim2.fromScale(0.5, if k == 1 then 0.34 else 0.62), WHITE)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Rotation = if k == 1 then -24 else -17
		local soft = Look.shade(b, WHITE, WHITE, 90)
		soft.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) })
		b.ZIndex = 2
		bands[k] = b
	end
	local random = Random.new(7)
	for k = 1, 90 do
		local size = if k % 9 == 0 then 4.5 elseif k % 3 == 0 then 2.6 else 1.6
		local s = Look.box(gui, "Star", UDim2.fromOffset(size, size), UDim2.fromScale(random:NextNumber(0.14, 0.86), random:NextNumber(0.04, 0.96)), WHITE, if k % 4 == 0 then 0.35 else 0)
		Look.round(s, -1)
		s.ZIndex = 3
		stars[k] = s
	end
	for k = 1, 4 do
		local d = Look.box(gui, "Disc", UDim2.new(), nil, WHITE, ({ 0.88, 0.76, 0.55, 0 })[k])
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		Look.round(d, -1)
		d.ZIndex = 3 + k
		disc[k] = d
	end
	gui.Parent = part
	return { part = part :: BasePart, fade = fade, disc = disc, stars = stars, bands = bands }
end

function Backdrop.paint(w: Backdrop, sky: RealmKit.Sky)
	w.fade.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, sky.top), ColorSequenceKeypoint.new(0.3, sky.top:Lerp(sky.mid, 0.3)), ColorSequenceKeypoint.new(0.56, sky.mid), ColorSequenceKeypoint.new(0.86, sky.low), ColorSequenceKeypoint.new(1, sky.low) })
	for k, s in w.stars do
		s.Visible = k <= (sky.stars or 0)
	end
	for k, b in w.bands do
		local c = sky.bands and sky.bands[k]
		b.Visible = c ~= nil
		if c then
			b.BackgroundColor3 = c
		end
	end
	local about = sky.disc
	for k, d in w.disc do
		d.Visible = about ~= nil
		if about then
			-- (The wall's a good deal bigger than what's seen of it: this is where it is on the screen.)
			local seen = 0.61
			local size = about.size * seen * 500 * ({ 2.1, 1.6, 1.25, 1 })[k]
			d.Size = UDim2.fromOffset(size, size)
			d.Position = UDim2.fromScale(0.5 + (about.x - 0.5) * seen * 0.86, 0.5 + (about.y - 0.5) * seen)
			d.BackgroundColor3 = if k == 4 then about.colour else about.ring or about.colour
		end
	end
end
function Backdrop.follow(w: Backdrop, cam: CFrame)
	w.part.CFrame = cam * CF(0, 0, -DEEP) * A(0, math.pi, 0)
end

return Backdrop
