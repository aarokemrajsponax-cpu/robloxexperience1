--!strict
-- (Build 147) The thumbnail studio: staged shots of the house for the game's page, taken in Roblox
-- Studio with the owner's own avatar and the house's real brainrots: real game, not drawn.
--
-- A guest who played told us the thumbnails looked AI-made. They were drawn outside the game (one
-- poster guest, copied three times, in dark rooms, with no brainrot in sight). These are the game
-- itself, posed and lit: the brainrots in front, a real avatar, bright, one idea a picture.
--
-- Studio only (never in a live server). Play in Studio, then:
--   F7          open / close (everything put back as it was)
--   [ and ]     the shot before / after
--   H           hide the guides, for the capture
--   W A S D Q E move the camera (hold Shift for slow); arrows turn it; Z and X zoom
--   P           print this camera to Output, to paste into SHOTS
--   R           back to the shot's own camera
-- Capture at 1920×1080 (Studio: Test → Device → a 1920×1080 screen) with Studio's screenshot or
-- your own. MARKETING.md has the list, what each one sells, and how to test them.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Brand = require(ReplicatedStorage.Shared.Brand)
local BrainrotFigure = require(ReplicatedStorage.Shared.BrainrotFigure)
local Curios = require(ReplicatedStorage.Shared.Curios)
local Layout = require(ReplicatedStorage.Shared.Layout)

local ShotKit = {}

local player = Players.LocalPlayer
local rgb = Color3.fromRGB

export type Light = {
	clock: number,
	brightness: number,
	exposure: number,
	bloom: number,
	saturation: number,
	contrast: number,
	tint: Color3,
	blur: number, -- how soft what's far behind is (0: none)
}
export type Cast = { id: string, at: Vector3, height: number, tint: Color3? }
export type Shot = {
	name: string,
	sells: string, -- the one idea the picture sells
	from: Vector3,
	at: Vector3,
	fov: number,
	light: Light,
	avatar: { at: Vector3, pose: string }?,
	cast: { Cast },
}

-- The house's own floors (Layout is in the grown house's studs).
local S = Layout.SCALE
local FOYER = 3 * S
local SUITE = Layout.Suite.floorY
local TERRACE = Layout.Terrace.floorY

local GOLDEN: Light = { clock = 17.4, brightness = 3, exposure = 0.25, bloom = 0.55, saturation = 0.2, contrast = 0.12, tint = rgb(255, 240, 222), blur = 0.3 }
local BRIGHT: Light = { clock = 13, brightness = 3.2, exposure = 0.35, bloom = 0.4, saturation = 0.22, contrast = 0.1, tint = rgb(255, 250, 244), blur = 0.25 }
local NIGHT: Light = { clock = 20.6, brightness = 2, exposure = 0.2, bloom = 0.9, saturation = 0.18, contrast = 0.14, tint = rgb(236, 236, 255), blur = 0.2 }

-- The shots, in the order the page shows them. Every brainrot here is a real one (shared/Roster):
-- the names guests search for. Heights: the avatar stands about 5.
ShotKit.SHOTS = {
	{
		name = "Become the richest guest",
		sells = "The game in one picture: you, rich, with real brainrots round you, in a mansion.",
		from = Vector3.new(0, FOYER + 4.5, 13),
		at = Vector3.new(0, FOYER + 3.5, 32),
		fov = 46,
		light = GOLDEN,
		avatar = { at = Vector3.new(0, FOYER, 30), pose = "cheer" },
		cast = {
			{ id = "unicornetto", at = Vector3.new(-5.8, FOYER, 28), height = 5.5 },
			{ id = "coccodrillo", at = Vector3.new(6.2, FOYER, 29), height = 5 },
			{ id = "reginaBallo", at = Vector3.new(-3.8, FOYER, 34.5), height = 6.5 },
			{ id = "moonCheese", at = Vector3.new(4.2, FOYER, 35.5), height = 7 },
		},
	},
	{
		name = "Collect real brainrots",
		sells = "The collection: the brainrots players know, in a row, theirs to own.",
		from = Vector3.new(-1, FOYER + 3.5, 22),
		at = Vector3.new(2, FOYER + 2.8, 40),
		fov = 50,
		light = BRIGHT,
		avatar = { at = Vector3.new(-10, FOYER, 35), pose = "point" },
		cast = {
			{ id = "croissantino", at = Vector3.new(-5, FOYER, 40), height = 4.5 },
			{ id = "bananino", at = Vector3.new(-1, FOYER, 41), height = 4.5 },
			{ id = "espressivo", at = Vector3.new(3, FOYER, 41), height = 4.5 },
			{ id = "polpoPostino", at = Vector3.new(7, FOYER, 40.5), height = 4.5 },
			{ id = "fenicottero", at = Vector3.new(11, FOYER, 39.5), height = 5 },
			{ id = "giraffa", at = Vector3.new(15, FOYER, 38), height = 5.5 },
		},
	},
	{
		name = "They earn while you're away",
		sells = "Your own suite, your brainrots in it, Gilt piling up.",
		from = Vector3.new(-87, SUITE + 4.5, 91),
		at = Vector3.new(-99, SUITE + 3.2, 104),
		fov = 46,
		light = GOLDEN,
		avatar = { at = Vector3.new(-98, SUITE, 102), pose = "proud" },
		cast = {
			{ id = "gattinoGalattico", at = Vector3.new(-103, SUITE, 99), height = 4.5 },
			{ id = "spaghettone", at = Vector3.new(-93, SUITE, 105), height = 5.5 },
			{ id = "pigeonetto", at = Vector3.new(-104, SUITE, 106), height = 4.5 },
		},
	},
	{
		-- (The Grand Ballroom is a place of its own, behind its doors: this is the house's own
		-- party, up on the roof.)
		name = "The Terrace at night",
		sells = "The party on the roof: the city lights, the fire, everyone's brainrots out.",
		from = Vector3.new(112, TERRACE + 4.5, 78),
		at = Vector3.new(100, TERRACE + 3.5, 96),
		fov = 46,
		light = NIGHT,
		avatar = { at = Vector3.new(100, TERRACE, 95), pose = "dance" },
		cast = {
			{ id = "reginaBallo", at = Vector3.new(94, TERRACE, 93), height = 6 },
			{ id = "coccodrillo", at = Vector3.new(105.5, TERRACE, 91), height = 4.5 },
			{ id = "bananino", at = Vector3.new(95, TERRACE, 100), height = 4.5 },
			{ id = "unicornetto", at = Vector3.new(106, TERRACE, 100), height = 6 },
		},
	},
	{
		name = "The house at night",
		sells = "The front door, lit, with the brainrots on the steps: come in.",
		from = Vector3.new(-5, FOYER + 4, -60),
		at = Vector3.new(0, FOYER + 6, -24),
		fov = 48,
		light = NIGHT,
		avatar = { at = Vector3.new(0, FOYER, -32), pose = "wave" },
		cast = {
			{ id = "moonCheese", at = Vector3.new(-7.5, FOYER, -31), height = 6.5 },
			{ id = "unicornetto", at = Vector3.new(7.5, FOYER, -31), height = 6 },
			{ id = "croissantino", at = Vector3.new(-4, FOYER, -38), height = 4.5 },
			{ id = "bananino", at = Vector3.new(4, FOYER, -38), height = 4.5 },
		},
	},
} :: { Shot }

-- The poses, as turns of the R15 joints (radians about X, Y, Z in each joint's own frame).
-- No animation assets: the joints are only turned, and put back.
type Turn = { x: number?, y: number?, z: number? }
ShotKit.POSES = {
	cheer = { RightShoulder = { z = 2.55 }, LeftShoulder = { z = -2.55 }, RightElbow = { z = 0.35 }, LeftElbow = { z = -0.35 }, Neck = { x = 0.2 } },
	point = { RightShoulder = { x = 1.5, y = 0.25 }, LeftShoulder = { z = -0.25 }, Neck = { y = 0.35 } },
	proud = { RightShoulder = { z = 0.75 }, LeftShoulder = { z = -0.75 }, RightElbow = { z = -1.5 }, LeftElbow = { z = 1.5 }, Neck = { x = 0.12 } },
	dance = { RightShoulder = { z = 2.3, x = 0.3 }, LeftShoulder = { z = -0.6, x = -0.4 }, Waist = { z = 0.12 }, RightHip = { z = 0.2 }, Neck = { z = -0.15 } },
	wave = { RightShoulder = { z = 2.2 }, RightElbow = { z = 0.7 }, LeftShoulder = { z = -0.15 } },
} :: { [string]: { [string]: Turn } }

local active = false
local index = 1
local guidesShown = true
local folder: Folder? = nil
local gui: ScreenGui? = nil
local label: TextLabel? = nil
local guides: Frame? = nil
local connections: { RBXScriptConnection } = {}
local hidden: { [ScreenGui]: boolean } = {}
local cameraWas: { kind: Enum.CameraType, cf: CFrame, fov: number }? = nil
local lightWas: { [string]: any }? = nil
local effects: { Instance } = {}
local rigWas: { joints: { [Motor6D]: CFrame }, anchored: boolean, cf: CFrame, animate: LocalScript? }? = nil
local camPos = Vector3.zero
local yaw, pitch, fov = 0, 0, 50

function ShotKit.allowed(): boolean
	return RunService:IsStudio()
end

function ShotKit.active(): boolean
	return active
end

function ShotKit.index(): number
	return index
end

-- The camera as a line to paste into SHOTS.
function ShotKit.describe(): string
	local look = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0).LookVector
	local at = camPos + look * 24
	return string.format("from = Vector3.new(%.1f, %.1f, %.1f), at = Vector3.new(%.1f, %.1f, %.1f), fov = %d,", camPos.X, camPos.Y, camPos.Z, at.X, at.Y, at.Z, math.floor(fov + 0.5))
end

-- Where the floor is under a point (the house's own floor, else the shot's number).
local function floorAt(p: Vector3): number
	local params = RaycastParams.new()
	local skip: { Instance } = {}
	if folder then
		table.insert(skip, folder)
	end
	if player.Character then
		table.insert(skip, player.Character)
	end
	params.FilterDescendantsInstances = skip
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ok, hit = pcall(function()
		return Workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), params)
	end)
	if ok and hit and math.abs(hit.Position.Y - p.Y) < 6 then
		return hit.Position.Y
	end
	return p.Y
end

local function setCamera(from: Vector3, at: Vector3, f: number)
	camPos = from
	local look = (at - from).Unit
	yaw = math.atan2(-look.X, -look.Z)
	pitch = math.asin(math.clamp(look.Y, -1, 1))
	fov = f
end

local function applyCamera()
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.new(camPos) * CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
		camera.FieldOfView = fov
	end
end

local LIGHT_KEYS = { "ClockTime", "Brightness", "ExposureCompensation" }

local function applyLight(l: Light)
	Lighting.ClockTime = l.clock
	Lighting.Brightness = l.brightness
	Lighting.ExposureCompensation = l.exposure
	for _, e in effects do
		if e:IsA("BloomEffect") then
			e.Intensity = l.bloom
		elseif e:IsA("ColorCorrectionEffect") then
			e.Saturation = l.saturation
			e.Contrast = l.contrast
			e.TintColor = l.tint
		elseif e:IsA("DepthOfFieldEffect") then
			e.FarIntensity = l.blur
		end
	end
end

local function pose(name: string)
	local character = player.Character
	local was = rigWas
	if not character or not was then
		return
	end
	for joint, c0 in was.joints do
		joint.C0 = c0
	end
	local turns = ShotKit.POSES[name]
	if not turns then
		return
	end
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") then
			local t = turns[d.Name]
			local c0 = was.joints[d]
			if t and c0 then
				d.C0 = c0 * CFrame.Angles(t.x or 0, t.y or 0, t.z or 0)
			end
		end
	end
end

-- The avatar: still (its animations off), stood on the shot's mark facing the camera, posed.
local function holdAvatar()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then
		return
	end
	local joints: { [Motor6D]: CFrame } = {}
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") then
			joints[d] = d.C0
		end
	end
	local animate = character:FindFirstChild("Animate")
	rigWas = { joints = joints, anchored = root.Anchored, cf = root.CFrame, animate = if animate and animate:IsA("LocalScript") then animate else nil }
	if animate and animate:IsA("LocalScript") then
		animate.Disabled = true
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in animator:GetPlayingAnimationTracks() do
			track:Stop(0)
		end
	end
	root.Anchored = true
end

local function placeAvatar(shot: Shot)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local a = shot.avatar
	if not a or not root or not root:IsA("BasePart") then
		return
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local lift = (if humanoid then humanoid.HipHeight else 2) + root.Size.Y / 2
	local feet = Vector3.new(a.at.X, floorAt(a.at), a.at.Z)
	local toward = Vector3.new(shot.from.X, feet.Y, shot.from.Z)
	root.CFrame = CFrame.lookAt(feet + Vector3.new(0, lift, 0), toward + Vector3.new(0, lift, 0))
	pose(a.pose)
end

local function releaseAvatar()
	local was = rigWas
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not was then
		return
	end
	for joint, c0 in was.joints do
		if joint.Parent then
			joint.C0 = c0
		end
	end
	if root and root:IsA("BasePart") then
		root.CFrame = was.cf
		root.Anchored = was.anchored
	end
	if was.animate and was.animate.Parent then
		was.animate.Disabled = false
	end
	rigWas = nil
end

local function stage(shot: Shot)
	local f = folder
	if not f then
		return
	end
	f:ClearAllChildren()
	for _, c in shot.cast do
		if not Curios.byId[c.id] then
			continue
		end
		local ok, model = pcall(BrainrotFigure.build, c.id, c.height, nil, c.tint)
		if ok and model then
			local feet = Vector3.new(c.at.X, floorAt(c.at), c.at.Z)
			local toward = Vector3.new(shot.from.X, feet.Y, shot.from.Z)
			BrainrotFigure.place(model, CFrame.lookAt(feet, toward))
			model.Parent = f
		end
	end
end

local function refreshLabel()
	local l = label
	local shot = ShotKit.SHOTS[index]
	if l and shot then
		l.Text = string.format("SHOT %d OF %d  ·  %s\n%s\n[ ]  shot    H  hide guides    WASD QE  move    arrows  turn    Z X  zoom    P  print camera    R  reset    F7  close", index, #ShotKit.SHOTS, string.upper(shot.name), shot.sells)
	end
	local g = guides
	if g then
		g.Visible = guidesShown
	end
end

function ShotKit.go(i: number)
	if not active then
		return
	end
	index = (i - 1) % #ShotKit.SHOTS + 1
	local shot = ShotKit.SHOTS[index]
	setCamera(shot.from, shot.at, shot.fov)
	applyCamera()
	applyLight(shot.light)
	stage(shot)
	placeAvatar(shot)
	for _, e in effects do
		if e:IsA("DepthOfFieldEffect") then
			local a = shot.avatar
			e.FocusDistance = if a then (a.at - shot.from).Magnitude else (shot.at - shot.from).Magnitude
		end
	end
	refreshLabel()
end

function ShotKit.toggleGuides()
	guidesShown = not guidesShown
	refreshLabel()
end

-- The guides: the 16:9 frame the page shows (what's outside it shaded), its thirds, and the words.
local function buildGui(playerGui: Instance)
	local g = Instance.new("ScreenGui")
	g.Name = "MaisonShotKit"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 1000
	gui = g -- (known before it's added, so the hiding never takes it for the game's own)
	g.Parent = playerGui
	local layer = Instance.new("Frame")
	layer.Name = "Guides"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.Parent = g
	guides = layer
	-- The 16:9 box, as large as the screen allows, and the shade round it.
	local box = Instance.new("Frame")
	box.Name = "Frame16x9"
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(1, 1)
	box.Parent = layer
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 16 / 9
	ratio.Parent = box
	local edge = Instance.new("UIStroke")
	edge.Color = Brand.Colours.gold
	edge.Thickness = 2
	edge.Transparency = 0.2
	edge.Parent = box
	for i = 1, 2 do
		for _, vertical in { true, false } do
			local line = Instance.new("Frame")
			line.Name = (if vertical then "Third" else "Level") .. i
			line.BorderSizePixel = 0
			line.BackgroundColor3 = Brand.Colours.gold
			line.BackgroundTransparency = 0.55
			line.Size = if vertical then UDim2.new(0, 1, 1, 0) else UDim2.new(1, 0, 0, 1)
			line.Position = if vertical then UDim2.fromScale(i / 3, 0) else UDim2.fromScale(0, i / 3)
			line.Parent = box
		end
	end
	local words = Instance.new("TextLabel")
	words.Name = "Words"
	words.BackgroundColor3 = Color3.new(0, 0, 0)
	words.BackgroundTransparency = 0.35
	words.AutomaticSize = Enum.AutomaticSize.XY
	words.Position = UDim2.fromOffset(12, 12)
	words.FontFace = Brand.Fonts.body
	words.TextSize = 14
	words.TextColor3 = Color3.new(1, 1, 1)
	words.TextXAlignment = Enum.TextXAlignment.Left
	words.Parent = layer
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = words
	label = words
end

local function onKey(input: InputObject, processed: boolean)
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.F7 then
		if active then
			ShotKit.close()
		else
			ShotKit.open()
		end
		return
	end
	if not active then
		return
	end
	if k == Enum.KeyCode.RightBracket then
		ShotKit.go(index + 1)
	elseif k == Enum.KeyCode.LeftBracket then
		ShotKit.go(index - 1)
	elseif k == Enum.KeyCode.H then
		ShotKit.toggleGuides()
	elseif k == Enum.KeyCode.P then
		print("[Maison] shot " .. index .. ": " .. ShotKit.describe())
	elseif k == Enum.KeyCode.R then
		ShotKit.go(index)
	end
end

local function step(dt: number)
	if not active then
		return
	end
	local slow = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
	local speed = if slow then 3 else 12
	local move = Vector3.zero
	local function down(k: Enum.KeyCode): boolean
		return UserInputService:IsKeyDown(k)
	end
	if down(Enum.KeyCode.W) then
		move += Vector3.new(0, 0, -1)
	end
	if down(Enum.KeyCode.S) then
		move += Vector3.new(0, 0, 1)
	end
	if down(Enum.KeyCode.A) then
		move += Vector3.new(-1, 0, 0)
	end
	if down(Enum.KeyCode.D) then
		move += Vector3.new(1, 0, 0)
	end
	if down(Enum.KeyCode.E) then
		move += Vector3.new(0, 1, 0)
	end
	if down(Enum.KeyCode.Q) then
		move += Vector3.new(0, -1, 0)
	end
	local turn = if slow then 0.3 else 0.9
	if down(Enum.KeyCode.Left) then
		yaw += turn * dt
	end
	if down(Enum.KeyCode.Right) then
		yaw -= turn * dt
	end
	if down(Enum.KeyCode.Up) then
		pitch = math.clamp(pitch + turn * dt, -1.4, 1.4)
	end
	if down(Enum.KeyCode.Down) then
		pitch = math.clamp(pitch - turn * dt, -1.4, 1.4)
	end
	if down(Enum.KeyCode.Z) then
		fov = math.clamp(fov - 20 * dt, 20, 90)
	end
	if down(Enum.KeyCode.X) then
		fov = math.clamp(fov + 20 * dt, 20, 90)
	end
	if move.Magnitude > 0 then
		local flat = CFrame.fromEulerAnglesYXZ(0, yaw, 0)
		camPos += (flat:VectorToWorldSpace(Vector3.new(move.X, 0, move.Z)) + Vector3.new(0, move.Y, 0)) * speed * dt
	end
	-- (The house's own moods set the light as rooms change: the shot's light is held.)
	local shot = ShotKit.SHOTS[index]
	if shot then
		Lighting.ClockTime = shot.light.clock
		Lighting.Brightness = shot.light.brightness
		Lighting.ExposureCompensation = shot.light.exposure
	end
	applyCamera()
end

function ShotKit.open()
	if active or not ShotKit.allowed() then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	active = true
	-- Nothing of the game's interface in the picture; put back exactly as it was.
	hidden = {}
	for _, g in playerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			hidden[g] = true
			g.Enabled = false
		end
	end
	table.insert(connections, playerGui.ChildAdded:Connect(function(g: Instance)
		if active and g:IsA("ScreenGui") and g ~= gui and g.Enabled then
			hidden[g] = true
			g.Enabled = false
		end
	end))
	local camera = Workspace.CurrentCamera
	if camera then
		cameraWas = { kind = camera.CameraType, cf = camera.CFrame, fov = camera.FieldOfView }
	end
	local was: { [string]: any } = {}
	for _, key in LIGHT_KEYS do
		was[key] = (Lighting :: any)[key]
	end
	lightWas = was
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "MaisonShotBloom"
	bloom.Size = 28
	bloom.Threshold = 0.92
	bloom.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "MaisonShotGrade"
	grade.Parent = Lighting
	local focus = Instance.new("DepthOfFieldEffect")
	focus.Name = "MaisonShotFocus"
	focus.InFocusRadius = 16
	focus.NearIntensity = 0
	focus.Parent = Lighting
	effects = { bloom, grade, focus }
	local f = Instance.new("Folder")
	f.Name = "MaisonShotKit"
	f.Parent = Workspace
	folder = f
	buildGui(playerGui)
	holdAvatar()
	table.insert(connections, RunService.RenderStepped:Connect(step))
	ShotKit.go(index)
end

function ShotKit.close()
	if not active then
		return
	end
	active = false
	for _, c in connections do
		c:Disconnect()
	end
	connections = {}
	releaseAvatar()
	for g in hidden do
		if g.Parent then
			g.Enabled = true
		end
	end
	hidden = {}
	for _, e in effects do
		e:Destroy()
	end
	effects = {}
	local was = lightWas
	if was then
		for key, v in was do
			(Lighting :: any)[key] = v
		end
	end
	lightWas = nil
	local camera = Workspace.CurrentCamera
	local cw = cameraWas
	if camera and cw then
		camera.CameraType = cw.kind
		camera.CFrame = cw.cf
		camera.FieldOfView = cw.fov
	end
	cameraWas = nil
	if folder then
		folder:Destroy()
	end
	folder = nil
	if gui then
		gui:Destroy()
	end
	gui, label, guides = nil, nil, nil
end

-- Bound once by Main, in Studio only.
local bound = false
function ShotKit.init()
	if bound or not ShotKit.allowed() then
		return
	end
	bound = true
	UserInputService.InputBegan:Connect(onKey)
end

return ShotKit
