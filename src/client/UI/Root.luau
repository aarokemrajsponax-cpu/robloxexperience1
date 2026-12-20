--!strict
-- The screen layers, their scale on small phones, and the panel stack. Panels layer:
-- closing one returns you exactly where you were. While a panel is open the world behind
-- it falls softly out of focus and the music dips.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Ease = require(ReplicatedStorage.Shared.Ease)
local Fade = require(script.Parent.Fade)
local Flourish = require(script.Parent.Flourish)

local Root = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local function screen(name: string, order: number, insets: Enum.ScreenInsets): ScreenGui
	local existing = playerGui:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.IgnoreGuiInset = insets == Enum.ScreenInsets.None
	gui.ScreenInsets = insets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	return gui
end

Root.intro = screen("MaisonIntro", 100, Enum.ScreenInsets.None)
-- Notices sit above every panel: one that arrives while a panel is open is read, not buried.
Root.toasts = screen("MaisonToasts", 60, Enum.ScreenInsets.CoreUISafeInsets)
Root.panels = screen("MaisonPanels", 50, Enum.ScreenInsets.CoreUISafeInsets)
Root.dialogue = screen("MaisonDialogue", 40, Enum.ScreenInsets.CoreUISafeInsets)
Root.hud = screen("MaisonHud", 20, Enum.ScreenInsets.CoreUISafeInsets)
Root.prompts = screen("MaisonPrompts", 15, Enum.ScreenInsets.CoreUISafeInsets)

-- One UIScale per layer so everything fits the smallest phone.
local scales: { UIScale } = {}
for _, gui in { Root.intro, Root.toasts, Root.panels, Root.dialogue, Root.hud, Root.prompts } do
	local s = Instance.new("UIScale")
	s.Parent = gui
	table.insert(scales, s)
end

function Root.viewport(): Vector2
	local camera = Workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.new(1280, 720)
end

Root.scale = 1
-- Called after the scale changes (Theme sets small text larger when everything is scaled down).
Root.rescaled = {} :: { (scale: number) -> () }
local function rescale()
	local v = Root.viewport()
	local short = math.min(v.X, v.Y)
	local before = Root.scale
	Root.scale = math.clamp(short / 640, 0.62, 1.25)
	for _, s in scales do
		s.Scale = Root.scale
	end
	if Root.scale ~= before then
		for _, fn in Root.rescaled do
			fn(Root.scale)
		end
	end
end
rescale()
local function watchCamera()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
end
watchCamera()
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	watchCamera()
	rescale()
end)

-- (Build 96) A phone held sideways: a short screen, everything drawn small (Root.scale is set
-- from the screen's short side). The HUD keeps less on it.
function Root.phone(): boolean
	return Root.scale < 0.75
end

-- Usable size of a layer in unscaled pixels.
-- Usable size of a layer in unscaled pixels: below Roblox's top bar, which panels sit under.
function Root.size(): Vector2
	local v = Root.viewport()
	local ok, top = pcall(function()
		return GuiService:GetGuiInset()
	end)
	local inset = if ok and typeof(top) == "Vector2" then top.Y else 0
	return Vector2.new(v.X, math.max(200, v.Y - inset)) / Root.scale
end

-- Soft focus behind panels (local only).
local focus = Instance.new("DepthOfFieldEffect")
focus.Name = "MaisonFocus"
focus.Enabled = false
focus.FarIntensity = 0
focus.NearIntensity = 0
focus.FocusDistance = 0.05
focus.InFocusRadius = 0
focus.Parent = Lighting

local blurGoal = { FarIntensity = 0.55, NearIntensity = 0.4, FocusDistance = 0.05, InFocusRadius = 0 }
local clearGoal = { FarIntensity = 0, NearIntensity = 0 }

-- A resting focus under no panel: at the table, the felt sharp and the room behind it soft.
export type Focus = { FocusDistance: number, InFocusRadius: number, FarIntensity: number }
local baseFocus: Focus? = nil

export type Panel = {
	name: string,
	group: Frame,
	onClose: (() -> ())?,
	blur: boolean,
}

local stack: { Panel } = {}
Root.sticky = { Round = true } :: { [string]: boolean }
local dip: ((boolean) -> ())? = nil

function Root.onDip(fn: (boolean) -> ())
	dip = fn
end

local function updateFocus()
	local anyBlur = false
	for _, p in stack do
		if p.blur then
			anyBlur = true
		end
	end
	local base = baseFocus
	if anyBlur then
		focus.Enabled = true
		Ease.play(focus, Ease.panel, blurGoal)
	elseif base then
		focus.Enabled = true
		Ease.play(focus, Ease.settle, { FocusDistance = base.FocusDistance, InFocusRadius = base.InFocusRadius, FarIntensity = base.FarIntensity, NearIntensity = 0 })
	else
		local t = Ease.play(focus, Ease.panel, clearGoal)
		t.Completed:Once(function()
			if #stack == 0 and baseFocus == nil then
				focus.Enabled = false
			end
		end)
	end
	if dip then
		dip(anyBlur)
	end
	-- The world's prompts step back while a panel is open.
	Root.prompts.Enabled = #stack == 0
end

function Root.setFocus(goal: Focus?)
	baseFocus = goal
	updateFocus()
end

local panelChanged = Instance.new("BindableEvent")
Root.PanelsChanged = panelChanged.Event

-- What stands along the top of the screen (the events strip, Admin Abuse's headline), centred, as
-- the lowest edge of each in the UI's own units and how far it reaches either side of the middle:
-- notices come in below it all, never over it, and a card at the side steps down only if it meets it.
type TopEdge = { bottom: number, half: number }
local topEdges: { [string]: TopEdge } = {}
local topChanged = Instance.new("BindableEvent")
Root.TopChanged = topChanged.Event

function Root.setTop(key: string, bottom: number?, halfWidth: number?)
	local was = topEdges[key]
	if bottom == nil then
		if was == nil then
			return
		end
		topEdges[key] = nil
	else
		local half = halfWidth or math.huge
		if was and was.bottom == bottom and was.half == half then
			return
		end
		topEdges[key] = { bottom = bottom, half = half }
	end
	topChanged:Fire()
end

-- How far right the dock down the left reaches (set by QuickDock), in the UI's own units.
Root.left = 0
-- ...and how far down it reaches (0 before it's laid out).
Root.leftBottom = 0
-- ...and where it starts (the foot of the Gilt and the Fortune along the top left; 0 before then).
Root.leftTop = 0

-- (Build 104) The right-hand column, in the UI's own units. Down from the top: the foot of the
-- top-right keys and the NEXT card under them (set by the Objective). Up from the bottom: the
-- Friend Boost in the corner (set by FriendBooster: where it begins, how tall and wide it stands
-- now; 0 tall when it isn't showing), and above it the HOUSE TOUR key (set by QuickDock: how far
-- up the corner's stack reaches with it, so the companion key stands clear above).
Root.rightTop = 58
Root.corner = { up = 18, height = 0, width = 0 }
Root.cornerReach = 0
Root.cornerRow = 0
local cornerChanged = Instance.new("BindableEvent")
Root.CornerChanged = cornerChanged.Event

function Root.setRightTop(bottom: number)
	bottom = math.floor(bottom + 0.5)
	if Root.rightTop ~= bottom then
		Root.rightTop = bottom
		cornerChanged:Fire()
	end
end

function Root.setCorner(up: number, height: number, width: number)
	local c = Root.corner
	if c.up ~= up or c.height ~= height or c.width ~= width then
		Root.corner = { up = up, height = height, width = width }
		cornerChanged:Fire()
	end
end

-- (`reach`: how far up from the bottom the corner's stack now stands; `row`: how wide its
-- bottom line is from the right edge, the Friend Boost and the key beside it when it's there.)
function Root.setCornerReach(reach: number, row: number)
	if Root.cornerReach ~= reach or Root.cornerRow ~= row then
		Root.cornerReach = reach
		Root.cornerRow = row
		cornerChanged:Fire()
	end
end

-- How wide a centred panel may be: what it wants, no wider than the screen, and (when there's
-- room for a proper panel beside it) clear of the dock down the left, so the two never overlap.
function Root.panelWidth(want: number): number
	local s = Root.size()
	local room = s.X - 24
	local beside = math.floor((s.X / 2 - Root.left - 12) * 2)
	return math.min(want, room, if beside >= 380 then beside else room)
end

-- What stands along the foot of the screen (the sorting screen's row of cases), as how far up
-- from the bottom it reaches in the UI's own units: notices in the corner sit above it.
local bottomEdges: { [string]: number? } = {}

-- (A change here fires TopChanged too: every HUD that places its keys along the foot already
-- listens to it, so the keys rise above the hotbar the moment it appears, a pistol handed over
-- mid-run included. Until Build 86 they stayed where they were placed, under the hotbar.)
function Root.setBottom(key: string, height: number?)
	if bottomEdges[key] == height then
		return
	end
	bottomEdges[key] = height
	topChanged:Fire()
end

-- (`except`: a strip's own key, so what it says of itself never pushes it up.)
function Root.bottomClear(except: string?): number
	local high = 0
	for key, h in bottomEdges do
		if key ~= except then
			high = math.max(high, h :: number)
		end
	end
	return high
end

-- The lowest edge of what stands along the top (0: nothing there).
-- (`except`: a strip's own key, so what it says of itself never pushes it further down.)
-- (Build 115) A follower stacks under everything else at the top and is skipped by those that hold
-- a place there themselves (else each would push the other down for ever); what doesn't hold a
-- place (a tracker, a banner) asks for it with `withFollowers`. (The new guest's tour pill that
-- was one is gone, Build 118: nothing follows now, and the option is harmless.)
Root.followers = {} :: { [string]: boolean }

function Root.topClear(except: string?, withFollowers: boolean?): number
	local low = 0
	for key, edge in topEdges do
		if key ~= except and (withFollowers or not Root.followers[key]) then
			low = math.max(low, edge.bottom)
		end
	end
	return low
end

-- The same, counting only what reaches across from `left` to `right` (UI units from the left).
function Root.topClearAt(left: number, right: number, except: string?, withFollowers: boolean?): number
	local middle = Root.size().X / 2
	local low = 0
	for key, edge in topEdges do
		if key ~= except and (withFollowers or not Root.followers[key]) and middle - edge.half < right and middle + edge.half > left then
			low = math.max(low, edge.bottom)
		end
	end
	return low
end

-- Each panel eases in from a touch smaller and lower, and eases away the same way.
local function openScale(group: Frame): UIScale
	local existing = group:FindFirstChild("OpenScale")
	if existing and existing:IsA("UIScale") then
		return existing
	end
	local s = Instance.new("UIScale")
	s.Name = "OpenScale"
	s.Parent = group
	return s
end

local function show(group: Frame)
	group.Visible = true
	Fade.set(group, 1)
	local startPos = group.Position
	-- (Build 94) It springs up into place, a touch past full size, and a band of light sweeps
	-- across its glass as it lands (UI/Flourish; calmer with the motion setting turned down).
	-- (Build 136) A card that stands between a guest and a purchase (a closer look, a "confirm")
	-- arrives calmly: barely a rise, barely a pop, so the key you're reaching for doesn't move
	-- away from the pointer while it lands.
	local calm = group:GetAttribute("Calm") == true
	group.Position = startPos + UDim2.fromOffset(0, if calm then 6 else 24)
	openScale(group)
	Fade.to(group, Ease.scaled(Ease.info(if calm then 0.18 else 0.3, Enum.EasingStyle.Quad)), 0, { Position = startPos })
	Flourish.pop(group, if calm then 0.96 else 0.78) -- (Build 112: was 0.86, a bigger arrival)
	local fill = group:FindFirstChild("Fill")
	Flourish.sheen(if fill and fill:IsA("GuiObject") then fill else group, 0.18)
	-- (Build 110) Its cards cascade in, and each lifts under the pointer (once it's filled in).
	task.defer(Flourish.cascade, group)
end

local function hide(group: Frame, destroy: boolean)
	local startPos = group.Position
	Ease.play(openScale(group), Ease.scaled(Ease.info(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)), { Scale = 0.9 })
	local t = Fade.to(group, Ease.scaled(Ease.quick), 1, { Position = startPos + UDim2.fromOffset(0, 14) })
	t.Completed:Once(function()
		group.Position = startPos
		if destroy then
			group:Destroy()
		else
			group.Visible = false
		end
	end)
end

-- (Build 109) Every panel has the same close key: a small obsidian disc with a fine champagne
-- ring at its top right corner (as well as any Close key it has of its own, and Esc / B).
-- Under the pointer its ring brightens and the cross turns ivory; pressed, it sinks a touch.
-- A decision panel (Root.sticky) has none: it waits for its choice.
Root.noCloseKey = {} :: { [string]: boolean }
local function closeKey(name: string, group: Frame)
	if Root.sticky[name] or Root.noCloseKey[name] or group:GetAttribute("NoCloseKey") == true or group:FindFirstChild("CloseKey") then
		return
	end
	local champagne = Color3.fromRGB(216, 188, 132)
	local key = Instance.new("TextButton")
	key.Name = "CloseKey"
	key.AutoButtonColor = false
	key.AnchorPoint = Vector2.new(1, 0)
	key.Position = UDim2.new(1, -12, 0, 12)
	key.Size = UDim2.fromOffset(34, 34)
	key.BackgroundColor3 = Color3.fromRGB(20, 22, 27)
	key.BackgroundTransparency = 0.05
	key.Text = "×"
	key.TextSize = 24
	key.TextColor3 = Color3.fromRGB(217, 207, 190)
	key.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
	key.ZIndex = 20
	key.Selectable = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = key
	local ring = Instance.new("UIStroke")
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Color = champagne
	ring.Transparency = 0.5
	ring.Thickness = 1
	ring.Parent = key
	local size = Instance.new("UIScale")
	size.Parent = key
	key.MouseEnter:Connect(function()
		Ease.play(ring, Ease.quick, { Transparency = 0 })
		Ease.play(key, Ease.quick, { TextColor3 = Color3.fromRGB(244, 238, 227), BackgroundColor3 = Color3.fromRGB(38, 42, 51) })
	end)
	key.MouseLeave:Connect(function()
		Ease.play(ring, Ease.quick, { Transparency = 0.5 })
		Ease.play(key, Ease.quick, { TextColor3 = Color3.fromRGB(217, 207, 190), BackgroundColor3 = Color3.fromRGB(20, 22, 27) })
	end)
	key.MouseButton1Down:Connect(function()
		Ease.play(size, Ease.info(0.1, Enum.EasingStyle.Quad), { Scale = 0.92 })
	end)
	key.MouseButton1Up:Connect(function()
		Ease.play(size, Ease.info(0.22, Enum.EasingStyle.Back), { Scale = 1 })
	end)
	key.Activated:Connect(function()
		if Root.isOpen(name) then
			Root.close(name)
		end
	end)
	key.Parent = group
end

-- Opens a panel on top of whatever is showing. The one beneath fades back while this is up.
function Root.open(name: string, group: Frame, onClose: (() -> ())?, blur: boolean?)
	for i = #stack, 1, -1 do
		if stack[i].name == name then
			table.remove(stack, i)
		end
	end
	local below = stack[#stack]
	if below then
		Fade.to(below.group, Ease.quick, 1)
		below.group.Interactable = false
	end
	local panel: Panel = { name = name, group = group, onClose = onClose, blur = blur ~= false }
	table.insert(stack, panel)
	group.Interactable = true
	closeKey(name, group)
	show(group)
	updateFocus()
	panelChanged:Fire()
end

function Root.close(name: string?)
	local index = #stack
	if name then
		index = 0
		for i, p in stack do
			if p.name == name then
				index = i
			end
		end
	end
	if index == 0 then
		return
	end
	local panel = table.remove(stack, index) :: Panel
	hide(panel.group, true)
	local top = stack[#stack]
	if top then
		top.group.Interactable = true
		Fade.to(top.group, Ease.panel, 0)
	end
	updateFocus()
	panelChanged:Fire()
	if panel.onClose then
		panel.onClose()
	end
end

function Root.isOpen(name: string?): boolean
	if name == nil then
		return #stack > 0
	end
	for _, p in stack do
		if p.name == name then
			return true
		end
	end
	return false
end

-- (Build 146) Whether an open panel covers the HUD. A light card (the introduction, which points
-- the gold hand at the Gilt bar and the Fortune plaque) leaves the HUD in sight.
Root.light = { Tutorial = true } :: { [string]: boolean }
function Root.covered(): boolean
	for _, p in stack do
		if not Root.light[p.name] then
			return true
		end
	end
	return false
end

function Root.top(): string?
	local p = stack[#stack]
	return if p then p.name else nil
end

-- How much of the screen is free to the right of the top panel (in the UI's own units), worked
-- out from where it is placed, not where it is drawn (it may still be easing in). 0 with none open.
function Root.rightOfTop(): number
	local p = stack[#stack]
	if not p then
		return 0
	end
	local s = Root.size()
	local g = p.group
	local w = g.Size.X.Scale * s.X + g.Size.X.Offset
	local left = g.Position.X.Scale * s.X + g.Position.X.Offset - g.AnchorPoint.X * w
	return math.max(0, s.X - (left + w))
end

-- Esc (or B on a gamepad) closes the top panel.
ContextActionService:BindActionAtPriority("MaisonClosePanel", function(_, inputState)
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	local top = stack[#stack]
	-- Decision panels (the round summary) stay until a choice is made.
	if top and not Root.sticky[top.name] then
		Root.close()
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end, false, 3000, Enum.KeyCode.ButtonB)

---------------------------------------------------------------------------------------------------
-- (Build 149) The calm house HUD. A brand-new guest, before their first heist is claimed, sees what
-- the brief asks for and nothing more: their Gilt, their rank, the one goal card and the top keys
-- (Play and Menu). Everything else (the dock, House Tour, the gift timer, the hunt, the Hot Spot,
-- Friend Boost, the events strip, perks, surges, the Shop key...) waits in a hidden holder that
-- covers the HUD exactly, so each piece keeps its own place and its own module keeps running it,
-- and comes back where it was. Attractions' own screens are never held (not on this list).
---------------------------------------------------------------------------------------------------
Root.CALM = {
	QuickDock = true,
	DockEvents = true,
	DockFold = true,
	HouseTourKey = true,
	SatchelKey = true,
	HotSpotPill = true,
	PlayGiftChip = true,
	TodayChip = true,
	FriendBooster = true,
	HouseEvents = true,
	PerkChips = true,
	Surges = true,
	HeistPill = true,
	HolidayMeter = true,
	WheelChip = true,
	ShopKey = true,
} :: { [string]: boolean }

local calmOn = false
local calmHold: Frame? = nil
local calmFrom: { [Instance]: Instance } = {} -- each held piece -> where it came from
local calmConns: { RBXScriptConnection } = {}

local function hold(): Frame
	local h = calmHold
	if h and h.Parent == Root.hud then
		return h
	end
	local f = Instance.new("Frame")
	f.Name = "CalmHold"
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, 1)
	f.Visible = false
	f.Parent = Root.hud
	calmHold = f
	return f
end

local function park(child: Instance)
	if not calmOn or calmFrom[child] or not Root.CALM[child.Name] or not child:IsA("GuiObject") then
		return
	end
	local from = child.Parent
	if not from then
		return
	end
	calmFrom[child] = from
	child.Parent = hold()
end

local function watch(parent: Instance)
	table.insert(calmConns, parent.ChildAdded:Connect(function(child: Instance)
		task.defer(park, child)
	end))
end

-- Whether the house HUD is calm now.
function Root.calm(): boolean
	return calmOn
end

-- While calm: parks anything on the list that turned up since (a key named just after it was made,
-- after its ChildAdded had passed). Main calls it every half second while the calm holds.
function Root.sweepCalm()
	if not calmOn then
		return
	end
	local parents: { Instance } = { Root.hud }
	local top = Root.hud:FindFirstChild("TopRight")
	if top then
		table.insert(parents, top)
	end
	for _, parent in parents do
		for _, child in parent:GetChildren() do
			park(child)
		end
	end
end

-- Calm on (the held pieces go into the holder, and any that turn up later too) or off (each goes
-- back to where it came from, if that's still there).
function Root.setCalm(on: boolean)
	if on == calmOn then
		return
	end
	calmOn = on
	for _, c in calmConns do
		c:Disconnect()
	end
	table.clear(calmConns)
	if on then
		local parents: { Instance } = { Root.hud }
		local top = Root.hud:FindFirstChild("TopRight")
		if top then
			table.insert(parents, top)
		end
		for _, parent in parents do
			for _, child in parent:GetChildren() do
				park(child)
			end
			watch(parent)
		end
		-- (The top keys' row can be made after the calm began.)
		table.insert(calmConns, Root.hud.ChildAdded:Connect(function(child: Instance)
			if child.Name == "TopRight" then
				for _, k in child:GetChildren() do
					task.defer(park, k)
				end
				watch(child)
			end
		end))
		return
	end
	for child, from in calmFrom do
		if child.Parent == calmHold and from.Parent ~= nil then
			child.Parent = from
		end
	end
	table.clear(calmFrom)
end

return Root
