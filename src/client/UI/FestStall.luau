--!strict
-- (Build 116) The Fest Stall: what the season's currency buys (server/FestService). It never says
-- "Fests" (the code's word): it is the Candy Cane Stall at Christmas, the Heart Arrow Stall at
-- Valentine's... Its own season's limited brainrot and pieces first, then the outfits, player tags,
-- auras and trails the season's currency buys, each with its price in it. What's bought is kept
-- for good; the balance is the season's own (a new season starts everyone at nothing). Out of
-- season it says which season is next, and when. The server decides everything; this only shows it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Fests = require(ReplicatedStorage.Shared.Fests)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Acquired = require(script.Parent.Acquired)
local CurioArt = require(script.Parent.CurioArt)
local ProductArt = require(script.Parent.ProductArt)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Sound = require(script.Parent.Parent.Sound)

local FestStall = {}

local NAME = "FestStall"
local rgb = Color3.fromRGB

-- Each season's panel in its own light (Theme.moods).
local MOODS = {
	christmas = "christmas",
	halloween = "halloween",
	thanksgiving = "thanksgiving",
	easter = "easter",
	stPatrick = "stPatrick",
	valentines = "rose",
	newYear = "champagne",
	deepWinter = "sapphire",
	highSummer = "sea",
}

local KIND_WORDS = { look = "Outfit", aura = "Aura", trail = "Trail", nameplate = "Player tag" }

-- Set by the tests: what the stall asks the server (the Shop's own question).
FestStall.ask = function(request: { [string]: any }): any
	local ok, result = pcall(function()
		return require(ReplicatedStorage.Shared.Remotes).func("ShopAsk"):InvokeServer(request)
	end)
	return if ok then result else nil
end

local function comma(n: number): string
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if s:sub(1, 1) == "," then s:sub(2) else s
end

local function untilWords(at: number): string
	local left = math.max(0, at - os.time())
	local d = math.floor(left / 86400)
	local h = math.floor((left % 86400) / 3600)
	if d >= 1 then
		return string.format("%d day%s %d h", d, if d == 1 then "" else "s", h)
	end
	return string.format("%d h %d min", h, math.max(1, math.floor((left % 3600) / 60)))
end

local function corner(f: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = f
end

-- The stall's name in the season's own words: "The Candy Cane Stall".
function FestStall.title(s: Fests.Season): string
	return "The " .. s.one .. " Stall"
end

-- One thing for sale: its art, its name, what it is, and its key (its price, or Yours).
local function card(parent: Instance, order: number, s: Fests.Season, spec: { [string]: any }, balance: number, onBuy: (spec: { [string]: any }) -> ()): Frame
	local f = Instance.new("Frame")
	f.Name = "Piece_" .. tostring(spec.id)
	f.LayoutOrder = order
	f.BackgroundColor3 = if spec.limited then s.colour:Lerp(rgb(12, 13, 16), 0.72) else rgb(20, 20, 24)
	f.BackgroundTransparency = 0.05
	f.Parent = parent
	corner(f, 12)
	local edge = Instance.new("UIStroke")
	edge.Color = if spec.limited then s.colour else rgb(120, 110, 90)
	edge.Transparency = if spec.limited then 0.1 else 0.6
	edge.Thickness = if spec.limited then 2 else 1
	edge.Parent = f
	local art = Instance.new("Frame")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.AnchorPoint = Vector2.new(0.5, 0)
	art.Position = UDim2.new(0.5, 0, 0, 8)
	art.Size = UDim2.fromOffset(64, 64)
	art.Parent = f
	if spec.brainrot then
		local m = CurioArt.medallion(art, spec.id, 64)
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		m.Position = UDim2.fromScale(0.5, 0.5)
	else
		local item = Wardrobe.get(spec.id)
		local a = ProductArt.draw(art, spec.kind, if item then item.style else nil, 64)
		a.AnchorPoint = Vector2.new(0.5, 0.5)
		a.Position = UDim2.fromScale(0.5, 0.5)
	end
	if spec.limited then
		-- (One line, over the art's foot: the season is in the stall's own title.)
		local tag = Theme.text(f, "LIMITED", 9, "caps", { TextColor3 = s.colour:Lerp(Color3.new(1, 1, 1), 0.3), TextWrapped = false, AutomaticSize = Enum.AutomaticSize.None })
		tag.Name = "Limited"
		tag.AnchorPoint = Vector2.new(0.5, 0)
		tag.Position = UDim2.new(0.5, 0, 0, 72)
		tag.Size = UDim2.new(1, -12, 0, 12)
		tag.TextXAlignment = Enum.TextXAlignment.Center
	end
	local name = Theme.text(f, tostring(spec.name), 13, "bodyBold", { TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	name.Name = "Title"
	name.Position = UDim2.new(0, 6, 0, 88)
	name.Size = UDim2.new(1, -12, 0, 32)
	name.TextScaled = true
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = 13
	fit.MinTextSize = 8
	fit.Parent = name
	local what = Theme.text(f, if spec.brainrot then "Brainrot" else (KIND_WORDS[spec.kind] or "Piece") .. " · " .. tostring(spec.rarity), 10, "body", { TextColor3 = Brand.Colours.smoke, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, AutomaticSize = Enum.AutomaticSize.None })
	what.Name = "Kind"
	what.Position = UDim2.new(0, 6, 0, 120)
	what.Size = UDim2.new(1, -12, 0, 14)
	what.TextScaled = true
	local whatFit = Instance.new("UITextSizeConstraint")
	whatFit.MaxTextSize = 11
	whatFit.MinTextSize = 7
	whatFit.Parent = what
	local label = if spec.owned then "Yours ✓" else s.glyph .. " " .. comma(spec.price)
	local key = Theme.key(f, label, not spec.owned and balance >= spec.price, function()
		if not spec.owned then
			onBuy(spec)
		end
	end)
	key.Name = "Buy"
	key.AnchorPoint = Vector2.new(0.5, 1)
	key.Position = UDim2.new(0.5, 0, 1, -8)
	key.Size = UDim2.new(1, -16, 0, 34)
	key:SetAttribute("Price", spec.price)
	if spec.owned then
		Theme.keyState(key, "disabled", label)
	end
	return f
end

local drawing = false

-- Draws the stall from the server's answer (op "fests").
function FestStall.draw(r: { [string]: any })
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	local size = Root.size()
	local w = Root.panelWidth(640)
	local h = math.min(640, size.Y - 24)
	local s = if r.open then Fests.byId[tostring(r.season)] else nil
	if not s then
		-- Out of season: what's next, and when.
		local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(math.min(w, 460), 260))
		Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
		local nextS = Fests.byId[tostring(r.next)]
		Theme.text(content, "The season's stall", 11, "caps", { LayoutOrder = 1, TextColor3 = Brand.Colours.gold })
		Theme.text(content, if nextS then FestStall.title(nextS) .. " opens soon" else "The stall is closed", 22, "display", { LayoutOrder = 2, TextWrapped = true })
		local line = if nextS and tonumber(r.nextAt) then string.format("%s starts in %s: %s %s for every party game in the Grand Ballroom.", nextS.name, untilWords(tonumber(r.nextAt) :: number), nextS.glyph, nextS.currency) else "Every festive season brings its own currency, its own pieces and its own brainrot."
		Theme.text(content, line, 13, "body", { LayoutOrder = 3, TextWrapped = true, TextColor3 = Brand.Colours.smoke })
		Theme.key(content, "Close", false, function()
			Root.close(NAME)
		end, 140).LayoutOrder = 4
		Root.open(NAME, group)
		return
	end
	local balance = tonumber(r.balance) or 0
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h), nil, nil, MOODS[s.id])
	group:SetAttribute("Season", s.id)
	local list = Theme.list(content, 6)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, string.upper(s.name) .. " · ENDS IN " .. string.upper(untilWords(tonumber(r.ends) or 0)), 11, "caps", { LayoutOrder = 1, TextColor3 = s.colour:Lerp(Color3.new(1, 1, 1), 0.35) })
	Theme.text(content, s.glyph .. " " .. FestStall.title(s), 24, "display", { LayoutOrder = 2 })
	local purse = Theme.text(content, string.format("You have %s %s %s  ·  today %s of %s earned", s.glyph, comma(balance), s.currency, comma(tonumber(r.today) or 0), comma(tonumber(r.most) or Fests.DAILY)), 14, "bodyBold", { LayoutOrder = 3, TextColor3 = s.colour:Lerp(Color3.new(1, 1, 1), 0.45), TextWrapped = true })
	purse.Name = "Purse"
	Theme.text(content, string.format("Earn %s in the Grand Ballroom's games and the Grand Prix. They're %s's own: when the season ends they go with it, but everything you buy is yours for good.", s.currency, s.name), 12, "body", { LayoutOrder = 4, TextWrapped = true, TextColor3 = Brand.Colours.smoke })
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Pieces"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.LayoutOrder = 5
	-- (Room above for the title, the purse and its line, and below for the Close key.)
	scroll.Size = UDim2.new(1, 0, 0, math.max(160, h - 310))
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = s.colour
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = content
	local inner = math.max(220, w - 48)
	local cols = if inner >= 520 then 4 elseif inner >= 380 then 3 else 2
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(1 / cols, -8, 0, 186)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = scroll
	local function buy(spec: { [string]: any })
		if drawing then
			return
		end
		drawing = true
		task.spawn(function()
			local reply = FestStall.ask({ op = "buyFests", id = spec.id })
			if type(reply) ~= "table" or reply.ok ~= true then
				Toast.refused(reply, "One moment: try again.")
				drawing = false
				return
			end
			pcall(Sound.play, "reward", 0.8)
			Acquired.show({
				kicker = FestStall.title(s) .. " · " .. s.glyph .. " " .. comma(tonumber(reply.spent) or spec.price) .. " " .. s.currency,
				title = tostring(spec.name),
				line = if spec.brainrot then "In your collection for good." else "Yours to wear, for good.",
				glyph = s.glyph,
				tone = s.colour,
				art = function(holder: Frame, px: number)
					if spec.brainrot then
						local m = CurioArt.medallion(holder, spec.id, px)
						m.AnchorPoint = Vector2.new(0.5, 0.5)
						m.Position = UDim2.fromScale(0.5, 0.5)
					else
						local item = Wardrobe.get(spec.id)
						local a = ProductArt.draw(holder, spec.kind, if item then item.style else nil, px)
						a.AnchorPoint = Vector2.new(0.5, 0.5)
						a.Position = UDim2.fromScale(0.5, 0.5)
					end
				end,
			})
			drawing = false
			local again = FestStall.ask({ op = "fests" })
			if type(again) == "table" and Root.isOpen(NAME) then
				FestStall.draw(again)
			end
		end)
	end
	local order = 0
	if type(r.brainrot) == "table" then
		local b = r.brainrot
		order += 1
		card(scroll, order, s, { id = b.id, name = b.name, price = b.price, owned = b.owned, brainrot = true, limited = true, rarity = "Limited" }, balance, buy)
	end
	for _, p in (if type(r.pieces) == "table" then r.pieces else {}) :: { any } do
		order += 1
		card(scroll, order, s, p, balance, buy)
	end
	local foot = Instance.new("Frame")
	foot.BackgroundTransparency = 1
	foot.LayoutOrder = 6
	foot.Size = UDim2.new(1, 0, 0, 44)
	foot.Parent = content
	Theme.list(foot, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(foot, "Close", false, function()
		Root.close(NAME)
	end, 140).LayoutOrder = 1
	Root.open(NAME, group)
end

-- Opens the stall: asks the server what's on it.
function FestStall.open()
	task.spawn(function()
		local r = FestStall.ask({ op = "fests" })
		if type(r) ~= "table" or r.ok ~= true then
			Toast.show("The stall", "One moment: try again.", 3)
			return
		end
		FestStall.draw(r)
	end)
end

-- What the server says was earned: a line of its own the first time each session, and when the
-- day's most is reached. (The Gilt bar's own "+25" floats up off the balance every time.)
local told = false
local function earned(m: { [string]: any })
	local s = Fests.byId[tostring(m.season)]
	if not s then
		return
	end
	local n = tonumber(m.n) or 0
	if not told then
		told = true
		Toast.show(string.format("+%s %s", comma(n), n == 1 and s.one or s.currency), string.format("%s's own currency: tap %s in your purse to spend it at %s.", s.name, s.glyph, FestStall.title(s)), 5)
	elseif (tonumber(m.today) or 0) >= (tonumber(m.most) or Fests.DAILY) then
		Toast.show(string.format("Today's %s are all earned", s.currency), "More tomorrow. Spend them at " .. FestStall.title(s) .. ".", 4)
	end
end
FestStall.earned = earned

-- A season starting while the guest is here: a banner of its own.
local function banner(id: string)
	local s = Fests.byId[id]
	if not s then
		return
	end
	Toast.show(s.glyph .. " " .. s.name .. " has begun", s.line .. " Spend them at " .. FestStall.title(s) .. ".", 6)
end
FestStall.banner = banner

function FestStall.start()
	local Remotes = require(ReplicatedStorage.Shared.Remotes)
	Remotes.event("Fests").OnClientEvent:Connect(function(m: any)
		if type(m) == "table" and m.op == "earned" then
			earned(m)
		end
	end)
	local was = Workspace:GetAttribute("FestSeason")
	Workspace:GetAttributeChangedSignal("FestSeason"):Connect(function()
		local id = Workspace:GetAttribute("FestSeason")
		if type(id) == "string" and id ~= "" and id ~= was then
			banner(id)
		end
		was = id
		if Root.isOpen(NAME) then
			Root.close(NAME)
		end
	end)
end

return FestStall
