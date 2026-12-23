--!strict
-- (Build 150) The Luxe Row's screen (server/Attractions/Row decides everything; this only shows it):
--   The vault card (bottom left): YOUR VAULT, what it earns a second, what's in the till and how to
--   collect it, whether it's locked or open to thieves (or shielded, on a first visit), its plinths
--   and the key for two more; and while the Row's four first steps aren't all done, HOW IT WORKS.
--   The banner (top middle): what you're carrying and where to take it; someone stealing yours.
--   The prompts on the pieces: Steal on everyone else's, Sell on your own (each screen hides the
--   other one: the server checks every press anyway).
-- What it reads: the guest's attributes (RowVault, RowTill, RowRate, RowLock, RowLockEnds,
-- RowShield, RowPlinths, RowFilled, RowCarry, RowFirsts) and the Row's messages ({ op = "row" }).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Brand = require(ReplicatedStorage.Shared.Brand)
local LuxeRow = require(ReplicatedStorage.Shared.LuxeRow)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local Voice = require(ReplicatedStorage.Shared.Voice)
local HudCard = require(script.Parent.HudCard)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local RowHud = {}
local V = Voice.Row
local C = Brand.Colours
local GOLD = Color3.fromRGB(255, 204, 90)
local GREEN = Color3.fromRGB(130, 235, 150)
local RED = Color3.fromRGB(255, 96, 110)
local AMBER = Color3.fromRGB(255, 186, 80)
local STEPS = { "b", "c", "s", "l" }
-- The card's height with HOW IT WORKS, and without (its rows, their gaps, the padding, some air).
local SHORT = 10 + 155 + 6 * 2 + 12
local TALL = SHORT + 2 + 17 + 4 * 17 + 6

-- Told by Main: a new guest's first win on the Row (a piece bought, or one stolen home).
RowHud.firstWin = function(_kind: string) end

local player = Players.LocalPlayer
local card: Frame? = nil
local keys: Frame? = nil
local banner: Frame? = nil
local parts: { [string]: any } = {}
local conns: { RBXScriptConnection } = {}
local alertUntil = 0
local won = false

-- Placed bottom left as every attraction's card is; on a phone, a little right of the dock's fold
-- key, which stands just past the dock's columns at the card's top corner.
local function place(c: Frame)
	HudCard.place(c, 150)
	if Root.phone() then
		c.Position += UDim2.fromOffset(28, 0)
	end
end

local function cardW(): number
	return if Root.phone() then 300 else 330
end

local function label(parent: Instance, name: string, text: string, size: number, font: Font, colour: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 0, size + 6)
	t.Text = text
	t.TextSize = size
	t.FontFace = font
	t.TextColor3 = colour
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Parent = parent
	return t
end

local function clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

local function serverNow(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.time()
end

local function ask(request: { [string]: any }): any
	local ok, r = pcall(function()
		return Remotes.func("AttractionAsk"):InvokeServer(request)
	end)
	return if ok then r else nil
end

-- Steal on everyone else's pieces, Sell on your own (shown on this screen only).
local function sortPrompt(p: Instance)
	if not p:IsA("ProximityPrompt") then
		return
	end
	local m = p:FindFirstAncestorOfClass("Model")
	if not m or m.Name ~= "RowPiece" then
		return
	end
	local owner = m:GetAttribute("Owner")
	local mine = owner == player.UserId
	if p.Name == "Steal" then
		p.Enabled = not mine
	elseif p.Name == "Sell" then
		p.Enabled = mine
	end
end

local function watchPrompts()
	local holder = Workspace:FindFirstChild("Attractions")
	local row = holder and holder:FindFirstChild("LuxeRow")
	local pieces = row and row:FindFirstChild("Pieces")
	if not pieces then
		return
	end
	for _, d in pieces:GetDescendants() do
		sortPrompt(d)
	end
	table.insert(conns, pieces.DescendantAdded:Connect(function(d: Instance)
		task.defer(sortPrompt, d)
	end))
end

local function done(): string
	local f = player:GetAttribute("RowFirsts")
	return if type(f) == "string" then f else ""
end

-- The card, written from the attributes.
function RowHud.update()
	local c = card
	if not c then
		return
	end
	local vault = player:GetAttribute("RowVault")
	parts.badge.Text = if type(vault) == "number" then "VAULT " .. vault else "VISITOR"
	local rate = tonumber(player:GetAttribute("RowRate")) or 0
	parts.rate.Text = string.format(V.rate, Rules.format(rate))
	local till = tonumber(player:GetAttribute("RowTill")) or 0
	parts.till.Text = string.format(V.till, Rules.format(till))
	parts.tillHint.Text = V.tillHint
	parts.tillHint.TextColor3 = if till >= 1 then GOLD else C.smoke
	local lock = player:GetAttribute("RowLock")
	local ends = tonumber(player:GetAttribute("RowLockEnds"))
	local shield = tonumber(player:GetAttribute("RowShield"))
	if lock == "locked" and ends then
		parts.lock.Text = string.format(V.locked, clock(ends - serverNow()))
		parts.lock.TextColor3 = RED
		parts.lockHint.Text = ""
	else
		parts.lock.Text = V.open
		parts.lock.TextColor3 = AMBER
		parts.lockHint.Text = V.openHint
	end
	if shield and shield > 0 then
		parts.lockHint.Text = string.format(V.shield, clock(shield))
	end
	local plinths = tonumber(player:GetAttribute("RowPlinths")) or LuxeRow.PLINTHS_START
	local filled = tonumber(player:GetAttribute("RowFilled")) or 0
	parts.plinths.Text = string.format(V.plinths, filled, plinths)
	local price = LuxeRow.plinthPrice(plinths)
	local key: TextButton = parts.more
	key.Text = string.upper(if price then string.format(V.addPlinths, Rules.format(price)) else V.allPlinths)
	-- How it works, until all four are done.
	local f = done()
	local left = 0
	for k, id in STEPS do
		local row: TextLabel = parts.steps[k]
		local ok = string.find(f, id, 1, true) ~= nil
		row.Text = (if ok then "✓  " else "○  ") .. V.steps[id]
		row.TextColor3 = if ok then GREEN else Color3.new(1, 1, 1)
		if not ok then
			left += 1
		end
	end
	parts.how.Visible = left > 0
	local h = if left > 0 then TALL else SHORT
	if c.Size.Y.Offset ~= h then
		c.Size = UDim2.fromOffset(cardW(), h)
		place(c)
	end
	-- The banner: what you carry.
	local carry = player:GetAttribute("RowCarry")
	local b = banner
	if b then
		if type(carry) == "string" and carry ~= "" then
			b.Visible = true
			parts.bannerTitle.Text = string.format(V.carrying, string.upper(carry))
			parts.bannerLine.Text = V.carryHint
			b.BackgroundColor3 = Color3.fromRGB(30, 22, 8)
		elseif os.clock() >= alertUntil then
			b.Visible = false
		end
	end
end

local function alert(title: string, line: string, colour: Color3, seconds: number)
	local b = banner
	if not b then
		return
	end
	alertUntil = os.clock() + seconds
	b.Visible = true
	parts.bannerTitle.Text = title
	parts.bannerTitle.TextColor3 = colour
	parts.bannerLine.Text = line
	task.delay(seconds + 0.05, RowHud.update)
end

function RowHud.mounted(): boolean
	return card ~= nil
end

function RowHud.mount()
	if card then
		return
	end
	local c = Instance.new("Frame")
	c.Name = "RowCard"
	c.Size = UDim2.fromOffset(cardW(), TALL)
	c.Parent = Root.hud
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 10)
	pad.Parent = c
	HudCard.style(c, GOLD)
	-- (The rows stack in a body of their own: a list straight on the card would stack its accent
	-- bar too.)
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Size = UDim2.fromScale(1, 1)
	body.Parent = c
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 2)
	list.Parent = body
	local head = Instance.new("Frame")
	head.Name = "Head"
	head.BackgroundTransparency = 1
	head.Size = UDim2.new(1, 0, 0, 22)
	head.LayoutOrder = 1
	head.Parent = body
	local title = label(head, "Title", V.title, 14, Brand.Fonts.heavy, Color3.fromRGB(255, 236, 190))
	title.Size = UDim2.new(0.6, 0, 1, 0)
	local badge = label(head, "Badge", "VAULT", 12, Brand.Fonts.heavy, GOLD)
	badge.Size = UDim2.new(0.4, 0, 1, 0)
	badge.Position = UDim2.fromScale(0.6, 0)
	badge.TextXAlignment = Enum.TextXAlignment.Right
	parts.badge = badge
	parts.rate = label(body, "Rate", "", 20, Brand.Fonts.heavy, GREEN)
	parts.rate.LayoutOrder = 2
	parts.till = label(body, "Till", "", 14, Brand.Fonts.bodyBold, GOLD)
	parts.till.LayoutOrder = 3
	parts.tillHint = label(body, "TillHint", "", 11, Brand.Fonts.body, C.smoke)
	parts.tillHint.LayoutOrder = 4
	parts.lock = label(body, "Lock", "", 13, Brand.Fonts.heavy, AMBER)
	parts.lock.LayoutOrder = 5
	parts.lockHint = label(body, "LockHint", "", 11, Brand.Fonts.body, C.smoke)
	parts.lockHint.LayoutOrder = 6
	local plinthRow = Instance.new("Frame")
	plinthRow.Name = "Plinths"
	plinthRow.BackgroundTransparency = 1
	plinthRow.Size = UDim2.new(1, 0, 0, 34)
	plinthRow.LayoutOrder = 7
	plinthRow.Parent = body
	parts.plinths = label(plinthRow, "Count", "", 12, Brand.Fonts.bodyBold, Color3.new(1, 1, 1))
	parts.plinths.Size = UDim2.new(0.36, 0, 1, 0)
	local more = Theme.key(plinthRow, "+2 plinths", true, function()
		task.spawn(function()
			local r = ask({ op = "act", id = "row", act = "plinths" })
			if type(r) == "table" and r.ok ~= true and type(r.why) == "string" then
				Toast.show("Not just now", r.why, 3)
			end
			RowHud.update()
		end)
	end, 170)
	more.Name = "Key_RowPlinths"
	more.AnchorPoint = Vector2.new(1, 0.5)
	more.Position = UDim2.new(1, 0, 0.5, 0)
	more.Size = UDim2.new(0.62, 0, 0, 30)
	more.TextScaled = true
	parts.more = more
	-- How it works (the four first steps).
	local how = Instance.new("Frame")
	how.Name = "HowItWorks"
	how.BackgroundTransparency = 1
	how.Size = UDim2.new(1, 0, 0, 17 + 4 * 17)
	how.LayoutOrder = 8
	how.Parent = body
	local howList = Instance.new("UIListLayout")
	howList.SortOrder = Enum.SortOrder.LayoutOrder
	howList.Parent = how
	local howTitle = label(how, "HowTitle", V.stepsTitle, 11, Brand.Fonts.heavy, GOLD)
	howTitle.LayoutOrder = 0
	howTitle.Size = UDim2.new(1, 0, 0, 17)
	parts.steps = {}
	for k, id in STEPS do
		local row = label(how, "Step_" .. id, V.steps[id], 11, Brand.Fonts.body, Color3.new(1, 1, 1))
		row.LayoutOrder = k
		row.Size = UDim2.new(1, 0, 0, 17)
		parts.steps[k] = row
	end
	parts.how = how
	card = c
	place(c)

	-- Back to the Maison, at the foot of the screen.
	local k = Instance.new("Frame")
	k.Name = "RowKeys"
	k.AnchorPoint = Vector2.new(0.5, 1)
	k.Position = UDim2.new(0.5, 0, 1, -(Root.bottomClear() + 14))
	k.BackgroundTransparency = 1
	k.Size = UDim2.fromOffset(300, 44)
	k.Parent = Root.hud
	Theme.list(k, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(k, V.leave, false, function()
		task.spawn(function()
			local r = ask({ op = "home" })
			if type(r) == "table" and r.ok ~= true and type(r.why) == "string" then
				Toast.show("Not just now", r.why, 3)
			end
		end)
	end, 220)
	keys = k

	-- The banner, top middle.
	local b = Instance.new("Frame")
	b.Name = "RowBanner"
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Position = UDim2.new(0.5, 0, 0, 74)
	b.Size = UDim2.fromOffset(if Root.phone() then 330 else 440, 58)
	b.BackgroundColor3 = Color3.fromRGB(30, 22, 8)
	b.BackgroundTransparency = 0.08
	b.Visible = false
	b.Parent = Root.hud
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 12)
	bc.Parent = b
	local bs = Instance.new("UIStroke")
	bs.Color = GOLD
	bs.Transparency = 0.3
	bs.Parent = b
	local bp = Instance.new("UIPadding")
	bp.PaddingLeft = UDim.new(0, 12)
	bp.PaddingRight = UDim.new(0, 12)
	bp.PaddingTop = UDim.new(0, 6)
	bp.Parent = b
	parts.bannerTitle = label(b, "BannerTitle", "", 16, Brand.Fonts.heavy, GOLD)
	parts.bannerTitle.TextXAlignment = Enum.TextXAlignment.Center
	parts.bannerLine = label(b, "BannerLine", "", 12, Brand.Fonts.body, Color3.new(1, 1, 1))
	parts.bannerLine.Position = UDim2.fromOffset(0, 24)
	parts.bannerLine.TextXAlignment = Enum.TextXAlignment.Center
	banner = b

	for _, name in { "RowVault", "RowTill", "RowRate", "RowLock", "RowLockEnds", "RowShield", "RowPlinths", "RowFilled", "RowCarry", "RowFirsts" } do
		table.insert(conns, player:GetAttributeChangedSignal(name):Connect(RowHud.update))
	end
	watchPrompts()
	RowHud.update()
	-- (The lock's countdown between the attributes' changes.)
	task.spawn(function()
		while card == c do
			task.wait(0.5)
			if card == c then
				RowHud.update()
			end
		end
	end)
end

function RowHud.unmount()
	for _, cn in conns do
		cn:Disconnect()
	end
	table.clear(conns)
	for _, f in { card, keys, banner } :: { Frame? } do
		if f then
			f:Destroy()
		end
	end
	card, keys, banner = nil, nil, nil
	table.clear(parts)
end

-- The Row's messages.
function RowHud.on(m: { [string]: any })
	local kind = m.kind
	local piece = tostring(m.piece or "")
	if kind == "welcome" then
		local line = string.format(V.welcome, tonumber(m.vault) or 0)
		local away = tonumber(m.away)
		if away and away > 0 then
			line ..= "  " .. string.format(V.welcomeAway, Rules.format(away))
		end
		Toast.show("The Luxe Row", line, 6)
	elseif kind == "bought" then
		Toast.show(piece, string.format(V.bought, Rules.format(tonumber(m.rate) or 0)), 3)
		if not won then
			won = true
			pcall(RowHud.firstWin, "bought")
		end
	elseif kind == "lifted" then
		alert(string.format(V.carrying, string.upper(piece)), V.carryHint, GOLD, 3)
	elseif kind == "stolen" then
		Toast.show(piece, string.format(V.stolen, tostring(m.from or "a rival"), Rules.format(tonumber(m.rate) or 0)), 4)
		if not won then
			won = true
			pcall(RowHud.firstWin, "stolen")
		end
	elseif kind == "robbing" then
		alert("THIEF IN YOUR VAULT", string.format(V.robbing, tostring(m.thief or "Someone"), piece), RED, 6)
	elseif kind == "robbed" then
		Toast.show("Stolen", string.format(V.robbed, tostring(m.thief or "Someone"), piece), 4)
	elseif kind == "saved" then
		Toast.show("Caught them", string.format(V.saved, tostring(m.thief or "them"), piece), 4)
	elseif kind == "tagged" then
		alert("CAUGHT", string.format(V.tagged, tostring(m.by or "Its owner")), RED, 3)
	elseif kind == "locked" then
		Toast.show("Vault locked", string.format(V.lockedFor, tonumber(m.seconds) or LuxeRow.LOCK_SECONDS), 3)
	elseif kind == "collected" then
		Toast.show("Collected", string.format(V.collected, Rules.format(tonumber(m.gilt) or 0)), 3)
	elseif kind == "sold" then
		Toast.show(piece, string.format(V.sold, Rules.format(tonumber(m.gilt) or 0)), 3)
	elseif kind == "dropped" then
		Toast.show("Too slow", V.dropped, 3)
	end
	RowHud.update()
end

-- (For tests.)
function RowHud.card(): Frame?
	return card
end
function RowHud.banner(): Frame?
	return banner
end

return RowHud
