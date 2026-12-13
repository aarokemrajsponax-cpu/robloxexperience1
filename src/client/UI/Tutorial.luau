--!strict
-- (Build 146) A new guest's introduction: how the house works, in three short cards, before
-- anything is handed to them. A guest who played told us they joined with no idea what to do, and
-- that a free brainrot at the very start made no sense. So a brand-new guest is now told, one
-- card at a time:
--   1. what they're here for: to become the richest guest (the gold hand on their Fortune);
--   2. what Gilt is: the house's money, up here (the hand on the Gilt bar);
--   3. what a brainrot does: it fills a tip jar with Gilt every hour, even while they're away,
--      and the house gives every new guest their first one. Its key opens the gift (the
--      server's three, WelcomeGiftPanel), and the first steps go on from there as before
--      (UI/FirstSteps: collect the first Gilt, then Steal a Luxe).
-- "Skip to my gift" on any card goes straight to the gift: the cards are never in the way of
-- playing. The cards sit low on the screen, with no blur, so the Gilt bar they point at shows.
-- Nothing here gives anything: the gift is claimed from the server, as it always was.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Voice = require(ReplicatedStorage.Shared.Voice)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)

local Tutorial = {}

local NAME = "Tutorial"
local C = Brand.Colours
local V = Voice.Tutorial

-- Set by Main: whether something holds the screen first (the WELCOME banner); what the cards
-- point at (the Fortune plaque, the Gilt bar); the gold hand; the gift's panel.
Tutorial.isBusy = function(): boolean
	return false
end
Tutorial.targets = function(): { [string]: GuiObject? }
	return {}
end
Tutorial.point = function(_target: GuiObject) end
Tutorial.unpoint = function() end
Tutorial.offerGift = function(_m: { [string]: any }) end
-- Set by Main: told when the guest reaches the gift (for the first steps), and when they skip.
Tutorial.reached = function(_skipped: boolean) end

-- How long the cards wait for the WELCOME banner, at most.
Tutorial.WAIT = 12

local state = {
	step = 0, -- the card showing (0: none yet)
	done = false, -- the gift has been reached (by the last card's key, or a skip)
	skipped = false,
	running = false,
}
local choices: { any }? = nil
local labels: { [string]: TextLabel } = {}
local dots: { Frame } = {}
local nextKey: TextButton? = nil
local closing = false

-- On to the gift: the cards go, the gift's three come up.
local function toGift(skipped: boolean)
	if state.done then
		return
	end
	state.done = true
	state.skipped = skipped
	state.running = false
	Tutorial.unpoint()
	if Root.isOpen(NAME) then
		closing = true
		Root.close(NAME)
		closing = false
	end
	Tutorial.reached(skipped)
	local list = choices
	if list then
		Tutorial.offerGift({ choices = list })
	end
end

-- Shows card `n` (its words, its dot, the hand on what it's about).
local function show(n: number)
	local step = V.steps[n]
	if not step then
		return
	end
	state.step = n
	labels.Kicker.Text = string.format(V.kicker, n, #V.steps)
	labels.Title.Text = step.title
	labels.Line.Text = step.line
	local key = nextKey
	if key then
		key.Text = step.key
	end
	for i, d in dots do
		d.BackgroundColor3 = if i == n then C.gold else C.smoke
		d.BackgroundTransparency = if i == n then 0 else 0.55
	end
	Tutorial.unpoint()
	local target = if step.point ~= "" then Tutorial.targets()[step.point] else nil
	if target then
		Tutorial.point(target)
	end
end

local function build()
	local size = Root.size()
	local w = Root.panelWidth(460)
	local compact = Root.scale < 0.95
	local h = if compact then 250 else 210
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h), UDim2.new(0.5, 0, 1, -math.max(16, math.floor(size.Y * 0.06))), Vector2.new(0.5, 1))
	Theme.list(content, 6).VerticalAlignment = Enum.VerticalAlignment.Top
	labels.Kicker = Theme.text(content, "", 11, "caps", { LayoutOrder = 1, TextColor3 = C.lightGold, Name = "Kicker" })
	labels.Title = Theme.text(content, "", 22, "display", { LayoutOrder = 2, TextWrapped = true, Name = "Title" })
	labels.Line = Theme.text(content, "", 13, "body", { LayoutOrder = 3, TextColor3 = C.smoke, TextWrapped = true, Name = "Line" })
	-- Where they are: a dot a card.
	local row = Instance.new("Frame")
	row.Name = "Dots"
	row.BackgroundTransparency = 1
	row.LayoutOrder = 4
	row.Size = UDim2.new(1, 0, 0, 8)
	row.Parent = content
	local dl = Theme.list(row, 6, true)
	dl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	table.clear(dots)
	for i = 1, #V.steps do
		local d = Instance.new("Frame")
		d.Name = "Dot" .. i
		d.BorderSizePixel = 0
		d.Size = UDim2.fromOffset(if compact then 10 else 8, if compact then 10 else 8)
		d.LayoutOrder = i
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = d
		d.Parent = row
		table.insert(dots, d)
	end
	local keys = Instance.new("Frame")
	keys.Name = "Keys"
	keys.BackgroundTransparency = 1
	keys.LayoutOrder = 5
	keys.AutomaticSize = Enum.AutomaticSize.Y
	keys.Size = UDim2.new(1, 0, 0, 0)
	keys.Parent = content
	local kl = Theme.list(keys, 10, true)
	kl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local skip = Theme.key(keys, V.skip, false, function()
		toGift(true)
	end)
	skip.Name = "Skip"
	skip.LayoutOrder = 1
	local key = Theme.key(keys, "", true, function()
		if state.step >= #V.steps then
			toGift(false)
		else
			show(state.step + 1)
		end
	end)
	key.Name = "Next"
	key.LayoutOrder = 2
	nextKey = key
	-- (Its close key is a skip too: the gift comes up, never nothing.)
	Root.open(NAME, group, function()
		if not closing then
			toGift(true)
		end
	end, false)
end

-- The server says a brand-new guest is here (Curio op "tutorial", with the gift's three).
function Tutorial.start(m: any)
	if state.running or state.done or type(m) ~= "table" or type(m.choices) ~= "table" or #m.choices == 0 then
		return
	end
	choices = m.choices
	state.running = true
	task.spawn(function()
		local since = os.clock()
		while os.clock() - since < Tutorial.WAIT do
			local ok, busy = pcall(Tutorial.isBusy)
			if not ok or not busy then
				break
			end
			task.wait(0.2)
		end
		if state.done then
			return
		end
		build()
		show(1)
	end)
end

-- Whether the cards are up.
function Tutorial.showing(): boolean
	return Root.isOpen(NAME)
end

-- What the tests read.
function Tutorial.state(): { [string]: any }
	return { step = state.step, done = state.done, skipped = state.skipped, running = state.running }
end

-- (Tests) as before a new guest's first visit.
function Tutorial.reset()
	if Root.isOpen(NAME) then
		closing = true
		Root.close(NAME)
		closing = false
	end
	state.step, state.done, state.skipped, state.running = 0, false, false, false
	choices = nil
end

return Tutorial
