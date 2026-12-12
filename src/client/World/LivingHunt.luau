--!strict
-- (Build 139) The day's hunt on this screen. The server hides the pieces (Workspace.LivingHunt:
-- one part each, numbered "Id", for day "Day") and decides who found one; every guest sees the
-- same pieces. Here: the pieces this guest has already found today are hidden (the server says
-- which: "LivingFound" on the guest), the rest turn slowly and bob a little so a sharp eye catches
-- them, and a find goes off in a small burst of sparkle where the piece stood.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LivingHunt = {}

type Piece = { part: BasePart, base: CFrame, kids: { [BasePart]: CFrame }, phase: number }
local pieces: { [number]: Piece } = {}
local folder: Instance? = nil
local found: { [number]: boolean } = {}

local function idOf(part: Instance): number?
	local id = part:GetAttribute("Id")
	return if type(id) == "number" then id else nil
end

-- The pieces the guest has found today, by number (from the server's "LivingFound": "1,3,4").
function LivingHunt.found(): { [number]: boolean }
	local out = {}
	local text = Players.LocalPlayer:GetAttribute("LivingFound")
	if type(text) == "string" then
		for part in string.gmatch(text, "%d+") do
			out[tonumber(part) :: number] = true
		end
	end
	return out
end

-- Shows or hides piece `p` for this guest only (LocalTransparencyModifier: the server's part is
-- untouched, every other guest still sees it).
local function show(p: Piece, on: boolean)
	local function set(part: BasePart)
		part.LocalTransparencyModifier = if on then 0 else 1
	end
	set(p.part)
	for _, d in p.part:GetDescendants() do
		if d:IsA("BasePart") then
			set(d)
		elseif d:IsA("PointLight") or d:IsA("ParticleEmitter") then
			(d :: any).Enabled = on
		end
	end
end

local function add(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	local id = idOf(part)
	if not id then
		return
	end
	local kids: { [BasePart]: CFrame } = {}
	for _, d in part:GetDescendants() do
		if d:IsA("BasePart") then
			kids[d] = part.CFrame:ToObjectSpace(d.CFrame)
		end
	end
	local p: Piece = { part = part, base = part.CFrame, kids = kids, phase = id * 1.7 }
	pieces[id] = p
	show(p, not found[id])
end

-- How many of today's pieces are in the world, and how many of them are still to find.
function LivingHunt.counts(): (number, number)
	local n, left = 0, 0
	for id in pieces do
		n += 1
		if not found[id] then
			left += 1
		end
	end
	return n, left
end

-- A small burst of sparkle where piece `id` stood (the find, on this screen).
function LivingHunt.burst(id: number)
	local p = pieces[id]
	if not p then
		return
	end
	pcall(function()
		local a = Instance.new("Attachment")
		a.Name = "FoundBurst"
		a.WorldPosition = p.base.Position
		a.Parent = Workspace.Terrain
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(p.part.Color, Color3.fromRGB(255, 246, 214))
		e.LightEmission = 1
		e.Lifetime = NumberRange.new(0.5, 0.9)
		e.Speed = NumberRange.new(6, 11)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		e.Enabled = false
		e.Parent = a
		e:Emit(28)
		task.delay(1.5, function()
			a:Destroy()
		end)
	end)
end

local function refresh()
	found = LivingHunt.found()
	for id, p in pieces do
		show(p, not found[id])
	end
end
LivingHunt.refresh = refresh

-- Keeps the drawn pieces in step with the folder the server keeps (a new day's folder, a piece
-- streamed in or out): looked at twice a second, cheap with six pieces.
local seenFound: string? = nil
local function sync()
	local f = Workspace:FindFirstChild("LivingHunt")
	if f ~= folder then
		folder = f
		table.clear(pieces)
	end
	if f then
		local here: { [number]: boolean } = {}
		for _, c in f:GetChildren() do
			local id = idOf(c)
			if id then
				here[id] = true
				if not pieces[id] or pieces[id].part ~= c then
					add(c)
				end
			end
		end
		for id in pieces do
			if not here[id] then
				pieces[id] = nil
			end
		end
	end
	local text = Players.LocalPlayer:GetAttribute("LivingFound")
	local key = if type(text) == "string" then text else ""
	if key ~= seenFound then
		seenFound = key
		refresh()
	end
end
LivingHunt.sync = sync

function LivingHunt.start()
	found = LivingHunt.found()
	sync()
	task.spawn(function()
		while true do
			task.wait(0.5)
			pcall(sync)
		end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("LivingFound"):Connect(function()
		pcall(sync)
	end)
	-- A slow turn and a little bob, only for pieces near enough to see (a handful at most).
	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		local cam = Workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position else Vector3.zero
		for id, p in pieces do
			if found[id] or not p.part.Parent then
				continue
			end
			if (p.base.Position - eye).Magnitude > 140 then
				continue
			end
			local cf = p.base * CFrame.new(0, math.sin(t * 2 + p.phase) * 0.18, 0) * CFrame.Angles(0, t * 0.9, 0)
			p.part.CFrame = cf
			for kid, rel in p.kids do
				kid.CFrame = cf * rel
			end
		end
	end)
	return folder
end

return LivingHunt
