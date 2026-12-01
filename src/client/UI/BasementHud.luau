--!strict
-- The Maison Basement's own screen, shown only while a guest is in it: the stage and its part, the
-- run's clock (from leaving the start, by the server's clock, as the server times it), the best
-- time, the falls, and two keys: Leave, and Skip (one stage on: for a skip held, for Gems at the
-- house's price, or for Robux when it's on sale; a skipped run isn't timed for the boards and the
-- stage skipped pays nothing, and the screen says so before anything is spent).
-- Build 78: the course the run is on (in its colour), when the course turns over and to what (or
-- that the run keeps its course to the Treasury), the secrets found; told when the course turns,
-- when a secret is found, and at the Treasury the course's own best.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Plan = require(ReplicatedStorage.Shared.Basement)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local HudCard = require(script.Parent.HudCard)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local MischiefKey = require(script.Parent.MischiefKey)
local stopMischief: (() -> ())? = nil
local Moment = require(script.Parent.Moment)
local BasementMotion = require(script.Parent.Parent.World.BasementMotion)

local BasementHud = {}

local C = Brand.Colours
local GOLD = Color3.fromRGB(255, 204, 90)
local CARD_W = 340
local CARD_H = 116
local SKIP = "BasementSkip"

local card: Frame? = nil
local keys: Frame? = nil
local parts: { [string]: any } = {}
local view: { [string]: any } = {}
local beat: RBXScriptConnection? = nil
local topConn: RBXScriptConnection? = nil

local function serverNow(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.clock()
end
BasementHud.now = serverNow

local function ask(request: { [string]: any }): { [string]: any }?
	local ok, r = pcall(function()
		return Remotes.func("AttractionAsk"):InvokeServer(request)
	end)
	return if ok and type(r) == "table" then r else nil
end

local function label(parent: Instance, name: string, text: string, size: number, font: Font, colour: Color3, y: number, align: Enum.TextXAlignment?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, size + 6)
	l.Position = UDim2.fromOffset(0, y)
	l.FontFace = font
	l.TextSize = size
	l.TextColor3 = colour
	l.Text = text
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

local function place()
	local c = card
	if not c then
		return
	end
	-- (The bottom-left corner, like every attraction's card: UI/HudCard.)
	HudCard.place(c, 160)
	local k = keys
	if k then
		k.Position = UDim2.new(0.5, 0, 1, -(14 + Root.bottomClear()))
	end
end

-- The course the run is on, and when the course turns over (or that the run keeps its own).
function BasementHud.courseLine()
	local l = parts.course :: TextLabel?
	if not l then
		return
	end
	local course = view.course
	if type(course) ~= "string" then
		l.Text = ""
		return
	end
	local var = Plan.Variants[tonumber(view.variant) or 1] or Plan.Variants[1]
	l.TextColor3 = var.tint:Lerp(Color3.new(1, 1, 1), 0.25)
	local left = math.max(0, math.floor((tonumber(view.turnsAt) or 0) - BasementHud.now()))
	if view.started and view.upNow and view.upNow ~= course and not view.done then
		l.Text = string.format("● %s  ·  YOUR RUN KEEPS IT  ·  UP NOW: %s", string.upper(course), string.upper(tostring(view.upNow)))
	else
		l.Text = string.format("● %s  ·  NEXT: %s IN %d:%02d", string.upper(course), string.upper(tostring(view.nextCourse or "")), left // 60, left % 60)
	end
end

local function draw()
	if not card then
		return
	end
	local stage = tonumber(view.stage) or 1
	parts.zone.Text = string.upper(tostring(view.zone or Plan.Zones[Plan.zoneOf(stage)].name))
	parts.stage.Text = string.format("Stage %d of %d  ·  %s", stage, Plan.STAGES, tostring(view.stageName or Plan.StageNames[stage]))
	parts.best.Text = if tonumber(view.best) then "BEST " .. Plan.clock(view.best) else "NO BEST YET"
	parts.falls.Text = string.format("FALLS %d", tonumber(view.falls) or 0) .. (if tonumber(view.secretsOf) then string.format("  ·  SECRETS %d / %d", tonumber(view.secrets) or 0, view.secretsOf) else "") .. (if view.assisted then "  ·  SKIPPED: NOT TIMED" else "")
	BasementHud.courseLine()
	local reward = parts.reward :: TextLabel?
	if reward then
		local raw = tonumber(view.nextRaw)
		if raw and not view.done then
			reward.Text = string.format("NEXT CHECKPOINT  ·  REWARD +%s GILT", Rules.format(Rules.quoteFor(game:GetService("Players").LocalPlayer, raw)))
		else
			reward.Text = ""
		end
	end
	local skipKey = parts.skipKey :: TextButton?
	if skipKey then
		local heldNow = tonumber(view.skips) or 0
		skipKey.Text = if heldNow > 0 then string.format("Skip (%d held)", heldNow) else "Skip a stage"
	end
end

local function closeSkip()
	if Root.isOpen(SKIP) then
		Root.close(SKIP)
	end
end

-- The choice before a skip: what it does and what it costs, before anything is spent.
function BasementHud.offerSkip()
	if Root.isOpen(SKIP) then
		return
	end
	local w = Root.panelWidth(420)
	local group, content = Theme.glass(Root.panels, SKIP, UDim2.fromOffset(w, 300))
	Theme.fitHeight(group, content)
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "The Maison Basement", 11, "caps", { LayoutOrder = 1 })
	Theme.text(content, "Skip a stage", 24, "display", { LayoutOrder = 2 })
	Theme.text(content, "On to the next checkpoint. A skipped run isn't timed for the boards, but the stage you skip still pays a little Gilt. The Treasury itself can't be skipped to.", 13, "body", { LayoutOrder = 3, TextColor3 = C.smoke })
	-- This stage's price, plainly, before anything is spent: it rises with every stage.
	local stage = tonumber(view.stage) or 1
	local gems = tonumber(view.skipGems) or Plan.skipGems(stage)
	local need = tonumber(view.skipNeed) or Plan.skipsNeeded(stage)
	local heldNow = tonumber(view.skips) or 0
	local price = string.format("Stage %d: %d Gems", stage, gems)
	if view.skipOnSale or heldNow > 0 then
		price ..= string.format(", or %d skip%s (you hold %d)", need, if need == 1 then "" else "s", heldNow)
	end
	price ..= ". The deeper the stage, the more Gems it costs."
	if view.skipOnSale then
		price ..= " Each skip bought is one stage, at any depth."
	end
	Theme.text(content, price, 13, "bodyBold", { LayoutOrder = 4, TextColor3 = C.lightGold })
	local row = Instance.new("Frame")
	row.Name = "Choices"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 46)
	row.LayoutOrder = 5
	row.Parent = content
	Theme.list(row, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	local function go(request: { [string]: any })
		closeSkip()
		task.spawn(function()
			local r = ask(request)
			if r and r.ok ~= true and type(r.why) == "string" then
				Toast.refused(r)
			end
		end)
	end
	local enough = heldNow >= need
	if enough then
		Theme.key(row, if need == 1 then "Use 1 skip" else string.format("Use %d skips", need), true, function()
			go({ op = "act", id = "basement", act = "skip" })
		end, 150)
	end
	Theme.key(row, string.format("%d Gems", gems), not enough, function()
		go({ op = "act", id = "basement", act = "skip", what = "gems" })
	end, 130)
	if view.skipOnSale then
		Theme.key(row, "Buy a skip", false, function()
			go({ op = "act", id = "basement", act = "skip" })
		end, 130)
	end
	local cancel = Theme.key(content, "Cancel", false, closeSkip, 160)
	cancel.LayoutOrder = 10
	Root.open(SKIP, group)
end

function BasementHud.mounted(): boolean
	return card ~= nil
end

function BasementHud.mount()
	if card then
		return
	end
	local c = Instance.new("Frame")
	c.Name = "BasementCard"
	c.Size = UDim2.fromOffset(CARD_W, CARD_H)
	c.Parent = Root.hud
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 16)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 9)
	pad.Parent = c
	HudCard.style(c, GOLD)
	label(c, "Title", "THE MAISON BASEMENT", 11, Brand.Fonts.heavy, GOLD, 0)
	parts.zone = label(c, "Zone", "THE WINE CELLAR", 10, Brand.Fonts.bodyBold, C.bone, 1, Enum.TextXAlignment.Right)
	parts.stage = label(c, "Stage", "", 15, Brand.Fonts.bodyBold, C.bone, 21)
	-- (No running clock on screen: it was hard to read mid-jump. The run is still timed, by the
	-- server, and the time is told at the Treasury; the best time stays here.)
	parts.best = label(c, "Best", "", 10, Brand.Fonts.bodyBold, GOLD, 44)
	parts.falls = label(c, "Falls", "", 10, Brand.Fonts.bodyBold, C.smoke, 44, Enum.TextXAlignment.Right)
	-- (Build 102) What the next checkpoint pays, exactly, in Gilt: the biggest thing on the card.
	parts.reward = label(c, "Reward", "", 14, Brand.Fonts.heavy, Color3.fromRGB(255, 214, 120), 60)
	parts.course = label(c, "Course", "", 10, Brand.Fonts.bodyBold, C.bone, 84)
	card = c

	local k = Instance.new("Frame")
	k.Name = "BasementKeys"
	k.AnchorPoint = Vector2.new(0.5, 1)
	k.BackgroundTransparency = 1
	k.Size = UDim2.fromOffset(540, 44)
	k.Parent = Root.hud
	Theme.list(k, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(k, "Leave", false, function()
		task.spawn(function()
			local r = ask({ op = "home" })
			if r and r.ok ~= true and type(r.why) == "string" then
				Toast.show("Not just now", r.why, 3)
			end
		end)
	end, 130)
	parts.skipKey = Theme.key(k, "Skip a stage", true, function()
		-- (Build 100) A skip held is used at once (it's already paid for); with none held, the
		-- choice of Gems or buying one.
		if (tonumber(view.skips) or 0) > 0 then
			task.spawn(function()
				local r = ask({ op = "act", id = "basement", act = "skip" })
				if not r or r.ok ~= true then
					BasementHud.offerSkip()
				end
			end)
		else
			BasementHud.offerSkip()
		end
	end, 160)
	-- (Build 105) Basement Push: only while another guest is in reach.
	stopMischief = MischiefKey.mount(k, "push")
	keys = k
	place()
	draw()
	topConn = Root.TopChanged:Connect(place)
	beat = RunService.Heartbeat:Connect(function()
		BasementHud.courseLine()
	end)
end

function BasementHud.unmount()
	if stopMischief then
		stopMischief()
		stopMischief = nil
	end
	if beat then
		beat:Disconnect()
		beat = nil
	end
	if topConn then
		topConn:Disconnect()
		topConn = nil
	end
	if card then
		card:Destroy()
		card = nil
	end
	if keys then
		keys:Destroy()
		keys = nil
	end
	closeSkip()
	parts = {}
	view = {}
	Root.setTop("Basement", nil)
end

local FELL = {
	fall = "You fell.",
	steam = "The steam caught you.",
	laser = "A laser caught you.",
	valve = "The valve's bar swept you off.",
	crusher = "A crusher caught you.",
}

function BasementHud.on(m: { [string]: any })
	local op = m.op
	if op == "basement" then
		view = m
		if type(m.secretIds) == "table" then
			for _, id in m.secretIds do
				BasementMotion.found[tostring(id)] = true
			end
		end
		draw()
	elseif op == "course" then
		if m.soon then
			Toast.show("The course turns in " .. tostring(tonumber(m.seconds) or 30) .. " seconds", "Next: " .. tostring(m.soon) .. ". " .. tostring(m.line or ""), 4)
		elseif m.now then
			Toast.show("The course has turned: " .. tostring(m.now), tostring(m.line or "") .. (if m.keeps then " Your run keeps " .. tostring(m.keeps) .. " to the Treasury." else ""), 5)
		end
	elseif op == "secret" then
		BasementMotion.found[tostring(m.id)] = true
		Moment.show({
			kicker = "The Basement  ·  a secret",
			title = "A secret: " .. tostring(m.name),
			line = string.format("+%s Gilt  ·  %d of %d found", Rules.format(tonumber(m.gilt) or 0), tonumber(m.found) or 0, tonumber(m.of) or 0),
			tone = GOLD,
			seconds = 4,
			sound = "shimmerFall",
			volume = 0.6,
		})
	elseif op == "checkpoint" then
		local n = tonumber(m.n) or 0
		local purse = tonumber(m.purse) or 0
		if purse > 0 then
			-- (Build 103) A part of the course done: a moment, with a chime.
			Moment.show({
				kicker = "The Basement  ·  checkpoint " .. tostring(n),
				title = tostring(m.zone) .. ", done",
				line = string.format("+%s Gilt  ·  checkpoint %d", Rules.format(tonumber(m.gilt) or 0), n),
				tone = Color3.fromRGB(120, 210, 200),
				seconds = 4,
				sound = "chime",
				volume = 0.6,
			})
			Moment.burst(Color3.fromRGB(120, 210, 200), true)
		elseif n < Plan.STAGES then
			Moment.burst(Color3.fromRGB(120, 210, 200), false)
			Moment.show({
				kicker = "The Basement",
				title = string.format("Checkpoint %d", n),
				line = if m.skipped then string.format("Skipped: +%s Gilt", Rules.format(tonumber(m.gilt) or 0)) elseif (tonumber(m.gilt) or 0) > 0 then string.format("+%s Gilt", Rules.format(m.gilt)) else "Reached.",
				tone = Color3.fromRGB(120, 210, 200),
				seconds = 2.4,
			})
		end
	elseif op == "fell" then
		Toast.show(string.format("Back to checkpoint %d", tonumber(m.checkpoint) or 0), FELL[tostring(m.why)] or "Back you go.", 2)
	elseif op == "treasury" then
		local title = "The Treasury"
		local line: string
		if m.timed and tonumber(m.seconds) then
			title = "The Treasury  ·  " .. Plan.clock(m.seconds)
			line = if m.record then "A new best time." elseif m.weekRecord then "Your best this week." else "Best: " .. Plan.clock(tonumber(m.best) or m.seconds)
		else
			line = "A skipped run isn't timed for the boards."
		end
		if (tonumber(m.chest) or 0) > 0 then
			line ..= "  ·  +" .. Rules.format(tonumber(m.chest) or 0) .. " Gilt from the chest"
		end
		if m.brainrot then
			line ..= "  ·  Topo Tesoriere for your collection"
		end
		-- (The course it was run on, and its own best.)
		if type(m.course) == "string" then
			if m.courseRecord then
				line ..= "  ·  " .. m.course .. ": a new best on this course"
			elseif tonumber(m.coursePb) then
				line ..= "  ·  " .. m.course .. " best: " .. Plan.clock(m.coursePb)
			else
				line ..= "  ·  " .. m.course
			end
		end
		if tonumber(m.secretsOf) then
			line ..= string.format("  ·  secrets %d of %d", tonumber(m.secrets) or 0, m.secretsOf)
		end
		Toast.show(title, line, 6)
	end
end

return BasementHud
