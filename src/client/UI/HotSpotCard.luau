--!strict
-- (Build 113, made the Hot Spot's alone in Build 118) Tonight in the house, at a glance: a slim
-- pill at the top of the screen saying which game is the Hot Spot (half again in Gilt there, with
-- how long it has left). A tap opens the card: the Hot Spot now and next, and a key straight there.
-- (The Grand Tour's stamps that shared this pill are gone.)
--
-- The Hot Spot turns on the clock (shared/HotSpot: the same on every screen and on the server), so
-- nothing is asked. When it moves on, the guest is told once.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Ease = require(ReplicatedStorage.Shared.Ease)
local HotSpot = require(ReplicatedStorage.Shared.HotSpot)
local Announce = require(script.Parent.Announce)
local State = require(script.Parent.Parent.State)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Sound = require(script.Parent.Parent.Sound)

local HotSpotCard = {}

local NAME = "HotSpot"
local PILL = "HotSpotPill"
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
HotSpotCard.go = function(_place: string) end

local player = Players.LocalPlayer
local pill: TextButton? = nil
local hotLabel: TextLabel? = nil
local edge: UIStroke? = nil
local lastSpot: string? = nil
local hidden = false

local function now(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.time()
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
	local y = math.max(62, Root.topClearAt(Root.size().X / 2 - w / 2, Root.size().X / 2 + w / 2, PILL)) + GAP
	if (p :: any):GetAttribute("Y") ~= y then
		p:SetAttribute("Y", y)
		p.Position = UDim2.new(0.5, 0, 0, y)
	end
	-- (What comes in below the top, the notices and the card of what to do next, goes under it.)
	Root.setTop(PILL, if p.Visible then y + PILL_H else nil, w / 2)
end

-- (Build 126) Set by Main: something has the top of the screen to itself (the WELCOME banner, a
-- new guest's first steps). The pill waits; it's looked at again every second.
HotSpotCard.isBusy = function(): boolean
	return false
end

-- The words on the pill, now.
function HotSpotCard.refresh()
	local p, hot = pill, hotLabel
	if not p or not hot then
		return
	end
	-- (Not over the Home Screen, and not at a table: as the house's event strip.)
	local okBusy, busy = pcall(HotSpotCard.isBusy)
	local visible = HotSpot.enabled() and not hidden and State.seated ~= true and Announce.ready() and not (okBusy and busy == true)
	-- (Build 136) Inside one of the house's games that isn't the Hot Spot, the pill steps aside:
	-- mid-heist, at the vault's keypad or in a round of trivia it pointed somewhere else, at the top
	-- of a screen that needs every inch. In the Hot Spot itself it stays: "YOU'RE IN IT".
	local inside = player:GetAttribute("Attraction")
	local spot, ends = HotSpot.at(now())
	local here = inside == spot.id
	if type(inside) == "string" and inside ~= "" and not here then
		visible = false
	end
	p.Visible = visible
	if not visible then
		Root.setTop(PILL, nil)
		return
	end
	hot.Text = string.format("%s  HOT SPOT  ·  %s  ×%s  ·  %s", spot.glyph, string.upper(spot.name), tostring(HotSpot.bonus()), if here then "YOU'RE IN IT" else HotSpot.clock(ends - now()))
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
function HotSpotCard.hide(on: boolean)
	hidden = on
	HotSpotCard.refresh()
end

-- The card itself.
function HotSpotCard.open()
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	local size = Root.size()
	local w = Root.panelWidth(480)
	local h = math.min(330, size.Y - 24)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h), nil, nil, "ruby")
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	local spot, ends, nextSpot = HotSpot.at(now())
	Theme.text(content, "Tonight in the house", 11, "caps", { LayoutOrder = 1, TextColor3 = GOLD })
	Theme.text(content, string.format("%s  The Hot Spot: %s", spot.glyph, spot.name), 22, "display", { LayoutOrder = 2 })
	Theme.text(content, string.format("Gilt earned there pays ×%s for %s more.", tostring(HotSpot.bonus()), HotSpot.clock(ends - now())), 14, "body", { LayoutOrder = 3, TextWrapped = true, TextColor3 = Brand.Colours.smoke })
	Theme.text(content, string.format("Next: %s %s.", nextSpot.glyph, nextSpot.name), 13, "body", { LayoutOrder = 4, TextWrapped = true, TextColor3 = Brand.Colours.smoke })
	local foot = Instance.new("Frame")
	foot.BackgroundTransparency = 1
	foot.LayoutOrder = 5
	foot.Size = UDim2.new(1, 0, 0, 44)
	foot.Parent = content
	Theme.list(foot, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(foot, "Go to the Hot Spot", true, function()
		Root.close(NAME)
		HotSpotCard.go(spot.id)
	end, 220).LayoutOrder = 1
	Theme.key(foot, "Close", false, function()
		Root.close(NAME)
	end, 120).LayoutOrder = 2
	Root.open(NAME, group)
end

function HotSpotCard.start()
	if pill then
		return
	end
	local p = Instance.new("TextButton")
	p.Name = PILL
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
	local hot = Theme.text(p, "", 12, "bodyBold", { Name = "Hot", Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = HOT, TextScaled = true })
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = if Root.phone() then 19 else 13
	limit.MinTextSize = if Root.phone() then 14 else 9
	limit.Parent = hot
	pill, hotLabel = p, hot
	p.Activated:Connect(HotSpotCard.open)
	player:GetAttributeChangedSignal("Attraction"):Connect(HotSpotCard.refresh)
	Root.TopChanged:Connect(place)
	HotSpotCard.refresh()
	task.spawn(function()
		while p.Parent do
			task.wait(1)
			pcall(HotSpotCard.refresh)
		end
	end)
end

return HotSpotCard
