--!strict
-- (Build 115) The new guest's tour on this screen (server/FirstSteps keeps it; Figma page "05 ·
-- New-Player Tour"): a compact card from the Concierge at the foot of the screen, never more than
-- a strip (440 wide): what to do now, how far it is, the eleven steps as a line of segments. It
-- folds into a pill at the top left (inside a game it folds by itself, the game's own screen is
-- what matters there). Over the place each step happens, a gold marker with its name and distance;
-- the step's line is a key for the Concierge's gold trail there. Each step done is said and paid
-- by the server (a little Gilt, the first time only); this screen only shows what it's told.
-- The House Tour key replays it from the start.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AttractionList = require(ReplicatedStorage.Shared.Attractions)
local Brand = require(ReplicatedStorage.Shared.Brand)
local Plan = require(ReplicatedStorage.Shared.FirstSteps)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local Announce = require(script.Parent.Announce)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local TourGuide = {}

local C = Brand.Colours
local GOLD = Color3.fromRGB(232, 196, 120)
local GLASS = Color3.fromRGB(12, 13, 16)
local TILE = Color3.fromRGB(22, 24, 30)

type State = { active: boolean, step: number, of: number, id: string?, title: string?, line: string?, action: string?, glyph: string?, place: string?, placeName: string?, target: Vector3?, replay: boolean? }

local state: State = { active = false, step = 0, of = #Plan.Steps }
local folded = false
local card: Frame? = nil
local pill: TextButton? = nil
local marker: BasePart? = nil
local parts: { [string]: any } = {}

local function event(): RemoteEvent?
	local ok, r = pcall(function()
		return Remotes.event("FirstSteps")
	end)
	return if ok then r else nil
end
local function tell(message: { [string]: any })
	local r = event()
	if r then
		r:FireServer(message)
	end
end

local function rootPos(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.CFrame.Position else nil
end

local function inGame(): boolean
	local a = Players.LocalPlayer:GetAttribute(AttractionList.ATTRIBUTE)
	return type(a) == "string" and a ~= ""
end

local function distance(): number?
	local t = state.target
	local p = rootPos()
	if not t or not p then
		return nil
	end
	return math.floor((t - p).Magnitude + 0.5)
end

local function corner(f: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = f
end
local function stroke(f: GuiObject, colour: Color3, t: number)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = colour
	s.Transparency = t
	s.Thickness = 1
	s.Parent = f
end

local function clear()
	if card then
		card:Destroy()
		card = nil
	end
	if pill then
		pill:Destroy()
		pill = nil
	end
	if marker then
		marker:Destroy()
		marker = nil
	end
	parts = {}
end

-- The gold marker over where the step happens: its name and the distance, a beam down to it.
local function drawMarker()
	local t = state.target
	if not state.active or not t or inGame() then
		if marker then
			marker:Destroy()
			marker = nil
		end
		return
	end
	local m = marker
	if not m then
		local p = Instance.new("Part")
		p.Name = "TourMarker"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = GOLD
		p.Transparency = 0.55
		p.Size = Vector3.new(0.35, 12, 0.35)
		local gui = Instance.new("BillboardGui")
		gui.Name = "Label"
		gui.Size = UDim2.fromOffset(220, 34)
		gui.StudsOffset = Vector3.new(0, 8, 0)
		gui.AlwaysOnTop = true
		gui.MaxDistance = 600
		local f = Instance.new("TextLabel")
		f.Name = "Words"
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundColor3 = GLASS
		f.BackgroundTransparency = 0.1
		f.FontFace = Brand.Fonts.bodyBold
		f.TextSize = 14
		f.TextColor3 = GOLD
		f.Text = ""
		corner(f, 17)
		stroke(f, GOLD, 0.3)
		f.Parent = gui
		gui.Parent = p
		p.Parent = Workspace
		marker = p
		m = p
	end
	local mm = m :: BasePart
	mm.CFrame = CFrame.new((t :: Vector3) + Vector3.new(0, 4, 0))
	local label = mm:FindFirstChild("Label")
	local words = label and label:FindFirstChild("Words")
	if words and words:IsA("TextLabel") then
		local d = distance()
		words.Text = string.upper(state.placeName or state.title or "") .. (if d then "  " .. d else "")
	end
end

local function segments(parent: Instance, n: number, of: number, w: number)
	local row = Instance.new("Frame")
	row.Name = "Segments"
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromOffset(w, 4)
	row.Parent = parent
	local gap = 4
	local sw = math.floor((w - gap * (of - 1)) / of)
	for i = 1, of do
		local s = Instance.new("Frame")
		s.Name = "Seg" .. i
		s.Size = UDim2.fromOffset(sw, 4)
		s.Position = UDim2.fromOffset((i - 1) * (sw + gap), 0)
		s.BorderSizePixel = 0
		s.BackgroundColor3 = if i < n then GOLD elseif i == n then Color3.fromRGB(246, 226, 180) else Color3.fromRGB(56, 58, 66)
		corner(s, 2)
		s.Parent = row
	end
	return row
end

local function drawCard()
	if card then
		card:Destroy()
		card = nil
	end
	if pill then
		pill:Destroy()
		pill = nil
	end
	if not state.active or not Announce.ready() then
		Root.setTop("TourPill", nil)
		return
	end
	local phone = Root.phone()
	if folded or inGame() then
		-- The pill: the step and what to do, at the top centre under the house's own pills (the top
		-- left is the house's Gilt and dock), held in the top stack so nothing lands on it; a tap
		-- opens the card.
		local p = Instance.new("TextButton")
		p.Name = "TourPill"
		p.AutoButtonColor = false
		p.Text = ""
		local stepText = string.format("Step %d / %d", state.step, state.of)
		local stepW = math.ceil(Theme.measureAs(stepText, 12, "caps").X) + 6
		local pw = math.min(Root.size().X - 40, (if phone then 560 else 360) + stepW - 86)
		p.Size = UDim2.fromOffset(pw, 34)
		local y = math.max(Root.topClear("TourPill"), 54) + 6
		p.AnchorPoint = Vector2.new(0.5, 0)
		p.Position = UDim2.new(0.5, 0, 0, y)
		p.BackgroundColor3 = GLASS
		p.BackgroundTransparency = 0.06
		corner(p, 17)
		stroke(p, GOLD, 0.35)
		Theme.text(p, stepText, 12, "caps", { Name = "Step", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.new(0, stepW, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, TextWrapped = false })
		Theme.text(p, tostring(state.action or "") .. "  ›", 12, "bodyMedium", { Name = "Action", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14 + stepW + 10, 0.5, 0), Size = UDim2.new(1, -(14 + stepW + 10 + 12), 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.bone, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
		p.Activated:Connect(function()
			folded = false
			drawCard()
		end)
		p.Parent = Root.hud
		pill = p
		Root.setTop("TourPill", y + 34, pw / 2)
		return
	end
	Root.setTop("TourPill", nil)
	local size = Root.size()
	local W = math.min(440, size.X - 24)
	local f = Instance.new("Frame")
	f.Name = "TourGuide"
	f.AnchorPoint = Vector2.new(0.5, 1)
	f.Position = UDim2.new(0.5, 0, 1, -(Root.bottomClear() + (if phone then 60 else 70)))
	f.Size = UDim2.fromOffset(W, if phone then 118 else 124)
	f.BackgroundColor3 = GLASS
	f.BackgroundTransparency = 0.05
	corner(f, 14)
	stroke(f, GOLD, 0.35)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = f
	-- The Concierge's face (his bell), his line.
	local face = Instance.new("TextLabel")
	face.Name = "Face"
	face.Size = UDim2.fromOffset(30, 30)
	face.BackgroundColor3 = Color3.fromRGB(110, 84, 40)
	face.Text = state.glyph or "🛎️"
	face.TextSize = 16
	face.FontFace = Brand.Fonts.body
	corner(face, 15)
	face.Parent = f
	-- (Room at the right for the fold key, and a replay's End key.)
	local right = if state.replay == true then 114 else 74
	Theme.text(f, "The Concierge", 11, "caps", { Name = "Who", Position = UDim2.fromOffset(38, -1), Size = UDim2.new(1, -right, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD })
	Theme.text(f, "“" .. tostring(state.line or "") .. "”", 12, "body", { Name = "Line", Position = UDim2.fromOffset(38, 14), Size = UDim2.new(1, -right, 0, 30), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.bone, TextTruncate = Enum.TextTruncate.AtEnd })
	local fold = Instance.new("TextButton")
	fold.Name = "Fold"
	fold.Size = UDim2.fromOffset(28, 24)
	fold.AnchorPoint = Vector2.new(1, 0)
	fold.Position = UDim2.fromScale(1, 0)
	fold.BackgroundTransparency = 1
	fold.Text = "—"
	fold.TextColor3 = C.smoke
	fold.TextSize = 16
	fold.FontFace = Brand.Fonts.bodyBold
	fold.Activated:Connect(function()
		folded = true
		drawCard()
	end)
	fold.Parent = f
	-- (Build 116) Only a replay (the House Tour key) can be ended early: a new guest's own tour has
	-- no end key (it folds to its pill, and carries on next visit where it was left).
	if state.replay == true then
		local stop = Instance.new("TextButton")
		stop.Name = "EndReplay"
		stop.Size = UDim2.fromOffset(40, 24)
		stop.AnchorPoint = Vector2.new(1, 0)
		stop.Position = UDim2.new(1, -30, 0, 0)
		stop.BackgroundTransparency = 1
		stop.Text = "End"
		stop.TextColor3 = C.smoke
		stop.TextSize = 12
		stop.FontFace = Brand.Fonts.bodyBold
		stop.Activated:Connect(function()
			TourGuide.finish()
		end)
		stop.Parent = f
	end
	-- The objective: a key (the Concierge's gold trail there), with how far it is.
	local row = Instance.new("TextButton")
	row.Name = "Objective"
	row.AutoButtonColor = false
	row.Text = ""
	row.Size = UDim2.new(1, 0, 0, 34)
	row.Position = UDim2.fromOffset(0, 48)
	row.BackgroundColor3 = TILE
	row.BackgroundTransparency = 0.1
	corner(row, 10)
	stroke(row, GOLD, 0.25)
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.Size = UDim2.fromOffset(12, 12)
	ring.AnchorPoint = Vector2.new(0, 0.5)
	ring.Position = UDim2.new(0, 10, 0.5, 0)
	ring.BackgroundTransparency = 1
	corner(ring, 6)
	stroke(ring, C.bone, 0.2)
	ring.Parent = row
	Theme.text(row, tostring(state.action or ""), 13, "bodyMedium", { Name = "Action", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 30, 0.5, 0), Size = UDim2.new(1, -130, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.bone, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
	local far = Theme.text(row, "", 12, "caps", { Name = "Far", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 96, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = GOLD })
	row.Activated:Connect(function()
		tell({ op = "way" })
		Toast.show("The Concierge", "Follow the gold trail on the floor.", 2.5)
	end)
	row.Parent = f
	local seg = segments(f, state.step, state.of, W - 24 - 100)
	seg.AnchorPoint = Vector2.new(0, 1)
	seg.Position = UDim2.new(0, 0, 1, -6)
	Theme.text(f, string.format("Step %d of %d", state.step, state.of), 11, "caps", { Name = "Count", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 2), Size = UDim2.new(0, 92, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.smoke })
	f.Parent = Root.hud
	card = f
	parts.far = far
end

local function tick()
	local far = parts.far :: TextLabel?
	if far and far.Parent then
		local d = distance()
		far.Text = if d then string.format("%d STUDS ›", d) else "SHOW ME ›"
	end
	drawMarker()
end

function TourGuide.state(): State
	return state
end
function TourGuide.card(): Frame?
	return card
end
function TourGuide.pill(): TextButton?
	return pill
end

-- What the server says.
function TourGuide.on(m: { [string]: any })
	if m.op == "state" then
		if m.active == true then
			state = {
				active = true,
				step = tonumber(m.step) or 1,
				of = tonumber(m.of) or #Plan.Steps,
				id = m.id,
				title = m.title,
				line = m.line,
				action = m.action,
				glyph = m.glyph,
				place = m.place,
				placeName = m.placeName,
				target = if typeof(m.target) == "Vector3" then m.target else nil,
				replay = m.replay == true,
			}
		else
			state = { active = false, step = 0, of = #Plan.Steps }
			clear()
		end
		drawCard()
		tick()
	elseif m.op == "stepDone" then
		local gilt = tonumber(m.gilt) or 0
		Toast.show(string.format("✓ Step %d complete · %s", tonumber(m.n) or 0, tostring(m.title or "")), if gilt > 0 then string.format("+%s Gilt · from the Concierge", Rules.format(gilt)) else "On to the next.", 3)
	elseif m.op == "finished" then
		local gilt = tonumber(m.gilt) or 0
		Toast.show("You know the Maison", if gilt > 0 then string.format("The tour's done: +%s Gilt. The House Tour key takes you round again any time.", Rules.format(gilt)) else "The tour's done. The House Tour key takes you round again any time.", 5)
	end
end

-- The House Tour key: the tour from the start (the server pays nothing twice).
function TourGuide.replay()
	folded = false
	tell({ op = "replay" })
end

function TourGuide.finish()
	tell({ op = "end" })
end

function TourGuide.start()
	local r = event()
	if r then
		r.OnClientEvent:Connect(function(m: any)
			if type(m) == "table" then
				TourGuide.on(m)
			end
		end)
	end
	-- (Not before Play: the Home Screen is the house's own welcome.)
	local function ready()
		if not Announce.ready() then
			Announce.after("firstSteps", ready)
			return
		end
		tell({ op = "ready" })
		drawCard()
	end
	ready()
	Players.LocalPlayer:GetAttributeChangedSignal(AttractionList.ATTRIBUTE):Connect(drawCard)
	Root.TopChanged:Connect(function()
		local p = pill
		if p then
			-- (The pill only moves: under whatever the house's top stack now holds.)
			local y = math.max(Root.topClear("TourPill"), 54) + 6
			p.Position = UDim2.new(0.5, 0, 0, y)
			Root.setTop("TourPill", y + 34, p.Size.X.Offset / 2)
		elseif card then
			drawCard()
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc >= 0.5 then
			acc = 0
			pcall(tick)
		end
	end)
end

return TourGuide
