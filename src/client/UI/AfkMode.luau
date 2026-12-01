--!strict
-- AFK mode on this screen, and the one note about it.
--   * Idle two minutes (no key, no touch, no move: Roblox's Idled), the AFK card shows: the
--     brainrots' jar filling, Gilt an hour, how long you've rested, and that moving brings you
--     back. Every eighteen minutes of it the house rejoins you to this server (server/Afk), so
--     Roblox's idle kick never comes, and the card comes straight back.
--   * Opening Roblox's menu (often on the way out), a card at the top of the screen (Build 114: big,
--     and with where the guest stands today): what the squad earns offline, the Grand Tour's
--     stamps, the Hot Spot, their Fortune. At most every fifteen minutes: a reminder, not a nag.
-- Nothing here gives anything: the jar is the server's (server/Brainrots), and what it says is
-- what the server last said.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")

local Brainrots = require(ReplicatedStorage.Shared.Brainrots)
local Brand = require(ReplicatedStorage.Shared.Brand)
local Config = require(ReplicatedStorage.Shared.Config)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Fortune = require(ReplicatedStorage.Shared.Fortune)
local HotSpot = require(ReplicatedStorage.Shared.HotSpot)
local TourRules = require(ReplicatedStorage.Shared.GrandTour)
local Voice = require(ReplicatedStorage.Shared.Voice)
local CurioState = require(script.Parent.Parent.CurioState)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)

local AfkMode = {}

local C = Brand.Colours
local V = Voice.Afk
local player = Players.LocalPlayer

local card: Frame? = nil
local since = 0 -- os.clock() when the guest went idle
local beat: RBXScriptConnection? = nil
local asked = false -- the rejoin has been asked for
local noteAt = -math.huge

local function cfg(): { [string]: any }
	return (Config.data :: any).Afk or {}
end

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 3600 then
		return string.format("%d:%02d:%02d", s // 3600, (s // 60) % 60, s % 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

function AfkMode.active(): boolean
	return card ~= nil
end

-- Leaves AFK mode (they moved, or pressed something).
function AfkMode.leave()
	local c = card
	if not c then
		return
	end
	card = nil
	asked = false
	if beat then
		beat:Disconnect()
		beat = nil
	end
	Ease.play(c, Ease.info(0.3, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
	for _, d in c:GetDescendants() do
		if d:IsA("TextLabel") then
			Ease.play(d, Ease.info(0.3, Enum.EasingStyle.Quad), { TextTransparency = 1 })
		end
	end
	task.delay(0.32, function()
		c:Destroy()
	end)
end

-- Shows the AFK card; `idleFor` seconds have passed without a touch already.
function AfkMode.enter(idleFor: number)
	if card then
		return
	end
	since = os.clock() - math.max(0, idleFor)
	local shade = Instance.new("Frame")
	shade.Name = "AfkMode"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.fromRGB(5, 5, 8)
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	shade.ZIndex = 70
	shade.Parent = Root.toasts
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.6) })
	fade.Parent = shade
	local col = Instance.new("Frame")
	col.Name = "Column"
	col.AnchorPoint = Vector2.new(0.5, 0.5)
	col.Position = UDim2.fromScale(0.5, 0.5)
	col.Size = UDim2.fromOffset(math.min(460, Root.size().X - 32), 250)
	col.BackgroundTransparency = 1
	col.ZIndex = 71
	col.Parent = shade
	local list = Theme.list(col, 6)
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	local function line(name: string, text: string, size: number, kind: any, colour: Color3, order: number): TextLabel
		local l = Theme.text(col, text, size, kind, { Name = name, LayoutOrder = order, TextWrapped = true, TextColor3 = colour })
		l.ZIndex = 72
		return l
	end
	line("Kicker", V.kicker, 12, "caps", Color3.fromRGB(255, 204, 90), 1)
	line("Jar", "", 40, "display", C.bone, 2)
	line("Rate", "", 14, "bodyBold", C.lightGold, 3)
	line("Away", string.format(V.away, math.floor(Brainrots.OFFLINE_SHARE * 100 + 0.5), Brainrots.OFFLINE_HOURS), 13, "body", C.smoke, 4)
	line("Rested", "", 13, "body", C.smoke, 5)
	line("Back", V.back, 13, "bodyBold", C.bone, 6)
	if cfg().rejoin ~= false then
		line("Rejoin", string.format(V.rejoin, tonumber(cfg().rejoinMinutes) or 18), 11, "body", C.smoke, 7)
	end
	card = shade
	asked = false
	beat = RunService.Heartbeat:Connect(function()
		AfkMode.tick()
	end)
	AfkMode.tick()
end

-- Keeps the card up to the moment, and asks to be rejoined when it's time.
function AfkMode.tick()
	local c = card
	if not c then
		return
	end
	local col = c:FindFirstChild("Column")
	if not col then
		return
	end
	local jar, _cap, rate = CurioState.jar()
	local jarLabel = col:FindFirstChild("Jar") :: TextLabel?
	local rateLabel = col:FindFirstChild("Rate") :: TextLabel?
	local rested = col:FindFirstChild("Rested") :: TextLabel?
	if jarLabel then
		jarLabel.Text = if rate > 0 then string.format("%s Gilt", commas(jar)) else V.noSquad
		jarLabel.TextSize = if rate > 0 then 40 else 20
	end
	if rateLabel then
		rateLabel.Text = if rate > 0 then string.format(V.rate, commas(rate)) else V.noSquadLine
	end
	local idle = os.clock() - since
	if rested then
		rested.Text = string.format(V.rested, clock(idle))
	end
	local minutes = tonumber(cfg().rejoinMinutes) or 18
	if cfg().rejoin ~= false and not asked and idle >= minutes * 60 then
		asked = true
		task.spawn(function()
			CurioState.ask({ op = "afkRejoin" })
		end)
	end
end

-- (Build 114) While Roblox's menu is open (often on the way out): a big card at the top of the
-- screen, in the house's black and champagne. What the squad earns while the guest is away, and
-- where they stand today: the Grand Tour's stamps, the Hot Spot, their Fortune. Every figure is
-- the server's, and nothing here asks anything of them: at most every fifteen minutes, never a
-- nag, and it says plainly that nothing is lost by leaving.
local NOTE_W, NOTE_H = 640, 274
local function noteTile(parent: Instance, x: number, w: number, label: string, value: string, colour: Color3, name: string)
	local t = Instance.new("Frame")
	t.Name = name
	t.Position = UDim2.fromOffset(x, 0)
	t.Size = UDim2.new(0, w, 1, 0)
	t.BackgroundColor3 = Color3.fromRGB(26, 22, 18)
	t.BackgroundTransparency = 0.1
	t.BorderSizePixel = 0
	t.ZIndex = 96
	t.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = t
	local st = Instance.new("UIStroke")
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Color = colour
	st.Transparency = 0.35
	st.Parent = t
	local a = Theme.text(t, label, 11, "caps", { Name = "Label", Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = colour })
	a.ZIndex = 97
	local b = Theme.text(t, value, 15, "bodyBold", { Name = "Value", Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(246, 238, 222), TextTruncate = Enum.TextTruncate.AtEnd })
	b.ZIndex = 97
end

function AfkMode.menuNote()
	local gap = (tonumber(cfg().menuNoteMinutes) or 15) * 60
	if os.clock() - noteAt < gap or Root.toasts:FindFirstChild("AfkNote") then
		return
	end
	noteAt = os.clock()
	local _, _, rate = CurioState.jar()
	local w = math.min(NOTE_W, Root.size().X - 24)
	-- (Rows stacked by their measured heights: a phone draws the words larger and they wrap.)
	local subText = if rate > 0 then string.format(V.noteLine, Brainrots.OFFLINE_HOURS) else V.noteNone
	local subH = math.max(20, Theme.measureAs(subText, 13, "body", w - 48).Y + 4)
	local footH = math.max(18, Theme.measureAs(V.noteSaved, 12, "body", w - 40).Y + 4)
	local subY = 120
	local tilesY = subY + subH + 8
	local footY = tilesY + 56 + 10
	local noteH = math.max(NOTE_H, footY + footH + 14)
	local bar = Instance.new("Frame")
	bar.Name = "AfkNote"
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, -noteH - 20)
	bar.Size = UDim2.fromOffset(w, noteH)
	bar.BackgroundColor3 = Color3.fromRGB(14, 12, 10)
	bar.BackgroundTransparency = 0.03
	bar.BorderSizePixel = 0
	bar.ZIndex = 95
	bar.Parent = Root.toasts
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 22)
	corner.Parent = bar
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.fromRGB(255, 214, 120)
	stroke.Thickness = 2
	stroke.Parent = bar
	-- (A warm glow at the top, deepening to black: the house's glass.)
	local sheen = Instance.new("UIGradient")
	sheen.Rotation = 90
	sheen.Color = ColorSequence.new(Color3.fromRGB(255, 236, 200), Color3.fromRGB(190, 180, 170))
	sheen.Parent = bar
	local gold = Color3.fromRGB(255, 214, 110)
	local over = Theme.text(bar, string.format(V.noteOver, player.DisplayName), 12, "caps", { Name = "Over", Position = UDim2.fromOffset(20, 18), Size = UDim2.new(1, -40, 0, 16), TextColor3 = gold })
	over.ZIndex = 96
	local title = Theme.text(bar, if rate > 0 then V.note else V.noteNoneTitle, 26, "display", { Name = "Title", Position = UDim2.fromOffset(20, 38), Size = UDim2.new(1, -40, 0, 34), TextColor3 = Color3.fromRGB(248, 240, 224) })
	title.ZIndex = 96
	-- The rate itself, large, with the house's coin.
	local rateRow = Instance.new("Frame")
	rateRow.Name = "Rate"
	rateRow.BackgroundTransparency = 1
	rateRow.Position = UDim2.fromOffset(20, 76)
	rateRow.Size = UDim2.new(1, -40, 0, 40)
	rateRow.ZIndex = 96
	rateRow.Parent = bar
	local rateText = if rate > 0 then string.format(V.noteRate, commas(Brainrots.offlineRate(rate))) else V.noteNoneRate
	-- (The coin and the figure side by side, the pair centred.)
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	rl.Padding = UDim.new(0, 12)
	rl.SortOrder = Enum.SortOrder.LayoutOrder
	rl.Parent = rateRow
	local coin = Instance.new("Frame")
	coin.Name = "Coin"
	coin.LayoutOrder = 1
	coin.Size = UDim2.fromOffset(28, 28)
	coin.BackgroundColor3 = Color3.new(1, 1, 1)
	coin.ZIndex = 97
	coin.Parent = rateRow
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(1, 0)
	cc.Parent = coin
	local cg = Instance.new("UIGradient")
	cg.Rotation = 45
	cg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 242, 176)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(242, 188, 66)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 108, 24)),
	})
	cg.Parent = coin
	local rw = math.min(w - 120, Theme.measureAs(rateText, 30, "display").X + 8)
	local rateLabel = Theme.text(rateRow, rateText, 30, "display", { Name = "Figure", LayoutOrder = 2, Size = UDim2.fromOffset(rw, 40), TextColor3 = Color3.fromRGB(255, 226, 150), TextScaled = true })
	rateLabel.ZIndex = 97
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = 30
	fit.Parent = rateLabel
	local sub = Theme.text(bar, subText, 13, "body", { Name = "Line", Position = UDim2.fromOffset(24, subY), Size = UDim2.new(1, -48, 0, subH), TextColor3 = C.bone, TextWrapped = true })
	sub.ZIndex = 96
	-- Where they stand today: the Tour, the Hot Spot, their Fortune.
	local tiles = Instance.new("Frame")
	tiles.Name = "Today"
	tiles.BackgroundTransparency = 1
	tiles.Position = UDim2.fromOffset(20, tilesY)
	tiles.Size = UDim2.new(1, -40, 0, 56)
	tiles.ZIndex = 96
	tiles.Parent = bar
	local stamps = 0
	local s = player:GetAttribute("TourStamps")
	if type(s) == "string" and s ~= "" then
		stamps = #string.split(s, ";")
	end
	local tw = math.floor((w - 40 - 2 * 10) / 3)
	local spot = HotSpot.at()
	noteTile(tiles, 0, tw, V.noteTour, string.format(V.noteTourValue, stamps, #TourRules.Stops), gold, "Tour")
	noteTile(tiles, tw + 10, tw, V.noteHot, if HotSpot.enabled() then spot.name else V.noteHotOff, Color3.fromRGB(255, 120, 70), "Hot")
	local fortune = player:GetAttribute("Fortune")
	noteTile(tiles, 2 * (tw + 10), tw, V.noteFortune, if type(fortune) == "number" then Fortune.short(fortune) else "—", Color3.fromRGB(120, 220, 150), "Fortune")
	local foot = Theme.text(bar, V.noteSaved, 12, "body", { Name = "Saved", Position = UDim2.fromOffset(20, footY), Size = UDim2.new(1, -40, 0, footH), TextColor3 = Color3.fromRGB(170, 160, 146), TextWrapped = true })
	foot.ZIndex = 96
	-- In: down from the top with a little settle; a line of light across it once.
	Ease.play(bar, Ease.info(0.5, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 12) })
	if Ease.motionScale >= 0.3 then
		local shine = Instance.new("Frame")
		shine.Name = "Shine"
		shine.BackgroundColor3 = Color3.new(1, 1, 1)
		shine.BackgroundTransparency = 0.82
		shine.BorderSizePixel = 0
		shine.Size = UDim2.new(0, 60, 1, 0)
		shine.Position = UDim2.new(0, -80, 0, 0)
		shine.Rotation = 12
		shine.ZIndex = 98
		shine.Parent = bar
		bar.ClipsDescendants = true
		task.delay(0.45, function()
			if shine.Parent then
				Ease.play(shine, Ease.info(0.9, Enum.EasingStyle.Sine), { Position = UDim2.new(1, 20, 0, 0) })
				task.delay(1, function()
					shine:Destroy()
				end)
			end
		end)
	end
end

local function noteAway()
	local bar = Root.toasts:FindFirstChild("AfkNote") :: Frame?
	if not bar then
		return
	end
	task.delay(6, function()
		if bar.Parent then
			Ease.play(bar, Ease.info(0.4, Enum.EasingStyle.Quad), { Position = UDim2.new(0.5, 0, 0, -bar.Size.Y.Offset - 20) })
			task.delay(0.45, function()
				bar:Destroy()
			end)
		end
	end)
end

function AfkMode.start()
	player.Idled:Connect(function(seconds: number)
		if seconds >= (tonumber(cfg().after) or 120) then
			AfkMode.enter(seconds)
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if card and input.UserInputType ~= Enum.UserInputType.MouseMovement then
			AfkMode.leave()
		end
	end)
	RunService.Heartbeat:Connect(function()
		if not card then
			return
		end
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local ok, moving = pcall(function()
			return hum ~= nil and hum.MoveDirection.Magnitude > 0.1
		end)
		if ok and moving then
			AfkMode.leave()
		end
	end)
	GuiService.MenuOpened:Connect(AfkMode.menuNote)
	GuiService.MenuClosed:Connect(noteAway)
	-- Rejoined from AFK mode: straight back to the card.
	local ok, data = pcall(function()
		return TeleportService:GetLocalPlayerTeleportData()
	end)
	if ok and type(data) == "table" and (data :: any).afk == true then
		task.delay(4, function()
			AfkMode.enter(0)
		end)
	end
end

return AfkMode
