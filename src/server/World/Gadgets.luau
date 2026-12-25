--!strict
-- What every arena has, whatever it looks like: ramps, launch pads, the portal, power stations,
-- moving platforms, cocoon stands and arrival marks. Things players use are told to screens by
-- attributes (client/Views/ArenaView moves and lights them): Pad, Portal, PortalFrame and Station,
-- each with its number.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)

local Gadgets = {}

local V, CF = Vector3.new, CFrame.new
local shade = Palette.shade
local Neon = Enum.Material.Neon

export type Theme = {
	base: Color3, -- plinths and steps
	trim: Color3, -- edges
	stairs: { Color3 }, -- the steps, in turn
	under: Color3, -- what fills them in below
	mark: Color3, -- arrival marks
}

-- A flight of steps. What you walk on is one smooth slab that nobody sees; the steps you do see run
-- half a step either side of it, between two sloping edges, with a lamp either side of the bottom.
function Gadgets.ramp(parent: Instance, r: Room.Ramp, theme: Theme)
	local along = if r.up == "+x" or r.up == "-x" then V(1, 0, 0) else V(0, 0, 1)
	local way = if r.up == "+x" or r.up == "+z" then along else -along
	local long = if along.X ~= 0 then r.w else r.d
	local wide = if along.X ~= 0 then r.d else r.w
	local foot = V(r.x, r.base, r.z) - way * (long / 2)
	local top = V(r.x, r.h, r.z) + way * (long / 2)
	local slope = (top - foot).Unit
	local side = slope:Cross(V(0, 1, 0)).Unit
	local up = side:Cross(slope).Unit
	local length = (top - foot).Magnitude
	Kit.block(parent, "Ramp", V(wide, 1, length), CFrame.fromMatrix((foot + top) / 2 - up * 0.5, side, up, -slope), theme.base, { solid = true, fade = 1, shadow = false })
	local rise = r.h - r.base
	local n = math.floor(rise / 0.62 + 0.5)
	for k = 1, n do
		local high = 1.3
		local at = foot + way * (long * (k - 0.5) / n) + V(0, rise * (k - 0.5) / n - high / 2, 0)
		local size = if along.X ~= 0 then V(long / n, high, wide - 1.4) else V(wide - 1.4, high, long / n)
		Kit.block(parent, "Stair", size, CF(at), theme.stairs[(k - 1) % #theme.stairs + 1], { shadow = false })
	end
	for _, s in { -1, 1 } do
		Kit.block(parent, "RampEdge", V(1, 1.7, length + 0.4), CFrame.fromMatrix((foot + top) / 2 - up * 0.2 + side * (s * (wide / 2 - 0.4)), side, up, -slope), theme.trim, { shadow = s > 0 })
		Kit.block(parent, "RampLine", V(0.3, 0.3, length), CFrame.fromMatrix((foot + top) / 2 - up * 0.85 + side * (s * (wide / 2 + 0.02)), side, up, -slope), Palette.Gold, { shine = 0.12, shadow = false })
		local at = CF(foot + side * (s * (wide / 2 + 0.4)) - way * 0.6)
		-- (No lamp where a planter already stands.)
		if r.base == 0 and Room.ground(at.X, at.Z) < 0.5 then
			Kit.block(parent, "StairPost", V(1.8, 3, 1.8), at * CF(0, 1.5, 0), theme.trim, { shadow = false })
			Kit.block(parent, "StairPostCap", V(2.3, 0.5, 2.3), at * CF(0, 3.1, 0), theme.under, { shadow = false })
			Kit.block(parent, "StairPostBand", V(2, 0.35, 2), at * CF(0, 2.4, 0), Palette.Gold, { shine = 0.12, shadow = false })
			Kit.ball(parent, "StairLamp", 1.6, at * CF(0, 4, 0), Palette.Warm, { material = Neon, shadow = false })
			Kit.cylinder(parent, "StairLampCap", 1.4, 0.3, at * CF(0, 4.8, 0), theme.under, { shadow = false })
		end
	end
	-- (Filled in underneath.)
	local steps = 6
	for k = 1, steps do
		local h = rise * (k - 1) / steps
		if h > 0.8 then
			local at = V(r.x, r.base + h / 2 - 0.2, r.z) + way * (long * ((k - 0.5) / steps - 0.5) + 0.06)
			local size = if along.X ~= 0 then V(long / steps + 0.02, h, wide - 1) else V(wide - 1, h, long / steps + 0.02)
			Kit.block(parent, "Under", size, CF(at), theme.under, { solid = true, shadow = false })
		end
	end
end

function Gadgets.pad(parent: Instance, k: number, p: Room.Pad, theme: Theme)
	local colour = Palette.Orange
	local at = CF(p.at)
	Kit.cylinder(parent, "PadBase", 10.8, 0.24, at * CF(0, 0.12, 0), theme.under, { shadow = false })
	Kit.cylinder(parent, "PadBase", 10, 0.4, at * CF(0, 0.2, 0), theme.trim, { shadow = false })
	Kit.cylinder(parent, "PadLine", 9, 0.44, at * CF(0, 0.22, 0), Palette.Gold, { shine = 0.12, shadow = false })
	Kit.cylinder(parent, "PadRing", 8.4, 0.6, at * CF(0, 0.3, 0), colour, { material = Neon, shadow = false })
	local plate = Kit.cylinder(parent, "PadPlate", 7.2, 0.7, at * CF(0, 0.4, 0), Palette.Deep, { shadow = false })
	plate:SetAttribute("Pad", k)
	-- (Arrows, pointing where it throws you.)
	local way = V(p.to.X - p.at.X, 0, p.to.Z - p.at.Z).Unit
	local face = CFrame.lookAt(p.at, p.at + way)
	for n = 0, 1 do
		for _, s in { -1, 1 } do
			Kit.block(parent, "Arrow", V(0.8, 0.2, 2.6), face * CF(s * 0.8, 0.86, 0.9 - n * 1.7) * CFrame.Angles(0, s * math.rad(42), 0), colour, { material = Neon, shadow = false })
		end
	end
	for _, s in { -1, 1 } do
		Kit.block(parent, "PadPost", V(0.9, 2.2, 0.9), face * CF(s * 4.7, 1.1, 1.4), theme.base, { shadow = false })
		Kit.ball(parent, "PadLamp", 1.1, face * CF(s * 4.7, 2.6, 1.4), colour, { material = Neon, shadow = false })
	end
end

-- An upright ring of stone, lit from inside while it works, in a pointed frame.
function Gadgets.portal(parent: Instance, k: number, at: Vector3, look: Vector3, theme: Theme)
	local face = CFrame.lookAt(at, at + look)
	Kit.block(parent, "Step", V(13, 0.4, 7), face * CF(0, 0.2, 0), theme.base, { studs = "T", shadow = false })
	Kit.block(parent, "Step", V(11, 0.8, 5), face * CF(0, 0.4, 0), theme.trim, { shadow = false })
	local ring = Kit.ring(parent, "Frame", 11, 1.7, 1.8, face * CF(0, 6.3, 0) * CFrame.Angles(math.rad(90), 0, 0), { theme.trim, theme.base }, 18)
	for _, p in ring do
		p:SetAttribute("PortalFrame", k)
	end
	for n, size in { 9.6, 7, 4.4, 2 } do
		local disc = Kit.cylinder(parent, "Swirl", size, 0.3 + n * 0.12, face * CF(0, 6.3, 0) * CFrame.Angles(math.rad(90), 0, 0), shade(if n % 2 == 1 then Palette.Blue else Palette.Sky, n * 0.1), { material = Neon, fade = 0.2, shadow = false })
		disc:SetAttribute("Portal", k)
	end
	for _, s in { -1, 1 } do
		Kit.block(parent, "PortalPost", V(1.8, 9, 1.96), face * CF(s * 6.9, 4.5, 0), theme.base, { solid = true })
		Kit.block(parent, "PortalPostCap", V(2.4, 0.6, 2.4), face * CF(s * 6.9, 9.2, 0), Palette.Gold, { shadow = false })
		Kit.ball(parent, "PortalLamp", 1.6, face * CF(s * 6.9, 10.4, 0), Palette.Sky, { material = Neon, shadow = false })
	end
	-- (Gold set round the ring, and a line of it round the posts.)
	for n = 0, 5 do
		local a = math.rad(30 + n * 60)
		Kit.ball(parent, "PortalStud", 1.1, face * CF(math.sin(a) * 5.5, 6.3 + math.cos(a) * 5.5, -0.8), Palette.Gold, { shine = 0.12, shadow = false })
	end
	for _, s in { -1, 1 } do
		Kit.block(parent, "PortalPostFoot", V(2.4, 1, 2.6), face * CF(s * 6.9, 0.8, 0), theme.under, { shadow = false })
		Kit.block(parent, "PortalPostBand", V(2, 0.4, 2.2), face * CF(s * 6.9, 7.8, 0), Palette.Gold, { shine = 0.12, shadow = false })
	end
	Kit.block(parent, "Keystone", V(2.2, 2.2, 2.2), face * CF(0, 12.6, 0) * CFrame.Angles(0, 0, math.rad(45)), Palette.Gold, { shadow = false })
end

function Gadgets.station(parent: Instance, k: number, at: Vector3, theme: Theme)
	local cf = CF(at)
	Kit.cylinder(parent, "StationBase", 11.4, 0.5, cf * CF(0, 0.15, 0), theme.trim, { shadow = false })
	Kit.cylinder(parent, "StationTop", 9.4, 0.7, cf * CF(0, 0.15, 0), theme.base, { shadow = false })
	Kit.ring(parent, "StationRing", 10, 0.6, 0.5, cf * CF(0, 0.35, 0), { Palette.Yellow }, 16, { material = Neon, shadow = false })
	for n = 1, 3 do
		local a = n / 3 * math.pi * 2
		Kit.block(parent, "Claw", V(0.6, 3, 0.6), cf * CFrame.Angles(0, a, 0) * CF(0, 1.4, -3.4) * CFrame.Angles(math.rad(-26), 0, 0), Palette.Gold, { shine = 0.12, shadow = false })
		Kit.ball(parent, "ClawTip", 0.9, cf * CFrame.Angles(0, a, 0) * CF(0, 2.8, -2.7), Palette.Gold, { shine = 0.12, shadow = false })
	end
	Kit.cylinder(parent, "StationDish", 3.4, 0.4, cf * CF(0, 0.7, 0), theme.trim, { shadow = false })
	Kit.cylinder(parent, "StationDish", 2.4, 0.5, cf * CF(0, 0.74, 0), Palette.Gold, { shine = 0.12, shadow = false })
	local orb = Kit.ball(parent, "Orb", 2.6, cf * CF(0, 4, 0), Palette.Yellow, { material = Neon, shadow = false })
	orb:SetAttribute("Station", k)
	Kit.light(orb, Palette.Yellow, 2, 16)
end

-- Where the cocoons wait: a low round stand each.
function Gadgets.nest(parent: Instance, at: Vector3, theme: Theme)
	Kit.cylinder(parent, "Nest", 7, 0.3, CF(at + V(0, 0.15, 0)), theme.trim, { shadow = false })
	Kit.cylinder(parent, "NestRing", 6, 0.38, CF(at + V(0, 0.19, 0)), Palette.Gold, { shine = 0.08, shadow = false })
	Kit.cylinder(parent, "NestTop", 5.3, 0.46, CF(at + V(0, 0.23, 0)), theme.base, { shadow = false })
end

function Gadgets.arrival(parent: Instance, at: Vector3, theme: Theme)
	Kit.ring(parent, "Arrival", 7, 0.4, 0.14, CF(at + V(0, 0.05, 0)), { theme.mark }, 10, { fade = 0.25, shadow = false })
	Kit.cylinder(parent, "Arrival", 5.4, 0.12, CF(at + V(0, 0.04, 0)), theme.mark, { fade = 0.6, shadow = false })
end

-- (Carried along by another part.)
local function loose(by: BasePart, p: BasePart)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = by, p
	weld.Parent = by
	p.Massless = true
	p.Anchored = false
end

-- A platform that carries you: moved by physics, so whoever stands on it goes too.
-- (It gives back what to do when its arena comes back into use: the server has to own it again.)
function Gadgets.mover(parent: Instance, m: Room.Mover, theme: Theme): () -> ()
	local size = V(10, 1.4, 10)
	local p = Kit.block(parent, "Mover", size, CF(m.from - V(0, size.Y / 2, 0)), theme.base, { studs = "T", solid = true })
	p.CustomPhysicalProperties = PhysicalProperties.new(10, 0.6, 0)
	local glow = Kit.block(parent, "MoverGlow", V(8, 0.4, 8), CF(m.from - V(0, size.Y + 0.1, 0)), Palette.Yellow, { material = Neon, shadow = false })
	for _, side in { { 0, -1, 10.6, 0.8 }, { 0, 1, 10.6, 0.8 }, { -1, 0, 0.8, 10.6 }, { 1, 0, 0.8, 10.6 } } do
		loose(p, Kit.block(parent, "MoverEdge", V(side[3], 0.8, side[4]), CF(m.from + V(side[1] * 4.9, -0.32, side[2] * 4.9)), Palette.Gold, { shadow = false }))
	end
	loose(p, glow)
	local hold = Instance.new("Attachment")
	hold.Parent = p
	local slide = Instance.new("AlignPosition")
	slide.Mode = Enum.PositionAlignmentMode.OneAttachment
	slide.Attachment0 = hold
	slide.MaxForce = math.huge
	slide.MaxVelocity = 60
	slide.Responsiveness = 60
	slide.Position = p.CFrame.Position
	slide.Parent = p
	local level = Instance.new("AlignOrientation")
	level.Mode = Enum.OrientationAlignmentMode.OneAttachment
	level.Attachment0 = hold
	level.MaxTorque = math.huge
	level.Responsiveness = 200
	level.CFrame = CFrame.new()
	level.Parent = p
	p.Anchored = false
	local function own()
		(p :: any):SetNetworkOwner(nil)
	end
	pcall(own)
	local drop = V(0, size.Y / 2, 0)
	RunService.Heartbeat:Connect(function()
		-- (Not while its arena is put away: every screen would be told where it's going all the same.)
		if not p:IsDescendantOf(Workspace) then
			return
		end
		-- (Eases in and out at each end, with a moment's wait for whoever is running for it.)
		local t = (os.clock() / m.time) % 2
		local way = if t < 1 then t else 2 - t
		local eased = math.clamp(way * 1.3 - 0.15, 0, 1)
		slide.Position = m.from:Lerp(m.to, eased * eased * (3 - 2 * eased)) - drop
	end)
	return function()
		pcall(own)
	end
end

return Gadgets
