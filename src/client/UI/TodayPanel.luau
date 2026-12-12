--!strict
-- (Build 139/140) TODAY in the house (server/LivingHouse, shared/LivingHouse, shared/WeeklyContent).
--
-- The chip: bottom left, beside the play-gift and wheel chips. "HUNT 2/6" while the day's hunt is
-- on, "CARD 4/6" once it's done, "TODAY ✓" when the week's card is won; it breathes gold until the
-- guest has looked at the day once (a new day starts it again).
--
-- The panel, in four tabs (Build 144: the Friends tab has gifts for friends and the Circle's week):
--   Today: the week (its name and when it really ends), the day's hunt (dots for the pieces, where
--     the rest are, what each pays and all six pay), today's House Rule (on now, or when next),
--     the week's spotlight brainrot, and this server's House Fund.
--   The week's card: the stamps (how each is earned, which are done today) and the prize, a piece
--     never sold: drawn, named, and its Gilt.
--   Friends here: each friend's collection beside yours (what they have that you don't, and the
--     other way round), or an invite to hunt together.
--   Regulars (Build 143): this week's days (four make a regular week), the ladder of regular weeks
--     (counted for good, never in a row) with each rung's Gilt and piece, and the rest days banked.
--
-- Every figure is the server's (what it shows is what it pays); every countdown is a real end.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Living = require(ReplicatedStorage.Shared.LivingHouse)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Icons = require(script.Parent.Icons)
local Info = require(script.Parent.Info)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Sound = require(script.Parent.Parent.Sound)

local TodayPanel = {}

local NAME = "Today"
local C = Brand.Colours
local rgb = Color3.fromRGB
local MUTED = rgb(186, 180, 170)

-- Set by Main: whether the chip should step aside, and the chip it stands beside.
TodayPanel.hidden = function(): boolean
	return false
end
TodayPanel.beside = function(): GuiObject?
	return nil
end
-- Set by Main: invite a friend to hunt together (Roblox's own invite prompt).
TodayPanel.invite = function() end

local function ask(request: { [string]: any }): { [string]: any }?
	local ok, r = pcall(function()
		return Remotes.func("LivingAsk"):InvokeServer(request)
	end)
	if ok and type(r) == "table" then
		return r
	end
	return nil
end

local function blank(parent: Instance, name: string, order: number, height: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.LayoutOrder = order
	if height then
		f.Size = UDim2.new(1, 0, 0, height)
	else
		f.Size = UDim2.new(1, 0, 0, 0)
		f.AutomaticSize = Enum.AutomaticSize.Y
	end
	f.Parent = parent
	return f
end

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

-- A section: a soft card with a caps label, its children stacked inside.
local function section(parent: Instance, name: string, label: string, order: number, accent: Color3): Frame
	local card = blank(parent, name, order)
	card.BackgroundTransparency = 0.25
	card.BackgroundColor3 = accent:Lerp(Color3.new(0, 0, 0), 0.86)
	corner(card, 12)
	local edge = Instance.new("UIStroke")
	edge.Color = accent
	edge.Transparency = 0.6
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = card
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.Parent = card
	local l = Theme.list(card, 6)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Left
	Theme.text(card, label, 11, "caps", {
		Name = "Label",
		LayoutOrder = 0,
		TextColor3 = Info.lift(accent, 0.35),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	return card
end

local function line(parent: Instance, text: string, order: number, size: number?, colour: Color3?, kind: string?): TextLabel
	local t = Theme.text(parent, text, size or 14, (kind or "body") :: any, {
		LayoutOrder = order,
		TextColor3 = colour or C.bone,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
	})
	return t
end

local function chips(parent: Instance, order: number, list: { { any } }, room: number)
	local row = blank(parent, "Chips", order)
	local l = Theme.list(row, 6, true)
	l.Wraps = true
	l.HorizontalAlignment = Enum.HorizontalAlignment.Left
	for i, c in list do
		Info.chip(row, c[1], c[2], c[3] or C.gold, i, nil, room)
	end
	return row
end

-- The hunt's dots: one a piece, lit when found.
local function dots(parent: Instance, order: number, found: { number }, total: number, colour: Color3): Frame
	local row = blank(parent, "Dots", order, 26)
	local l = Theme.list(row, 8, true)
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	local have: { [number]: boolean } = {}
	for _, i in found do
		have[i] = true
	end
	for i = 1, total do
		local d = Instance.new("Frame")
		d.Name = "Dot" .. i
		d.LayoutOrder = i
		d.Size = UDim2.fromOffset(22, 22)
		d.BackgroundColor3 = if have[i] then colour else colour:Lerp(Color3.new(0, 0, 0), 0.75)
		d.BackgroundTransparency = if have[i] then 0 else 0.2
		d:SetAttribute("Found", have[i] == true)
		corner(d, 11)
		local s = Instance.new("UIStroke")
		s.Color = colour
		s.Transparency = if have[i] then 0.1 else 0.5
		s.Parent = d
		if have[i] then
			Theme.text(d, "✓", 13, "bodyBold", {
				Size = UDim2.fromScale(1, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				TextColor3 = rgb(20, 16, 10),
			})
		end
		d.Parent = row
	end
	return row
end

local function when(seconds: number): string
	return Living.left(math.max(0, math.floor(seconds)))
end

---------------------------------------------------------------------------------------------------
-- The tabs
---------------------------------------------------------------------------------------------------
local function todayTab(body: Frame, s: { [string]: any }, room: number)
	local hunt = s.hunt or {}
	local found = if type(hunt.found) == "table" then hunt.found else {}
	local total = tonumber(hunt.total) or 6
	-- The hunt.
	local h = section(body, "Hunt", "The day's hunt", 1, C.brightGold)
	local headline = if hunt.done then string.format("All %d %s found today", total, tostring(hunt.many)) else string.format("Find %d %s around the house", total, tostring(hunt.many))
	line(h, headline, 1, 18, C.bone, "bodyBold").Name = "Headline"
	dots(h, 2, found, total, C.brightGold)
	if not hunt.done then
		line(h, if #found == 0 then "Where: " .. tostring(hunt.where) else "Still to find: " .. tostring(hunt.where), 3, 13, MUTED).Name = "Where"
		line(h, "Walk up to one to find it. A friend near you finds it too.", 4, 13, MUTED).Name = "How"
	end
	chips(h, 5, {
		{ "💰", string.format("Each +%s Gilt", Rules.short(tonumber(hunt.piece) or 0)) },
		{ "🏆", string.format("All %d +%s", total, Rules.short(tonumber(hunt.reward) or 0)) },
		{ "⏳", "New pieces in " .. when(tonumber(hunt.endsIn) or 0) },
	}, room)
	-- Today's House Rule.
	local rule = s.rule or {}
	local r = section(body, "Rule", "Today's House Rule", 2, rgb(160, 200, 255))
	line(r, string.format("%s  %s", tostring(rule.glyph or "✨"), tostring(rule.name or "")), 1, 17, C.bone, "bodyBold").Name = "Name"
	line(r, tostring(rule.line or ""), 2, 13, MUTED).Name = "Line"
	local status = if rule.on then "On now · ends in " .. when(tonumber(rule.endsIn) or 0) else "Every hour at half past · next in " .. when(tonumber(rule.startsIn) or 0)
	chips(r, 3, { { if rule.on then "✨" else "🕰️", status, rgb(160, 200, 255) } }, room).Name = "Status"
	-- The spotlight.
	local sp = s.spotlight or {}
	local spot = section(body, "Spotlight", "The week's spotlight", 3, rgb(240, 170, 255))
	line(spot, tostring(sp.name or ""), 1, 17, C.bone, "bodyBold").Name = "Name"
	local boost = math.floor(((tonumber(sp.boost) or 1) - 1) * 100 + 0.5)
	line(spot, string.format("Earns +%d%% in your squad all week. Finish the hunt to get one.", boost), 2, 13, MUTED).Name = "Line"
	if (tonumber(sp.held) or 0) > 0 then
		chips(spot, 3, { { "✓", string.format("You have %d", tonumber(sp.held) or 0), rgb(240, 170, 255) } }, room)
	end
	-- The House Fund.
	local fund = s.fund or {}
	local f = section(body, "Fund", "The House Fund · this hour", 4, rgb(140, 220, 170))
	local points, target = tonumber(fund.points) or 0, math.max(1, tonumber(fund.target) or 1)
	line(f, if fund.done then "Filled! Everyone who put in was paid." else string.format("%d / %d · fill it together", points, target), 1, 16, C.bone, "bodyBold").Name = "Figure"
	Info.meter(f, points / target, rgb(140, 220, 170), 2, 12)
	line(f, "Hunt pieces, Commissions and games put points in. When it fills, everyone who helped gets Gilt and a stamp.", 3, 13, MUTED).Name = "How"
	chips(f, 4, {
		{ "🤝", string.format("Yours: %d", tonumber(fund.mine) or 0), rgb(140, 220, 170) },
		{ "⏳", "New Fund in " .. when(tonumber(fund.endsIn) or 0), rgb(140, 220, 170) },
	}, room)
end

local function cardTab(body: Frame, s: { [string]: any }, room: number, wide: boolean)
	local card = s.card or {}
	local count, need = tonumber(card.count) or 0, tonumber(card.need) or 6
	local top = section(body, "Card", "The week's card", 1, C.brightGold)
	line(top, if card.won then "Card filled: the prize is yours" else string.format("%d of %d stamps", math.min(count, need), need), 1, 18, C.bone, "bodyBold").Name = "Headline"
	Info.pips(top, math.min(count, need), need, C.brightGold, 2, 12)
	line(top, "Stamps come from the things below, each once a day (the weekly one once a week).", 3, 13, MUTED)
	-- The prize.
	local prize = card.prize
	if type(prize) == "table" then
		local p = section(body, "Prize", "This week's prize · never sold", 2, rgb(240, 170, 255))
		local row = blank(p, "Row", 1, if wide then 96 else 84)
		local art = Instance.new("Frame")
		art.Name = "Art"
		art.BackgroundTransparency = 1
		art.Size = UDim2.fromOffset(if wide then 92 else 80, if wide then 92 else 80)
		art.Parent = row
		pcall(function()
			local a = require(script.Parent.ProductArt).draw(art, prize.kind, prize.style, if wide then 88 else 76)
			a.AnchorPoint = Vector2.new(0.5, 0.5)
			a.Position = UDim2.fromScale(0.5, 0.5)
		end)
		local words = Instance.new("Frame")
		words.Name = "Words"
		words.BackgroundTransparency = 1
		words.Position = UDim2.fromOffset(if wide then 104 else 90, 0)
		words.Size = UDim2.new(1, -(if wide then 104 else 90), 1, 0)
		words.Parent = row
		local wl = Theme.list(words, 2)
		wl.VerticalAlignment = Enum.VerticalAlignment.Center
		line(words, tostring(prize.name), 1, 17, C.bone, "bodyBold").Name = "Name"
		line(words, string.format("%s · %s", tostring(prize.kindName or ""), tostring(prize.rarity or "")), 2, 12, Info.lift(rgb(240, 170, 255), 0.3), "caps")
		line(words, if prize.owned then "Yours. Fill the card again for its Gilt twice over." else "Won only on this card, this week. It comes round again in a later week.", 3, 13, MUTED).Name = "Line"
		chips(p, 2, { { "💰", string.format("+%s Gilt with it", Rules.short(tonumber(card.gilt) or 0)), rgb(240, 170, 255) } }, room)
	end
	-- The stamps.
	local ways = section(body, "Ways", "How to stamp it", 3, C.gold)
	for i, st in (if type(card.stamps) == "table" then card.stamps else {}) :: { any } do
		local row = blank(ways, "Stamp_" .. tostring(st.kind), i)
		local l = Theme.list(row, 0)
		l.HorizontalAlignment = Enum.HorizontalAlignment.Left
		local mark = if st.today then "✓" else "○"
		local often = if st.daily then (if st.today then "done today" else "once a day") else (if st.today then "done this week" else "once a week")
		line(row, string.format("%s  %s · %s", mark, tostring(st.name), often), 1, 14, if st.today then C.brightGold else C.bone, "bodyBold")
		line(row, tostring(st.line), 2, 12, MUTED)
	end
end

-- (Build 144) Gifts for friends who play here: free, one a friend a day, waiting for them in any
-- server until they open it. The server checks everything; this only asks.
local function giftsSection(body: Frame, g: { [string]: any }?, room: number, redraw: () -> ())
	local rose = rgb(255, 160, 196)
	local gs = section(body, "Gifts", "Gifts for friends", 1, rose)
	if not g or g.ok ~= true or g.enabled == false then
		line(gs, "The post is resting just now.", 1, 15, C.bone, "bodyBold").Name = "Resting"
		return
	end
	local left = tonumber(g.left) or 0
	local most = tonumber(g.sendDaily) or 5
	line(gs, string.format("%d of %d gifts left today", left, most), 1, 17, C.bone, "bodyBold").Name = "Left"
	line(gs, "Free, from the house. A gift waits for your friend in any server until they open it.", 2, 13, MUTED).Name = "How"
	chips(gs, 3, {
		{ "🎁", string.format("Each +%s Gilt for them", Rules.short(tonumber(g.gift) or 0)) },
		{ "✉", string.format("Opened today: %d/%d", tonumber(g.opened) or 0, tonumber(g.receiveDaily) or 10) },
	}, room)
	local friends = if type(g.friends) == "table" then g.friends else {}
	if #friends == 0 and g.looking then
		line(gs, "Looking for your friends who play here…", 4, 13, MUTED).Name = "Looking"
		return
	elseif #friends == 0 then
		line(gs, "None of your friends play here yet. Invite one: a gift can wait for them from their first visit.", 4, 13, MUTED).Name = "None"
		local k = Theme.key(gs, "Invite a friend", false, function()
			pcall(TodayPanel.invite)
		end, math.min(220, room))
		k.Name = "InviteGift"
		k.LayoutOrder = 5
		return
	end
	local shown = math.min(#friends, 8)
	for i = 1, shown do
		local fr = friends[i]
		local row = blank(gs, "Gift" .. i, 3 + i, 44)
		row:SetAttribute("UserId", fr.userId)
		row:SetAttribute("Sent", fr.sent == true)
		local where = if fr.here then " · here" elseif fr.online then " · online" else ""
		Theme.text(row, tostring(fr.name) .. where, 14, "bodyBold", {
			Name = "Name",
			Size = UDim2.new(1, -124, 1, 0),
			TextColor3 = if fr.sent then MUTED else C.bone,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextWrapped = false,
		})
		local can = not fr.sent and left > 0
		local key = Theme.key(row, if fr.sent then "Sent ✓" else "Send", can, function()
			if not can then
				Toast.show("Gifts for friends", if fr.sent then "You've sent them a gift today. Another tomorrow." else "That's all your gifts for today. More tomorrow.", 3)
				return
			end
			local r = ask({ op = "gift", userId = fr.userId })
			if r and r.ok == true then
				pcall(Sound.play, "chime", 0.5)
				Toast.show("Gift sent 🎁", string.format("It waits for %s in any server. %d left today.", tostring(fr.name), tonumber(r.left) or 0), 4)
			else
				Toast.show("Gifts for friends", tostring(r and r.why or "The post is busy. Try again in a moment."), 4)
			end
			redraw()
		end, 112)
		key.Name = "Send"
		key.AnchorPoint = Vector2.new(1, 0.5)
		key.Position = UDim2.new(1, 0, 0.5, 0)
	end
	if #friends > shown then
		line(gs, string.format("And %d more friends who play here.", #friends - shown), 4 + shown, 12, MUTED).Name = "More"
	end
end

-- (Build 144) The Circle's week together: a goal filled from any server; everyone who put in their
-- share is paid when it fills.
local function circleSection(body: Frame, cg: { [string]: any }?, order: number, room: number)
	local violet = rgb(190, 165, 255)
	local cs = section(body, "Circle", "Your Circle's week", order, violet)
	if type(cg) ~= "table" then
		line(cs, "Not in a Circle yet", 1, 16, C.bone, "bodyBold").Name = "NoCircle"
		line(cs, "Found or join one at the Livre d'Or. Each week a Circle fills a goal together, from any server, and everyone who put in their share is paid.", 2, 13, MUTED).Name = "How"
		return
	end
	local pts = tonumber(cg.points) or 0
	local target = math.max(1, tonumber(cg.target) or 1)
	line(cs, string.format("%s %s", tostring(cg.emblem or ""), tostring(cg.name)), 1, 15, Info.lift(violet, 0.3), "bodyBold").Name = "CircleName"
	line(cs, if cg.met then "The week is filled ✓" else string.format("%d of %d points", math.min(pts, target), target), 2, 17, C.bone, "bodyBold").Name = "Headline"
	Info.meter(cs, math.clamp(pts / target, 0, 1), violet, 3, 10)
	local mine = tonumber(cg.mine) or 0
	local share = tonumber(cg.share) or 10
	line(cs, if mine >= share then string.format("Your share: %d points ✓", mine) else string.format("Your share: %d of %d points", mine, share), 4, 14, C.bone, "bodyBold").Name = "Share"
	local gilt = Rules.short(tonumber(cg.gilt) or 0)
	line(cs, if cg.paid then string.format("Paid this week: +%s Gilt for your share.", gilt) else string.format("When it fills, everyone who put in their share is paid: +%s Gilt for you. Hunt pieces, card stamps, a House Fund, a day's visit, the Nightly, the Library and the Ballroom all count.", gilt), 5, 13, MUTED).Name = "How"
	chips(cs, 6, { { "⏳", "This week ends in " .. when(tonumber(cg.endsIn) or 0) } }, room)
end

local function friendsTab(body: Frame, c: { [string]: any }?, room: number, g: { [string]: any }?, redraw: () -> ())
	giftsSection(body, g, room, redraw)
	circleSection(body, if g and type(g.circle) == "table" then g.circle else nil, 2, room)
	local mine = if c and type(c.mine) == "table" then c.mine else { kinds = 0, stars = 0, total = 0 }
	local me = section(body, "Mine", "Your collection", 3, C.gold)
	line(me, string.format("%d of %d brainrots · ★ %d", tonumber(mine.kinds) or 0, tonumber(mine.total) or 0, tonumber(mine.stars) or 0), 1, 16, C.bone, "bodyBold")
	local friends = if c and type(c.friends) == "table" then c.friends else {}
	if #friends == 0 then
		local none = section(body, "None", "Friends here", 4, rgb(160, 200, 255))
		line(none, "No friends in this server right now.", 1, 15, C.bone, "bodyBold")
		line(none, "Hunting together is quicker: a piece one of you finds counts for every friend near. Three finds together stamp the week's card.", 2, 13, MUTED)
		local k = Theme.key(none, "Invite a friend to hunt", true, function()
			pcall(TodayPanel.invite)
		end, math.min(260, room))
		k.Name = "Invite"
		k.LayoutOrder = 3
		return
	end
	for i, fr in friends do
		local f = section(body, "Friend" .. i, tostring(fr.name), 3 + i, rgb(160, 200, 255))
		f:SetAttribute("UserId", fr.userId)
		line(f, string.format("%d brainrots · ★ %d · hunt today %d/%d", tonumber(fr.kinds) or 0, tonumber(fr.stars) or 0, tonumber(fr.hunt) or 0, Living.huntCount()), 1, 14, C.bone, "bodyBold")
		local function names(list: any, n: number): string
			local out = {}
			for _, e in (if type(list) == "table" then list else {}) :: { any } do
				table.insert(out, tostring(e.name))
			end
			local more = n - #out
			return table.concat(out, ", ") .. (if more > 0 then string.format(" and %d more", more) else "")
		end
		if (tonumber(fr.theyHaveCount) or 0) > 0 then
			line(f, string.format("They have %d you don't: %s", tonumber(fr.theyHaveCount) or 0, names(fr.theyHave, tonumber(fr.theyHaveCount) or 0)), 2, 13, MUTED).Name = "TheyHave"
		end
		if (tonumber(fr.youHaveCount) or 0) > 0 then
			line(f, string.format("You have %d they don't: %s", tonumber(fr.youHaveCount) or 0, names(fr.youHave, tonumber(fr.youHaveCount) or 0)), 3, 13, MUTED).Name = "YouHave"
		end
		if (tonumber(fr.theyHaveCount) or 0) == 0 and (tonumber(fr.youHaveCount) or 0) == 0 then
			line(f, "The very same brainrots as you.", 2, 13, MUTED)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The panel
---------------------------------------------------------------------------------------------------
local lookedDay = -1
-- (Build 143) The week's days, Monday to Sunday: lit when played, today ringed.
local DAY_LETTERS = { "M", "T", "W", "T", "F", "S", "S" }
local function weekDots(parent: Instance, order: number, played: { any }, todayIndex: number, colour: Color3): Frame
	local row = blank(parent, "Days", order, 30)
	local l = Theme.list(row, 8, true)
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	for i = 1, 7 do
		local on = played[i] == true
		local d = Instance.new("Frame")
		d.Name = "Day" .. i
		d.LayoutOrder = i
		d.Size = UDim2.fromOffset(28, 28)
		d.BackgroundColor3 = if on then colour else colour:Lerp(Color3.new(0, 0, 0), 0.75)
		d.BackgroundTransparency = if on then 0 else 0.2
		d:SetAttribute("Played", on)
		corner(d, 14)
		local st = Instance.new("UIStroke")
		st.Color = if i == todayIndex then C.bone else colour
		st.Thickness = if i == todayIndex then 2 else 1
		st.Transparency = if on or i == todayIndex then 0.1 else 0.5
		st.Parent = d
		Theme.text(d, DAY_LETTERS[i], 12, "bodyBold", {
			Size = UDim2.fromScale(1, 1),
			AutomaticSize = Enum.AutomaticSize.None,
			TextColor3 = if on then rgb(20, 16, 10) else MUTED,
		})
		d.Parent = row
	end
	return row
end

local function regularsTab(body: Frame, s: { [string]: any }, room: number)
	local g = if type(s.regulars) == "table" then s.regulars else {}
	local need = tonumber(g.need) or 4
	local n = tonumber(g.thisWeek) or 0
	local weeks = tonumber(g.weeks) or 0
	-- This week.
	local top = section(body, "ThisWeek", "This week", 1, C.brightGold)
	line(top, if g.regularNow then "A regular week ✓" else string.format("%d of %d days", math.min(n, need), need), 1, 18, C.bone, "bodyBold").Name = "Headline"
	weekDots(top, 2, if type(g.played) == "table" then g.played else {}, tonumber(g.todayIndex) or 0, C.brightGold)
	local left = math.max(0, need - n)
	line(top, if g.regularNow then "This week counts on your ladder. Every day you come still keeps your streak." else string.format("Come %d more day%s this week to make it a regular week. A short visit counts.", left, if left == 1 then "" else "s"), 3, 13, MUTED).Name = "How"
	chips(top, 4, { { "⏳", "This week ends in " .. when(tonumber(g.endsIn) or 0) } }, room)
	-- The ladder.
	local amber = rgb(255, 196, 110)
	local lad = section(body, "Ladder", "The House Regulars", 2, amber)
	line(lad, if weeks > 0 then string.format("%s · %d regular week%s", tostring(g.title), weeks, if weeks == 1 then "" else "s") else "Your first regular week makes you a Regular", 1, 17, C.bone, "bodyBold").Name = "Title"
	line(lad, "Regular weeks count for good. They needn't be in a row, and a week away never takes one back.", 2, 13, MUTED).Name = "Rule"
	local nx = g.next
	if type(nx) == "table" then
		local prev = 0
		for _, r in (if type(g.rungs) == "table" then g.rungs else {}) :: { any } do
			if r.reached then
				prev = tonumber(r.weeks) or prev
			end
		end
		local span = math.max(1, (tonumber(nx.weeks) or 1) - prev)
		Info.meter(lad, math.clamp((weeks - prev) / span, 0, 1), amber, 3, 10)
		line(lad, string.format("%d more regular week%s to %s", tonumber(nx.toGo) or 0, if (tonumber(nx.toGo) or 0) == 1 then "" else "s", tostring(nx.name)), 4, 13, Info.lift(amber, 0.3), "bodyBold").Name = "Next"
	end
	for i, r in (if type(g.rungs) == "table" then g.rungs else {}) :: { any } do
		local reward = string.format("+%s Gilt", Rules.short(tonumber(r.gilt) or 0))
		if type(r.piece) == "table" then
			local kind = string.gsub(tostring(r.piece.kindName or ""), "s$", "")
			reward ..= string.format(" · %s (%s %s)", tostring(r.piece.name), string.lower(tostring(r.piece.rarity or "")), string.lower(kind))
		end
		local w = tonumber(r.weeks) or 0
		local t = line(lad, string.format("%s  %d week%s · %s · %s", if r.reached then "✓" else "○", w, if w == 1 then "" else "s", tostring(r.name), reward), 4 + i, 13, if r.reached then C.bone else MUTED)
		t.Name = "Rung" .. i
		t:SetAttribute("Reached", r.reached == true)
	end
	-- Rest days.
	local blue = rgb(160, 200, 255)
	local rest = tonumber(g.rest) or 0
	local most = math.max(1, tonumber(g.restMost) or 2)
	local rs = section(body, "Rest", "Rest days", 3, blue)
	line(rs, string.format("%d of %d banked", rest, most), 1, 17, C.bone, "bodyBold").Name = "Banked"
	Info.pips(rs, rest, most, blue, 2, 10)
	line(rs, "Each regular week banks one. Miss a day and one is spent, so your daily streak holds.", 3, 13, MUTED).Name = "How"
end

local tab = "today"
local function draw(s: { [string]: any }, which: string?)
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	tab = which or tab
	local w = Root.panelWidth(640)
	local h = math.min(620, Root.size().Y - 40)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h))
	local list = Theme.list(content, 8)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	local week = s.week or {}
	Theme.text(content, string.format("%s  %s", tostring(week.glyph or "✨"), tostring(week.name or "Today in the house")), 22, "display", { LayoutOrder = 1 }).Name = "Headline"
	local sub = Theme.text(content, string.format("%s · ends in %s", tostring(week.line or ""), when(tonumber(week.endsIn) or 0)), 12, "body", {
		LayoutOrder = 2,
		TextColor3 = MUTED,
	})
	sub.Name = "Week"
	Theme.tabs(content, { { "today", "Today" }, { "card", "Week's card" }, { "friends", "Friends" }, { "regulars", "Regulars" } }, tab, function(id: string)
		if id == tab then
			return
		end
		draw(s, id)
	end, 3)
	local inner = w - 48
	local body = Instance.new("ScrollingFrame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.LayoutOrder = 4
	body.Size = UDim2.new(1, 0, 1, -(28 + 20 + 46 + 56 + 32))
	body.CanvasSize = UDim2.new()
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.ScrollBarThickness = 3
	body.ScrollBarImageColor3 = C.gold
	body.Parent = content
	local bl = Theme.list(body, 10)
	bl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local bp = Instance.new("UIPadding")
	bp.PaddingRight = UDim.new(0, 6)
	bp.PaddingBottom = UDim.new(0, 6)
	bp.Parent = body
	local room = inner - 30
	if tab == "card" then
		cardTab(body :: any, s, room, not Root.phone())
	elseif tab == "friends" then
		friendsTab(body :: any, ask({ op = "compare" }), room, ask({ op = "gifts" }), function()
			if Root.isOpen(NAME) then
				draw(s, "friends")
			end
		end)
	elseif tab == "regulars" then
		regularsTab(body :: any, s, room)
	else
		todayTab(body :: any, s, room)
	end
	local keys = blank(content, "Keys", 5)
	local kl = Theme.list(keys, 10, true)
	kl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(keys, "Close", false, function()
		Root.close(NAME)
	end, 140).LayoutOrder = 1
	Root.open(NAME, group)
	lookedDay = Living.day(Workspace:GetServerTimeNow())
end

function TodayPanel.open(which: string?)
	if Root.isOpen(NAME) and which == nil then
		Root.close(NAME)
		return
	end
	local s = ask({ op = "state" })
	if not s or s.ok ~= true then
		Toast.show("Today in the house", "One moment: try again.", 3)
		return
	end
	draw(s, which)
end

---------------------------------------------------------------------------------------------------
-- The chip
---------------------------------------------------------------------------------------------------
-- The chip's words now: (text, whether it should catch the eye).
function TodayPanel.chipText(): (string, boolean)
	local player = Players.LocalPlayer
	local total = Living.huntCount()
	local found = 0
	local text = player:GetAttribute("LivingFound")
	if type(text) == "string" then
		for _ in string.gmatch(text, "%d+") do
			found += 1
		end
	end
	local fresh = lookedDay ~= Living.day(Workspace:GetServerTimeNow())
	if player:GetAttribute("LivingHuntDone") ~= true and found < total then
		return string.format("HUNT %d/%d", found, total), fresh
	end
	local stamps = tonumber(player:GetAttribute("LivingStamps")) or 0
	if player:GetAttribute("LivingPrize") ~= true then
		return string.format("CARD %d/%d", math.min(stamps, Living.need()), Living.need()), fresh
	end
	return "TODAY ✓", false
end

local chip: TextButton? = nil
function TodayPanel.chip(): TextButton?
	return chip
end

function TodayPanel.start()
	if chip or not Living.enabled() then
		return
	end
	local phone = Root.phone()
	local b = Instance.new("TextButton")
	b.Name = "TodayChip"
	b.AutoButtonColor = false
	b.Text = ""
	b.AnchorPoint = Vector2.new(0, 1)
	b.Size = UDim2.fromOffset(if phone then 132 else 140, if phone then 44 else 46)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BorderSizePixel = 0
	b.Visible = false
	corner(b, 23)
	local fill = Instance.new("UIGradient")
	fill.Rotation = 90
	fill.Color = ColorSequence.new(rgb(30, 40, 34), rgb(12, 15, 13))
	fill.Parent = b
	local edge = Instance.new("UIStroke")
	edge.Color = rgb(140, 220, 170)
	edge.Thickness = 1.5
	edge.Transparency = 0.2
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = b
	local holder = Instance.new("Frame")
	holder.Name = "IconBox"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.Position = UDim2.new(0, 10, 0.5, 0)
	holder.Size = UDim2.fromOffset(22, 22)
	holder.Parent = b
	Icons.draw(holder, "eye", rgb(170, 236, 196), 20)
	local words = Theme.text(b, "TODAY", if phone then 12 else 13, "caps", {
		Position = UDim2.fromOffset(36, 0),
		Size = UDim2.new(1, -44, 1, 0),
		AutomaticSize = Enum.AutomaticSize.None,
		TextColor3 = rgb(214, 244, 224),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	words.Name = "Words"
	words.TextWrapped = false
	Theme.fit(words, if phone then 12 else 13, 9)
	b.Parent = Root.hud
	chip = b
	b.Activated:Connect(function()
		pcall(Sound.play, "click", 0.6)
		TodayPanel.open()
	end)
	local pulse: Tween? = nil
	local wasFresh = false
	local function refresh()
		local text, fresh = TodayPanel.chipText()
		words.Text = text
		b:SetAttribute("Fresh", fresh)
		local by = TodayPanel.beside()
		if by and by.Parent and by.Visible then
			local p = by.Position
			b.Position = UDim2.new(p.X.Scale, p.X.Offset + by.Size.X.Offset + 8, p.Y.Scale, p.Y.Offset)
		else
			b.Position = UDim2.new(0, 12, 1, -(34 + Root.bottomClear()))
		end
		b.Visible = not TodayPanel.hidden()
		if fresh ~= wasFresh then
			wasFresh = fresh
			if pulse then
				pulse:Cancel()
				pulse = nil
				edge.Transparency = 0.2
			end
			edge.Color = if fresh then C.brightGold else rgb(140, 220, 170)
			edge.Thickness = if fresh then 2.5 else 1.5
			if fresh then
				local p = TweenService:Create(edge, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.75 })
				p:Play()
				pulse = p
			end
		end
	end
	refresh()
	for _, a in { "LivingFound", "LivingStamps", "LivingPrize", "LivingHuntDone" } do
		Players.LocalPlayer:GetAttributeChangedSignal(a):Connect(function()
			pcall(refresh)
		end)
	end
	task.spawn(function()
		while b.Parent do
			pcall(refresh)
			task.wait(1)
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- What the server says (a find, a stamp, the prize, the Fund)
---------------------------------------------------------------------------------------------------
-- Set by Main: Gilt flying into the bar, and the prize's reveal (Acquired).
TodayPanel.gilt = function(_amount: number) end
TodayPanel.prize = function(_piece: { [string]: any }) end
TodayPanel.burst = function(_i: number) end

function TodayPanel.heard(m: { [string]: any })
	local op = m.op
	if op == "found" then
		pcall(TodayPanel.burst, tonumber(m.i) or 0)
		pcall(Sound.play, "coinDrop", 0.7)
		pcall(TodayPanel.gilt, tonumber(m.gilt) or 0)
		local head = if m.by then string.format("%s found one for you", tostring(m.by)) else string.format("Found a %s", tostring(m.one))
		local rest = if (tonumber(m.found) or 0) < (tonumber(m.total) or 6) then string.format("%d of %d · %s", tonumber(m.found) or 0, tonumber(m.total) or 6, tostring(m.where)) else "That's all of them!"
		Toast.show(head, string.format("+%s Gilt · %s", Rules.format(tonumber(m.gilt) or 0), rest), 4)
	elseif op == "huntDone" then
		pcall(Sound.shimmer)
		pcall(TodayPanel.gilt, tonumber(m.gilt) or 0)
		Toast.show("The day's hunt: done!", string.format("+%s Gilt%s · a stamp on the week's card", Rules.format(tonumber(m.gilt) or 0), if m.spotlight then " and a " .. tostring(m.spotlight) else ""), 6)
	elseif op == "shared" then
		Toast.show("Found together", string.format("Your find counted for %d friend%s near you.", tonumber(m.n) or 1, if (tonumber(m.n) or 1) == 1 then "" else "s"), 3)
	elseif op == "stamp" then
		pcall(Sound.play, "chime", 0.5)
		Toast.show("A stamp on the week's card", string.format("%s · %d of %d", tostring(m.name), math.min(tonumber(m.count) or 0, tonumber(m.need) or 6), tonumber(m.need) or 6), 4)
	elseif op == "prize" then
		pcall(TodayPanel.gilt, tonumber(m.gilt) or 0)
		if type(m.piece) == "table" then
			pcall(TodayPanel.prize, m.piece)
		else
			Toast.show(tostring(m.week) .. "'s card: filled!", string.format("You have its prize already: +%s Gilt instead.", Rules.format(tonumber(m.gilt) or 0)), 5)
		end
	elseif op == "fund" then
		pcall(TodayPanel.gilt, tonumber(m.gilt) or 0)
		Toast.show("The House Fund is full!", string.format("Everyone who helped is paid: +%s Gilt for you.", Rules.format(tonumber(m.gilt) or 0)), 5)
	elseif op == "regularWeek" then
		-- (Build 143) A regular week: counted on the ladder for good, and a rest day banked.
		pcall(Sound.play, "chime", 0.6)
		local weeks = tonumber(m.weeks) or 1
		Toast.show("A regular week ✓", string.format("%d regular week%s on your ladder%s", weeks, if weeks == 1 then "" else "s", if m.banked then string.format(" · a rest day banked (%d)", tonumber(m.rest) or 1) else ""), 5)
	elseif op == "giftIn" then
		-- (Build 144) A friend's gift, opened in whatever server this guest is in.
		pcall(Sound.play, "coinDrop", 0.7)
		pcall(TodayPanel.gilt, tonumber(m.gilt) or 0)
		local more = tonumber(m.waiting) or 0
		Toast.show(string.format("A gift from %s 🎁", tostring(m.name)), string.format("+%s Gilt%s%s", Rules.format(tonumber(m.gilt) or 0), if m.canReturn then " · send one back: TODAY → Friends" else "", if more > 0 then string.format(" · %d more wait for tomorrow", more) else ""), 5)
	elseif op == "giftOpened" then
		Toast.show("Your gift was opened", string.format("%s opened your gift.", tostring(m.name)), 4)
	elseif op == "circleGoal" then
		pcall(Sound.shimmer)
		pcall(TodayPanel.gilt, tonumber(m.gilt) or 0)
		Toast.show(string.format("%s: the week is filled!", tostring(m.name)), string.format("Everyone who put in their share is paid: +%s Gilt for you.", Rules.format(tonumber(m.gilt) or 0)), 6)
	elseif op == "rung" then
		pcall(Sound.shimmer)
		pcall(TodayPanel.gilt, tonumber(m.gilt) or 0)
		if type(m.piece) == "table" then
			pcall(TodayPanel.prize, m.piece)
		end
		Toast.show(string.format("The House Regulars: %s", tostring(m.name)), string.format("%s  +%s Gilt", tostring(m.line), Rules.format(tonumber(m.gilt) or 0)), 6)
	end
	if Root.isOpen(NAME) and (op == "found" or op == "huntDone" or op == "stamp" or op == "prize" or op == "fund" or op == "regularWeek" or op == "rung" or op == "giftIn" or op == "circleGoal" or (op == "giftsReady" and tab == "friends")) then
		task.spawn(function()
			local s = ask({ op = "state" })
			if s and s.ok == true and Root.isOpen(NAME) then
				draw(s)
			end
		end)
	end
end

return TodayPanel
