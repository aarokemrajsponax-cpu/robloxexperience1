--!strict
-- The arena's moving parts, on this screen: launch pads that pulse, the portal's swirl (and its going
-- out once somebody has used it), what each power station is holding, whatever turns, what drifts in the
-- air, and the light that arena is seen in. It also keeps this screen's numbers (Shared/Room) to the
-- arena that's out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)
local Mood = require(script.Parent.Mood)
local Look = require(script.Parent.Parent.UI.Look)

local ArenaView = {}

type Piece = { part: BasePart, size: Vector3, cf: CFrame, colour: Color3, k: number, order: number }
local found: Instance? = nil
local fresh: number? = nil -- parts of it have only just arrived (or come back): look again then
local watching: RBXScriptConnection? = nil
local spinParts: { BasePart } = {}
local spinFrom: { { cf: CFrame, about: Vector3, speed: number } } = {}
local pads: { Piece } = {}
local swirls: { Piece } = {}
local frames: { Piece } = {}
local drifts: { ParticleEmitter } = {} -- mist, dust, motes (World/Air)
local orbs: { { piece: Piece, gui: BillboardGui, name: TextLabel, sub: TextLabel } } = {}

ArenaView.POWER = { Zoom = Palette.Sky, Mighty = Palette.Red, Heal = Palette.Lime } :: { [string]: Color3 }
local NAMES: { [string]: string } = { Zoom = "ZOOM", Mighty = "MIGHTY", Heal = "HEAL" }

-- How a part was built. (An arena goes away and comes back with whatever this screen last did to it,
-- so that's written down the first time it's seen, or it would creep a little further every round.)
local function asBuilt(p: BasePart): (CFrame, Vector3, Color3)
	local cf, size, colour = p:GetAttribute("BuiltAt"), p:GetAttribute("BuiltSize"), p:GetAttribute("BuiltColour")
	if typeof(cf) == "CFrame" and typeof(size) == "Vector3" and typeof(colour) == "Color3" then
		return cf, size, colour
	end
	p:SetAttribute("BuiltAt", p.CFrame)
	p:SetAttribute("BuiltSize", p.Size)
	p:SetAttribute("BuiltColour", p.Color)
	return p.CFrame, p.Size, p.Color
end

local function find(arena: Instance)
	found = arena
	for _, o in orbs do
		o.gui:Destroy()
	end
	pads, swirls, frames, orbs, spinParts, spinFrom = {}, {}, {}, {}, {}, {}
	drifts = {}
	local map = arena:GetAttribute("Map")
	if type(map) == "string" then
		Room.use(map)
	end
	for _, p in arena:GetDescendants() do
		if p:IsA("ParticleEmitter") and p.Name == "Drift" then
			table.insert(drifts, p)
		elseif p:IsA("BasePart") then
			local function piece(name: string): Piece?
				local k = p:GetAttribute(name)
				if type(k) ~= "number" then
					return nil
				end
				local cf, size, colour = asBuilt(p)
				return { part = p, size = size, cf = cf, colour = colour, k = k, order = 0 }
			end
			local spin, about = p:GetAttribute("Spin"), p:GetAttribute("Pivot")
			if type(spin) == "number" and typeof(about) == "Vector3" then
				table.insert(spinParts, p)
				table.insert(spinFrom, { cf = asBuilt(p) - about, about = about, speed = spin })
			end
			local pad, swirl, frame, orb = piece("Pad"), piece("Portal"), piece("PortalFrame"), piece("Station")
			if pad then
				table.insert(pads, pad)
			elseif swirl then
				swirl.order = #swirls
				table.insert(swirls, swirl)
			elseif frame then
				frame.order = #frames
				table.insert(frames, frame)
			elseif orb then
				local gui = Instance.new("BillboardGui")
				gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
				gui.Size = UDim2.fromOffset(150, 46)
				gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
				gui.LightInfluence = 0
				gui.MaxDistance = 90
				gui.Parent = p
				local name = Look.text(gui, "Name", 22, true)
				Look.outline(name, 2.5)
				local sub = Look.text(gui, "Sub", 14, false)
				sub.Position = UDim2.fromOffset(0, 24)
				Look.outline(sub, 2)
				table.insert(orbs, { piece = orb, gui = gui, name = name, sub = sub })
			end
		end
	end
end

-- This player isn't up here: the light goes back to what it was.
function ArenaView.away()
	Mood.arena(nil, 0)
end

-- `calm`: nothing moves that doesn't have to.
function ArenaView.step(now: number, state: Instance, dt: number, calm: boolean)
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then
		return
	end
	Mood.arena(tostring(arena:GetAttribute("Map")), dt)
	if arena ~= found then
		if watching then
			watching:Disconnect()
		end
		watching = arena.DescendantAdded:Connect(function(d: Instance)
			-- (Not for the little things Near brings back as you come up to them: nothing in those moves.)
			local group = d.Parent
			if d:IsA("BasePart") and not (group and group:GetAttribute("Near")) then
				fresh = os.clock() + 0.3
			end
		end)
		fresh = nil
		find(arena)
	elseif fresh and os.clock() >= fresh then
		fresh = nil
		find(arena)
	end
	if #spinParts > 0 and not calm then
		local to = table.create(#spinParts)
		for k, s in spinFrom do
			to[k] = CFrame.new(s.about) * CFrame.Angles(0, now * s.speed, 0) * s.cf
		end
		Workspace:BulkMoveTo(spinParts, to, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, e in drifts do
		e.Enabled = not calm
	end
	for _, p in pads do
		local beat = (now * 1.1 + p.k * 0.25) % 1
		p.part.CFrame = p.cf * CFrame.new(0.18 * math.exp(-beat * 5), 0, 0)
		p.part.Color = p.colour:Lerp(Palette.Orange, 0.45 * math.exp(-beat * 4))
	end
	local used = state:GetAttribute("PortalUsed") == true
	for _, p in swirls do
		local w = 1 + math.sin(now * 3 - p.order * 1.1) * 0.12
		p.part.Size = Vector3.new(p.size.X, p.size.Y * w, p.size.Z * w)
		p.part.Transparency = if used then 1 else 0.2
	end
	for _, p in frames do
		p.part.Color = if used then p.colour else p.colour:Lerp(Palette.Sky, 0.35 + 0.3 * math.sin(now * 3 - p.order * 0.7))
	end
	for _, o in orbs do
		local p = o.piece
		local power = state:GetAttribute("Station" .. p.k)
		local ready = state:GetAttribute("Station" .. p.k .. "Ready")
		local wait_ = if type(ready) == "number" then ready - Workspace:GetServerTimeNow() else 0
		local colour = ArenaView.POWER[tostring(power)] or p.colour
		p.part.Color = colour
		p.part.CFrame = p.cf * CFrame.new(0, math.sin(now * 2 + p.k) * 0.4, 0)
		p.part.Transparency = if wait_ > 0 then 0.85 else 0
		local light = p.part:FindFirstChildOfClass("PointLight")
		if light then
			light.Color = colour
			light.Enabled = wait_ <= 0
		end
		o.name.Text = if wait_ > 0 then tostring(math.ceil(wait_)) else NAMES[tostring(power)] or ""
		o.name.TextColor3 = if wait_ > 0 then Look.SOFT else colour
		local about = Config.Arena.powers[tostring(power)]
		o.sub.Text = if wait_ > 0 or not about then "" else about.line
	end
end

return ArenaView
