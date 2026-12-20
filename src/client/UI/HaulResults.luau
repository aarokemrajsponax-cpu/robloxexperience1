--!strict
-- (Build 149) The moment a heist pays: CLAIM YOUR FORTUNE. After every haul banked in Steal a Luxe
-- (op "banked", every figure the server's own), one card in the middle of the screen:
--   the title          YOUR FIRST FORTUNE, A RECORD HAUL, or CLAIM YOUR FORTUNE
--   the Gilt           counting up to what the haul paid, and what it added to the Fortune
--   the pieces         each in its rarity's colour
--   what it meant      a new best, new finds for the collection, a set made whole, a new rank,
--                      the visit's side jobs
--   NEXT               one thing worth saving for: the next bag (said plainly when it's
--                      affordable), else the next rank
--   CLAIM              the coins fly into the Gilt bar (the Gilt was paid as it was banked:
--                      claiming moves nothing, it's the moment). A first haul waits for it; any
--                      other goes by itself after a while, and Go again puts it away.
-- And a trip that ended with the guards gets a short card too (CAUGHT): what was lost, what the
-- side jobs kept, and one tip. It replaces the old toasts and the banner over the screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Fortune = require(ReplicatedStorage.Shared.Fortune)
local Plan = require(ReplicatedStorage.Shared.Luxe)
local Voice = require(ReplicatedStorage.Shared.Voice)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Sound = require(script.Parent.Parent.Sound)

local HaulResults = {}

local NAME = "HaulResults"
local V = Voice.HaulResults
local C = Brand.Colours
local GOLD = Color3.fromRGB(255, 204, 90)
local GREEN = Color3.fromRGB(120, 220, 140)
local RUBY = Color3.fromRGB(235, 90, 100)
local SOFT = Color3.fromRGB(206, 200, 190)

-- Set by Main: CLAIM pressed (the funnel's "reward claimed", and a first haul's next step:
-- UI/FirstSteps.rewardClaimed). `first`: it was the guest's first haul.
HaulResults.claimed = function(_first: boolean) end
-- Set by Main: the guest's Gilt now (to say when the next bag is affordable).
HaulResults.purse = function(): number
	return 0
end

HaulResults.AUTO_SECONDS = 14 -- a haul that isn't the first goes by itself after this
HaulResults.CAUGHT_SECONDS = 8

local last: { [string]: any }? = nil
local shownAt = 0
local token = 0

local RARITY: { [string]: Color3 } = {}
for _, r in Plan.Rarities do
	RARITY[r.id] = r.colour
end

function HaulResults.isOpen(): boolean
	return Root.isOpen(NAME)
end

function HaulResults.last(): { [string]: any }?
	return last
end

local function close()
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
end
HaulResults.close = close

-- The one next goal, in words (nil: nothing to say).
function HaulResults.nextLine(m: { [string]: any }, purse: number): string?
	local n = m.nextGoal
	if type(n) ~= "table" then
		return nil
	end
	if n.kind == "bag" and type(n.pieces) == "number" and type(n.price) == "number" then
		local f = if purse >= n.price then V.nextBagReady else V.nextBag
		return string.format(f, n.pieces, Fortune.format(n.price))
	elseif n.kind == "rank" and type(n.name) == "string" and type(n.banked) == "number" then
		local have = tonumber(n.have) or 0
		return string.format(V.nextRank, n.name, Fortune.format(n.banked), Fortune.format(math.max(0, n.banked - have)))
	end
	return nil
end

-- What the haul meant, a line each (in the order they matter).
function HaulResults.lines(m: { [string]: any }): { string }
	local out = {}
	local bestBefore = tonumber(m.bestBefore) or 0
	if m.record == true and m.first ~= true and bestBefore > 0 then
		table.insert(out, string.format(V.best, Fortune.format(bestBefore)))
	end
	local bonus = tonumber(m.giltBonus) or 0
	if bonus > 0 then
		local way = if type(m.routeName) == "string" and m.route ~= "car" then " (" .. m.routeName .. ")" else ""
		table.insert(out, string.format(V.bonus, Fortune.format(bonus)) .. way)
	end
	if type(m.brainrots) == "table" and #m.brainrots > 0 then
		table.insert(out, V.brainrot)
	end
	local fresh = tonumber(m.fresh) or 0
	if fresh > 0 and tonumber(m.total) then
		table.insert(out, string.format(V.newFinds, fresh, tonumber(m.collected) or 0, tonumber(m.total) or 0))
	end
	if type(m.sets) == "table" then
		for _, set in m.sets :: { any } do
			table.insert(out, string.format(V.set, tostring(set.name), Fortune.format(tonumber(set.gilt) or 0)))
		end
	end
	if type(m.rankUp) == "string" then
		table.insert(out, string.format(V.rankUp, m.rankUp))
	end
	if type(m.jobs) == "table" and #m.jobs > 0 then
		local done = 0
		for _, j in m.jobs :: { any } do
			if j.done == true then
				done += 1
			end
		end
		table.insert(out, V.jobs .. ": " .. string.format(V.jobsLine, done, #m.jobs))
	end
	return out
end

local function key(parent: Instance, text: string, primary: boolean, width: number, order: number, onPress: () -> ()): TextButton
	local k = Theme.key(parent, text, primary, onPress, width)
	k.LayoutOrder = order
	return k
end

local function row(parent: Instance, name: string, order: number, horizontal: boolean?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.Size = UDim2.new(1, 0, 0, 0)
	f.LayoutOrder = order
	f.Parent = parent
	local l = Theme.list(f, if horizontal then 6 else 4, horizontal)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	if horizontal then
		l.Wraps = true
	end
	return f
end

-- A piece in the haul: its glyph and name, edged in its rarity's colour.
local function pieceChip(parent: Instance, p: { [string]: any }, order: number)
	local text = string.format("%s %s", tostring(p.glyph or "✨"), tostring(p.name or ""))
	local w = math.ceil(Theme.measureAs(text, 12, "bodyMedium").X) + 22
	local chip = Instance.new("Frame")
	chip.Name = "Piece"
	chip.LayoutOrder = order
	chip.Size = UDim2.fromOffset(math.min(w, 220), 26)
	chip.BackgroundColor3 = Color3.fromRGB(22, 20, 18)
	chip.BackgroundTransparency = 0.1
	chip.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = chip
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = RARITY[tostring(p.rarity)] or GOLD
	edge.Thickness = 1.5
	edge.Parent = chip
	Theme.text(chip, text, 12, "bodyMedium", {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, -14, 1, 0),
		Position = UDim2.fromOffset(7, 0),
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = (RARITY[tostring(p.rarity)] or GOLD):Lerp(Color3.new(1, 1, 1), 0.45),
	})
end

-- Counts the big figure up to `to` (a little over a second; at once with Movement: Still).
local function countUp(label: TextLabel, to: number, mine: number)
	local Ease = require(ReplicatedStorage.Shared.Ease)
	if Ease.motionScale < 0.3 or to <= 0 then
		label.Text = "+" .. Fortune.format(to)
		return
	end
	task.spawn(function()
		local steps = 24
		for i = 1, steps do
			if token ~= mine or not label.Parent then
				return
			end
			label.Text = "+" .. Fortune.format(math.floor(to * (i / steps) ^ 0.6 + 0.5))
			task.wait(0.05)
		end
		label.Text = "+" .. Fortune.format(to)
	end)
end

function HaulResults.show(m: { [string]: any })
	last = m
	token += 1
	local mine = token
	close()
	shownAt = os.clock()
	local first = m.first == true
	local gilt = math.floor(tonumber(m.gilt) or 0)
	local w = Root.panelWidth(480)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, 420))
	group:SetAttribute("NoCloseKey", true) -- (CLAIM is its close)
	local list = Theme.list(content, 8)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	local way = if type(m.routeName) == "string" and m.route ~= "car" then "Away in " .. m.routeName else "Banked at the getaway car"
	Theme.text(content, "Steal a Luxe  ·  " .. way, 11, "caps", { LayoutOrder = 1, TextColor3 = C.lightGold }).Name = "Kicker"
	local title = if first then V.first elseif m.record == true then V.record else V.title
	Theme.text(content, title, 24, "display", { LayoutOrder = 2 }).Name = "Title"
	local figure = Theme.text(content, "+" .. Fortune.format(gilt), 38, "display", { LayoutOrder = 3, TextColor3 = GOLD })
	figure.Name = "Gilt"
	countUp(figure, gilt, mine)
	Theme.text(content, V.gilt .. "  ·  " .. string.format(V.estate, Fortune.format(tonumber(m.worth) or 0)), 11, "caps", { LayoutOrder = 4, TextColor3 = SOFT }).Name = "Estate"
	-- The pieces.
	local pieces = if type(m.pieces) == "table" then m.pieces else {}
	if #pieces > 0 then
		Theme.text(content, V.pieces, 11, "caps", { LayoutOrder = 5, TextColor3 = C.smoke }).Name = "PiecesTitle"
		local chips = row(content, "Pieces", 6, true)
		for i, p in pieces :: { any } do
			if i > 8 then
				Theme.text(chips, string.format("+%d more", #pieces - 8), 12, "bodyMedium", { LayoutOrder = 99, TextColor3 = C.smoke })
				break
			end
			pieceChip(chips, p, i)
		end
	end
	-- What it meant.
	local lines = HaulResults.lines(m)
	if #lines > 0 then
		local block = row(content, "Lines", 7)
		for i, line in lines do
			Theme.text(block, "✦  " .. line, 14, "body", { LayoutOrder = i, TextColor3 = if i == 1 and m.record == true then GREEN else SOFT })
		end
	end
	-- Next.
	local okP, purse = pcall(HaulResults.purse)
	local nextLine = HaulResults.nextLine(m, if okP and type(purse) == "number" then purse else 0)
	if nextLine then
		Theme.text(content, V.nextTitle, 11, "caps", { LayoutOrder = 8, TextColor3 = C.lightGold }).Name = "NextTitle"
		Theme.text(content, nextLine, 15, "bodyMedium", { LayoutOrder = 9 }).Name = "Next"
	end
	-- The keys.
	local keys = row(content, "Keys", 10, true)
	local claimed = false
	local claimKey: TextButton? = nil
	local function claim()
		if claimed then
			return
		end
		claimed = true
		local from = claimKey
		close()
		pcall(Sound.play, "coinDrop", 0.8)
		pcall(function()
			require(script.Parent.GiltBurst).fly(from, gilt)
		end)
		pcall(HaulResults.claimed, first)
	end
	claimKey = key(keys, V.claim, true, if first then 240 else 170, 1, claim)
	if claimKey then
		claimKey.Name = "Claim"
	end
	if not first then
		key(keys, V.again, false, 150, 2, claim).Name = "Again"
	end
	Theme.fitHeight(group, content)
	Root.open(NAME, group, function()
		-- (Put away any other way: still the moment, claimed.)
		if not claimed then
			claimed = true
			pcall(HaulResults.claimed, first)
		end
	end)
	pcall(Sound.play, "chime", 0.5)
	if not first then
		task.delay(HaulResults.AUTO_SECONDS, function()
			if token == mine and not claimed then
				claim()
			end
		end)
	end
end

-- A trip that ended with the guards.
function HaulResults.caught(m: { [string]: any })
	last = m
	token += 1
	local mine = token
	close()
	local n = math.floor(tonumber(m.n) or 0)
	local kept = math.floor(tonumber(m.kept) or 0)
	local w = Root.panelWidth(440)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, 300))
	group:SetAttribute("NoCloseKey", true)
	local list = Theme.list(content, 8)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "Steal a Luxe  ·  shown out to the courtyard", 11, "caps", { LayoutOrder = 1, TextColor3 = C.lightGold }).Name = "Kicker"
	Theme.text(content, V.caughtTitle, 26, "display", { LayoutOrder = 2, TextColor3 = RUBY }).Name = "Title"
	local what = if n > 0 then string.format(V.caughtLost, n, if n == 1 then "piece" else "pieces") else V.caughtNone
	Theme.text(content, what, 14, "body", { LayoutOrder = 3, TextColor3 = SOFT }).Name = "Lost"
	if kept > 0 then
		Theme.text(content, string.format(V.caughtKept, Fortune.format(kept)), 14, "body", { LayoutOrder = 4, TextColor3 = GREEN }).Name = "Kept"
	end
	Theme.text(content, V.caughtTip, 13, "body", { LayoutOrder = 5, TextColor3 = C.smoke }).Name = "Tip"
	local keys = row(content, "Keys", 6, true)
	key(keys, V.tryAgain, true, 180, 1, close).Name = "TryAgain"
	Theme.fitHeight(group, content)
	Root.open(NAME, group)
	task.delay(HaulResults.CAUGHT_SECONDS, function()
		if token == mine then
			close()
		end
	end)
end

-- (Tests) how long the card has been up.
function HaulResults.age(): number
	return os.clock() - shownAt
end

return HaulResults
