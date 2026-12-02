--!strict
-- (Build 113) Tonight in the house, at a glance: a slim pill at the top of the screen saying which
-- game is the Hot Spot (half again in Gilt there, with how long it has left) and how full today's
-- Grand Tour card is (TOUR 2/5). A tap opens the card: the Hot Spot now and next, and the five
-- stops, each stamped or with a Go key straight there, and what the card pays as it fills.
--
-- The Hot Spot turns on the clock (shared/HotSpot: the same on every screen and on the server), so
-- nothing is asked; the stamps are the server's ("TourStamps" on the guest). When the Hot Spot
-- moves on, the guest is told once; a stamp, and the card paying, get their own moment.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Fortune = require(ReplicatedStorage.Shared.Fortune)
local HotSpot = require(ReplicatedStorage.Shared.HotSpot)
local Rules = require(ReplicatedStorage.Shared.GrandTour)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Acquired = require(script.Parent.Acquired)
local Announce = require(script.Parent.Announce)
local State = require(script.Parent.Parent.State)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Sound = require(script.Parent.Parent.Sound)

local TourCard = {}

local NAME = "GrandTour"
local GOLD = Color3.fromRGB(255, 204, 90)
local HOT = Color3.fromRGB(255, 120, 60)
local PILL_W, PILL_H = 330, 34
-- (Build 113) The pill keeps out of the right-hand column, where the card of what to do next
-- stands (300 wide, 12 in): on a narrower screen (a tablet) it gives up some width rather than
-- reach into it and push that card down into the corner keys.
local CARD_COLUMN = 300 + 12 + 10
local function pillWidth(): number
	-- (Build 115: a phone's pill is wider, its words drawn at a size a phone can read.)
	return math.clamp(Root.size().X - 2 * CARD_COLUMN, 240, if Root.phone() then 540 else PILL_W)
end
local GAP = 6

-- Set by Main: to a game (into it, the server checking each step), and to the Grand Prix.
TourCard.go = function(_place: string) end

local player = Players.LocalPlayer
local pill: TextButton? = nil
local hotLabel: TextLabel? = nil
local tourLabel: TextLabel? = nil
local edge: UIStroke? = nil
local lastSpot: string? = nil
local hidden = false

local function now(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.time()
end

local function stamps(): { [string]: boolean }
	return Rules.decode(player:GetAttribute("TourStamps"))
end

local function count(s: { [string]: boolean }): number
	local n = 0
	for _, stop in Rules.Stops do
		if s[stop.id] then
			n += 1
		end
	end
	return n
end

-- Where the pill sits: under whatever else stands at the top in the middle.
local function place()
	local p = pill
	if not p then
		return
	end
	local w = pillWidth()
	if p.Size.X.Offset ~= w then
		p.Size = UDim2.fromOffset(w, PILL_H)
	end
	local y = math.max(62, Root.topClearAt(Root.size().X / 2 - w / 2, Root.size().X / 2 + w / 2, "HotTour")) + GAP
	if (p :: any):GetAttribute("Y") ~= y then
		p:SetAttribute("Y", y)
		p.Position = UDim2.new(0.5, 0, 0, y)
	end
	-- (What comes in below the top, the notices and the card of what to do next, goes under it.)
	Root.setTop("HotTour", if p.Visible then y + PILL_H else nil, w / 2)
end

-- The words on the pill, now.
function TourCard.refresh()
	local p, hot, tour = pill, hotLabel, tourLabel
	if not p or not hot or not tour then
		return
	end
	-- (Not over the Home Screen, and not at a table: as the house's event strip.)
	local visible = HotSpot.enabled() and not hidden and State.seated ~= true and Announce.ready()
	p.Visible = visible
	if not visible then
		Root.setTop("HotTour", nil)
		return
	end
	local spot, ends = HotSpot.at(now())
	local here = player:GetAttribute("Attraction") == spot.id
	hot.Text = string.format("%s  HOT SPOT  ·  %s  ×%s  ·  %s", spot.glyph, string.upper(spot.name), tostring(HotSpot.bonus()), if here then "YOU'RE IN IT" else HotSpot.clock(ends - now()))
	local n = count(stamps())
	tour.Text = string.format("TOUR %d/%d", n, #Rules.Stops)
	tour.TextColor3 = if n >= #Rules.Stops then GOLD else Color3.fromRGB(235, 228, 214)
	if edge then
		(edge :: UIStroke).Color = if here then HOT else GOLD
	end
	-- (The Hot Spot moved on: said once.)
	if lastSpot and lastSpot ~= spot.id then
		pcall(function()
			Sound.play("notify", 0.5)
		end)
		Toast.show(spot.glyph .. "  The Hot Spot: " .. spot.name, string.format("%s For the next %d minutes. Tap the pill at the top to go.", spot.line, math.floor(HotSpot.period() / 60)), 6)
		if Ease.motionScale >= 0.3 then
			local s = p:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
			s.Parent = p;
			(s :: UIScale).Scale = 1.25
			Ease.play(s, Ease.info(0.45, Enum.EasingStyle.Back), { Scale = 1 })
		end
	end
	lastSpot = spot.id
	place()
end

-- At a table, in a cutscene or a full-screen moment, the pill steps aside (set by Main).
function TourCard.hide(on: boolean)
	hidden = on
	TourCard.refresh()
end

-- The card itself.
function TourCard.open()
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	local size = Root.size()
	local w = Root.panelWidth(560)
	local h = math.min(600, size.Y - 24)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h), nil, nil, "ruby")
	Theme.list(content, 6).VerticalAlignment = Enum.VerticalAlignment.Top
	local spot, ends, nextSpot = HotSpot.at(now())
	local s = stamps()
	local n = count(s)
	Theme.text(content, "Tonight in the house", 11, "caps", { LayoutOrder = 1, TextColor3 = GOLD })
	Theme.text(content, string.format("%s  The Hot Spot: %s", spot.glyph, spot.name), 20, "display", { LayoutOrder = 2 })
	Theme.text(content, string.format("Gilt earned there pays ×%s for %s more. Next: %s %s.", tostring(HotSpot.bonus()), HotSpot.clock(ends - now()), nextSpot.glyph, nextSpot.name), 12, "body", { LayoutOrder = 3, TextWrapped = true, TextColor3 = Brand.Colours.smoke })
	Theme.text(content, string.format("The Grand Tour  ·  %d of %d stamped today", n, #Rules.Stops), 15, "bodyBold", { LayoutOrder = 4, TextColor3 = GOLD })
	Theme.text(content, "A stamp for each game you play today. The card pays as it fills, every day.", 12, "body", { LayoutOrder = 5, TextWrapped = true, TextColor3 = Brand.Colours.smoke })
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Stops"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.LayoutOrder = 6
	-- (Build 113: rows of 50 so all five stops show on a desktop card without scrolling.)
	scroll.Size = UDim2.new(1, 0, 0, math.min(#Rules.Stops * 55, math.max(150, h - 290)))
	scroll.CanvasSize = UDim2.fromOffset(0, #Rules.Stops * 55)
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = GOLD
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = content
	Theme.list(scroll, 5).VerticalAlignment = Enum.VerticalAlignment.Top
	for i, stop in Rules.Stops do
		local row = Instance.new("Frame")
		row.Name = "Stop_" .. stop.id
		row.LayoutOrder = i
		row.Size = UDim2.new(1, -8, 0, 50)
		row.BackgroundColor3 = Color3.fromRGB(14, 13, 16)
		row.BackgroundTransparency = if s[stop.id] then 0.2 else 0.45
		row.BorderSizePixel = 0
		row.Parent = scroll
		local rc = Instance.new("UICorner")
		rc.CornerRadius = UDim.new(0, 8)
		rc.Parent = row
		local stroke = Instance.new("UIStroke")
		stroke.Color = if s[stop.id] then GOLD elseif spot.id == stop.place then HOT else Color3.fromRGB(70, 62, 50)
		stroke.Thickness = 1.2
		stroke.Parent = row
		Theme.text(row, stop.glyph, 24, "display", { Name = "Glyph", Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(36, 50) })
		Theme.text(row, stop.name .. (if spot.id == stop.place then "  ·  HOT ×" .. tostring(HotSpot.bonus()) else ""), 14, "bodyBold", { Name = "StopName", Position = UDim2.fromOffset(52, 5), Size = UDim2.new(1, -170, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if spot.id == stop.place then HOT else Color3.fromRGB(240, 232, 216) })
		Theme.text(row, stop.how, 11, "body", { Name = "How", Position = UDim2.fromOffset(52, 26), Size = UDim2.new(1, -160, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = Brand.Colours.smoke })
		if s[stop.id] then
			Theme.text(row, "✓ STAMPED", 13, "caps", { Name = "Stamped", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(100, 24), TextColor3 = GOLD })
		else
			local go = Theme.key(row, "Go", true, function()
				Root.close(NAME)
				TourCard.go(stop.place)
			end, 90)
			go.Name = "Go_" .. stop.id
			go.AnchorPoint = Vector2.new(1, 0.5)
			go.Position = UDim2.new(1, -10, 0.5, 0)
		end
	end
	-- What the card pays as it fills.
	local steps = {}
	for k = 1, #Rules.Stops do
		if Rules.REWARDS[k] then
			table.insert(steps, string.format("%s%d +%s", if n >= k then "✓ " else "", k, Fortune.format(Rules.giltAt(k))))
		end
	end
	Theme.text(content, "The card pays at  " .. table.concat(steps, "  ·  ") .. "  stamps", 12, "bodyBold", { LayoutOrder = 7, TextWrapped = true, TextColor3 = Color3.fromRGB(110, 235, 140) })
	local foot = Instance.new("Frame")
	foot.BackgroundTransparency = 1
	foot.LayoutOrder = 8
	foot.Size = UDim2.new(1, 0, 0, 44)
	foot.Parent = content
	Theme.list(foot, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(foot, "Go to the Hot Spot", true, function()
		Root.close(NAME)
		TourCard.go(spot.id)
	end, 220).LayoutOrder = 1
	Theme.key(foot, "Close", false, function()
		Root.close(NAME)
	end, 120).LayoutOrder = 2
	Root.open(NAME, group)
end

-- The server's word on a stamp (and the card paying).
function TourCard.stamped(m: { [string]: any })
	local stop = Rules.byId[tostring(m.stop)]
	if not stop then
		return
	end
	local n = tonumber(m.count) or 0
	local of = tonumber(m.of) or #Rules.Stops
	local gilt = tonumber(m.gilt) or 0
	if gilt > 0 then
		Acquired.show({
			kicker = string.format("The Grand Tour  ·  %d of %d", n, of),
			title = string.format("+%s Gilt", Fortune.format(gilt)),
			line = if n >= of then "Every stop stamped today. The house salutes you." else string.format("%s stamped. %d more for +%s.", stop.name, (tonumber(m.nextAt) or n) - n, Fortune.format(tonumber(m.nextGilt) or 0)),
			glyph = stop.glyph,
			tone = GOLD,
		})
	else
		pcall(function()
			Sound.play("chime", 0.6)
		end)
		local nextAt = tonumber(m.nextAt)
		Toast.show(string.format("%s  Grand Tour stamp: %s", stop.glyph, stop.name), if nextAt then string.format("%d of %d today. %d more for +%s Gilt.", n, of, nextAt - n, Fortune.format(tonumber(m.nextGilt) or 0)) else string.format("%d of %d today.", n, of), 5)
	end
	TourCard.refresh()
end

function TourCard.start()
	if pill then
		return
	end
	local p = Instance.new("TextButton")
	p.Name = "HotTour"
	p.Text = ""
	p.AutoButtonColor = false
	p.AnchorPoint = Vector2.new(0.5, 0)
	p.Position = UDim2.new(0.5, 0, 0, 68)
	p.Size = UDim2.fromOffset(PILL_W, PILL_H)
	p.BackgroundColor3 = Color3.fromRGB(12, 11, 14)
	p.BackgroundTransparency = 0.12
	p.Parent = Root.hud
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = p
	local st = Instance.new("UIStroke")
	st.Color = GOLD
	st.Thickness = 1.4
	st.Transparency = 0.15
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = p
	edge = st
	local hot = Theme.text(p, "", 12, "bodyBold", { Name = "Hot", Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -96, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = HOT, TextScaled = true })
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = if Root.phone() then 19 else 13
	limit.MinTextSize = if Root.phone() then 14 else 9
	limit.Parent = hot
	local tourW = math.max(76, math.ceil(Theme.measureAs("Tour 5/5", 12, "caps").X) + 8)
	hot.Size = UDim2.new(1, -(tourW + 26), 1, 0)
	local tour = Theme.text(p, "", 12, "caps", { Name = "Tour", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(tourW, PILL_H), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false })
	pill, hotLabel, tourLabel = p, hot, tour
	p.Activated:Connect(TourCard.open)
	Remotes.event("Empire").OnClientEvent:Connect(function(m: any)
		if type(m) == "table" and m.op == "tour" then
			TourCard.stamped(m)
		end
	end)
	player:GetAttributeChangedSignal("TourStamps"):Connect(TourCard.refresh)
	player:GetAttributeChangedSignal("Attraction"):Connect(TourCard.refresh)
	Root.TopChanged:Connect(place)
	TourCard.refresh()
	task.spawn(function()
		while p.Parent do
			task.wait(1)
			pcall(TourCard.refresh)
		end
	end)
end

return TourCard
