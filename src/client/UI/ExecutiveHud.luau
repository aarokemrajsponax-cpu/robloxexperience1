--!strict
-- (Build 115) The hourly heist's own screen, shown only while a guest is in it (Figma page "04 ·
-- The Executive Heist": Maze HUD, Ten-digit Keypad, Treasure & Surprise, Final Showdown HUD):
--
--   the card (bottom left)   where the heist is and the one thing to do now; in the showdown, the
--                            objectives one under another (each control point with its progress,
--                            the master key, the lift)
--   the tracker (top)        seven clue pips (found: its digits and the room) and the code's ten
--                            slots, filled as anyone finds a clue (the code is everyone's)
--   the meter (right)        a camera's light on you, filling toward an alarm; out of it, draining
--   the banners              an alarm (its level, when it calms), a guard's tag, a wave of his
--                            bodyguards, a lockdown, his scan (get behind furniture)
--   the lift (top)           the descent: the floors ticking down to the vault level, and Skip
--                            once a guest has been down before
--   his treasury (top)       what you've taken of it, and the time left
--   the surprise             the Executive's name card and his line, letterboxed in ruby
--   the keypad               ten slots, the digits recovered so far a tap away, checked by the
--                            server (a wrong code waits two seconds)
-- The report at the end is UI/HeistResults (it outlives this screen). Everything shown is what the
-- server last said: nothing here decides a thing.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Plan = require(ReplicatedStorage.Shared.Executive)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local HeistResults = require(script.Parent.HeistResults)
local HudCard = require(script.Parent.HudCard)
local Root = require(script.Parent.Root)
local Sound = require(script.Parent.Parent.Sound)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local ExecutiveHud = {}

local C = Brand.Colours
local GOLD = Color3.fromRGB(232, 196, 120)
local RUBY = Color3.fromRGB(220, 64, 86)
local EMERALD = Color3.fromRGB(70, 200, 140)
local GLASS = Color3.fromRGB(12, 13, 16)
local TILE = Color3.fromRGB(22, 24, 30)
local CARD_W = 300

-- Set by Main: ExecutiveSight (drawn in the world), so the screen and the floor agree.
ExecutiveHud.sight = nil :: any

type View = {
	phase: string,
	ends: number,
	count: number,
	capacity: number,
	start: number,
	clues: { [number]: { found: boolean, digits: string?, by: string?, mine: boolean? } },
	partial: string,
	ready: boolean,
	alarm: number,
	calmsAt: number?,
	meter: number,
	seen: boolean,
	total: number,
	treasure: number,
	treasureMost: number,
	taken: { [string]: boolean },
	points: { [string]: { progress: number, taken: boolean } },
	key: { state: string?, carrier: string?, mine: boolean? },
	wave: number,
	waves: number,
	lock: { quarter: string, state: string }?,
	toolkit: { [string]: number },
	decoyAt: number,
	skippable: boolean,
}

local view: View
local function fresh(): View
	return {
		phase = "none",
		ends = 0,
		count = 0,
		capacity = Plan.CAPACITY,
		start = 0,
		clues = {},
		partial = string.rep("_", Plan.CODE_LENGTH),
		ready = false,
		alarm = 0,
		calmsAt = nil,
		meter = 0,
		seen = false,
		total = 0,
		treasure = 0,
		treasureMost = Plan.treasureMost(),
		taken = {},
		points = {},
		key = {},
		wave = 0,
		waves = Plan.WAVES,
		lock = nil,
		toolkit = {},
		decoyAt = -math.huge,
		skippable = false,
	}
end
view = fresh()

local parts: { [string]: any } = {}
local conns: { RBXScriptConnection } = {}
local mounted = false
local bannerUntil = 0
local noticeUntil = 0

local function now(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.time()
end

local function ask(request: { [string]: any }): { [string]: any }?
	local ok, r = pcall(function()
		return Remotes.func("AttractionAsk"):InvokeServer(request)
	end)
	return if ok and type(r) == "table" then r else nil
end
local function act(a: string, what: any?): { [string]: any }?
	return ask({ op = "act", id = "executive", act = a, what = what })
end

local function sight(fn: string, ...: any)
	local s = ExecutiveHud.sight
	if s and type(s[fn]) == "function" then
		pcall(s[fn], ...)
	end
end

local function corner(f: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = f
end
local function stroke(f: GuiObject, colour: Color3, t: number): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = colour
	s.Transparency = t
	s.Thickness = 1
	s.Parent = f
	return s
end
local function blank(parent: Instance, name: string, size: UDim2): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = size
	f.Parent = parent
	return f
end
local function glass(parent: Instance, name: string, size: UDim2, edge: Color3): Frame
	local f = blank(parent, name, size)
	f.BackgroundTransparency = 0.06
	f.BackgroundColor3 = GLASS
	corner(f, 12)
	stroke(f, edge, 0.45)
	return f
end

local function roomName(id: string): string
	local r = Plan.roomById[id]
	return if r then r.name else id
end

---------------------------------------------------------------------------------------------------
-- What the card says, by the phase
---------------------------------------------------------------------------------------------------
local function left(): number
	return math.max(0, view.ends - now())
end

local function cardWords(): (string, string, string)
	local p = view.phase
	if p == "waiting" then
		return string.format("You're in · %d / %d aboard", view.count, view.capacity), "Waiting in the lift lobby", "The lift goes down in " .. Plan.clock(view.start - now()) .. ". Leaving gives up your place."
	elseif p == "descent" then
		return "The private lift · descending", "Down to the vault level", "The doors open on the Grand Hall."
	elseif p == "hall" then
		return "The Grand Hall · " .. Plan.clock(left()), "The maze opens in a moment", "Seven rooms beyond the gate, a clue in each. Stay out of the red light."
	elseif p == "maze" then
		local found = 0
		for _, c in view.clues do
			if c.found then
				found += 1
			end
		end
		if view.ready then
			return "The maze · " .. Plan.clock(left()) .. " left", "The code is complete", "To the vault door at the end of the corridor: type it at a keypad."
		end
		return "The maze · " .. Plan.clock(left()) .. " left", string.format("Find the seven clues (%d / 7)", found), "Each room holds part of the vault's ten-digit code. Stay out of the red light."
	elseif p == "treasure" then
		return "His treasury · " .. Plan.clock(left()) .. " left", "Take what you can", "Every piece is yours alone: nobody can take what you find. Some are hidden."
	elseif p == "toLift" then
		return "Make for the lift · " .. Plan.clock(left()), "To the lift at the back of the Suite", "Your treasure is already paid."
	elseif p == "surprise" then
		return "The lift", "He's here", ""
	elseif p == "showdown" then
		return "The showdown · " .. Plan.clock(left()), "Take back the house", ""
	elseif p == "won" then
		return "He's beaten", "Well played", "The lift is yours."
	elseif p == "extract" then
		return "Extraction · " .. Plan.clock(left()), "Into the lift", "Walk into the lift to finish the heist and be paid for it."
	elseif p == "ending" then
		return "The heist is over", "Your report", ""
	end
	return "The Executive Suite", "The hourly heist", ""
end

-- The showdown's objectives, one under another.
local function objectives(): { { string } }
	local out = {}
	for _, pt in Plan.Points do
		local st = view.points[pt.id] or { progress = 0, taken = false }
		local locked = view.lock ~= nil and view.lock.state == "locked" and view.lock.quarter == Plan.quarterOf(pt.at)
		table.insert(out, {
			"Secure control point " .. pt.id .. " — " .. pt.name,
			if st.taken then "done" elseif locked then "locked" elseif st.progress > 0 then "active" else "open",
			if st.taken then "" elseif locked then "LOCKED" elseif st.progress > 0 then string.format("%d%%", math.floor(st.progress * 100)) else "",
		})
	end
	local k = view.key.state or "locked"
	table.insert(out, { "Seize the master key from his desk", if k == "carried" or k == "delivered" then "done" elseif k == "desk" or k == "dropped" then "active" else "locked", if k == "dropped" then "DROPPED" else "" })
	table.insert(out, { "Carry it to the lift", if k == "delivered" then "done" elseif k == "carried" then "active" else "locked", if k == "carried" and view.key.carrier then string.upper(tostring(view.key.carrier)) else "" })
	return out
end

local function drawCard()
	local c = parts.card :: Frame?
	if not c then
		return
	end
	local a, b, line = cardWords()
	parts.title.Text = string.upper(a)
	parts.head.Text = b
	parts.line.Text = line
	parts.line.Visible = line ~= ""
	local rows = parts.rows :: Frame
	for _, r in rows:GetChildren() do
		if r:IsA("Frame") then
			r:Destroy()
		end
	end
	local h = 0
	if view.phase == "showdown" then
		-- (A phone shows what's still to do, so the card stays clear of the banners above it.)
		local list = objectives()
		if Root.phone() then
			local open = {}
			for _, o in list do
				if o[2] ~= "done" then
					table.insert(open, o)
				end
			end
			list = open
		end
		for i, o in list do
			local row = blank(rows, "Objective" .. i, UDim2.new(1, 0, 0, 24))
			row.LayoutOrder = i
			local state = o[2]
			if state == "active" then
				row.BackgroundTransparency = 0.5
				row.BackgroundColor3 = TILE
				corner(row, 6)
				stroke(row, GOLD, 0.5)
			end
			local dot = blank(row, "Dot", UDim2.fromOffset(10, 10))
			dot.AnchorPoint = Vector2.new(0, 0.5)
			dot.Position = UDim2.new(0, 6, 0.5, 0)
			dot.BackgroundTransparency = if state == "done" then 0 else 1
			dot.BackgroundColor3 = EMERALD
			corner(dot, 5)
			stroke(dot, if state == "locked" then Color3.fromRGB(90, 90, 96) elseif state == "done" then EMERALD else GOLD, 0.2)
			Theme.text(row, o[1], 12, "bodyMedium", { Name = "Words", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 22, 0.5, 0), Size = UDim2.new(1, -78, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if state == "locked" then Color3.fromRGB(110, 110, 118) else C.bone, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
			Theme.text(row, o[3], 11, "caps", { Name = "State", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.new(0, 56, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = if state == "locked" then RUBY else GOLD })
			h += 26
		end
	end
	rows.Size = UDim2.new(1, 0, 0, h)
	rows.Visible = h > 0
	-- (The showdown's objectives get the Figma's wider card: each read in full.)
	local wide = view.phase == "showdown"
	local w = if Root.phone() then (if wide then 460 else 300) else (if wide then 400 else CARD_W)
	-- (Build 122) As tall as its words: the line under the heading wraps to as many rows as it
	-- needs (it ran out of the card's foot when it was longer than two), and so does the heading.
	local function linesOf(text: string, px: number, perChar: number): number
		if text == "" then
			return 0
		end
		local inner = w - 28
		local lines = 0
		for _, para in string.split(text, "\n") do
			lines += math.max(1, math.ceil(#para * px * perChar / inner))
		end
		return lines
	end
	-- (Build 136) Measured, wrapped to the card's width at the size the screen draws them (the
	-- estimate from the letters' count came up a line short on longer lines: "Stay out of the red
	-- light." ran out under the card's foot).
	local inner = w - 28
	local headH = if b == "" then 19 else math.max(19, Theme.measureAs(b, 15, "bodyBold", inner).Y + 2, linesOf(b, 15, 0.56) * 19)
	local lineH = if line == "" then 0 else math.max(Theme.measureAs(line, 12, "body", inner).Y + 2, linesOf(line, 12, 0.54) * 16)
	parts.head.Size = UDim2.new(1, 0, 0, headH)
	parts.head.TextWrapped = true
	parts.line.Size = UDim2.new(1, 0, 0, lineH)
	parts.line.TextWrapped = true
	local base = 17 + 3 + headH + (if line ~= "" then 3 + lineH else 0)
	c.Size = UDim2.fromOffset(w, base + (if h > 0 then h + 3 else 0) + 17)
	HudCard.place(c, 160)
end

---------------------------------------------------------------------------------------------------
-- The tracker: seven pips, ten slots
---------------------------------------------------------------------------------------------------
local function drawTracker()
	local t = parts.tracker :: Frame?
	if not t then
		return
	end
	local show = view.phase == "maze" or view.phase == "hall"
	t.Visible = show
	if not show then
		return
	end
	local found, digits = 0, 0
	for n = 1, #Plan.Clues do
		local c = view.clues[n]
		local pip = parts.pips[n] :: Frame
		local isFound = c ~= nil and c.found
		if isFound then
			found += 1
			digits += Plan.Clues[n].digits
		end
		pip.BackgroundColor3 = if isFound then Color3.fromRGB(40, 34, 22) else TILE
		pip.BackgroundTransparency = if isFound then 0.05 else 0.3
		local edge = pip:FindFirstChildOfClass("UIStroke")
		if edge then
			edge.Color = if isFound then GOLD else Color3.fromRGB(70, 70, 78)
			edge.Transparency = if isFound then 0.15 else 0.5
		end
		local d = pip:FindFirstChild("Digits") :: TextLabel
		d.Text = if isFound and c.digits then (c.digits :: string) else string.rep("_", Plan.Clues[n].digits)
		d.TextColor3 = if isFound then C.bone else Color3.fromRGB(110, 110, 118)
	end
	parts.trackerTitle.Text = string.format("CLUES %d / 7  ·  DIGITS %d / 10", found, digits)
	for i = 1, Plan.CODE_LENGTH do
		local ch = string.sub(view.partial, i, i)
		local slot = parts.slots[i] :: TextLabel
		slot.Text = if ch == "_" then "·" else ch
		slot.TextColor3 = if ch == "_" then Color3.fromRGB(90, 90, 98) else C.bone
		local e = slot:FindFirstChildOfClass("UIStroke")
		if e then
			e.Transparency = if ch == "_" then 0.8 else 0.3
		end
	end
end

local function drawTreasure()
	local t = parts.treasure :: Frame?
	if not t then
		return
	end
	local show = view.phase == "treasure" or view.phase == "toLift"
	t.Visible = show
	if not show then
		return
	end
	parts.treasureTitle.Text = if view.phase == "treasure" then "HIS TREASURY  ·  " .. Plan.clock(left()) .. " LEFT" else "HIS TREASURY  ·  MAKE FOR THE LIFT"
	parts.treasureAmount.Text = string.format("%s / %s", Rules.format(view.treasure), Rules.format(view.treasureMost))
	parts.treasureFill.Size = UDim2.new(math.clamp(view.treasure / math.max(1, view.treasureMost), 0, 1), 0, 1, 0)
end

local function drawMeter()
	local m = parts.meter :: Frame?
	if not m then
		return
	end
	local show = view.phase == "maze" and (view.meter > 0.01 or view.seen)
	m.Visible = show
	if not show then
		return
	end
	parts.meterFill.Size = UDim2.new(math.clamp(view.meter, 0, 1), 0, 1, 0)
	parts.meterTitle.Text = if view.seen then "● CAMERA · SEEN" else "○ CAMERA · CLEAR"
	parts.meterTitle.TextColor3 = if view.seen then RUBY else C.smoke
	parts.meterLine.Text = if view.seen then "Get out of the red light" else "Draining while you're out of sight"
end

local function drawChip()
	local k = parts.chip :: Frame?
	if not k then
		return
	end
	local st = view.key.state
	local show = view.phase == "showdown" and (st == "desk" or st == "carried" or st == "dropped")
	k.Visible = show
	if not show then
		return
	end
	parts.chipWords.Text = if st == "carried" then (if view.key.mine then "You carry it: to the lift!" else "Carried by " .. tostring(view.key.carrier or "a guest")) elseif st == "dropped" then "Dropped: pick it up" else "On his desk: take it"
end

local function drawKeys()
	local skip = parts.skipKey :: TextButton?
	if skip then
		skip.Visible = view.phase == "descent" and view.skippable
	end
	local decoy = parts.decoyKey :: TextButton?
	if decoy then
		local owned = (view.toolkit.decoy or 0) > 0
		decoy.Visible = owned and (view.phase == "maze" or view.phase == "showdown")
		local wait = 60 - (now() - view.decoyAt)
		decoy.Text = if wait > 0 then "DECOY · " .. Plan.clock(wait) else "DECOY"
	end
end

local function drawLift()
	local l = parts.lift :: Frame?
	if not l then
		return
	end
	local show = view.phase == "descent"
	l.Visible = show
	if not show then
		return
	end
	local total = Plan.Timing.descent
	local f = math.clamp(1 - left() / total, 0, 1)
	local floor = math.clamp(1 + math.floor(f * 4), 1, 4)
	parts.liftFloor.Text = "▾ B" .. floor
	parts.liftFill.Size = UDim2.new(f, 0, 1, 0)
	parts.liftLine.Text = string.format("%d guests aboard · arriving in %s", view.count, Plan.clock(left()))
end

local function draw()
	if not mounted then
		return
	end
	drawCard()
	drawTracker()
	drawTreasure()
	drawMeter()
	drawChip()
	drawKeys()
	drawLift()
end
ExecutiveHud.draw = draw

---------------------------------------------------------------------------------------------------
-- Banners and notices
---------------------------------------------------------------------------------------------------
local placeTop: () -> () -- (set below: where the top pieces sit)
local function banner(text: string, line: string?, colour: Color3?, seconds: number?)
	local b = parts.banner :: Frame?
	if not b then
		return
	end
	b.Visible = true
	local edge = b:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Color = colour or RUBY
	end
	b.BackgroundColor3 = (colour or RUBY):Lerp(Color3.new(0, 0, 0), 0.35)
	parts.bannerWords.Text = string.upper(text) .. (if line and line ~= "" then "   " .. line else "")
	bannerUntil = os.clock() + (seconds or 4)
	placeTop()
end
ExecutiveHud.banner = banner

local function notice(title: string, line: string, colour: Color3?, seconds: number?)
	local n = parts.notice :: Frame?
	if not n then
		return
	end
	n.Visible = true
	local edge = n:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Color = colour or RUBY
	end
	parts.noticeTitle.Text = string.upper(title)
	parts.noticeLine.Text = line
	noticeUntil = os.clock() + (seconds or 2.5)
end

-- The Executive steps out of the lift: his name card and his line, letterboxed in ruby.
local surprises = 0
local function surprise(line: string, seconds: number)
	local s = parts.surprise :: Frame?
	if not s then
		return
	end
	s.Visible = true
	parts.surpriseLine.Text = "“" .. line .. "”"
	Sound.play("showDrop", 0.7)
	-- (Build 136) Only this line's own timer puts it away: a second line soon after the first was
	-- cut short by the first one's.
	surprises += 1
	local mine = surprises
	task.delay(seconds, function()
		if parts.surprise == s and surprises == mine then
			s.Visible = false
		end
	end)
end
ExecutiveHud.surprise = surprise

---------------------------------------------------------------------------------------------------
-- The keypad
---------------------------------------------------------------------------------------------------
local KEYPAD = "HeistKeypad"
local typed = ""
local keypadParts: { [string]: any } = {}

local function drawKeypad()
	local slots = keypadParts.slots :: { TextLabel }?
	if not slots then
		return
	end
	for i = 1, Plan.CODE_LENGTH do
		local ch = string.sub(typed, i, i)
		slots[i].Text = ch
		local e = slots[i]:FindFirstChildOfClass("UIStroke")
		if e then
			e.Color = if i == #typed + 1 then GOLD else Color3.fromRGB(80, 80, 88)
			e.Transparency = if i == #typed + 1 then 0.1 else 0.5
		end
	end
	local known = {}
	for i = 1, Plan.CODE_LENGTH do
		local ch = string.sub(view.partial, i, i)
		table.insert(known, if ch == "_" then "_" else ch)
	end
	keypadParts.known.Text = "Recovered: " .. table.concat(known, " ")
end

local function press(ch: string)
	if #typed < Plan.CODE_LENGTH then
		typed ..= ch
		drawKeypad()
	end
end

local function submit()
	if #typed ~= Plan.CODE_LENGTH then
		keypadParts.status.Text = "Ten digits."
		return
	end
	local code = typed
	keypadParts.status.Text = "Checking… the house confirms; nothing opens on the screen's word."
	keypadParts.status.TextColor3 = C.smoke
	task.spawn(function()
		local r = act("code", code)
		if r and r.ok == true then
			keypadParts.status.Text = "Access granted"
			keypadParts.status.TextColor3 = EMERALD
			Sound.play("complete", 0.7)
			task.delay(0.6, function()
				Root.close(KEYPAD)
			end)
		else
			local why = if r and type(r.why) == "string" then r.why else "Not just now."
			keypadParts.status.Text = if why == "Incorrect" then string.format("Incorrect · try again in %d s", Plan.KEYPAD_COOLDOWN) else why
			keypadParts.status.TextColor3 = RUBY
			Sound.wrong()
			typed = ""
			drawKeypad()
			local g = keypadParts.group :: Frame?
			if g and why == "Incorrect" then
				local at = g.Position
				for k = 1, 6 do
					g.Position = at + UDim2.fromOffset(if k % 2 == 0 then -8 else 8, 0)
					task.wait(0.05)
				end
				g.Position = at
			end
		end
	end)
end
ExecutiveHud.submitCode = function(code: string)
	typed = string.sub(string.gsub(code, "%D", ""), 1, Plan.CODE_LENGTH)
	submit()
end

function ExecutiveHud.openKeypad(partial: string?)
	if type(partial) == "string" and #partial == Plan.CODE_LENGTH then
		view.partial = partial
	end
	if Root.isOpen(KEYPAD) then
		drawKeypad()
		return
	end
	typed = ""
	local phone = Root.phone()
	local W = if phone then 460 else 340
	local group = Instance.new("Frame")
	group.Name = KEYPAD
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.Position = UDim2.fromScale(0.5, 0.5)
	group.Size = UDim2.fromOffset(W, if phone then math.min(540, Root.size().Y - 16) else 430)
	group.BackgroundColor3 = GLASS
	group.BackgroundTransparency = 0.02
	corner(group, 16)
	stroke(group, GOLD, 0.3)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 16)
	pad.PaddingRight = UDim.new(0, 16)
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.Parent = group
	local list = Theme.list(group, if phone then 6 else 8)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.text(group, "The vault door · high security", 12, "caps", { LayoutOrder = 1, TextColor3 = GOLD })
	local slotRow = blank(group, "Slots", UDim2.new(1, 0, 0, 34))
	slotRow.LayoutOrder = 2
	local sw = math.floor((W - 32 - 9 * 4) / 10)
	local slots: { TextLabel } = {}
	for i = 1, Plan.CODE_LENGTH do
		local s = Instance.new("TextLabel")
		s.Name = "Slot" .. i
		s.Size = UDim2.fromOffset(sw, 34)
		s.Position = UDim2.fromOffset((i - 1) * (sw + 4), 0)
		s.BackgroundColor3 = TILE
		s.BackgroundTransparency = 0.1
		s.FontFace = Brand.Fonts.bodyBold
		s.TextSize = 18
		s.TextColor3 = C.bone
		s.Text = ""
		corner(s, 6)
		stroke(s, Color3.fromRGB(80, 80, 88), 0.5)
		s.Parent = slotRow
		slots[i] = s
	end
	local known = Theme.text(group, "", 12, "body", { Name = "Known", LayoutOrder = 3, TextColor3 = C.smoke })
	local pad2 = blank(group, "Pad", UDim2.new(1, 0, 0, if phone then 4 * 54 + 3 * 6 else 4 * 46 + 3 * 8))
	pad2.LayoutOrder = 4
	local kw = math.floor((W - 32 - 2 * 10) / 3)
	local kh = if phone then 54 else 46
	local labels = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "Clear", "0", "Del" }
	for i, label in labels do
		local col = (i - 1) % 3
		local row = math.floor((i - 1) / 3)
		local key = Theme.key(pad2, label, false, function()
			if label == "Clear" then
				typed = ""
				drawKeypad()
			elseif label == "Del" then
				typed = string.sub(typed, 1, math.max(0, #typed - 1))
				drawKeypad()
			else
				press(label)
			end
		end, kw)
		key.Name = "Digit_" .. (if label == "Del" then "Back" else label)
		key.Size = UDim2.fromOffset(kw, kh)
		key.Position = UDim2.fromOffset(col * (kw + 10), row * (kh + (if phone then 6 else 8)))
	end
	local row = blank(group, "Row", UDim2.new(1, 0, 0, 44))
	row.LayoutOrder = 5
	Theme.list(row, 8, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(row, "Fill recovered", false, function()
		local out = {}
		for i = 1, Plan.CODE_LENGTH do
			local ch = string.sub(view.partial, i, i)
			if ch == "_" then
				break
			end
			table.insert(out, ch)
		end
		typed = table.concat(out)
		drawKeypad()
	end, math.floor((W - 40) * 0.45)).LayoutOrder = 1
	Theme.key(row, "Enter code", true, submit, math.floor((W - 40) * 0.55)).LayoutOrder = 2
	local status = Theme.text(group, "Type or tap: the digits you've recovered fill in with one tap.", 11, "body", { Name = "Status", LayoutOrder = 6, TextColor3 = C.smoke })
	keypadParts = { slots = slots, known = known, status = status, group = group }
	drawKeypad()
	group.Parent = Root.panels
	Root.open(KEYPAD, group, function()
		keypadParts = {}
	end)
end

function ExecutiveHud.keypadOpen(): boolean
	return Root.isOpen(KEYPAD)
end

---------------------------------------------------------------------------------------------------
-- Building the screen
---------------------------------------------------------------------------------------------------
placeTop = function()
	local top = math.max(Root.topClear("HeistPill", true), 54) + 8
	for _, name in { "tracker", "treasure", "lift" } do
		local f = parts[name] :: Frame?
		if f then
			f.Position = UDim2.new(0.5, 0, 0, top)
		end
	end
	local b = parts.banner :: Frame?
	if b then
		local under = 0
		for _, name in { "tracker", "treasure", "lift" } do
			local f = parts[name] :: Frame?
			if f and f.Visible then
				under = math.max(under, f.Size.Y.Offset)
			end
		end
		-- (On a phone the card down the left reaches up this far: the banner moves clear of it.)
		local shift = 0
		local card = parts.card :: Frame?
		if Root.phone() and card and card.Visible then
			local size = Root.size()
			local half = b.Size.X.Offset / 2
			local reach = card.Position.X.Offset + card.Size.X.Offset + 10
			shift = math.clamp(reach + half - size.X / 2, 0, math.max(0, size.X / 2 - half - 10))
		end
		b.Position = UDim2.new(0.5, shift, 0, top + under + 10)
	end
	local chip = parts.chip :: Frame?
	if chip then
		chip.Position = UDim2.new(1, -16, 0, math.max(Root.rightTop, 58) + 8)
	end
	local keys = parts.keys :: Frame?
	if keys then
		keys.Position = UDim2.new(0.5, 0, 1, -(14 + Root.bottomClear()))
	end
end

local function build()
	local hud = Root.hud
	local phone = Root.phone()
	-- The card.
	local c = Instance.new("Frame")
	c.Name = "HeistCard"
	c.Size = UDim2.fromOffset(CARD_W, 110)
	c.Parent = hud
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 16)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingTop = UDim.new(0, 9)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = c
	HudCard.style(c, RUBY)
	local list = Theme.list(c, 3)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	parts.title = Theme.text(c, "", 11, "caps", { Name = "Title", LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD })
	parts.head = Theme.text(c, "", 15, "bodyBold", { Name = "Head", LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.bone })
	parts.line = Theme.text(c, "", 12, "body", { Name = "Line", LayoutOrder = 3, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.smoke })
	local rows = blank(c, "Objectives", UDim2.new(1, 0, 0, 0))
	rows.LayoutOrder = 4
	Theme.list(rows, 2)
	parts.rows = rows
	parts.card = c

	-- The tracker.
	-- (Figma "Maze HUD": seven pips, each its diamond, its digits and its room on three lines.)
	local pw = if phone then 46 else 84
	local ph = if phone then 44 else 68
	local tw = 7 * pw + 6 * 6 + 20
	local tracker = glass(hud, "HeistTracker", UDim2.fromOffset(tw, ph + 66), GOLD)
	tracker.AnchorPoint = Vector2.new(0.5, 0)
	tracker.Visible = false
	parts.trackerTitle = Theme.text(tracker, "", 11, "caps", { Name = "Title", Position = UDim2.fromOffset(0, 6), TextColor3 = GOLD })
	parts.pips = {}
	for n, clue in Plan.Clues do
		local pip = blank(tracker, "Pip" .. n, UDim2.fromOffset(pw, ph))
		pip.Position = UDim2.fromOffset(10 + (n - 1) * (pw + 6), 26)
		pip.BackgroundTransparency = 0.3
		pip.BackgroundColor3 = TILE
		corner(pip, 8)
		stroke(pip, Color3.fromRGB(70, 70, 78), 0.5)
		if not phone then
			Theme.text(pip, Plan.roomById[clue.room].glyph, 12, "body", { Name = "Glyph", Position = UDim2.fromOffset(0, 3) })
		end
		Theme.text(pip, "", if phone then 14 else 17, "bodyBold", { Name = "Digits", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, if phone then 0.5 else 0.47) })
		if not phone then
			-- (Its room's name, shrunk to fit the pip rather than cut short.)
			local room = Instance.new("TextLabel")
			room.Name = "Room"
			room.BackgroundTransparency = 1
			room.AnchorPoint = Vector2.new(0.5, 1)
			room.Position = UDim2.new(0.5, 0, 1, -5)
			room.Size = UDim2.new(1, -8, 0, 12)
			room.FontFace = Brand.Fonts.bodyBold
			room.Text = string.upper(clue.room)
			room.TextColor3 = C.smoke
			room.TextScaled = true
			local most = Instance.new("UITextSizeConstraint")
			most.MaxTextSize = 11
			most.MinTextSize = 7
			most.Parent = room
			room.Parent = pip
		end
		parts.pips[n] = pip
	end
	parts.slots = {}
	local sw = if phone then 16 else 20
	local codeW = Plan.CODE_LENGTH * sw + (Plan.CODE_LENGTH - 1) * 4
	for i = 1, Plan.CODE_LENGTH do
		local s = Instance.new("TextLabel")
		s.Name = "Code" .. i
		s.Size = UDim2.fromOffset(sw, 24)
		s.Position = UDim2.fromOffset(math.floor((tw - codeW) / 2) + (i - 1) * (sw + 4), ph + 34)
		s.BackgroundColor3 = TILE
		s.BackgroundTransparency = 0.2
		s.FontFace = Brand.Fonts.bodyBold
		s.TextSize = if phone then 13 else 15
		s.TextColor3 = C.bone
		s.Text = "·"
		corner(s, 5)
		stroke(s, GOLD, 0.8)
		s.Parent = tracker
		parts.slots[i] = s
	end
	parts.tracker = tracker

	-- His treasury.
	local tr = glass(hud, "HeistTreasury", UDim2.fromOffset(if phone then 280 else 320, 76), GOLD)
	tr.AnchorPoint = Vector2.new(0.5, 0)
	tr.Visible = false
	parts.treasureTitle = Theme.text(tr, "", 11, "caps", { Name = "Title", Position = UDim2.fromOffset(0, 8), TextColor3 = GOLD })
	parts.treasureAmount = Theme.text(tr, "", 20, "bodyBold", { Name = "Amount", Position = UDim2.fromOffset(0, 24), TextColor3 = C.bone })
	local bar = blank(tr, "Bar", UDim2.new(1, -32, 0, 5))
	bar.Position = UDim2.new(0, 16, 1, -14)
	bar.BackgroundTransparency = 0.2
	bar.BackgroundColor3 = Color3.fromRGB(50, 50, 56)
	corner(bar, 3)
	local fill = blank(bar, "Fill", UDim2.new(0, 0, 1, 0))
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = GOLD
	corner(fill, 3)
	parts.treasureFill = fill
	parts.treasure = tr

	-- The lift's display.
	local lift = glass(hud, "HeistLift", UDim2.fromOffset(if phone then 260 else 300, 118), GOLD)
	lift.AnchorPoint = Vector2.new(0.5, 0)
	lift.Visible = false
	Theme.text(lift, "Private lift · descending", 11, "caps", { Position = UDim2.fromOffset(0, 10), TextColor3 = GOLD })
	parts.liftFloor = Theme.text(lift, "▾ B1", 34, "display", { Name = "Floor", Position = UDim2.fromOffset(0, 26) })
	Theme.text(lift, "The vault level", 12, "caps", { Position = UDim2.fromOffset(0, 66), TextColor3 = C.bone })
	local lb = blank(lift, "Bar", UDim2.new(1, -40, 0, 4))
	lb.Position = UDim2.new(0, 20, 0, 86)
	lb.BackgroundTransparency = 0.2
	lb.BackgroundColor3 = Color3.fromRGB(50, 50, 56)
	corner(lb, 2)
	local lf = blank(lb, "Fill", UDim2.new(0, 0, 1, 0))
	lf.BackgroundTransparency = 0
	lf.BackgroundColor3 = GOLD
	corner(lf, 2)
	parts.liftFill = lf
	parts.liftLine = Theme.text(lift, "", 11, "body", { Name = "Line", Position = UDim2.fromOffset(0, 96), TextColor3 = C.smoke })
	parts.lift = lift

	-- The meter.
	local meter = glass(hud, "HeistMeter", UDim2.fromOffset(if phone then 250 else 200, if phone then 86 else 62), RUBY)
	meter.AnchorPoint = Vector2.new(1, 0.5)
	meter.Position = UDim2.new(1, -16, 0.42, 0)
	meter.Visible = false
	parts.meterTitle = Theme.text(meter, "", 11, "caps", { Name = "Title", Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 0), TextXAlignment = Enum.TextXAlignment.Left })
	local mb = blank(meter, "Bar", UDim2.new(1, -24, 0, 6))
	mb.Position = UDim2.fromOffset(12, if phone then 36 else 28)
	mb.BackgroundTransparency = 0.2
	mb.BackgroundColor3 = Color3.fromRGB(50, 40, 44)
	corner(mb, 3)
	local mf = blank(mb, "Fill", UDim2.new(0, 0, 1, 0))
	mf.BackgroundTransparency = 0
	mf.BackgroundColor3 = RUBY
	corner(mf, 3)
	parts.meterFill = mf
	parts.meterLine = Theme.text(meter, "", 11, "body", { Name = "Line", Position = UDim2.fromOffset(12, if phone then 50 else 40), Size = UDim2.new(1, -24, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.smoke })
	parts.meter = meter

	-- The banner (alarm, wave, lockdown, scan).
	local ban = blank(hud, "HeistBanner", UDim2.fromOffset(if phone then 520 else 520, if phone then 64 else 44))
	ban.AnchorPoint = Vector2.new(0.5, 0)
	ban.BackgroundTransparency = 0.05
	ban.BackgroundColor3 = RUBY
	ban.Visible = false
	corner(ban, 10)
	stroke(ban, RUBY, 0.1)
	-- (Build 122) Its words wrap and shrink to fit the banner: they ran off its end.
	local bw = Theme.text(ban, "", 12, "bodyBold", { Name = "Words", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -24, 1, -6), TextColor3 = C.bone, TextWrapped = true, TextScaled = true })
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = if phone then 16 else 13
	fit.MinTextSize = 8
	fit.Parent = bw
	parts.bannerWords = bw
	parts.banner = ban

	-- A notice in the middle (tagged).
	local nt = glass(hud, "HeistNotice", UDim2.fromOffset(if phone then 300 else 340, 66), RUBY)
	nt.AnchorPoint = Vector2.new(0.5, 0.5)
	nt.Position = UDim2.fromScale(0.5, 0.62)
	nt.Visible = false
	parts.noticeTitle = Theme.text(nt, "", 15, "bodyBold", { Name = "Title", Position = UDim2.fromOffset(0, 10) })
	parts.noticeLine = Theme.text(nt, "", 12, "body", { Name = "Line", Position = UDim2.fromOffset(0, 36), TextColor3 = C.smoke })
	parts.notice = nt

	-- The master key's chip (top right).
	local chip = glass(hud, "HeistKeyChip", UDim2.fromOffset(200, 46), GOLD)
	chip.AnchorPoint = Vector2.new(1, 0)
	chip.Visible = false
	Theme.text(chip, "🗝 Master key", 11, "caps", { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD })
	parts.chipWords = Theme.text(chip, "", 12, "bodyMedium", { Name = "Words", Position = UDim2.fromOffset(12, 23), Size = UDim2.new(1, -24, 0, 0), TextXAlignment = Enum.TextXAlignment.Left })
	parts.chip = chip

	-- The surprise: ruby bands and his name card.
	local sp = blank(hud, "HeistSurprise", UDim2.fromScale(1, 1))
	sp.Visible = false
	sp.ZIndex = 20
	for _, top in { true, false } do
		local band = blank(sp, if top then "BandTop" else "BandFoot", UDim2.new(1, 0, 0.13, 0))
		band.AnchorPoint = Vector2.new(0, if top then 0 else 1)
		band.Position = UDim2.fromScale(0, if top then 0 else 1)
		band.BackgroundTransparency = 0
		band.BackgroundColor3 = Color3.new(0, 0, 0)
		band.ZIndex = 20
	end
	local name = blank(sp, "NameCard", UDim2.fromOffset(if phone then 300 else 380, 84))
	name.AnchorPoint = Vector2.new(0, 0.5)
	name.Position = UDim2.new(0, if phone then 24 else 60, 0.5, -30)
	name.BackgroundTransparency = 0.08
	name.BackgroundColor3 = Color3.fromRGB(60, 14, 24)
	name.ZIndex = 21
	corner(name, 6)
	Theme.text(name, "The house's owner · chairman of everything", 11, "caps", { Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -24, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, ZIndex = 22 })
	Theme.text(name, "The Executive", 30, "display", { Position = UDim2.fromOffset(16, 32), Size = UDim2.new(1, -24, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
	parts.surpriseLine = Theme.text(sp, "", 18, "italic", { Name = "Line", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 46), Size = UDim2.new(0.8, 0, 0, 0), TextColor3 = C.bone, ZIndex = 22 })
	parts.surprise = sp

	-- The keys along the foot: Leave, Skip ride, Decoy.
	local k = blank(hud, "HeistKeys", UDim2.fromOffset(440, 44))
	k.AnchorPoint = Vector2.new(0.5, 1)
	Theme.list(k, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(k, "Leave", false, function()
		task.spawn(function()
			local r = ask({ op = "home" })
			if r and r.ok ~= true and type(r.why) == "string" then
				Toast.show("Not just now", r.why, 3)
			end
		end)
	end, 120).LayoutOrder = 1
	local skip = Theme.key(k, "Skip ride", false, function()
		task.spawn(function()
			local r = act("skip")
			if r and r.ok ~= true and type(r.why) == "string" then
				Toast.show("Not just now", r.why, 3)
			end
		end)
	end, 140)
	skip.LayoutOrder = 2
	skip.Visible = false
	parts.skipKey = skip
	local decoy = Theme.key(k, "Decoy", false, function()
		task.spawn(function()
			local r = act("decoy")
			if r and r.ok == true then
				view.decoyAt = now()
			elseif r and type(r.why) == "string" then
				Toast.show("Not just now", r.why, 3)
			end
		end)
	end, 140)
	decoy.LayoutOrder = 3
	decoy.Visible = false
	parts.decoyKey = decoy
	parts.keys = k
	placeTop()
end

function ExecutiveHud.mounted(): boolean
	return mounted
end

function ExecutiveHud.view(): View
	return view
end

function ExecutiveHud.mount()
	if mounted then
		return
	end
	mounted = true
	view = fresh()
	build()
	draw()
	table.insert(conns, Root.TopChanged:Connect(placeTop))
	local tick = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt: number)
		tick += dt
		if tick < 0.25 then
			return
		end
		tick = 0
		local b = parts.banner :: Frame?
		if b and b.Visible and os.clock() > bannerUntil then
			b.Visible = false
		end
		local n = parts.notice :: Frame?
		if n and n.Visible and os.clock() > noticeUntil then
			n.Visible = false
		end
		draw()
		placeTop()
	end))
	-- (Typing the code: digits, Backspace and Enter while the keypad is up.)
	table.insert(conns, UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or not Root.isOpen(KEYPAD) or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		local name = input.KeyCode.Name
		local digits = { Zero = "0", One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9", KeypadZero = "0", KeypadOne = "1", KeypadTwo = "2", KeypadThree = "3", KeypadFour = "4", KeypadFive = "5", KeypadSix = "6", KeypadSeven = "7", KeypadEight = "8", KeypadNine = "9" }
		if digits[name] then
			press(digits[name])
		elseif name == "Backspace" then
			typed = string.sub(typed, 1, math.max(0, #typed - 1))
			drawKeypad()
		elseif name == "Return" or name == "KeypadEnter" then
			submit()
		end
	end))
	-- The server's word on where the heist is (then kept up by what it sends).
	task.spawn(function()
		local r = ask({ op = "state", id = "executive" })
		if r and r.op == "heist" and mounted then
			ExecutiveHud.on(r)
		end
	end)
end

function ExecutiveHud.unmount()
	if not mounted then
		return
	end
	mounted = false
	for _, c in conns do
		c:Disconnect()
	end
	conns = {}
	for key, p in parts do
		if typeof(p) == "Instance" and (p :: Instance):IsA("GuiObject") and (p :: Instance).Parent == Root.hud then
			(p :: Instance):Destroy()
		end
		local _ = key
	end
	parts = {}
	if Root.isOpen(KEYPAD) then
		Root.close(KEYPAD)
	end
	Sound.setMood(nil)
	sight("reset")
	view = fresh()
end

-- The treasure this guest has taken: its prompt put away on this screen.
local function hideTaken(id: string)
	for _, p in CollectionService:GetTagged("AttractionPrompt") do
		if p:IsA("ProximityPrompt") and p:GetAttribute("HeistTreasure") == id then
			p.Enabled = false
		end
	end
end

---------------------------------------------------------------------------------------------------
-- What the server says
---------------------------------------------------------------------------------------------------
function ExecutiveHud.on(m: { [string]: any })
	if not mounted then
		if m.op == "results" then
			HeistResults.show(m)
		end
		return
	end
	local op = m.op
	if op == "heist" then
		if type(m.phase) == "string" and m.phase ~= "none" then
			view.phase = m.phase
		end
		view.ends = tonumber(m.ends) or view.ends
		view.count = tonumber(m.count) or view.count
		view.capacity = tonumber(m.capacity) or view.capacity
		view.start = tonumber(m.event) or view.start
		if type(m.clues) == "table" then
			for n = 1, #Plan.Clues do
				local c = (m.clues :: any)[n]
				if type(c) == "table" then
					view.clues[n] = { found = c.found == true, digits = c.digits, by = c.by, mine = c.mine }
				end
			end
		end
		if type(m.partial) == "string" then
			view.partial = m.partial
		end
		view.ready = m.ready == true
		view.alarm = tonumber(m.alarm) or view.alarm
		view.total = tonumber(m.total) or view.total
		if type(m.ledger) == "table" then
			view.treasure = tonumber((m.ledger :: any).treasure) or view.treasure
		end
		view.treasureMost = tonumber(m.treasureMost) or view.treasureMost
		if type(m.taken) == "table" then
			for _, id in m.taken :: { any } do
				if type(id) == "string" and not view.taken[id] then
					view.taken[id] = true
					hideTaken(id)
				end
			end
		end
		if type(m.points) == "table" then
			view.points = m.points :: any
		end
		if type(m.key) == "table" then
			view.key = m.key :: any
		end
		view.wave = tonumber(m.wave) or view.wave
		view.lock = if type(m.lock) == "table" then m.lock :: any else nil
		if type(m.toolkit) == "table" then
			view.toolkit = m.toolkit :: any
		end
		sight("status", view)
	elseif op == "joined" then
		view.phase = "waiting"
		view.start = tonumber(m.start) or view.start
		view.count = tonumber(m.count) or view.count
		view.capacity = tonumber(m.capacity) or view.capacity
	elseif op == "phase" then
		view.phase = tostring(m.phase or view.phase)
		view.ends = tonumber(m.ends) or view.ends
		if view.phase ~= "showdown" and view.phase ~= "surprise" and view.alarm <= 0 then
			Sound.setMood(nil)
		end
	elseif op == "descent" then
		view.phase = "descent"
		view.skippable = m.skippable == true
		view.count = tonumber(m.guests) or view.count
		Sound.play("enter", 0.6)
	elseif op == "skipped" then
		view.skippable = false
		view.phase = "hall"
	elseif op == "maze" then
		banner("The maze is open", "Seven rooms, seven clues. Stay out of the red light.", GOLD, 5)
	elseif op == "meter" then
		view.meter = tonumber(m.value) or 0
		view.seen = m.seen == true
	elseif op == "clue" then
		local n = tonumber(m.n)
		if n then
			view.clues[n] = { found = true, digits = m.digits, by = m.by }
		end
		if type(m.partial) == "string" then
			view.partial = m.partial
		end
		view.ready = m.ready == true
		local c = if n then Plan.Clues[n] else nil
		if c and n and m.tip == true then
			-- (Build 133) A tip from the inside: a slow group's help, said plainly.
			banner("A tip from the inside", string.format("Clue %d · %s: %s. One fewer room to search.", n, roomName(c.room), tostring(m.digits or "")), GOLD, 5)
		elseif c and n then
			Toast.show(string.format("Clue %d of 7 · %s", n, roomName(c.room)), string.format("%s · found by %s", tostring(m.digits or ""), tostring(m.by or "a guest")), 3)
		end
		Sound.play("found", 0.6)
		if view.ready then
			banner("The code is complete", "To the vault door: type it at a keypad.", GOLD, 6)
		end
		if Root.isOpen(KEYPAD) then
			drawKeypad()
		end
	elseif op == "valve" then
		Toast.show(string.format("Valve %d of %d", tonumber(m.open) or 0, tonumber(m.of) or 3), "Turned by " .. tostring(m.by or "a guest") .. ".", 2)
	elseif op == "alarm" then
		view.alarm = tonumber(m.level) or 0
		view.calmsAt = tonumber(m.calmsAt)
		if view.alarm > 0 then
			local calms = view.calmsAt
			banner(string.format("⚠ Alarm · level %d", view.alarm), "Two more patrols are in the maze." .. (if calms then " It calms in " .. Plan.clock(calms - now()) .. "." else ""), RUBY, 6)
			Sound.setMood("alarm")
			Sound.play("low", 0.7)
		else
			banner("The alarm has calmed", "", GOLD, 3)
			Sound.setMood(nil)
		end
	elseif op == "spotted" then
		banner("A guard has seen you", "Break his line of sight: you're quicker than he is.", RUBY, 3)
	elseif op == "evaded" then
		Toast.show("Lost him", "The guard's gone back to his round.", 2)
	elseif op == "tagged" then
		local inSuite = m.where == "suite"
		notice("Escorted out of the room", if inSuite then "Back at the Suite's entrance. Everything you've earned is kept." else "Back at the Grand Hall checkpoint. Your clues are kept.", RUBY, 2.8)
		Sound.play("drop", 0.6)
		view.meter = 0
	elseif op == "shrugged" then
		Toast.show("The Mirror Coat", string.format("A guard's tag, shrugged off (%d left this heist).", tonumber(m.left) or 0), 3)
	elseif op == "laser" then
		banner("Laser tripped", "The gate's on: wait for it to go dark.", RUBY, 2)
	elseif op == "compass" then
		sight("compass", m.room, tonumber(m.seconds) or 8)
	elseif op == "decoy" then
		sight("decoy", m.at, tonumber(m.seconds) or 6)
	elseif op == "keypad" then
		ExecutiveHud.openKeypad(m.partial)
	elseif op == "vault" then
		view.phase = "treasure"
		view.ends = tonumber(m.treasureEnds) or view.ends
		view.treasureMost = tonumber(m.most) or view.treasureMost
		banner("Access granted", "The vault is open: his treasury, each guest's own.", EMERALD, 5)
		Sound.play("complete", 0.8)
		Sound.setMood(nil)
		if Root.isOpen(KEYPAD) then
			Root.close(KEYPAD)
		end
	elseif op == "paid" then
		view.total = tonumber(m.total) or view.total
		if m.category == "treasure" then
			-- (Counted from the server's own figure for the piece: see "treasure".)
		end
	elseif op == "treasure" then
		local id = tostring(m.id or "")
		view.taken[id] = true
		view.treasure = tonumber(m.total) or view.treasure
		view.treasureMost = tonumber(m.most) or view.treasureMost
		hideTaken(id)
		Toast.show(tostring(m.name or "His treasure"), string.format("+%s Gilt", Rules.format(tonumber(m.gilt) or 0)), 2.5)
		Sound.play("pickup", 0.7)
	elseif op == "toLift" then
		view.phase = "toLift"
		view.ends = tonumber(m.ends) or view.ends
		banner("Make for the lift", "At the back of the Suite. Your treasure is already paid.", GOLD, 5)
	elseif op == "surprise" then
		view.phase = "surprise"
		surprise(tostring(m.line or Plan.Lines.surprise), tonumber(m.seconds) or Plan.Timing.surprise)
	elseif op == "showdown" then
		view.phase = "showdown"
		view.ends = tonumber(m.ends) or view.ends
		Sound.setMood("boss")
		banner("The showdown", tostring(m.line or Plan.Lines.showdown), RUBY, 5)
	elseif op == "scan" then
		if m.state == "windup" then
			banner("Scan sweep", "Get behind furniture before the red beam passes.", RUBY, Plan.SCAN_WINDUP + 0.5)
			sight("scan", m)
		else
			sight("scan", nil)
		end
	elseif op == "lockdown" then
		local pt: Plan.Point? = nil
		for _, p in Plan.Points do
			if Plan.quarterOf(p.at) == m.quarter then
				pt = p
			end
		end
		local where = if pt then pt.name else "a quarter"
		if m.state == "warn" then
			banner("Lockdown coming", "Out of " .. where .. " in 3 seconds.", RUBY, 3)
		elseif m.state == "locked" then
			banner("Lockdown · " .. where, "Its point can't be taken for a few seconds.", RUBY, 4)
			view.lock = { quarter = tostring(m.quarter), state = "locked" }
		else
			view.lock = nil
		end
	elseif op == "wave" then
		view.wave = tonumber(m.n) or view.wave
		banner(string.format("Bodyguards · wave %d of %d", view.wave, tonumber(m.of) or Plan.WAVES), "Two more are coming through his doors.", RUBY, 5)
	elseif op == "point" then
		local id = tostring(m.id or "")
		view.points[id] = { progress = 1, taken = true }
		Toast.show("Control point " .. id .. " taken", string.format("%s · %d of 4", tostring(m.name or ""), tonumber(m.taken) or 0), 2.5)
		Sound.play("chime", 0.6)
	elseif op == "key" then
		view.key = { state = tostring(m.state or ""), carrier = m.by, mine = m.by == Players.LocalPlayer.DisplayName and m.state == "carried" }
		if m.state == "desk" then
			banner("The master key", "On his desk: take it to the lift.", GOLD, 5)
		elseif m.state == "dropped" then
			banner("The key is down", "Pick it up and run.", RUBY, 4)
		end
	elseif op == "won" then
		view.phase = "won"
		Sound.setMood(nil)
		banner("He's beaten", "“" .. tostring(m.exit or Plan.Lines.exit) .. "”", EMERALD, 6)
	elseif op == "extract" then
		view.phase = "extract"
		view.ends = tonumber(m.ends) or view.ends
		banner("Into the lift", "Walk in to finish the heist and be paid for it.", EMERALD, 6)
	elseif op == "escaped" then
		Sound.setMood(nil)
		banner("Too slow", "“" .. tostring(m.line or Plan.Lines.escaped) .. "”", RUBY, 6)
	elseif op == "results" then
		view.phase = "ending"
		Sound.setMood(nil)
		HeistResults.show(m)
	end
	draw()
	local _ = TweenService
end

return ExecutiveHud
