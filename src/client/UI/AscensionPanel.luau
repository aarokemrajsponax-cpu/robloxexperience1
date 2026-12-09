--!strict
-- (Build 130) Ascension (server/Ascension, shared/Ascension): the card for the house's long climb.
--
-- Where the guest stands (their level's numeral in its colour, what everything they earn is
-- multiplied by), the next level (its multiplier, its price in Gilt, a bar of how close they are,
-- and the key to rise), and the Brainrot Index (how many different brainrots they've found, the
-- steps, and what the next one adds to their squad). Said plainly: nothing is reset, only Gilt buys
-- it. The server names every figure and takes the Gilt; this only shows them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Rules = require(ReplicatedStorage.Shared.Ascension)
local Fortune = require(ReplicatedStorage.Shared.Fortune)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Sound = require(script.Parent.Parent.Sound)

local AscensionPanel = {}

local NAME = "Ascension"
local C = Brand.Colours
local rgb = Color3.fromRGB

-- Set by Main: the moment of rising (a medallion in the level's colour).
AscensionPanel.celebrate = function(_level: number) end

local function ask(op: string): { [string]: any }?
	local ok, r = pcall(function()
		return Remotes.func("EmpireAsk"):InvokeServer({ op = op })
	end)
	if ok and type(r) == "table" then
		return r
	end
	return nil
end

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function pct(x: number): string
	return string.format("+%d%%", math.floor(x * 100 + 0.5))
end

local busy = false
local draw: (s: { [string]: any }) -> ()

draw = function(s: { [string]: any })
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	local level = tonumber(s.level) or 0
	local max = tonumber(s.max) or Rules.MAX
	local w = Root.panelWidth(560)
	local inner = w - 48
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, 560))
	local list = Theme.list(content, 8)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.text(content, "Ascension", 11, "caps", { LayoutOrder = 1 })

	-- Where the guest stands: their numeral on a disc in its colour.
	local colour = if level >= 1 then Rules.colour(level) else rgb(150, 146, 138)
	local disc = Instance.new("Frame")
	disc.Name = "Disc"
	local discPx = if Root.phone() then 56 else 72
	disc.Size = UDim2.fromOffset(discPx, discPx)
	disc.BackgroundColor3 = rgb(16, 14, 12)
	disc.LayoutOrder = 2
	corner(disc, discPx // 2)
	local ring = Instance.new("UIStroke")
	ring.Color = colour
	ring.Thickness = 3
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Parent = disc
	local glow = Instance.new("UIGradient")
	glow.Rotation = 90
	glow.Color = ColorSequence.new(rgb(46, 40, 34), rgb(12, 11, 10))
	glow.Parent = disc
	Theme.text(disc, if level >= 1 then Rules.numeral(level) else "—", if Root.phone() then 22 else 28, "display", {
		Size = UDim2.fromScale(1, 1),
		AutomaticSize = Enum.AutomaticSize.None,
		TextColor3 = colour,
	}).Name = "Numeral"
	disc.Parent = content
	local mult = tonumber(s.mult) or 1
	Theme.text(content, if level >= 1 then string.format("Ascension %s", Rules.numeral(level)) else "Not yet ascended", 24, "display", { LayoutOrder = 3 }).Name = "Headline"
	Theme.text(content, if level >= 1 then string.format("Everything you earn from play, and your whole squad: %s, for good.", Rules.multText(mult)) else "Spend Gilt to rise: everything you earn from play, and your squad, earns more for good. Twenty levels.", 14, "body", {
		LayoutOrder = 4,
		TextColor3 = rgb(206, 200, 190),
	}).Name = "Line"

	-- The next level: its multiplier, its price, and how close the guest is.
	local price = tonumber(s.price)
	local gilt = tonumber(Players.LocalPlayer:GetAttribute("Gilt")) or tonumber(s.gilt) or 0
	local nextBox = Instance.new("Frame")
	nextBox.Name = "Next"
	nextBox.BackgroundColor3 = rgb(22, 20, 18)
	nextBox.BackgroundTransparency = 0.1
	nextBox.Size = UDim2.fromOffset(inner, 0)
	nextBox.AutomaticSize = Enum.AutomaticSize.Y
	nextBox.LayoutOrder = 5
	corner(nextBox, 12)
	local nb = Instance.new("UIStroke")
	nb.Color = if price then Rules.colour(level + 1) else C.gold
	nb.Transparency = 0.4
	nb.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	nb.Parent = nextBox
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = nextBox
	local nl = Theme.list(nextBox, 8)
	nl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	nextBox.Parent = content
	if price then
		local nextMult = tonumber(s.nextMult) or Rules.mult(level + 1)
		Theme.text(nextBox, string.format("Next: Ascension %s  ·  %s", Rules.numeral(level + 1), Rules.multText(nextMult)), 13, "caps", {
			LayoutOrder = 1,
			TextColor3 = Rules.colour(level + 1),
		}).Name = "NextTitle"
		-- The bar: Gilt held over the price.
		local bar = Instance.new("Frame")
		bar.Name = "Bar"
		bar.Size = UDim2.fromOffset(inner - 28, 12)
		bar.BackgroundColor3 = rgb(40, 36, 32)
		bar.LayoutOrder = 2
		corner(bar, 6)
		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.BackgroundColor3 = Rules.colour(level + 1)
		fill.Size = UDim2.fromScale(math.clamp(gilt / price, 0, 1), 1)
		corner(fill, 6)
		fill.Parent = bar
		bar.Parent = nextBox
		local short = math.max(0, price - gilt)
		Theme.text(nextBox, string.format("%s / %s Gilt", Fortune.short(math.min(gilt, price)), Fortune.short(price)), 13, "body", {
			LayoutOrder = 3,
			TextColor3 = rgb(206, 200, 190),
		}).Name = "Progress"
		local k = Theme.key(nextBox, if short <= 0 then string.format("ASCEND  ·  %s GILT", Fortune.short(price)) else string.format("%s GILT MORE TO ASCEND", Fortune.short(short)), short <= 0, function()
			if busy then
				return
			end
			if short > 0 then
				Toast.show("Ascension", string.format("Ascending takes %s Gilt: %s more to go.", Fortune.format(price), Fortune.format(short)), 3)
				return
			end
			busy = true
			task.spawn(function()
				local r = ask("ascend")
				busy = false
				if not r or r.ok ~= true then
					Toast.show("Ascension", if r and r.why then tostring(r.why) else "One moment: try again.", 4)
					return
				end
				pcall(Sound.shimmer)
				pcall(AscensionPanel.celebrate, tonumber(r.level) or level + 1)
				local again = ask("ascension")
				if again and again.ok and Root.isOpen(NAME) then
					draw(again)
				end
			end)
		end, math.min(340, inner - 28))
		k.Name = "Ascend"
		k.LayoutOrder = 4
	else
		Theme.text(nextBox, string.format("The top of the house: Ascension %s. Nothing higher.", Rules.numeral(max)), 14, "body", {
			LayoutOrder = 1,
			TextColor3 = C.brightGold,
		}).Name = "Top"
	end
	Theme.text(content, "Nothing is reset: you keep every brainrot, piece and level. Only Gilt buys it.", 12, "body", {
		LayoutOrder = 6,
		TextColor3 = rgb(160, 154, 146),
	}).Name = "Honest"

	-- The Brainrot Index.
	local found = tonumber(s.found) or 0
	local all = tonumber(s.all) or 0
	local bonus = tonumber(s.indexBonus) or 0
	Theme.text(content, "The Brainrot Index", 11, "caps", { LayoutOrder = 7 })
	local nextStep = if type(s.nextIndex) == "table" then s.nextIndex else nil
	local found_ = if bonus > 0 then string.format("%d of %d different brainrots found: your squad earns %s.", found, all, pct(bonus)) else string.format("%d of %d different brainrots found.", found, all)
	local then_ = if nextStep then string.format(" Find %d for %s.", tonumber(nextStep.at) or 0, pct(tonumber(nextStep.bonus) or 0)) else " The whole set: your squad earns double."
	Theme.text(content, found_ .. then_, 14, "body", {
		LayoutOrder = 8,
		TextColor3 = rgb(206, 200, 190),
	}).Name = "IndexLine"
	local steps = Rules.index()
	local row = Instance.new("Frame")
	row.Name = "Steps"
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromOffset(inner, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.LayoutOrder = 9
	row.Parent = content
	local grid = Instance.new("UIGridLayout")
	local per = if not Root.phone() and inner >= 8 * 52 + 7 * 6 then 8 else 4
	local cw = math.floor((inner - (per - 1) * 6) / per)
	grid.CellSize = UDim2.fromOffset(cw, 44)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = row
	for i, st in steps do
		local reached = found >= st.at
		local chip = Instance.new("Frame")
		chip.Name = "Step" .. i
		chip.LayoutOrder = i
		chip.BackgroundColor3 = if reached then rgb(58, 46, 22) else rgb(26, 25, 24)
		chip:SetAttribute("Reached", reached)
		corner(chip, 8)
		local cs = Instance.new("UIStroke")
		cs.Color = if reached then C.brightGold else rgb(90, 86, 80)
		cs.Transparency = if reached then 0.1 else 0.4
		cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		cs.Parent = chip
		Theme.text(chip, tostring(st.at), 12, "caps", {
			Position = UDim2.fromOffset(0, 3),
			Size = UDim2.new(1, 0, 0, 18),
			AutomaticSize = Enum.AutomaticSize.None,
			TextColor3 = if reached then C.brightGold else rgb(170, 164, 156),
		}).Name = "At"
		Theme.text(chip, pct(st.bonus), 11, "body", {
			Position = UDim2.fromOffset(0, 22),
			Size = UDim2.new(1, 0, 0, 18),
			AutomaticSize = Enum.AutomaticSize.None,
			TextColor3 = if reached then Color3.new(1, 1, 1) else rgb(150, 146, 138),
		}).Name = "Bonus"
		chip.Parent = row
	end
	Theme.key(content, "Close", false, function()
		Root.close(NAME)
	end, 140).LayoutOrder = 11
	Theme.fitHeight(group, content)
	Root.open(NAME, group)
end

function AscensionPanel.open()
	if Root.isOpen(NAME) then
		Root.close(NAME)
		return
	end
	local s = ask("ascension")
	if not s or s.ok ~= true then
		Toast.show("Ascension", "One moment: try again.", 3)
		return
	end
	draw(s)
end

return AscensionPanel
