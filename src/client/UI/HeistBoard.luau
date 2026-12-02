--!strict
-- (Build 115) The hourly heist, called through the house (Figma: "Announcement & Entry"):
--   * when joining opens (five minutes before the top of the hour, by the server's clock: the
--     same moment on every screen), a card at the top: THE EXECUTIVE SUITE OPENS IN 5 MINUTES,
--     with Take me there and Later. Once a heist, never repeated, never on the Home Screen, never
--     for a guest already in it. Later (or a minute) puts it away.
--   * while joining is open, a small pill under the top keys with the time left and how many are
--     in (a tap shows the card again);
--   * the clock over the Anteroom's lift (World/Lobbies' "HeistClock"), written here each second
--     from the same server clock.
-- Everything it says comes from the server's own attributes (HeistStart, HeistOpen, HeistJoined,
-- HeistCapacity): nothing here opens anything; the lift checks for itself.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AttractionList = require(ReplicatedStorage.Shared.Attractions)
local Brand = require(ReplicatedStorage.Shared.Brand)
local Plan = require(ReplicatedStorage.Shared.Executive)
local Announce = require(script.Parent.Announce)
local HudCard = require(script.Parent.HudCard)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)

local HeistBoard = {}

local C = Brand.Colours
local NAME = "HeistBanner"
local GOLD = Color3.fromRGB(232, 196, 120)
local RUBY = Color3.fromRGB(220, 70, 90)
local KEYS_BOTTOM = 10 + 44 -- (the keys along the top: the card and the pill come in below them)
local SHOW_FOR = 60

-- Set by Main: the way to the heist's lift; whether this guest is in the heist now.
HeistBoard.take = function() end
HeistBoard.inside = function(): boolean
	return Players.LocalPlayer:GetAttribute(AttractionList.ATTRIBUTE) == "executive"
end

local shownFor: number? = nil
local card: Frame? = nil
local pill: TextButton? = nil

local function now(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.time()
end
local function start(): number
	return tonumber(Workspace:GetAttribute("HeistStart")) or 0
end
local function joined(): (number, number)
	return tonumber(Workspace:GetAttribute("HeistJoined")) or 0, tonumber(Workspace:GetAttribute("HeistCapacity")) or Plan.CAPACITY
end
local function isOpen(): boolean
	return Workspace:GetAttribute("HeistOpen") == true
end

function HeistBoard.hide()
	local f = card
	card = nil
	if f then
		f:Destroy()
	end
end

function HeistBoard.card(): Frame?
	return card
end
function HeistBoard.pill(): TextButton?
	return pill
end

-- The card: once for the heist starting at `at` (unless `again`: the pill asked for it).
function HeistBoard.show(at: number, again: boolean?)
	if (shownFor == at and not again) or HeistBoard.inside() then
		return
	end
	shownFor = at
	HeistBoard.hide()
	local f = Instance.new("Frame")
	f.Name = NAME
	f.AnchorPoint = Vector2.new(0.5, 0)
	f.Position = UDim2.new(0.5, 0, 0, math.max(Root.topClear(nil, true), KEYS_BOTTOM) + 12)
	f.Size = UDim2.fromOffset(math.min(500, Root.size().X - 24), 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.Parent = Root.toasts
	HudCard.style(f, GOLD)
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Size = UDim2.new(1, 0, 0, 0)
	body.Parent = f
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 18)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = body
	local list = Theme.list(body, 6)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.text(body, "An event for every guest · once an hour", 12, "caps", { LayoutOrder = 1, TextColor3 = GOLD })
	local title = Theme.text(body, "The Executive Suite opens in 5 minutes", 20, "bodyBold", { Name = "Title", LayoutOrder = 2, TextColor3 = C.bone })
	Theme.text(body, "A heist under the house: a laser maze, seven clues, his treasury, and the man himself. Up to twenty guests.", 13, "body", { LayoutOrder = 3, TextColor3 = C.smoke })
	local keys = Instance.new("Frame")
	keys.Name = "Keys"
	keys.BackgroundTransparency = 1
	keys.LayoutOrder = 4
	keys.Size = UDim2.new(1, 0, 0, 44)
	keys.Parent = body
	Theme.list(keys, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(keys, "Take me there", true, function()
		HeistBoard.hide()
		HeistBoard.take()
	end, 190).LayoutOrder = 1
	Theme.key(keys, "Later", false, function()
		HeistBoard.hide()
	end, 120).LayoutOrder = 2
	card = f
	local opened = os.clock()
	task.spawn(function()
		while card == f and f.Parent do
			local left = at - now()
			if left <= 0 or not isOpen() or os.clock() - opened > SHOW_FOR or HeistBoard.inside() then
				if card == f then
					HeistBoard.hide()
				end
				return
			end
			title.Text = if left > 60 then string.format("The Executive Suite opens in %d minutes", math.ceil(left / 60)) else "The Executive Suite leaves in " .. Plan.clock(left)
			task.wait(1)
		end
	end)
end

-- The pill: the time left and how many are in, while joining is open (not for a guest in it).
local function drawPill()
	local want = isOpen() and not HeistBoard.inside() and Announce.ready()
	if not want then
		if pill then
			pill:Destroy()
			pill = nil
			Root.setTop("HeistPill", nil)
		end
		return
	end
	local p = pill
	if not p then
		local b = Instance.new("TextButton")
		b.Name = "HeistPill"
		b.AutoButtonColor = false
		b.Text = ""
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Size = UDim2.fromOffset(300, 30)
		b.BackgroundColor3 = Color3.fromRGB(14, 12, 16)
		b.BackgroundTransparency = 0.08
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = b
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = RUBY
		stroke.Transparency = 0.35
		stroke.Parent = b
		Theme.text(b, "", 12, "caps", { Name = "Words", Size = UDim2.fromScale(1, 1), AutomaticSize = Enum.AutomaticSize.None, TextColor3 = C.bone })
		b.Activated:Connect(function()
			HeistBoard.show(start(), true)
		end)
		b.Parent = Root.hud
		pill = b
		p = b
	end
	local pp = p :: TextButton
	local y = KEYS_BOTTOM + 8
	pp.Position = UDim2.new(0.5, 0, 0, y)
	local n, cap = joined()
	local words = pp:FindFirstChild("Words") :: TextLabel?
	if words then
		words.Text = string.format("⏱ THE EXECUTIVE SUITE  %s  ·  %d / %d IN", Plan.clock(start() - now()), n, cap)
	end
	Root.setTop("HeistPill", y + 30, 150)
end

-- The clock over the Anteroom's lift.
local function drawClocks()
	local s = start()
	local open = isOpen()
	local left = s - now()
	local n, cap = joined()
	for _, part in CollectionService:GetTagged("HeistClock") do
		local gui = part:FindFirstChildOfClass("SurfaceGui")
		local holder = gui and gui:FindFirstChildWhichIsA("Frame")
		local l1 = holder and holder:FindFirstChild("Line1")
		local l2 = holder and holder:FindFirstChild("Line2")
		if l1 and l1:IsA("TextLabel") and l2 and l2:IsA("TextLabel") and s > 0 then
			if open then
				l1.Text = string.format("JOINING NOW · %d / %d IN", n, cap)
				l2.Text = "LEAVES IN " .. Plan.clock(left)
			else
				l1.Text = "NEXT HEIST"
				l2.Text = "JOINING OPENS IN " .. Plan.clock(left - Plan.WINDOW)
			end
		end
	end
end

function HeistBoard.tick()
	drawPill()
	drawClocks()
end

local function check()
	if not Announce.ready() then
		Announce.after("heist", check)
		return
	end
	if isOpen() then
		HeistBoard.show(start())
	elseif card then
		HeistBoard.hide()
	end
	drawPill()
end

function HeistBoard.start()
	Workspace:GetAttributeChangedSignal("HeistOpen"):Connect(check)
	Workspace:GetAttributeChangedSignal("HeistStart"):Connect(check)
	Players.LocalPlayer:GetAttributeChangedSignal(AttractionList.ATTRIBUTE):Connect(drawPill)
	check()
	task.spawn(function()
		while true do
			task.wait(1)
			pcall(HeistBoard.tick)
		end
	end)
end

return HeistBoard
