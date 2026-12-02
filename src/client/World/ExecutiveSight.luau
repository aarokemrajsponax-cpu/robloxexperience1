--!strict
-- (Build 115) The heist's cues in the world, drawn on this screen only (shared/Executive is where
-- they come from, the server's clock is when): each camera in the maze turned along its sweep, the
-- red of its light on the floor (cut short at the walls the server judges sight by, so the floor
-- shows exactly where a camera can see), the corridor's laser gates on and off, and, with the
-- Stealth Toolkit: the Early Warning ring at your feet (glowing as a camera's light nears) and the
-- Clue Compass's arrow. In the showdown, his scan drawn on the floor while it winds up, and a
-- decoy's spark where it was thrown. Nothing here decides anything: the server does.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AttractionList = require(ReplicatedStorage.Shared.Attractions)
local Plan = require(ReplicatedStorage.Shared.Executive)

local ExecutiveSight = {}

local ID = "executive"
local RED = Color3.fromRGB(255, 50, 60)
local AMBER = Color3.fromRGB(255, 190, 80)
local GOLD = Color3.fromRGB(255, 214, 120)
local SEGMENTS = 6
local NEAR = 90 -- cameras farther than this from the guest aren't drawn

local folder: Folder? = nil
local pool: { [string]: BasePart } = {}
local used: { [string]: boolean } = {}
local status: { [string]: any } = { phase = "none", toolkit = {}, clues = {} }
local compassUntil = 0
local decoy: { at: Vector3, untilAt: number }? = nil
local scan: { from: Vector3, dir: Vector3, range: number, angle: number, fireAt: number }? = nil
local turned: { [Instance]: { [BasePart]: CFrame } } = {}

local function now(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.clock()
end

local function rootPos(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.CFrame.Position else nil
end

local function inside(): boolean
	return Players.LocalPlayer:GetAttribute(AttractionList.ATTRIBUTE) == ID
end

local function holder(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local n = Instance.new("Folder")
	n.Name = "ExecutiveSight"
	n.Parent = Workspace
	folder = n
	return n
end

-- A piece of the drawing, reused frame to frame (by its name).
local function piece(name: string, class: string?): BasePart
	used[name] = true
	local p = pool[name]
	if p and p.Parent then
		return p
	end
	local n = Instance.new(class or "Part") :: BasePart
	n.Name = name
	n.Anchored = true
	n.CanCollide = false
	n.CanQuery = false
	n.CanTouch = false
	n.CastShadow = false
	n.Material = Enum.Material.Neon
	n.Size = Vector3.new(0.1, 0.1, 0.1)
	n.Parent = holder()
	pool[name] = n
	return n
end

local function sweep()
	for name, p in pool do
		if not used[name] then
			p.Transparency = 1
		end
	end
	used = {}
end

-- A flat triangle on the floor (two wedges): a, b, c in world space at the same height.
local function triangle(name: string, a: Vector3, b: Vector3, c: Vector3, colour: Color3, alpha: number)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab)
	if right.Magnitude < 1e-4 then
		return
	end
	right = right.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local w1 = piece(name .. "A", "WedgePart")
	local w2 = piece(name .. "B", "WedgePart")
	w1.Size = Vector3.new(0.05, height, math.abs(ab:Dot(back)))
	w1.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
	w2.Size = Vector3.new(0.05, height, math.abs(ac:Dot(back)))
	w2.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
	for _, w in { w1, w2 } do
		w.Color = colour
		w.Transparency = alpha
	end
end

-- How far a ray from `from` along `dir` (flat) goes before a box stops it (or `range`).
local function reach(from: Vector3, dir: Vector3, range: number, boxes: { Plan.Box }): number
	local best = range
	for _, b in boxes do
		local t0, t1 = 0, best
		local ok = true
		for _, axis in { { dir.X, from.X, b[1], b[3] }, { dir.Z, from.Z, b[2], b[4] } } do
			local d, p, lo, hi = axis[1], axis[2], axis[3], axis[4]
			if math.abs(d) < 1e-9 then
				if p < lo or p > hi then
					ok = false
					break
				end
			else
				local ta, tb = (lo - p) / d, (hi - p) / d
				if ta > tb then
					ta, tb = tb, ta
				end
				t0 = math.max(t0, ta)
				t1 = math.min(t1, tb)
				if t0 > t1 then
					ok = false
					break
				end
			end
		end
		if ok and t0 > 0.05 and t0 < best then
			best = t0
		end
	end
	return best
end

-- A sector on the floor, cut at `boxes`.
local function sector(name: string, origin: Vector3, eye: Vector3, look: Vector3, range: number, angle: number, boxes: { Plan.Box }, colour: Color3, alpha: number)
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		return
	end
	local base = math.atan2(flat.Z, flat.X)
	local apex = origin + Vector3.new(eye.X, 0.12, eye.Z)
	local points: { Vector3 } = {}
	for i = 0, SEGMENTS do
		local a = base + math.rad(-angle + (2 * angle) * i / SEGMENTS)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local r = reach(Vector3.new(eye.X, 0, eye.Z), d, range, boxes)
		table.insert(points, apex + d * r)
	end
	for i = 1, SEGMENTS do
		triangle(name .. "_" .. i, apex, points[i], points[i + 1], colour, alpha)
	end
end

local function myOrigin(): Vector3?
	local p = rootPos()
	if not p then
		return nil
	end
	local k = AttractionList.copyAt(ID, p)
	return if k then AttractionList.copyOrigin(ID, k) else nil
end

function ExecutiveSight.step()
	if not inside() then
		sweep()
		return
	end
	local o = myOrigin()
	local p = rootPos()
	if not o or not p then
		sweep()
		return
	end
	local rel = p - o
	local t = now()
	local phase = tostring(status.phase or "none")
	local inMaze = phase == "maze" or phase == "hall"
	-- The cameras: turned along their sweep, their light on the floor (the maze only).
	local byId: { [string]: Plan.Camera } = {}
	for _, c in Plan.Cameras do
		byId[c.id] = c
	end
	local warnAt = 0
	local warning = Plan.toolEffect("warning", tonumber((status.toolkit or {}).warning) or 0)
	for _, m in CollectionService:GetTagged("HeistCamera") do
		local c = byId[tostring(m:GetAttribute("HeistCamera"))]
		if c and m:IsA("Model") then
			local at = o + c.at
			if (m:GetPivot().Position - at).Magnitude < 6 then
				local look = Plan.cameraLook(c, t)
				-- (Each part of the camera turned with its head, from how it was built.)
				local was = turned[m]
				if not was then
					was = {}
					local head = m:FindFirstChild("Head")
					local base = if head and head:IsA("BasePart") then head.CFrame else CFrame.new(at)
					for _, d in m:GetChildren() do
						if d:IsA("BasePart") and d.Name ~= "Mount" then
							(was :: any)[d] = base:ToObjectSpace(d.CFrame)
						end
					end
					turned[m] = was
				end
				local frame = CFrame.lookAt(at, at + look)
				for part, off in was :: { [BasePart]: CFrame } do
					part.CFrame = frame * off
				end
				if inMaze and (Vector3.new(at.X, 0, at.Z) - Vector3.new(p.X, 0, p.Z)).Magnitude <= NEAR then
					sector("cam" .. c.id, o, c.at, look, Plan.Security.cameraRange, Plan.Security.cameraAngle, Plan.Walls, RED, 0.62)
				end
				if warning > 0 and inMaze and Plan.inSight(c.at, look, Plan.Security.cameraRange + warning, Plan.Security.cameraAngle + 8, rel) and Plan.clear(c.at, rel, Plan.Walls) then
					warnAt = 1
				end
			end
		end
	end
	-- The laser gates, on and off.
	for _, beam in CollectionService:GetTagged("HeistGate") do
		if beam:IsA("BasePart") then
			local g = Plan.LaserGates[tonumber(beam:GetAttribute("HeistGate")) or 0]
			if g then
				beam.Transparency = if inMaze and Plan.gateOn(g, t) then 0.2 else 0.92
			end
		end
	end
	-- The Early Warning ring at the guest's feet.
	if warning > 0 and inMaze then
		local ring = piece("WarningRing") :: Part
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.1, 5, 5)
		ring.CFrame = CFrame.new(p - Vector3.new(0, 2.85, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Color = if warnAt > 0 then RED else AMBER
		ring.Transparency = if warnAt > 0 then 0.25 else 0.75
	end
	-- The Clue Compass: an arrow toward the nearest clue not yet found, for its seconds.
	if inMaze and os.clock() < compassUntil then
		local best: Vector3? = nil
		local bestD = math.huge
		for n, c in Plan.Clues do
			local found = status.clues and status.clues[n] and status.clues[n].found
			if not found then
				local d = (Vector3.new(c.at.X, 0, c.at.Z) - Vector3.new(rel.X, 0, rel.Z)).Magnitude
				if d < bestD then
					bestD = d
					best = c.at
				end
			end
		end
		if best then
			local dir = Vector3.new(best.X - rel.X, 0, best.Z - rel.Z)
			if dir.Magnitude > 1 then
				local arrow = piece("CompassArrow")
				arrow.Size = Vector3.new(0.5, 0.2, 3)
				arrow.Color = GOLD
				arrow.Transparency = 0.15
				local at = p + dir.Unit * 4 + Vector3.new(0, 1.5, 0)
				arrow.CFrame = CFrame.lookAt(at, at + dir.Unit)
			end
		end
	end
	-- A decoy's spark.
	local d = decoy
	if d and os.clock() < d.untilAt then
		local spark = piece("Decoy") :: Part
		spark.Shape = Enum.PartType.Ball
		spark.Size = Vector3.new(1.4, 1.4, 1.4)
		spark.Color = GOLD
		spark.Transparency = 0.1 + 0.3 * math.abs(math.sin(os.clock() * 6))
		spark.CFrame = CFrame.new(o + d.at + Vector3.new(0, 1.2, 0))
	elseif d then
		decoy = nil
	end
	-- His scan, winding up.
	local s = scan
	if s and t < s.fireAt + 0.2 then
		sector("scan", o, s.from, s.dir, s.range, s.angle, Plan.Cover, RED, 0.35 + 0.3 * math.clamp((s.fireAt - t) / Plan.SCAN_WINDUP, 0, 1))
	elseif s then
		scan = nil
	end
	sweep()
end

function ExecutiveSight.status(view: { [string]: any })
	status = view
end

function ExecutiveSight.compass(room: string?, seconds: number)
	local _ = room
	compassUntil = os.clock() + seconds
end

function ExecutiveSight.decoy(at: any, seconds: number)
	if typeof(at) == "Vector3" then
		decoy = { at = at, untilAt = os.clock() + seconds }
	end
end

function ExecutiveSight.scan(m: { [string]: any }?)
	if m and typeof(m.from) == "Vector3" and typeof(m.dir) == "Vector3" then
		scan = { from = m.from, dir = m.dir, range = tonumber(m.range) or Plan.SCAN_RANGE, angle = tonumber(m.angle) or Plan.SCAN_ANGLE, fireAt = tonumber(m.fireAt) or now() + Plan.SCAN_WINDUP }
	else
		scan = nil
	end
end

function ExecutiveSight.reset()
	status = { phase = "none", toolkit = {}, clues = {} }
	compassUntil = 0
	decoy = nil
	scan = nil
	turned = {}
	sweep()
end

-- (For tests: what's drawn now, by name.)
function ExecutiveSight.drawn(): { [string]: BasePart }
	local out = {}
	for name, p in pool do
		if p.Transparency < 1 then
			out[name] = p
		end
	end
	return out
end

function ExecutiveSight.start()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 1 / 15 then
			return
		end
		acc = 0
		local ok = pcall(ExecutiveSight.step)
		if not ok then
			sweep()
		end
	end)
end

return ExecutiveSight
