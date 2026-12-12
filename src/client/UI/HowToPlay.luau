--!strict
-- How to play (the key at the top right): the whole game in plain words. What you do (sit, sort,
-- spend), every room in a line with a Go key that takes you straight there, and the extras (the
-- Grand Prix, curios and brainrots, Gems, levels, events). For a first evening and for every one
-- after: nothing in it assumes you've been before.
--
-- And the sorting, step by step (HowToPlay.sorting): five short steps with the real pieces
-- turning slowly in gold light. Back / Next; the last step seats you at a table. Closing either
-- returns you exactly where you were.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Caps = require(ReplicatedStorage.Shared.Caps)
local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Directory = require(ReplicatedStorage.Shared.Directory)
local Voice = require(ReplicatedStorage.Shared.Voice)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Info = require(script.Parent.Info)
local PieceIcon = require(script.Parent.PieceIcon)
local State = require(script.Parent.Parent.State)

local HowToPlay = {}

local NAME = "HowToPlay"
local GUIDE = "HowToPlayGuide"
local C = Brand.Colours

local STEPS = {
	{ title = Voice.HowToPlay[1], line = "Drag a piece, or tap it.", piece = "dressWatch" },
	{ title = Voice.HowToPlay[2], line = "Every piece has a case. Drop it in.", piece = "diamondRing" },
	{ title = Voice.HowToPlay[3], line = "A thread of gold runs to the right case.", piece = "goldBar" },
	{ title = Voice.HowToPlay[4], line = "A streak raises the multiplier. Three into one case pays more.", piece = "rubyGem" },
	{ title = Voice.HowToPlay[5], line = "The Salon keeps no clock. Take your time.", piece = "objetEgg" },
}

-- The Club Floor's own three steps, the first time a guest climbs the stair (§15).
local CLUB_STEPS = {
	{ title = "Same pieces, both of you", line = "In the Library two guests sort the identical deal. First to clear the felt takes the hand.", piece = "pocketWatch" },
	{ title = "Three in a row sends a parcel", line = "Three into one case sends a sealed parcel of lookalikes across. Your own parcels cancel theirs.", piece = "goldCoins" },
	{ title = "Keep your lamp lit", line = "In the Ballroom's Lights Out: grab a seat when the music stops, stay in the light, win the shove. The last lamp lit wins.", piece = "blackDiamond" },
}

-- Set by Main: what the last step's key does (seat the guest, or return them to the table).
HowToPlay.onFinish = function() end
-- Set by Main: going straight to a place (the server moves the guest), and the Concierge's tour.
HowToPlay.go = function(_place: string) end
HowToPlay.tour = function() end
-- Set by Main: tonight's table (one try a day), straight to a free table for it; the Shop.
HowToPlay.tonight = function() end
HowToPlay.shop = function() end
-- Set by Main: the Maison Directory (every game in the house, on a card).
HowToPlay.directory = function() end

-- The piece, drawn as it is on the sorting screen, in a pool of gold light, floating gently.
local function viewport(parent: Instance, pieceId: string): (Frame, () -> ())
	local holder = Instance.new("Frame")
	holder.Name = "Piece"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, 0, 0, 170)
	holder.LayoutOrder = 2
	holder:SetAttribute("Piece", pieceId)
	holder.Parent = parent
	for k, size in { 1.0, 0.78, 0.58 } do
		local glow = Instance.new("Frame")
		glow.Name = "Glow"
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.Size = UDim2.fromOffset(170 * size, 170 * size)
		glow.BorderSizePixel = 0
		glow.BackgroundColor3 = Color3.fromRGB(226, 176, 86)
		glow.BackgroundTransparency = 0.95 - k * 0.012
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = glow
		glow.Parent = holder
	end
	local art = Instance.new("Frame")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromOffset(130, 130)
	art.Parent = holder
	PieceIcon.piece(art, pieceId, 130)
	local t = 0
	local conn = RunService.RenderStepped:Connect(function(dt: number)
		t += dt
		art.Position = UDim2.new(0.5, 0, 0.5, math.sin(t * 1.4) * 4)
		art.Rotation = math.sin(t * 0.9) * 3
	end)
	return holder, function()
		conn:Disconnect()
	end
end

-- The sorting, step by step (or, with `club`, the Club Floor's three steps).
function HowToPlay.sorting(club: boolean?)
	if Root.isOpen(NAME) then
		return
	end
	local STEPS = if club then CLUB_STEPS else STEPS
	local w = Root.panelWidth(480)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, 470))
	Theme.fitHeight(group, content)
	Theme.list(content, 10).VerticalAlignment = Enum.VerticalAlignment.Top

	local stepLabel = Theme.text(content, "", 11, "caps", { LayoutOrder = 1 })
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, 0, 0, 170)
	holder.LayoutOrder = 2
	holder.Parent = content
	local title = Theme.text(content, "", 26, "display", { LayoutOrder = 3 })
	Theme.hairline(content, UDim.new(0, 70), 4)
	local line = Theme.text(content, "", 16, "body", { LayoutOrder = 5, TextColor3 = Brand.Colours.smoke })

	local keys = Instance.new("Frame")
	keys.BackgroundTransparency = 1
	keys.Size = UDim2.new(1, 0, 0, 44)
	keys.LayoutOrder = 6
	keys.Parent = content
	Theme.list(keys, 10, true)

	local index = 1
	local stopSpin: (() -> ())? = nil
	local back: TextButton
	local nextKey: TextButton

	local function render()
		local step = STEPS[index]
		stepLabel.Text = Caps(Voice.roman(index) .. "  of  " .. Voice.roman(#STEPS))
		title.Text = step.title
		line.Text = step.line
		if stopSpin then
			stopSpin()
		end
		for _, c in holder:GetChildren() do
			c:Destroy()
		end
		local vp, stop = viewport(holder, step.piece)
		vp.Size = UDim2.fromScale(1, 1)
		stopSpin = stop
		back.Visible = index > 1
		local last = index == #STEPS
		local text = if last then (if club then "Understood" elseif State.seated then "Back to the table" else "Take me to a table") else "Next"
		nextKey.Text = Caps(text)
	end

	back = Theme.key(keys, "Back", false, function()
		index = math.max(1, index - 1)
		render()
	end, 150)
	nextKey = Theme.key(keys, "Next", true, function()
		if index < #STEPS then
			index += 1
			render()
		else
			Root.close(NAME)
			if not club then
				HowToPlay.onFinish()
			end
		end
	end, 220)
	local close = Theme.key(content, "Close", false, function()
		Root.close(NAME)
	end, 150)
	close.LayoutOrder = 7
	render()
	Root.open(NAME, group, function()
		if stopSpin then
			stopSpin()
		end
	end)
end


---------------------------------------------------------------------------------------------------
-- The guide
---------------------------------------------------------------------------------------------------
local function heading(parent: Instance, text: string, order: number)
	local h = Theme.text(parent, text, 12, "caps", {
		Name = "Section",
		LayoutOrder = order,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.gold,
	})
	h.Size = UDim2.new(1, 0, 0, 26)
	h.AutomaticSize = Enum.AutomaticSize.None
	h.TextYAlignment = Enum.TextYAlignment.Bottom
end

-- (Build 137) One card of the guide, a picture first: (a number in a gold ring,) an icon in a disc
-- of its colour, a name, one short line, chips (what you get, how it goes), and a key at the right.
-- Every card is the same height for its kind, so a page reads as a set, not a wall of words.
type CardSpec = {
	n: number?,
	icon: string?,
	accent: Color3?,
	title: string,
	line: string?,
	beats: { { string } }?, -- { icon, words }: how it goes, three chips of one width
	prize: string?, -- what you get, a gold chip
	keyText: string?,
	onPress: (() -> ())?,
	height: number?,
	width: number, -- the card's width, for laying its chips out
	compact: boolean?, -- (two to a row) a small key under its picture
}

local function card(parent: Instance, order: number, spec: CardSpec): Frame
	local accent = spec.accent or C.gold
	local beats: { { string } } = spec.beats or {}
	local rowsOfChips = (if #beats > 0 then 1 else 0) + (if spec.prize then 1 else 0)
	local h = spec.height or (52 + rowsOfChips * 28 + (if spec.line and spec.line ~= "" then 18 else 0))
	local r = Instance.new("Frame")
	r.Name = "Row"
	r.LayoutOrder = order
	r.Size = UDim2.new(1, 0, 0, h)
	r.BackgroundColor3 = accent:Lerp(Color3.new(0, 0, 0), 0.88)
	r.BackgroundTransparency = 0.12
	r.BorderSizePixel = 0
	local rc = Instance.new("UICorner")
	rc.CornerRadius = UDim.new(0, 14)
	rc.Parent = r
	local rs = Instance.new("UIStroke")
	rs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rs.Color = accent
	rs.Transparency = 0.55
	rs.Parent = r
	local shade = Instance.new("UIGradient")
	shade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.35) })
	shade.Parent = r
	r.Parent = parent
	local left = 12
	-- (Build 137) The step's number: a gold badge on the corner of its picture (the words keep
	-- the room), or a ring of its own where there's no picture.
	local function numberRing(size: number): TextLabel
		local ring = Instance.new("TextLabel")
		ring.Name = "Number"
		ring.Size = UDim2.fromOffset(size, size)
		ring.BackgroundColor3 = C.gold
		ring.FontFace = Brand.Fonts.figures
		ring.TextSize = if size < 24 then 12 else 14
		ring.TextColor3 = C.nearBlack
		ring.Text = tostring(spec.n)
		ring.ZIndex = 3
		local nc = Instance.new("UICorner")
		nc.CornerRadius = UDim.new(1, 0)
		nc.Parent = ring
		local ns = Instance.new("UIStroke")
		ns.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ns.Color = C.nearBlack
		ns.Thickness = 2
		ns.Parent = ring
		ring.Parent = r
		return ring
	end
	if spec.icon then
		local size = if spec.compact then 44 else math.min(52, h - 20)
		local disc = Info.disc(r, spec.icon, size, accent, "Icon")
		if spec.compact then
			-- (A compact card's picture heads a column of its own, its key under it.)
			disc.Position = UDim2.fromOffset(left + 6, 12)
		else
			disc.AnchorPoint = Vector2.new(0, 0.5)
			disc.Position = UDim2.new(0, left, 0.5, 0)
		end
		if spec.n then
			local ring = numberRing(22)
			if spec.compact then
				ring.Position = UDim2.fromOffset(left, 6)
			else
				ring.AnchorPoint = Vector2.new(0, 0.5)
				ring.Position = UDim2.new(0, left - 6, 0.5, -math.floor(size / 2) + 5)
			end
		end
		left += (if spec.compact then 56 else size) + 12
	elseif spec.n then
		local ring = numberRing(26)
		ring.AnchorPoint = Vector2.new(0, 0.5)
		ring.Position = UDim2.new(0, left, 0.5, 0)
		left += 34
	end
	-- (A key as wide as its words need, on one line; a small one under a compact card's picture.)
	-- (Measured at a phone's lettering, the largest a key's words are ever set.)
	local keyW = if spec.keyText then (if spec.compact then 56 else math.clamp(math.ceil(Theme.measure(Caps(spec.keyText), 19, Brand.Fonts.bodyBold).X) + 30, 84, 190)) else 0
	local rightRoom = if spec.keyText and not spec.compact then keyW + 22 else 12
	local wordsW = spec.width - left - rightRoom
	local words = Instance.new("Frame")
	words.Name = "Words"
	words.BackgroundTransparency = 1
	words.Position = UDim2.fromOffset(left, 0)
	words.Size = UDim2.new(1, -(left + rightRoom), 1, 0)
	words.Parent = r
	local list = Theme.list(words, 4)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	list.VerticalAlignment = if spec.compact then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center
	if spec.compact then
		local top = Instance.new("UIPadding")
		top.PaddingTop = UDim.new(0, 12)
		top.Parent = words
	end
	local title = Theme.text(words, spec.title, 16, "bodyBold", {
		Name = "Title",
		LayoutOrder = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Info.lift(accent, 0.55),
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, 0, 0, 20),
	})
	Theme.fit(title, 16, 12)
	if spec.line and spec.line ~= "" then
		Theme.text(words, spec.line, 13, "body", {
			Name = "Line",
			LayoutOrder = 2,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = C.smoke,
			TextWrapped = true,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),
		})
	end
	if #beats > 0 then
		local row = Instance.new("Frame")
		row.Name = "Beats"
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 0, 24)
		row.LayoutOrder = 3
		row.Parent = words
		local cl = Theme.list(row, 6, true)
		cl.HorizontalAlignment = Enum.HorizontalAlignment.Left
		local each = math.floor((wordsW - 6 * (#beats - 1)) / #beats)
		for i, c in beats do
			Info.chip(row, c[1], c[2], accent, i, each)
		end
	end
	if spec.prize then
		local row = Instance.new("Frame")
		row.Name = "Prize"
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 0, 24)
		row.LayoutOrder = 4
		row.Parent = words
		Info.chip(row, "🏆", spec.prize, C.gold, 1, nil, wordsW)
	end
	if spec.keyText and spec.onPress then
		local k = Theme.key(r, spec.keyText, false, spec.onPress, keyW)
		k.Name = "Key"
		if spec.compact then
			k.Position = UDim2.fromOffset(12, 62)
			k.Size = UDim2.fromOffset(keyW, 28)
		else
			k.AnchorPoint = Vector2.new(1, 0.5)
			k.Position = UDim2.new(1, -12, 0.5, 0)
			k.Size = UDim2.fromOffset(keyW, 36)
		end
	end
	return r
end

-- Cards two to a row where the page is wide enough (each the same height, a small key at the top
-- right), else one to a row.
local function grid(parent: Instance, order: number, specs: { CardSpec }, height: number, two: boolean, pageW: number)
	local g = Instance.new("Frame")
	g.Name = "Cards"
	g.BackgroundTransparency = 1
	g.LayoutOrder = order
	g.Parent = parent
	local rows = if two then math.ceil(#specs / 2) else #specs
	g.Size = UDim2.new(1, 0, 0, rows * (height + 10) - 10)
	local layout = Instance.new("UIGridLayout")
	layout.CellPadding = UDim2.fromOffset(10, 10)
	layout.CellSize = if two then UDim2.new(0.5, -5, 0, height) else UDim2.new(1, 0, 0, height)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = g
	for i, spec in specs do
		spec.height = height
		spec.compact = two
		spec.width = if two then math.floor((pageW - 10) / 2) else pageW
		card(g, i, spec)
	end
end

-- The six cases, each with the piece drawn on it at the table and what it holds.
local function caseGrid(parent: Instance, order: number)
	local grid = Instance.new("Frame")
	grid.Name = "Cases"
	grid.BackgroundTransparency = 1
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.Size = UDim2.new(1, 0, 0, 0)
	grid.LayoutOrder = order
	grid.Parent = parent
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.5, -5, 0, 66)
	layout.CellPadding = UDim2.fromOffset(10, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for i, case in Catalogue.Cases do
		local cell = Instance.new("Frame")
		cell.Name = "Case_" .. case.id
		cell.LayoutOrder = i
		cell.BackgroundColor3 = Color3.new(1, 1, 1)
		cell.BackgroundTransparency = 0.04
		local shade = Instance.new("UIGradient")
		shade.Rotation = 62
		shade.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 56, 36)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 17, 19)),
		})
		shade.Parent = cell
		local cc = Instance.new("UICorner")
		cc.CornerRadius = UDim.new(0, 10)
		cc.Parent = cell
		local cs = Instance.new("UIStroke")
		cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		cs.Color = C.gold
		cs.Transparency = 0.45
		cs.Parent = cell
		local art = Instance.new("Frame")
		art.Name = "Art"
		art.BackgroundTransparency = 1
		art.AnchorPoint = Vector2.new(0, 0.5)
		art.Position = UDim2.new(0, 8, 0.5, 0)
		art.Size = UDim2.fromOffset(50, 50)
		art.Parent = cell
		pcall(PieceIcon.piece, art, case.face, 50)
		local words = Instance.new("Frame")
		words.Name = "Words"
		words.BackgroundTransparency = 1
		words.AnchorPoint = Vector2.new(0, 0.5)
		words.Position = UDim2.new(0, 66, 0.5, 0)
		words.Size = UDim2.new(1, -74, 0, 0)
		words.AutomaticSize = Enum.AutomaticSize.Y
		words.Parent = cell
		local list = Theme.list(words, 1)
		list.HorizontalAlignment = Enum.HorizontalAlignment.Left
		Theme.text(words, Caps(case.name), 14, "bodyBold", { Name = "Name", LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.lightGold })
		Theme.text(words, case.subtitle, 13, "body", { Name = "Holds", LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.smoke })
		cell.Parent = grid
	end
end

-- A line across the page (one sentence: the page's point, before its pictures).
local function paragraph(parent: Instance, text: string, order: number, size: number?)
	Theme.text(parent, text, size or 15, "body", {
		Name = "Lead",
		LayoutOrder = order,
		TextColor3 = C.bone,
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
	})
end

local currentPage = "basics"

function HowToPlay.guide(page: string?)
	if Root.isOpen(GUIDE) then
		Root.close(GUIDE)
	end
	local G = Voice.Guide
	currentPage = page or currentPage
	-- (Wider on a phone held sideways, where everything is drawn smaller: every tab shows, and the
	-- lines wrap less in the little height there is.)
	local w = Root.panelWidth(if Root.scale < 0.8 then 820 else 600)
	local group, content = Theme.glass(Root.panels, GUIDE, UDim2.fromOffset(w, 680))
	local outer = Theme.list(content, 8)
	outer.VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, G.title, 26, "display", { LayoutOrder = 1 })

	local scroll: ScrollingFrame
	local function goTo(place: string): () -> ()
		return function()
			Root.close(GUIDE)
			HowToPlay.go(place)
		end
	end
	-- What a line's key does.
	local function pressFor(item: Voice.GuideItem): (() -> ())?
		if item.action == "sit" then
			return function()
				Root.close(GUIDE)
				HowToPlay.onFinish()
			end
		elseif item.action == "sorting" then
			return function()
				HowToPlay.guide("sorting")
			end
		elseif item.action == "shop" then
			return function()
				Root.close(GUIDE)
				HowToPlay.shop()
			end
		elseif item.action == "nightly" then
			return function()
				Root.close(GUIDE)
				HowToPlay.tonight()
			end
		elseif item.action == "directory" then
			return function()
				Root.close(GUIDE)
				HowToPlay.directory()
			end
		elseif item.place then
			return goTo(item.place)
		end
		return nil
	end
	local function keyFor(item: Voice.GuideItem): string?
		if item.key then
			return item.key
		end
		return if item.place then G.go else nil
	end

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	-- (The page's width inside its scroll; two cards to a row where it's wide enough.)
	local pageW = w - 48 - 12
	local two = pageW >= 520
	local function specFor(item: Voice.GuideItem, n: number?, accent: Color3?): CardSpec
		local press = pressFor(item)
		return {
			n = n,
			icon = item.icon,
			accent = accent,
			title = item.title,
			line = item.line,
			prize = item.win,
			keyText = if press then keyFor(item) else nil,
			onPress = press,
			width = pageW,
		}
	end
	local function rows(list: { Voice.GuideItem }, numbered: boolean)
		for i, item in list do
			card(scroll, nextOrder(), specFor(item, if numbered then i else nil))
		end
	end
	local function nextKey(after: string)
		local ids = {}
		for _, t in G.tabs do
			table.insert(ids, t[1])
		end
		local at = table.find(ids, after) or 1
		local nextId = ids[at + 1]
		if not nextId then
			return
		end
		local label = ""
		for _, t in G.tabs do
			if t[1] == nextId then
				label = t[2]
			end
		end
		local holder = Instance.new("Frame")
		holder.Name = "NextPage"
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.new(1, 0, 0, 52)
		holder.LayoutOrder = nextOrder()
		holder.Parent = scroll
		local k = Theme.key(holder, G.next .. label, true, function()
			HowToPlay.guide(nextId)
		end, 260)
		k.AnchorPoint = Vector2.new(0.5, 0.5)
		k.Position = UDim2.fromScale(0.5, 0.5)
	end

	local function fill(id: string)
		order = 0
		for _, c in scroll:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		scroll.CanvasPosition = Vector2.zero
		if id == "basics" then
			-- The whole game in one picture: play, earn, grow, spend. Then the first three moves.
			local B = G.basics
			paragraph(scroll, B.lead, nextOrder(), 16)
			Info.beats(scroll, B.loop, C.gold, nextOrder(), 52)
			heading(scroll, B.heading, nextOrder())
			rows(B.steps, true)
			paragraph(scroll, B.after, nextOrder(), 13)
		elseif id == "sorting" then
			local S = G.sorting
			paragraph(scroll, S.lead, nextOrder(), 15)
			caseGrid(scroll, nextOrder())
			heading(scroll, S.heading, nextOrder())
			local specs = {}
			for _, item in S.tips do
				table.insert(specs, specFor(item))
			end
			grid(scroll, nextOrder(), specs, if two then 96 else 76, two, pageW)
			local holder = Instance.new("Frame")
			holder.Name = "Try"
			holder.BackgroundTransparency = 1
			holder.Size = UDim2.new(1, 0, 0, 48)
			holder.LayoutOrder = nextOrder()
			holder.Parent = scroll
			local k = Theme.key(holder, S.key, false, function()
				Root.close(GUIDE)
				HowToPlay.onFinish()
			end, 220)
			k.AnchorPoint = Vector2.new(0.5, 0.5)
			k.Position = UDim2.fromScale(0.5, 0.5)
		elseif id == "rooms" then
			local R = G.rooms
			paragraph(scroll, R.lead, nextOrder(), 15)
			heading(scroll, R.heading, nextOrder())
			rows(R.sort, false)
			-- The games, each in its own colour and glyph (shared/Directory): how it goes in three
			-- pictured beats, what it pays, and its Go.
			heading(scroll, R.headingGames, nextOrder())
			local figures = Directory.figures(nil)
			for _, e in Directory.List do
				local beats: { { string } } = {}
				for _, beat in e.beats do
					table.insert(beats, { beat.icon, beat.words })
				end
				local item = { place = e.place, title = e.name, line = e.short } :: any
				local press = pressFor(item)
				local spec: CardSpec = {
					icon = e.glyph,
					accent = e.accent,
					title = e.name,
					beats = beats,
					prize = Directory.fill(e.prize, figures),
					keyText = G.go,
					onPress = press,
					width = pageW,
				}
				card(scroll, nextOrder(), spec)
			end
			heading(scroll, R.heading2, nextOrder())
			local specs = {}
			for _, item in R.visit do
				table.insert(specs, specFor(item))
			end
			grid(scroll, nextOrder(), specs, if two then 96 else 76, two, pageW)
		elseif id == "gilt" then
			-- The house's three measures of wealth, side by side; then where they go.
			paragraph(scroll, G.gilt.lead, nextOrder(), 15)
			local money: { Info.Tile } = {}
			for _, m in G.gilt.money do
				table.insert(money, { icon = m.icon, label = m.label, value = m.value, accent = nil })
			end
			Info.tiles(scroll, money, nextOrder(), if two then 3 else 1, 60)
			rows(G.gilt.items, false)
		else
			paragraph(scroll, G.extras.lead, nextOrder(), 15)
			local specs = {}
			for _, item in G.extras.items do
				table.insert(specs, specFor(item))
			end
			grid(scroll, nextOrder(), specs, if two then 112 else 96, two, pageW)
		end
		nextKey(id)
	end

	local tabs = Theme.tabs(content, G.tabs, currentPage, function(id: string)
		currentPage = id
		fill(id)
	end, 2)
	tabs.frame.Name = "GuideTabs"

	scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Guide"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.LayoutOrder = 3
	scroll.Size = UDim2.new(1, 0, 1, -(34 + 46 + 44 + 8 * 3 + 4))
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = C.gold
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = content
	local inner = Theme.list(scroll, 14)
	inner.VerticalAlignment = Enum.VerticalAlignment.Top
	inner.HorizontalAlignment = Enum.HorizontalAlignment.Left
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = scroll
	fill(currentPage)

	local keys = Instance.new("Frame")
	keys.Name = "Keys"
	keys.BackgroundTransparency = 1
	keys.Size = UDim2.new(1, 0, 0, 44)
	keys.LayoutOrder = 4
	keys.Parent = content
	local keyList = Theme.list(keys, 10, true)
	keyList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(keys, G.tour, false, function()
		Root.close(GUIDE)
		HowToPlay.tour()
	end, 262).LayoutOrder = 1
	Theme.key(keys, "Close", false, function()
		Root.close(GUIDE)
	end, 130).LayoutOrder = 2
	Theme.fillRest(scroll)
	Root.open(GUIDE, group)
end

-- How to play: the guide (or, with `club`, the Club Floor's three steps).
function HowToPlay.open(club: boolean?)
	if club then
		HowToPlay.sorting(true)
		return
	end
	HowToPlay.guide()
end

return HowToPlay
