--!strict
-- The quick dock: six big keys down the left side of the screen, two by two, always one tap away
-- (and a key each on the keyboard): your Collection (C), Trade (T), your Wardrobe (V), Gems,
-- Suites (your own, or a friend's: friends on Roblox may visit each other's), and Invite (Roblox's
-- invite prompt, to bring a friend). Big enough to read at a glance on a phone.
-- Trade opens a short list of everyone in the house, each with a Trade key, and your past trades.
-- It steps aside while you sort at a table (looked at four times a second as well, so it's never
-- left over the cloth), and folds away for good with the ‹ key at its corner or Settings → Keys
-- down the left (a small KEYS › tab brings it back). On a phone its keys are smaller.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Names = require(ReplicatedStorage.Shared.Names)
local Brand = require(ReplicatedStorage.Shared.Brand)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Icons = require(script.Parent.Icons)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local State = require(script.Parent.Parent.State)

local QuickDock = {}

local C = Brand.Colours
local PICKER = "TradeWith"
local SUITES = "SuiteVisit"

-- Set by Main.
QuickDock.openCollection = function() end
QuickDock.openTrades = function() end
QuickDock.openWardrobe = function() end
QuickDock.openGems = function() end
QuickDock.inviteFriend = function() end
-- (Build 107) The Codes key under the dock (set by Main: opens UI/CodesPanel).
QuickDock.openCodes = function() end
-- (Build 111) The Calendar key: the daily calendar (at Christmas, the Christmas Calendar). Set by Main.
QuickDock.openCalendar = function() end
-- (Build 102) The HOUSE TOUR key's press: the optional tour (set by Main).
QuickDock.houseTour = function() end
QuickDock.invite = function(_userId: number, _name: string) end
QuickDock.isSeated = function(): boolean
	return false
end
-- Set by Main: whether the guest is sorting (at a table, or the sorting screen is up).
QuickDock.isSorting = function(): boolean
	return false
end

local dock: Frame? = nil

-- The list of guests to trade with.
function QuickDock.openTrade()
	if Root.isOpen(PICKER) then
		Root.close(PICKER)
		return
	end
	local others = {}
	for _, p in Players:GetPlayers() do
		if p ~= Players.LocalPlayer then
			table.insert(others, p)
		end
	end
	local size = Root.size()
	local rows = math.max(1, #others)
	local group, content = Theme.glass(Root.panels, PICKER, UDim2.fromOffset(math.min(420, size.X - 24), math.min(170 + rows * 52, size.Y - 90)))
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "Trade", 24, "display", { LayoutOrder = 1 })
	if #others == 0 then
		Theme.text(content, "Nobody else is in the house just now. Invite a friend, then trade here.", 14, "body", { LayoutOrder = 2, TextColor3 = C.smoke, TextWrapped = true })
	else
		Theme.text(content, "Choose a guest. They're asked first; nothing changes hands until you both confirm.", 13, "body", { LayoutOrder = 2, TextColor3 = C.smoke, TextWrapped = true })
		for i, p in others do
			local k = Theme.key(content, Names.of(p), i == 1, function()
				Root.close(PICKER)
				QuickDock.invite(p.UserId, Names.of(p))
			end, 320)
			k.LayoutOrder = 2 + i
		end
	end
	local past = Theme.key(content, "Your trades", false, function()
		Root.close(PICKER)
		QuickDock.openTrades()
	end, 200)
	past.LayoutOrder = 100
	local close = Theme.key(content, "Close", false, function()
		Root.close(PICKER)
	end, 200)
	close.LayoutOrder = 101
	Root.open(PICKER, group)
end

-- Your Suite, or a friend's: friends in the house (the server knows who), each with a key.
local function askSuites(request: { [string]: any }): any
	local ok, result = pcall(function()
		return Remotes.func("SuiteAsk"):InvokeServer(request)
	end)
	return if ok then result else nil
end

function QuickDock.openSuites()
	if Root.isOpen(SUITES) then
		Root.close(SUITES)
		return
	end
	task.spawn(function()
		local r = askSuites({ op = "list" })
		local friends = if type(r) == "table" and type(r.friends) == "table" then r.friends else {}
		local visiting = if type(r) == "table" then r.visiting else nil
		local size = Root.size()
		local rows = #friends + 1
		local group, content = Theme.glass(Root.panels, SUITES, UDim2.fromOffset(math.min(420, size.X - 24), math.min(200 + rows * 52, size.Y - 90)))
		Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
		Theme.text(content, "Suites", 24, "display", { LayoutOrder = 1 })
		Theme.text(content, "Your own private Suite and Vault, up the elevator. Friends on Roblox may visit your Suite when you allow it.", 13, "body", { LayoutOrder = 2, TextColor3 = C.smoke, TextWrapped = true })
		local function go(request: { [string]: any })
			Root.close(SUITES)
			task.spawn(function()
				local res = askSuites(request)
				if type(res) == "table" and res.ok == false and res.why then
					QuickDock.say("Suites", tostring(res.why))
				end
			end)
		end
		local home = Theme.key(content, if visiting then "Back to my Suite" else "My Suite", true, function()
			go({ op = "home" })
		end, 320)
		home.Name = "MySuite"
		home.LayoutOrder = 3
		-- (Build 102) Your Vault too: the same elevator, down to your own private Vault.
		local vaultKey = Theme.key(content, "My Vault", false, function()
			Root.close(SUITES)
			task.spawn(function()
				local ok, res = pcall(function()
					return Remotes.func("ElevatorAsk"):InvokeServer({ op = "ride", to = "vault" })
				end)
				if ok and type(res) == "table" and res.ok == false and res.why then
					QuickDock.say("Suites", tostring(res.why))
				end
			end)
		end, 320)
		vaultKey.Name = "MyVault"
		vaultKey.LayoutOrder = 3
		if #friends == 0 then
			Theme.text(content, "No friends in the house just now. Invite one with the Invite key, then visit each other's Suites.", 13, "body", { LayoutOrder = 4, TextColor3 = C.smoke, TextWrapped = true })
		end
		for i, f in friends do
			local k = Theme.key(content, tostring(f.name) .. "'s Suite" .. (if visiting == f.userId then "  ·  here" else ""), false, function()
				go({ op = "visit", userId = f.userId })
			end, 320)
			k.Name = "Visit_" .. tostring(f.userId)
			k.LayoutOrder = 4 + i
		end
		local close = Theme.key(content, "Close", false, function()
			Root.close(SUITES)
		end, 200)
		close.LayoutOrder = 100
		Root.open(SUITES, group)
	end)
end

-- (Build 121) More: the keys that left the dock, in a small panel of their own.
local MORE = "DockMore"
function QuickDock.openMore()
	if Root.isOpen(MORE) then
		Root.close(MORE)
		return
	end
	local w = Root.panelWidth(380)
	local group, content = Theme.glass(Root.panels, MORE, UDim2.fromOffset(w, 268))
	Theme.list(content, 10).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "More", 22, "display", { LayoutOrder = 1 })
	local grid = Instance.new("Frame")
	grid.Name = "Keys"
	grid.BackgroundTransparency = 1
	grid.LayoutOrder = 2
	grid.Size = UDim2.new(1, 0, 0, 112)
	grid.Parent = content
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.5, -6, 0, 50)
	layout.CellPadding = UDim2.fromOffset(12, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	local function key(order: number, label: string, press: () -> ())
		local k = Theme.key(grid, label, false, function()
			Root.close(MORE)
			press()
		end, 150)
		k.Name = label
		k.LayoutOrder = order
	end
	key(1, "Gems", function()
		QuickDock.openGems()
	end)
	key(2, "Suites", function()
		QuickDock.openSuites()
	end)
	key(3, "Invite", function()
		QuickDock.inviteFriend()
	end)
	key(4, "Codes", function()
		QuickDock.openCodes()
	end)
	Theme.key(content, "Close", false, function()
		Root.close(MORE)
	end, 120).LayoutOrder = 3
	Root.open(MORE, group)
end

-- A short word on screen (set by Main: a toast).
QuickDock.say = function(_title: string, _line: string) end

local SIZE = 64
-- Each key a little wider than it is tall, so the longest names (Collection, Wardrobe) sit whole
-- on the foot of the key at a size you can read.
local WIDE = 1.22
-- (Build 92) On a touch screen a little wider again: the names are set larger there (a phone draws
-- the whole screen at about 0.6), and the longest still sit whole.
local WIDE_TOUCH = 1.6
local function keyWidth(): number
	return math.floor(SIZE * (if UserInputService.TouchEnabled then WIDE_TOUCH else WIDE) + 0.5)
end
-- (Build 121) The calm dock: Collection, Trade, Wardrobe, Daily and More (Gems, Suites, Invite
-- and Codes are in More's little panel: fewer keys on the screen, nothing lost).
local KEYS = 5
local GAP = 10

local TweenService = game:GetService("TweenService")
local Ease = require(game:GetService("ReplicatedStorage").Shared.Ease)

-- Each key's own colour (light and deep), softened on the key (tintOf) so the dock reads at a glance.
local ACCENTS: { [string]: { Color3 } } = {
	Collection = { Color3.fromRGB(255, 196, 92), Color3.fromRGB(166, 104, 22) },
	Trade = { Color3.fromRGB(92, 232, 210), Color3.fromRGB(16, 120, 112) },
	Wardrobe = { Color3.fromRGB(196, 150, 255), Color3.fromRGB(92, 48, 170) },
	Gems = { Color3.fromRGB(110, 210, 255), Color3.fromRGB(26, 96, 196) },
	Suites = { Color3.fromRGB(255, 140, 178), Color3.fromRGB(170, 40, 92) },
	Invite = { Color3.fromRGB(140, 240, 140), Color3.fromRGB(30, 140, 64) },
	Watch = { Color3.fromRGB(255, 120, 220), Color3.fromRGB(150, 30, 160) },
	-- The holiday games' key (one at a time, in its holiday's colours).
	Treats = { Color3.fromRGB(255, 160, 60), Color3.fromRGB(120, 40, 140) },
	Turkeys = { Color3.fromRGB(240, 176, 80), Color3.fromRGB(140, 60, 24) },
	Sleigh = { Color3.fromRGB(255, 96, 96), Color3.fromRGB(150, 16, 30) },
	Gifts = { Color3.fromRGB(255, 120, 110), Color3.fromRGB(30, 110, 70) },
	Eggs = { Color3.fromRGB(255, 180, 220), Color3.fromRGB(110, 150, 230) },
	Home = { Color3.fromRGB(255, 222, 150), Color3.fromRGB(150, 110, 40) },
	Codes = { Color3.fromRGB(255, 120, 110), Color3.fromRGB(180, 30, 40) },
	More = { Color3.fromRGB(232, 214, 176), Color3.fromRGB(120, 100, 70) },
	Daily = { Color3.fromRGB(120, 230, 140), Color3.fromRGB(180, 30, 40) },
}

-- A key on the dock: a tile of dark smoked glass with a hairline edge and a soft shadow under it;
-- its icon drawn clean in the key's own colour, softened, in a faint disc of that colour; its name
-- in ivory beneath. No glow, no sweeping light. Pointed at, it lifts a little and its edge turns
-- gold; pressed, it sinks.
local ICONS: { [string]: string } = { Collection = "collection", Trade = "trade", Wardrobe = "wardrobe", Gems = "gems", Suites = "suites", Invite = "invite", Watch = "watch", Back = "home", Home = "home" }
local IVORY = Color3.fromRGB(238, 232, 220)
-- (The keys' hairline edge: a warm grey, never a bright frame.)
local EDGE = Color3.fromRGB(150, 140, 124)

-- A key's colour, softened toward ivory: a natural tint, never neon.
local function tintOf(label: string): Color3
	local accent = ACCENTS[label] or ACCENTS.Collection
	return accent[1]:Lerp(IVORY, 0.4)
end

local function tile(parent: Instance, order: number, glyph: string, label: string, hotkey: string?, onPress: () -> ()): TextButton
	local tint = tintOf(label)
	local radius = math.floor(SIZE * 0.2)
	local holder = Instance.new("Frame")
	holder.Name = label
	holder.LayoutOrder = order
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(keyWidth(), SIZE)
	holder.Parent = parent
	-- A soft shadow, a little below: the key sits on the screen, it doesn't shine.
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.Position = UDim2.new(0.5, 0, 0.5, 3)
	shadow.Size = UDim2.new(1, 2, 1, 2)
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	shadow.BackgroundTransparency = 0.55
	shadow.BorderSizePixel = 0
	shadow.ZIndex = 1
	local shc = Instance.new("UICorner")
	shc.CornerRadius = UDim.new(0, radius + 1)
	shc.Parent = shadow
	shadow.Parent = holder
	local b = Instance.new("TextButton")
	b.Name = "Key"
	b.AutoButtonColor = false
	b.Size = UDim2.fromScale(1, 1)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BackgroundTransparency = 0.02
	b.Text = ""
	b.ZIndex = 2
	b.ClipsDescendants = true
	b.Parent = holder
	-- Dark smoked glass: a touch lighter at the top, deepening to the foot.
	local fill = Instance.new("UIGradient")
	fill.Rotation = 90
	fill.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 35, 40)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(22, 22, 26)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 14, 17)),
	})
	fill.Parent = b
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = b
	-- A hairline edge (gold when pointed at), and the glass's lit top edge.
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = EDGE
	stroke.Thickness = 1
	stroke.Transparency = 0.55
	stroke.Parent = b
	local lip = Instance.new("Frame")
	lip.Name = "Lip"
	lip.BorderSizePixel = 0
	lip.BackgroundColor3 = Color3.new(1, 1, 1)
	lip.BackgroundTransparency = 0.86
	lip.AnchorPoint = Vector2.new(0.5, 0)
	lip.Position = UDim2.new(0.5, 0, 0, 1)
	lip.Size = UDim2.new(1, -radius * 2, 0, 1)
	lip.ZIndex = 3
	lip.Parent = b
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	-- The icon in a soft disc of the key's own colour: drawn where the house has one, the glyph
	-- otherwise (the holiday keys).
	local disc = Instance.new("Frame")
	disc.Name = "Disc"
	disc.BorderSizePixel = 0
	disc.AnchorPoint = Vector2.new(0.5, 0)
	disc.Position = UDim2.new(0.5, 0, 0, math.floor(SIZE * 0.1))
	disc.Size = UDim2.fromOffset(math.floor(SIZE * 0.5), math.floor(SIZE * 0.5))
	disc.BackgroundColor3 = tint
	disc.BackgroundTransparency = 0.84
	disc.ZIndex = 3
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(1, 0)
	dc.Parent = disc
	local ds = Instance.new("UIStroke")
	ds.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ds.Color = tint
	ds.Thickness = 1
	ds.Transparency = 0.7
	ds.Parent = disc
	disc.Parent = b
	local orb = Instance.new("Frame")
	orb.Name = "Orb"
	orb.AnchorPoint = Vector2.new(0.5, 0.5)
	orb.Position = UDim2.fromScale(0.5, 0.5)
	orb.Size = UDim2.fromOffset(math.floor(SIZE * 0.32), math.floor(SIZE * 0.32))
	orb.BackgroundTransparency = 1
	orb.ZIndex = 4
	orb.Parent = disc
	local iconName = ICONS[label]
	-- (Bolder on a phone, where the keys are small.)
	local weight = if UserInputService.TouchEnabled then 2.7 else nil
	local drawn = if iconName then Icons.draw(orb, iconName, tint, math.floor(SIZE * 0.32), weight) else nil
	if drawn then
		for _, f in drawn:GetDescendants() do
			if f:IsA("GuiObject") then
				f.ZIndex = 4
			end
		end
	else
		local icon = Instance.new("TextLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromScale(1, 1)
		icon.Text = glyph
		icon.TextScaled = true
		icon.TextColor3 = Color3.new(1, 1, 1)
		icon.ZIndex = 4
		icon.Parent = orb
	end
	local name = Instance.new("TextLabel")
	name.Name = "Label"
	name.BackgroundTransparency = 1
	name.AnchorPoint = Vector2.new(0.5, 1)
	name.Position = UDim2.new(0.5, 0, 1, -math.floor(SIZE * 0.09))
	name.Size = UDim2.new(1, -10, 0, math.floor(SIZE * 0.2))
	name.FontFace = Brand.Fonts.bodyMedium
	name.TextWrapped = false
	name.TextColor3 = IVORY
	name.TextStrokeTransparency = 1
	name.Text = label
	name.ZIndex = 5
	if UserInputService.TouchEnabled then
		-- (On a phone the keys are small: the name at a set size you can read once the screen is
		-- scaled down (Theme.phonePx), on a line tall enough for it, a step smaller only if it
		-- wouldn't fit the key.)
		name.TextScaled = false
		local px = Theme.phonePx(math.max(10, math.floor(SIZE * 0.2)))
		while px > 8 and Theme.measure(label, px, Brand.Fonts.bodyBold).X > keyWidth() - 8 do
			px -= 1
		end
		name.TextSize = px
		name.Position = UDim2.new(0.5, 0, 1, -4)
		name.Size = UDim2.new(1, -6, 0, math.max(math.floor(SIZE * 0.2), px + 2))
	else
		-- (Scaled to fit the key's foot, and never cut short.)
		name.TextScaled = true
		local nameFit = Instance.new("UITextSizeConstraint")
		nameFit.MaxTextSize = math.max(11, math.floor(SIZE * 0.19))
		nameFit.MinTextSize = 1
		nameFit.Parent = name
	end
	name.Parent = b
	-- The keyboard key, a small chip on the corner (not on phones).
	if hotkey and not UserInputService.TouchEnabled then
		local badge = Instance.new("TextLabel")
		badge.Name = "Hotkey"
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, -5, 0, 5)
		local bpx = math.max(16, math.floor(SIZE * 0.24))
		badge.Size = UDim2.fromOffset(bpx, bpx)
		badge.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
		badge.BackgroundTransparency = 0.2
		badge.TextColor3 = Color3.fromRGB(176, 170, 160)
		badge.FontFace = Brand.Fonts.bodyBold
		badge.TextSize = math.max(10, math.floor(bpx * 0.58))
		badge.Text = hotkey
		badge.ZIndex = 6
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, math.floor(bpx * 0.3))
		bc.Parent = badge
		local bs = Instance.new("UIStroke")
		bs.Color = EDGE
		bs.Thickness = 1
		bs.Transparency = 0.6
		bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		bs.Parent = badge
		badge.Parent = holder
	end
	local over = false
	local function lit(on: boolean)
		over = on
		TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { Scale = if on then 1.04 else 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.14), { Transparency = if on then 0.1 else 0.55, Color = if on then C.gold else EDGE }):Play()
	end
	b.MouseEnter:Connect(function()
		lit(true)
	end)
	b.MouseLeave:Connect(function()
		lit(false)
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = 0.95 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = if over then 1.04 else 1 }):Play()
	end)
	b.Activated:Connect(function()
		Theme.haptic()
		onPress()
	end)
	return b
end

local watchTile: Frame? = nil
local watchKey: TextButton? = nil
local holidayTile: Frame? = nil
local holidaySpec: string? = nil
-- (Build 121: one slim column on a computer; two on a touch screen, where height is short.)
local COLUMNS = if UserInputService.TouchEnabled then 2 else 1
-- (Defined below, with the dock's folding away: called whenever a key comes or goes.)
local refreshVisible: () -> ()
local placeTour: () -> ()
local RIGHT = 16 -- (Build 104) the right-hand margin, the Friend Boost's own

-- The dock's size for `n` keys, two by two.
local function dockSize(n: number): UDim2
	local rows = math.ceil(n / COLUMNS)
	return UDim2.fromOffset(COLUMNS * keyWidth() + (COLUMNS - 1) * GAP, rows * SIZE + (rows - 1) * GAP)
end

-- The dock's keys now: the six, and Watch and the holiday key when they're there.
local function keyCount(): number
	return KEYS + (if watchTile then 1 else 0) + (if holidayTile then 1 else 0)
end

-- How far right the dock reaches, in the HUD's units (what stands beside it starts after this).
function QuickDock.right(): number
	return 16 + COLUMNS * keyWidth() + (COLUMNS - 1) * GAP
end

-- (Build 130) How far down the dock reaches, in the HUD's units (0 if it isn't there or is folded
-- away): what stands under it starts after this.
function QuickDock.bottom(): number
	local f = Root.hud and Root.hud:FindFirstChild("QuickDock")
	if not f or not f:IsA("GuiObject") or not f.Visible then
		return 0
	end
	return f.Position.Y.Offset + f.Size.Y.Offset
end

-- A small signal on an event key (Watch the fireworks, the holiday's game): a LIVE tag on its top
-- corner, breathing, so the eye finds it; and the first time each comes on, a short word beside it
-- saying what it does, pointing at it. (Never over the cloth: the dock steps aside at a table.)
local hinted: { [string]: boolean } = {}
local function liveTag(holder: Frame)
	if holder:FindFirstChild("Live") then
		return
	end
	local tag = Instance.new("TextLabel")
	tag.Name = "Live"
	tag.AnchorPoint = Vector2.new(0, 0)
	tag.Position = UDim2.fromOffset(-6, -7)
	-- (Build 92: read at a glance on a phone, where the screen is drawn small.)
	local h = Theme.phonePx(math.max(16, math.floor(SIZE * 0.26)))
	tag.Size = UDim2.fromOffset(math.floor(h * 2.4), h)
	tag.BackgroundColor3 = Color3.fromRGB(222, 40, 58)
	tag.TextColor3 = Color3.new(1, 1, 1)
	tag.FontFace = Brand.Fonts.heavy
	tag.TextSize = math.max(10, math.floor(h * 0.62))
	tag.Text = "LIVE"
	tag.ZIndex = 7
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(1, 0)
	tc.Parent = tag
	local ts = Instance.new("UIStroke")
	ts.Color = Color3.new(1, 1, 1)
	ts.Thickness = 1.2
	ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ts.Parent = tag
	tag.Parent = holder
	if State.get("movement") ~= "Still" then
		TweenService:Create(tag, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundColor3 = Color3.fromRGB(150, 20, 36) }):Play()
	end
end

-- The short word beside a key, once a visit for each: a slip of dark glass to its right, an arrow
-- at its left end pointing at the key, gone after a few seconds (or a tap).
function QuickDock.hintBeside(key: string, holder: Frame?, text: string)
	if not holder or hinted[key] or QuickDock.isSorting() or QuickDock.isSeated() then
		return
	end
	hinted[key] = true
	local slip = Instance.new("TextButton")
	slip.Name = "Hint"
	slip.AutoButtonColor = false
	slip.AnchorPoint = Vector2.new(0, 0.5)
	slip.Position = UDim2.new(1, 14, 0.5, 0)
	slip.AutomaticSize = Enum.AutomaticSize.X
	slip.Size = UDim2.fromOffset(0, 34)
	slip.BackgroundColor3 = Color3.fromRGB(22, 19, 16)
	slip.BackgroundTransparency = 0.05
	slip.FontFace = Brand.Fonts.bodyBold
	slip.TextSize = 15
	slip.TextColor3 = IVORY
	slip.Text = text
	slip.ZIndex = 8
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = slip
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 10)
	sc.Parent = slip
	local ss = Instance.new("UIStroke")
	ss.Color = Color3.fromRGB(214, 176, 104)
	ss.Thickness = 1
	ss.Transparency = 0.15
	ss.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ss.Parent = slip
	local arrow = Instance.new("Frame")
	arrow.Name = "Arrow"
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.new(0, -14, 0.5, 0)
	arrow.Size = UDim2.fromOffset(10, 10)
	arrow.Rotation = 45
	arrow.BackgroundColor3 = Color3.fromRGB(22, 19, 16)
	arrow.BorderSizePixel = 0
	arrow.ZIndex = 7
	arrow.Parent = slip
	slip.Parent = holder
	slip.Activated:Connect(function()
		slip:Destroy()
	end)
	task.delay(7, function()
		if slip.Parent then
			slip:Destroy()
		end
	end)
end

-- The key to watch a fireworks show from across the street (and to come back), at the foot of the
-- dock under Invite while a show is on: never in the middle of the screen. Set by Main from the
-- fireworks' own offer.
QuickDock.watchPressed = function() end
function QuickDock.setWatch(show: boolean, watching: boolean?)
	local f = dock
	if not f then
		return
	end
	if not show then
		local t = watchTile
		watchTile, watchKey = nil, nil
		if t then
			t:Destroy()
		end
		f.Size = dockSize(keyCount())
		refreshVisible()
		return
	end
	if not watchKey then
		local k = tile(f, 7, "🎆", "Watch", nil, function()
			QuickDock.watchPressed()
		end)
		watchKey = k
		watchTile = k.Parent :: Frame
		f.Size = dockSize(keyCount())
		refreshVisible()
		liveTag(watchTile :: Frame)
		QuickDock.hintBeside("watch", watchTile, "Fireworks are on: tap to watch")
	end
	local k = watchKey :: TextButton
	local label = k:FindFirstChild("Label", true)
	if label and label:IsA("TextLabel") then
		label.Text = if watching then "Back" else "Watch"
	end
	-- (Its icon: the burst of fireworks to go and watch, the house to come back.)
	local icon = k:FindFirstChild("Icon", true)
	local want = if watching then "home" else "watch"
	if icon and icon:GetAttribute("Icon") ~= want then
		local orb = icon.Parent
		icon:Destroy()
		local drawn = if orb then Icons.draw(orb, want, tintOf("Watch"), math.floor(SIZE * 0.32), if UserInputService.TouchEnabled then 2.7 else nil) else nil
		if drawn then
			for _, part in drawn:GetDescendants() do
				if part:IsA("GuiObject") then
					part.ZIndex = 4
				end
			end
		end
	end
end

-- The holiday game's key, at the foot of the dock while its game is on: Treats (to Hallows Lane),
-- Turkeys (the Harvest Field), the Sleigh (aboard, from anywhere in the house), your Gifts to open,
-- Eggs (how many are left), or Home (back to the Maison from a holiday place). `count`: a small
-- number on its corner (the gifts waiting). Set by World/HolidayPlay; nil takes it away.
QuickDock.holidayPressed = function() end
function QuickDock.setHoliday(glyph: string?, label: string?, count: number?)
	local f = dock
	if not f then
		return
	end
	if not glyph or not label then
		local t = holidayTile
		holidayTile, holidaySpec = nil, nil
		if t then
			t:Destroy()
		end
		f.Size = dockSize(keyCount())
		refreshVisible()
		return
	end
	local spec = glyph .. "|" .. label
	if spec ~= holidaySpec then
		local old = holidayTile
		if old then
			old:Destroy()
		end
		local k = tile(f, 8, glyph, label, nil, function()
			QuickDock.holidayPressed()
		end)
		holidayTile = k.Parent :: Frame
		holidaySpec = spec
		f.Size = dockSize(keyCount())
		refreshVisible()
		if label ~= "Home" then
			liveTag(holidayTile :: Frame)
			QuickDock.hintBeside("holiday:" .. label, holidayTile, "A holiday game is on: tap to play")
		end
	end
	local holder = holidayTile :: Frame
	local bubble = holder:FindFirstChild("Count") :: TextLabel?
	if count and count > 0 then
		if not bubble then
			local b = Instance.new("TextLabel")
			b.Name = "Count"
			b.AnchorPoint = Vector2.new(1, 0)
			b.Position = UDim2.new(1, 6, 0, -6)
			local px = math.max(22, math.floor(SIZE * 0.3))
			b.Size = UDim2.fromOffset(px, px)
			b.BackgroundColor3 = Color3.fromRGB(220, 36, 52)
			b.TextColor3 = Color3.new(1, 1, 1)
			b.FontFace = Brand.Fonts.heavy
			b.TextSize = math.max(12, math.floor(px * 0.58))
			b.ZIndex = 7
			local bc = Instance.new("UICorner")
			bc.CornerRadius = UDim.new(1, 0)
			bc.Parent = b
			local bs = Instance.new("UIStroke")
			bs.Color = Color3.new(1, 1, 1)
			bs.Thickness = 1.5
			bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			bs.Parent = b
			b.Parent = holder
			bubble = b
		end
		(bubble :: TextLabel).Text = if count > 99 then "99+" else tostring(count)
	elseif bubble then
		bubble:Destroy()
	end
end

-- Folded away (Settings → Keys down the left, or the ‹ key at the dock's corner): a small KEYS ›
-- tab stands where the dock was, and brings it back. The event keys never fold away (Watch the
-- fireworks, and the holiday's: the Sleigh, Turkeys, Treats, Gifts, Eggs, Home): while the rest is
-- folded they stand under the tab, so what's on in the house is always one tap away.
local foldKey: TextButton? = nil -- the ‹ beside the dock's top corner
local unfoldTab: TextButton? = nil -- KEYS ›, while it's folded away
local special: Frame? = nil -- the event keys' place under the tab, while the rest is folded
local collectionKey: TextButton? = nil -- (Build 87) the Collection, kept while the rest is folded
local collectionTile: TextButton? = nil -- the dock's own Collection key
local TOP = 98 -- under the Gilt bar and the Fortune plaque (UI/FortunePlaque: 58 to 90)

local function folded(): boolean
	return State.get("sideKeys") == "Hidden"
end

-- A small round key in the house's dark glass and gold: `text` on it, `width` wide.
local function smallKey(name: string, text: string, width: number, height: number, onPress: () -> ()): TextButton
	local k = Instance.new("TextButton")
	k.Name = name
	k.AutoButtonColor = false
	k.Size = UDim2.fromOffset(width, height)
	k.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
	k.BackgroundTransparency = 0.08
	k.FontFace = Brand.Fonts.heavy
	k.TextSize = math.floor(height * 0.46)
	k.TextColor3 = C.lightGold
	k.Text = text
	k.ZIndex = 6
	local kc = Instance.new("UICorner")
	kc.CornerRadius = UDim.new(1, 0)
	kc.Parent = k
	local ks = Instance.new("UIStroke")
	ks.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ks.Color = C.gold
	ks.Transparency = 0.25
	ks.Thickness = 1.25
	ks.Parent = k
	k.Activated:Connect(function()
		Theme.haptic()
		onPress()
	end)
	k.Parent = Root.hud
	return k
end

-- Out of the way while sorting, while the piano's keys are up, and while a panel is open (a panel
-- is the whole of what the guest is doing then: the keys come back the moment it closes, and
-- never sit under its glass). And folded away, if the guest put it away.
local seatedNow = false
local pianoNow = false
local tourKey: TextButton? = nil
local function rehome(t: Frame?, home: Instance)
	if t and t.Parent ~= home then
		t.Parent = home
	end
end
-- (Build 104) Where HOUSE TOUR stands: on the right, just above the Friend Boost in the bottom
-- corner, their right edges in line; where that leaves no room under the keys and the NEXT card
-- along the top right (a phone's short screen, or while the Friend Boost's big card is open), on
-- the same line as the Friend Boost, just to its left. It glides from one to the other. What the
-- corner's stack then reaches goes to Root, for the companion key above it.
local tourAt: UDim2? = nil
placeTour = function()
	local tk = tourKey
	if not tk then
		return
	end
	local size = Root.size()
	local c = Root.corner
	local h = tk.Size.Y.Offset
	local w = tk.Size.X.Offset
	local above = c.up + (if c.height > 0 then c.height + GAP else 0)
	local goal: UDim2
	local reach: number
	local row: number
	if size.Y - above - h >= Root.rightTop + 2 * GAP then
		goal = UDim2.new(1, -RIGHT, 1, -above)
		reach = above + h
		row = math.max(c.width, w)
	else
		local beside = if c.width > 0 then c.width + GAP else 0
		goal = UDim2.new(1, -(RIGHT + beside), 1, -c.up)
		reach = c.up + math.max(c.height, h)
		row = beside + w
	end
	tk.AnchorPoint = Vector2.new(1, 1)
	local was = tourAt
	tourAt = goal
	if was == nil or not tk.Visible then
		tk.Position = goal
	elseif was ~= goal then
		TweenService:Create(tk, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = goal }):Play()
	end
	if tk.Visible then
		Root.setCornerReach(reach, row)
	else
		Root.setCornerReach(c.up + c.height, c.width)
	end
end

refreshVisible = function()
	local f = dock
	if not f then
		return
	end
	local ok, sorting = pcall(QuickDock.isSorting)
	local away = seatedNow or pianoNow or Root.isOpen() or (ok and sorting == true)
	local fold = folded()
	f.Visible = not away and not fold
	local k = foldKey
	if k then
		k.Visible = not away and not fold
	end
	local t = unfoldTab
	if t then
		t.Visible = not away and fold
	end
	local ck = collectionKey
	if ck then
		ck.Visible = not away and fold
	end
	-- (The event keys: in the dock, or under the tab while the rest is folded away.)
	local s = special
	local home: Instance = if fold and s then s else f
	rehome(watchTile, home)
	rehome(holidayTile, home)
	if s then
		s.Visible = not away and fold
	end
	-- (Centred panels and the big moments keep clear of what's down the left: the whole dock, or
	-- only the tab and the event keys while it's folded away.)
	local events = watchTile ~= nil or holidayTile ~= nil
	Root.left = if fold and t then 16 + math.max(t.Size.X.Offset, if events then keyWidth() else 0, if ck then ck.Size.X.Offset else 0) else QuickDock.right()
	-- (And how far down it reaches: the attractions' cards sit under it when there's room.)
	local reach = if fold and t then t.Position.Y.Offset + t.Size.Y.Offset else f.Position.Y.Offset + f.Size.Y.Offset
	if fold and ck then
		reach = math.max(reach, ck.Position.Y.Offset + ck.Size.Y.Offset)
	end
	if fold and events and s then
		reach = math.max(reach, s.Position.Y.Offset + s.Size.Y.Offset)
	end
	-- (Build 102) HOUSE TOUR, always there in play; (Build 104) on the right, in the corner's
	-- stack (placeTour). (Not inside an attraction: the tour starts in the house.)
	local tk = tourKey
	if tk then
		local inAttraction = type(Players.LocalPlayer:GetAttribute("Attraction")) == "string"
		tk.Visible = not away and not inAttraction
		placeTour()
	end
	Root.leftBottom = reach
	-- (Build 102) ...and where it starts: under the Gilt and the Fortune along the top left, which
	-- nothing laid beside the dock may cover.
	Root.leftTop = if fold and t then t.Position.Y.Offset else f.Position.Y.Offset
end

function QuickDock.setSeated(seated: boolean)
	seatedNow = seated
	refreshVisible()
end

-- The piano's keyboard runs the width of the screen: the dock steps aside while it's up.
function QuickDock.setPiano(on: boolean)
	pianoNow = on
	refreshVisible()
end

function QuickDock.isFolded(): boolean
	return folded()
end

-- (Build 87) The Collection key showing now (the dock's, or its own while the dock is folded
-- away), for the guiding hand to point at; nil while the keys are stepped aside.
-- (Build 102) What the new guest's gold hand points at.
function QuickDock.tourTarget(): GuiObject?
	return tourKey
end

-- The HOUSE TOUR key: dark lacquer, a gold edge and a soft gold sheen through its face, a column
-- icon in a gold ring, its name in the house's heavy capitals; it lifts and brightens under the
-- pointer, presses in, and a slow gleam crosses it every few seconds so the eye finds it.
local function buildTourKey(width: number, height: number): TextButton
	local k = Instance.new("TextButton")
	k.Name = "HouseTourKey"
	k.AutoButtonColor = false
	k.Text = ""
	k.Size = UDim2.fromOffset(width, height)
	k.BackgroundColor3 = Color3.fromRGB(20, 16, 10)
	k.BackgroundTransparency = 0.04
	k.ClipsDescendants = true
	k.ZIndex = 6
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, math.floor(height * 0.32))
	corner.Parent = k
	local fill = Instance.new("UIGradient")
	fill.Rotation = 90
	fill.Color = ColorSequence.new(Color3.fromRGB(70, 52, 22), Color3.fromRGB(18, 14, 8))
	fill.Parent = k
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Color3.fromRGB(232, 190, 96)
	edge.Thickness = 1.6
	edge.Parent = k
	local edgeSheen = Instance.new("UIGradient")
	edgeSheen.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(168, 120, 44)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 236, 170)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 120, 44)),
	})
	edgeSheen.Parent = edge
	local ring = Instance.new("Frame")
	ring.Name = "Icon"
	ring.AnchorPoint = Vector2.new(0, 0.5)
	ring.Position = UDim2.new(0, math.floor(height * 0.18), 0.5, 0)
	ring.Size = UDim2.fromOffset(math.floor(height * 0.68), math.floor(height * 0.68))
	ring.BackgroundColor3 = Color3.fromRGB(28, 22, 12)
	ring.ZIndex = 7
	ring.Parent = k
	local rc = Instance.new("UICorner")
	rc.CornerRadius = UDim.new(1, 0)
	rc.Parent = ring
	local rs = Instance.new("UIStroke")
	rs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rs.Color = Color3.fromRGB(240, 200, 110)
	rs.Thickness = 1.2
	rs.Parent = ring
	local glyph = Instance.new("TextLabel")
	glyph.Name = "Glyph"
	glyph.BackgroundTransparency = 1
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.Text = "🏛"
	glyph.TextScaled = true
	glyph.Font = Enum.Font.GothamBold
	glyph.TextColor3 = Color3.fromRGB(255, 222, 140)
	glyph.ZIndex = 8
	glyph.Parent = ring
	local gp = Instance.new("UIPadding")
	gp.PaddingTop = UDim.new(0.18, 0)
	gp.PaddingBottom = UDim.new(0.18, 0)
	gp.PaddingLeft = UDim.new(0.18, 0)
	gp.PaddingRight = UDim.new(0.18, 0)
	gp.Parent = glyph
	local left = math.floor(height * 0.18) + math.floor(height * 0.68) + 10
	local word = Instance.new("TextLabel")
	word.Name = "Label"
	word.BackgroundTransparency = 1
	word.AnchorPoint = Vector2.new(0, 0.5)
	word.Position = UDim2.new(0, left, 0.5, 0)
	word.Size = UDim2.new(1, -(left + 10), 0, math.floor(height * 0.5))
	word.FontFace = Brand.Fonts.heavy
	word.Text = "HOUSE TOUR"
	word.TextScaled = true
	word.TextXAlignment = Enum.TextXAlignment.Left
	word.TextColor3 = Color3.fromRGB(255, 226, 150)
	word.ZIndex = 8
	word.Parent = k
	local wl = Instance.new("UITextSizeConstraint")
	wl.MinTextSize = 11
	wl.MaxTextSize = math.floor(height * 0.4)
	wl.Parent = word
	local wordSheen = Instance.new("UIGradient")
	wordSheen.Rotation = 90
	wordSheen.Color = ColorSequence.new(Color3.fromRGB(255, 244, 210), Color3.fromRGB(226, 172, 72))
	wordSheen.Parent = word
	local gleam = Instance.new("Frame")
	gleam.Name = "Gleam"
	gleam.BorderSizePixel = 0
	gleam.BackgroundColor3 = Color3.fromRGB(255, 240, 200)
	gleam.BackgroundTransparency = 0.78
	gleam.Rotation = 22
	gleam.AnchorPoint = Vector2.new(0.5, 0.5)
	gleam.Size = UDim2.new(0, math.floor(height * 0.5), 3, 0)
	gleam.Position = UDim2.new(-0.3, 0, 0.5, 0)
	gleam.ZIndex = 9
	gleam.Parent = k
	task.spawn(function()
		while gleam.Parent do
			gleam.Position = UDim2.new(-0.3, 0, 0.5, 0)
			TweenService:Create(gleam, TweenInfo.new(1.2, Enum.EasingStyle.Sine), { Position = UDim2.new(1.3, 0, 0.5, 0) }):Play()
			task.wait(9)
		end
	end)
	local scale = Instance.new("UIScale")
	scale.Parent = k
	local over = false
	k.MouseEnter:Connect(function()
		over = true
		TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { Scale = 1.04 }):Play()
		TweenService:Create(edge, TweenInfo.new(0.16), { Thickness = 2.4 }):Play()
	end)
	k.MouseLeave:Connect(function()
		over = false
		TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		TweenService:Create(edge, TweenInfo.new(0.16), { Thickness = 1.6 }):Play()
	end)
	k.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = 0.95 }):Play()
	end)
	k.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = if over then 1.04 else 1 }):Play()
	end)
	k.Activated:Connect(function()
		Theme.haptic()
		pcall(function()
			require(script.Parent.GuideHand).clear()
		end)
		QuickDock.houseTour()
	end)
	k.Parent = Root.hud
	return k
end

-- (Build 102) The Suites key, for the guide's pointing hand (nil while the keys are folded away).
function QuickDock.suitesTarget(): GuiObject?
	local f = dock
	if not f or not f.Visible or folded() then
		return nil
	end
	local holder = f:FindFirstChild("More", true) -- (Build 121: Suites is in More)
	if holder then
		local button = holder:FindFirstChildWhichIsA("TextButton", true)
		if button then
			return button
		end
		if holder:IsA("GuiObject") then
			return holder
		end
	end
	return nil
end

function QuickDock.collectionTarget(): GuiObject?
	local f = dock
	if not f or (not f.Visible and not (collectionKey and collectionKey.Visible)) then
		return nil
	end
	if folded() then
		return collectionKey
	end
	return collectionTile
end

function QuickDock.start()
	-- Down the left, starting under the Gilt bar, two by two, with room for a seventh key (Watch,
	-- during a fireworks show) and clear of the thumbstick. On a phone the keys are smaller: the
	-- screen is small, and the table and the room come first.
	local touch = UserInputService.TouchEnabled
	local h = Root.size().Y
	local top = TOP
	local room = h - top - 24
	local most = if touch then 64 else 62
	GAP = if touch then 8 else 10
	SIZE = math.clamp(math.floor((room - 3 * GAP) / 4), if touch then 48 else 56, most)
	-- (How far right the dock reaches, once its keys have their size: centred panels and the
	-- big moments keep clear of it.)
	Root.left = QuickDock.right()
	local f = Instance.new("Frame")
	f.Name = "QuickDock"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0, 0)
	f.Position = UDim2.new(0, 16, 0, top)
	f.Size = dockSize(KEYS)
	f.Parent = Root.hud
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(keyWidth(), SIZE)
	grid.CellPadding = UDim2.fromOffset(GAP, GAP)
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = COLUMNS
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = f
	local col = tile(f, 1, "🏺", "Collection", "C", function()
		QuickDock.openCollection()
	end)
	collectionTile = col
	-- (Build 87: the Collection stands out from the other keys, so nobody misses what's in it:
	-- a gold edge, its name in gold, and a slow gleam across it now and then.)
	local cs = col:FindFirstChildOfClass("UIStroke")
	if cs then
		cs.Color = C.gold
		cs.Thickness = 2
		cs.Transparency = 0.05
	end
	col.MouseLeave:Connect(function()
		-- (Pointed away from, its edge goes back to gold, not the others' grey.)
		task.delay(0.16, function()
			if cs then
				cs.Color = C.gold
				cs.Transparency = 0.05
			end
		end)
	end)
	local cl = col:FindFirstChild("Label")
	if cl and cl:IsA("TextLabel") then
		cl.TextColor3 = Color3.fromRGB(255, 214, 120)
		cl.FontFace = Brand.Fonts.bodyBold
	end
	local gleam = Instance.new("Frame")
	gleam.Name = "Gleam"
	gleam.BorderSizePixel = 0
	gleam.BackgroundColor3 = Color3.fromRGB(255, 236, 190)
	gleam.BackgroundTransparency = 0.82
	gleam.Rotation = 20
	gleam.Size = UDim2.new(0, math.floor(SIZE * 0.22), 2, 0)
	gleam.AnchorPoint = Vector2.new(0.5, 0.5)
	gleam.Position = UDim2.new(-0.4, 0, 0.5, 0)
	gleam.ZIndex = 3
	gleam.Parent = col
	task.spawn(function()
		while gleam.Parent do
			gleam.Position = UDim2.new(-0.4, 0, 0.5, 0)
			TweenService:Create(gleam, TweenInfo.new(1.1, Enum.EasingStyle.Sine), { Position = UDim2.new(1.4, 0, 0.5, 0) }):Play()
			task.wait(7)
		end
	end)
	tile(f, 2, "🤝", "Trade", "T", QuickDock.openTrade)
	tile(f, 3, "👔", "Wardrobe", "V", function()
		QuickDock.openWardrobe()
	end)
	-- (Build 111) Daily: the day's calendar gift, with a pip and a glow while one is waiting.
	tile(f, 4, "🎄", "Daily", nil, function()
		QuickDock.openCalendar()
	end)
	-- (Build 121) More: Gems, Suites, Invite and Codes, in a small panel (always the last key).
	tile(f, 9, "•••", "More", nil, function()
		QuickDock.openMore()
	end)
	dock = f
	-- (Build 134) Never narrower than its name: one column of keys left HOUSE TOUR clipped.
	tourKey = buildTourKey(math.max(COLUMNS * keyWidth() + (COLUMNS - 1) * GAP, 196), if touch then 50 else 52)
	-- The ‹ key just right of the dock's top corner (clear of the T key's chip), and the KEYS ›
	-- tab where the dock begins, for while it's folded away. Bigger to the touch on a phone.
	local side = if touch then 40 else 30
	local fk = smallKey("DockFold", "‹", side, side, function()
		State.set("sideKeys", "Hidden")
		refreshVisible()
	end)
	fk.Position = UDim2.fromOffset(QuickDock.right() + 8, top)
	foldKey = fk
	local tabHeight = if touch then 40 else 32
	local tabText = "KEYS  ›"
	local tabSize = math.floor(tabHeight * 0.4)
	local ut = smallKey("DockUnfold", tabText, Theme.measure(tabText, tabSize, Brand.Fonts.heavy).X + 28, tabHeight, function()
		State.set("sideKeys", "Shown")
		refreshVisible()
	end)
	ut.TextSize = tabSize
	ut.Position = UDim2.fromOffset(16, top)
	unfoldTab = ut
	-- (Build 87) The Collection stays while the rest is folded away: its own gold key under the
	-- KEYS › tab, so what's in it is never out of reach.
	local ckText = "YOUR COLLECTION"
	local ckSize = math.floor(tabHeight * 0.36)
	local ck = smallKey("DockCollection", ckText, Theme.measure(ckText, ckSize, Brand.Fonts.heavy).X + 34, tabHeight, function()
		QuickDock.openCollection()
	end)
	ck.TextSize = ckSize
	ck.BackgroundColor3 = Color3.fromRGB(214, 160, 52)
	ck.TextColor3 = Color3.fromRGB(26, 18, 6)
	local ckFill = Instance.new("UIGradient")
	ckFill.Rotation = 90
	ckFill.Color = ColorSequence.new(Color3.fromRGB(255, 236, 170), Color3.fromRGB(200, 140, 40))
	ckFill.Parent = ck
	ck.Position = UDim2.fromOffset(16, top + tabHeight + GAP)
	ck.Visible = false
	collectionKey = ck
	local sp = Instance.new("Frame")
	sp.Name = "DockEvents"
	sp.BackgroundTransparency = 1
	sp.Position = UDim2.fromOffset(16, top + 2 * (tabHeight + GAP))
	sp.Size = UDim2.fromOffset(keyWidth(), 2 * SIZE + GAP)
	sp.Visible = false
	sp.Parent = Root.hud
	local spList = Instance.new("UIListLayout")
	spList.Padding = UDim.new(0, GAP)
	spList.SortOrder = Enum.SortOrder.LayoutOrder
	spList.Parent = sp
	special = sp
	Root.PanelsChanged:Connect(refreshVisible)
	Root.CornerChanged:Connect(placeTour)
	State.watch("sideKeys", function()
		refreshVisible()
	end)
	-- (Sitting down, the sorting screen, a panel: the table says so, and a look four times a second
	-- makes sure, so nothing that starts late or misses a word leaves the keys over the cloth.)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc >= 0.25 then
			acc = 0
			refreshVisible()
		end
	end)
	-- (What stands beside the dock, the perk chips, starts just right of it.)
	local chips = Root.hud:FindFirstChild("PerkChips")
	if chips and chips:IsA("Frame") then
		chips.Position = UDim2.new(0, QuickDock.right() + 18, chips.Position.Y.Scale, chips.Position.Y.Offset)
	end
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or QuickDock.isSeated() then
			return
		end
		if input.KeyCode == Enum.KeyCode.C then
			QuickDock.openCollection()
		elseif input.KeyCode == Enum.KeyCode.T then
			QuickDock.openTrade()
		elseif input.KeyCode == Enum.KeyCode.V then
			QuickDock.openWardrobe()
		end
	end)
end



-- (Build 111) Whether today's calendar gift is waiting: the Gifts key wears a red pip and its
-- edge breathes gold until it's opened (still, with reduced motion: the pip alone says it).
local giftGlow: Tween? = nil
function QuickDock.setGiftReady(on: boolean)
	local d = dock
	local holder = d and d:FindFirstChild("Daily", true)
	if not holder then
		return
	end
	local pip = holder:FindFirstChild("GiftPip")
	if on and not pip then
		local p = Instance.new("TextLabel")
		p.Name = "GiftPip"
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Position = UDim2.new(1, -6, 0, 6)
		p.Size = UDim2.fromOffset(18, 18)
		p.BackgroundColor3 = Color3.fromRGB(220, 40, 50)
		p.Text = "!"
		p.TextScaled = true
		p.TextColor3 = Color3.new(1, 1, 1)
		p.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)
		p.ZIndex = 30
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = p
		p.Parent = holder
	elseif not on and pip then
		pip:Destroy()
	end
	local key = holder:FindFirstChildWhichIsA("GuiButton", true)
	local edge = key and key:FindFirstChildOfClass("UIStroke")
	if giftGlow then
		giftGlow:Cancel()
		giftGlow = nil
	end
	if edge then
		if on and Ease.motionScale >= 0.3 then
			edge.Color = Color3.fromRGB(255, 214, 120)
			local t = TweenService:Create(edge, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 3, Transparency = 0 })
			t:Play()
			giftGlow = t
		end
	end
end

return QuickDock
