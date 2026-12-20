--!strict
-- (Build 149) A brand-new guest's one point of attention in the house: YOUR FIRST HEIST · STEAL A
-- LUXE, in gold, over the way in, with a soft arc of light from the guest's feet to it.
--   In the Foyer        over the Luxe Lounge's door (Layout.RoomDoors.velvet)
--   In the Luxe Lounge  over the heist's own portal (the part tagged AttractionPortal, "luxe")
--   Close to it         its line says "Through this door"
-- Seen through walls, from anywhere in the house. Only on this guest's screen (nobody else sees it).
-- It goes for good once their first haul is banked; it steps away while they're inside a game, on
-- the Concierge's tour or at a table, and comes back if they come out without a haul. It replaces,
-- for a first visit, the old gold arrow to the Concierge (World/ConciergeGuide, kept for its tests).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Voice = require(ReplicatedStorage.Shared.Voice)

local HeistGuide = {}

local V = Voice.HeistGuide
local C = Brand.Colours
local player = Players.LocalPlayer

-- Set by Main: whether to step away for now (the tour, a table), and whether it's done for good
-- (the first haul banked: FirstSteps.heistDone).
HeistGuide.isBusy = function(): boolean
	return false
end
HeistGuide.isDone = function(): boolean
	return false
end

HeistGuide.NEAR = 22 -- studs: close enough that the line says "Through this door"
HeistGuide.HEIGHT = 9 -- studs over the doorway's middle

local active = false
local anchor: Part? = nil
local nearLine: TextLabel? = nil
local beam: Beam? = nil
local from: Attachment? = nil
local loop: RBXScriptConnection? = nil
local lastStep = 0

local function guestRoot(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- The heist's portal in the Lounge, if this screen has it.
local function portal(): BasePart?
	for _, p in CollectionService:GetTagged("AttractionPortal") do
		if p:IsA("BasePart") and p:GetAttribute("Attraction") == "luxe" then
			return p
		end
	end
	return nil
end

-- Where the marker stands for a guest at `at`: the Lounge's door from anywhere but the Lounge, the
-- portal inside it.
function HeistGuide.targetFor(at: Vector3): Vector3
	if Layout.zoneAt(at) == "velvet" then
		local p = portal()
		if p then
			return p.Position + Vector3.new(0, p.Size.Y / 2 + 2, 0)
		end
	end
	local door = Layout.RoomDoors.velvet
	return door.centre + Vector3.new(0, HeistGuide.HEIGHT, 0)
end

local function build(): Part
	local a = Instance.new("Part")
	a.Name = "MaisonHeistGuide"
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.new(0.2, 0.2, 0.2)
	local to = Instance.new("Attachment")
	to.Name = "To"
	to.Parent = a
	local b = Instance.new("BillboardGui")
	b.Name = "Sign"
	b.AlwaysOnTop = true
	b.LightInfluence = 0
	b.MaxDistance = 4000
	b.Size = UDim2.fromOffset(250, 104)
	b.StudsOffset = Vector3.new(0, 2.5, 0)
	b.Parent = a
	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.AnchorPoint = Vector2.new(0.5, 0)
	plate.Position = UDim2.fromScale(0.5, 0)
	plate.Size = UDim2.fromOffset(236, 66)
	plate.BackgroundColor3 = Color3.fromRGB(14, 12, 10)
	plate.BackgroundTransparency = 0.1
	plate.BorderSizePixel = 0
	plate.Parent = b
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = plate
	local edge = Instance.new("UIStroke")
	edge.Color = C.lightGold
	edge.Thickness = 2
	edge.Transparency = 0.1
	edge.Parent = plate
	local kicker = Instance.new("TextLabel")
	kicker.Name = "Kicker"
	kicker.BackgroundTransparency = 1
	kicker.Position = UDim2.fromOffset(0, 8)
	kicker.Size = UDim2.new(1, 0, 0, 16)
	kicker.FontFace = Brand.Fonts.bodyBold
	kicker.TextSize = 13
	kicker.TextColor3 = C.lightGold
	kicker.Text = V.kicker
	kicker.Parent = plate
	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.BackgroundTransparency = 1
	name.Position = UDim2.fromOffset(0, 26)
	name.Size = UDim2.new(1, 0, 0, 32)
	name.FontFace = Brand.Fonts.heavy
	name.TextSize = 26
	name.TextColor3 = Color3.new(1, 1, 1)
	name.Text = V.name
	name.Parent = plate
	local gold = Instance.new("UIGradient")
	gold.Rotation = 90
	gold.Color = ColorSequence.new(Color3.fromRGB(255, 244, 214), Color3.fromRGB(224, 182, 96))
	gold.Parent = name
	local chevron = Instance.new("TextLabel")
	chevron.Name = "Chevron"
	chevron.BackgroundTransparency = 1
	chevron.AnchorPoint = Vector2.new(0.5, 0)
	chevron.Position = UDim2.new(0.5, 0, 0, 70)
	chevron.Size = UDim2.fromOffset(40, 28)
	chevron.FontFace = Brand.Fonts.heavy
	chevron.TextSize = 26
	chevron.TextColor3 = C.brightGold
	chevron.Text = "▼"
	chevron.Parent = b
	nearLine = kicker
	return a
end

local function attachBeam(a: Part)
	local root = guestRoot()
	if not root then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "MaisonHeistGuideFrom"
	att.Position = Vector3.new(0, -1.5, 0)
	att.Parent = root
	from = att
	local b = Instance.new("Beam")
	b.Name = "Guide"
	b.Attachment0 = att
	b.Attachment1 = a:FindFirstChild("To") :: Attachment
	b.Color = ColorSequence.new(C.lightGold, C.gold)
	b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 0.1) })
	b.LightEmission = 1
	b.LightInfluence = 0
	b.FaceCamera = true
	b.Width0 = 0.35
	b.Width1 = 0.35
	b.Segments = 24
	b.CurveSize0 = 6
	b.CurveSize1 = -2
	b.Parent = a
	beam = b
end

local function detachBeam()
	if beam then
		beam:Destroy()
		beam = nil
	end
	if from then
		from:Destroy()
		from = nil
	end
end

-- Whether the marker is up on the screen now (not just started: shown, in the house).
function HeistGuide.showing(): boolean
	local a = anchor
	return a ~= nil and a.Parent ~= nil
end

function HeistGuide.active(): boolean
	return active
end

function HeistGuide.stop()
	if not active then
		return
	end
	active = false
	if loop then
		loop:Disconnect()
		loop = nil
	end
	detachBeam()
	local a = anchor
	anchor = nil
	nearLine = nil
	if a then
		a:Destroy()
	end
end

local function step()
	local t = os.clock()
	if t - lastStep < 0.2 then
		return
	end
	lastStep = t
	local okDone, done = pcall(HeistGuide.isDone)
	if okDone and done == true then
		HeistGuide.stop()
		return
	end
	local a = anchor
	if not a then
		return
	end
	local root = guestRoot()
	local okBusy, busy = pcall(HeistGuide.isBusy)
	local inside = player:GetAttribute("Attraction")
	local away = (okBusy and busy == true) or (type(inside) == "string" and inside ~= "") or root == nil
	if away then
		if a.Parent then
			a.Parent = nil
			detachBeam()
		end
		return
	end
	local at = (root :: BasePart).Position
	local target = HeistGuide.targetFor(at)
	a.CFrame = CFrame.new(target)
	if a.Parent == nil then
		a.Parent = Workspace.CurrentCamera or Workspace
	end
	if beam == nil or from == nil or from.Parent ~= root then
		detachBeam()
		attachBeam(a)
	end
	local line = nearLine
	if line then
		local flat = Vector3.new(target.X - at.X, 0, target.Z - at.Z)
		line.Text = if flat.Magnitude <= HeistGuide.NEAR then V.near else V.kicker
	end
	-- The chevron bobs, gently.
	local sign = a:FindFirstChild("Sign")
	local chevron = sign and sign:FindFirstChild("Chevron")
	if chevron and chevron:IsA("TextLabel") then
		chevron.Position = UDim2.new(0.5, 0, 0, 70 + math.floor(math.sin(t * 4) * 4))
	end
end

-- Starts it for this guest (Main: a first visit, before the first haul). Once a session.
function HeistGuide.start(): boolean
	if active then
		return false
	end
	local okDone, done = pcall(HeistGuide.isDone)
	if okDone and done == true then
		return false
	end
	active = true
	anchor = build()
	lastStep = 0
	loop = RunService.Heartbeat:Connect(function()
		local message = ""
		local ok = xpcall(step, function(e: any)
			message = tostring(e)
		end)
		if not ok then
			warn("[Maison] The first heist's marker stopped: " .. message)
			HeistGuide.stop()
		end
	end)
	step()
	return true
end

return HeistGuide
