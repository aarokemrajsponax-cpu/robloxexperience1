--!strict
-- The arena's moving parts, on this screen: launch pads that pulse, the portal's swirl (and its going
-- out once somebody has used it), and what each power station is holding.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Parent.UI.Look)

local ArenaView = {}

type Piece = { part: BasePart, size: Vector3, cf: CFrame, colour: Color3, k: number, order: number }
local found: Instance? = nil
local pads: { Piece } = {}
local swirls: { Piece } = {}
local frames: { Piece } = {}
local orbs: { { piece: Piece, name: TextLabel, sub: TextLabel } } = {}

ArenaView.POWER = { Zoom = Palette.Sky, Mighty = Palette.Red, Heal = Palette.Lime } :: { [string]: Color3 }
local NAMES: { [string]: string } = { Zoom = "ZOOM", Mighty = "MIGHTY", Heal = "HEAL" }

local function find(arena: Instance)
	found = arena
	pads, swirls, frames, orbs = {}, {}, {}, {}
	for _, p in arena:GetDescendants() do
		if p:IsA("BasePart") then
			local function piece(name: string): Piece?
				local k = p:GetAttribute(name)
				return if type(k) == "number" then { part = p, size = p.Size, cf = p.CFrame, colour = p.Color, k = k, order = 0 } else nil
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
				table.insert(orbs, { piece = orb, name = name, sub = sub })
			end
		end
	end
end

function ArenaView.step(now: number, state: Instance)
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then
		return
	elseif arena ~= found then
		find(arena)
	end
	for _, p in pads do
		local beat = (now * 1.1 + p.k * 0.25) % 1
		p.part.CFrame = p.cf * CFrame.new(0.18 * math.exp(-beat * 5), 0, 0)
		p.part.Color = p.colour:Lerp(if p.k <= 2 then Palette.Lime else Palette.Sky, 0.6 * math.exp(-beat * 4))
	end
	local used = state:GetAttribute("PortalUsed") == true
	for _, p in swirls do
		local w = 1 + math.sin(now * 3 - p.order * 1.1) * 0.12
		p.part.Size = Vector3.new(p.size.X, p.size.Y * w, p.size.Z * w)
		p.part.Transparency = if used then 1 else 0.2
	end
	for _, p in frames do
		p.part.Color = if used then Palette.Lilac else Palette.wheel(p.order / 18 - now * 0.25)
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
