--!strict
-- (Build 121) Don't miss: once a visit, a calm card with the two things that won't wait. The Grand
-- Auction's star lot this week (one of one: a single guest wins it) with the time left to bid, and
-- the season's limited brainrot (sold only while its season runs) with how long it has left. One
-- key each, and Close. Everything on it is worked out from the clock (shared/AuctionLots, Fests):
-- the same on every screen, nothing asked, nothing made scarce for show.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AuctionLots = require(ReplicatedStorage.Shared.AuctionLots)
local Brand = require(ReplicatedStorage.Shared.Brand)
local CurioList = require(ReplicatedStorage.Shared.Curios)
local Fests = require(ReplicatedStorage.Shared.Fests)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)

local DropsCard = {}

local NAME = "Drops"
local RUBY = Color3.fromRGB(235, 92, 110)
local GOLD = Color3.fromRGB(242, 206, 120)

-- Set by Main: what each key opens.
DropsCard.openAuction = function() end
DropsCard.openFests = function() end
-- Set by Main: whether something else is on the screen (it waits for a clear one).
DropsCard.isBusy = function(): boolean
	return false
end

local function now(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.time()
end

-- "2d 4h", "3h 20m", "12m".
function DropsCard.left(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local d, h, m = s // 86400, (s % 86400) // 3600, (s % 3600) // 60
	if d > 0 then
		return string.format("%dd %dh", d, h)
	elseif h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	return string.format("%dm", math.max(1, m))
end

-- What the card would say now: the star lot (the season's if one is on, else the dearest), and the
-- season's limited brainrot (nil out of season).
function DropsCard.view(t: number?): { [string]: any }
	local at = t or now()
	local lots = AuctionLots.forWeek(AuctionLots.week(at), at)
	local star = nil
	for _, l in lots do
		if star == nil or (l.seasonal and not star.seasonal) or (l.seasonal == star.seasonal and l.currency == star.currency and l.start > star.start) then
			star = l
		end
	end
	local out: { [string]: any } = {}
	if star then
		out.lot = { name = star.name, glyph = star.glyph, left = math.max(0, star.ends - at), start = star.start, currency = star.currency }
	end
	local f = Fests.now(at)
	if f and f.season.brainrot then
		local c = CurioList.byId[f.season.brainrot]
		if c then
			out.limited = { name = c.name, glyph = c.glyph, season = f.season.name, left = math.max(0, f.ends - at) }
		end
	end
	return out
end

local function row(parent: Instance, order: number, tag: string, tone: Color3, title: string, line: string, key: string, press: () -> ())
	local r = Instance.new("Frame")
	r.Name = "Row_" .. tag
	r.LayoutOrder = order
	r.Size = UDim2.new(1, 0, 0, 74)
	r.BackgroundColor3 = Color3.fromRGB(22, 20, 24)
	r.BackgroundTransparency = 0.1
	r.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 14)
	c.Parent = r
	local s = Instance.new("UIStroke")
	s.Color = tone
	s.Transparency = 0.35
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = r
	local k = Theme.key(r, key, true, press, 104)
	k.AnchorPoint = Vector2.new(1, 0.5)
	k.Position = UDim2.new(1, -12, 0.5, 0)
	Theme.text(r, tag, 10, "caps", { Name = "Tag", Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -140, 0, 14), TextColor3 = tone, TextXAlignment = Enum.TextXAlignment.Left })
	Theme.text(r, title, 15, "bodyBold", { Name = "Title", Position = UDim2.fromOffset(16, 26), Size = UDim2.new(1, -140, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
	Theme.text(r, line, 12, "body", { Name = "Line", Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -140, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Brand.Colours.smoke, TextTruncate = Enum.TextTruncate.AtEnd })
	return r
end

function DropsCard.open(): boolean
	local v = DropsCard.view()
	if not v.lot and not v.limited then
		return false
	end
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	local w = Root.panelWidth(460)
	local rows = (if v.lot then 1 else 0) + (if v.limited then 1 else 0)
	local h = 58 + rows * 84 + 56
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h), nil, nil, "ruby")
	Theme.list(content, 10).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "Don't miss", 22, "display", { LayoutOrder = 1 })
	if v.lot then
		local lot = v.lot
		local price = if lot.currency == "Gems" then string.format("%d Gems", lot.start) else Rules.short(lot.start) .. " Gilt"
		row(content, 2, "GRAND AUCTION  ·  ONE OF ONE", RUBY, lot.glyph .. "  " .. lot.name, string.format("Bids from %s  ·  closes in %s", price, DropsCard.left(lot.left)), "Bid", function()
			Root.close(NAME)
			DropsCard.openAuction()
		end)
	end
	if v.limited then
		local l = v.limited
		row(content, 3, "LIMITED  ·  " .. string.upper(l.season) .. " ONLY", GOLD, l.glyph .. "  " .. l.name, string.format("Gone in %s", DropsCard.left(l.left)), "Get it", function()
			Root.close(NAME)
			DropsCard.openFests()
		end)
	end
	local close = Theme.key(content, "Close", false, function()
		Root.close(NAME)
	end, 120)
	close.LayoutOrder = 4
	Root.open(NAME, group)
	return true
end

-- Once a visit: when the screen is clear after the welcome (up to ten minutes for it).
local offered = false
function DropsCard.offer(after: number?)
	if offered then
		return
	end
	offered = true
	task.delay(after or 0, function()
		for _ = 1, 1200 do
			if not Root.isOpen() and not DropsCard.isBusy() then
				pcall(DropsCard.open)
				return
			end
			task.wait(0.5)
		end
	end)
end

return DropsCard
