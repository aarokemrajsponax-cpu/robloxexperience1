--!strict
-- (Build 131) The Gilded Wheel (shared/Wheel, server/Wheel) on the guest's screen.
--
-- The wheel (Build 134: a real wheel): eight wedges round a hub, each with what it gives this guest
-- (Gilt as their own figure, from the server) and its chance; SPIN in the hub with the spins left;
-- a pointer fixed at the top. A spin is the server's: it rolls and pays first, then the disc turns,
-- slowing, and stops with that prize under the pointer. Beside it (where there's room) every chance
-- in a list, the rules in a line, and the pack (only where Roblox allows paid random items, its
-- price from Roblox).
--
-- The chip: beside the play-gift chip, "FREE SPIN" while a spin is waiting ("WheelSpins" on the
-- guest), gone when there's none.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Fortune = require(ReplicatedStorage.Shared.Fortune)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Icons = require(script.Parent.Icons)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Sound = require(script.Parent.Parent.Sound)

local WheelPanel = {}

local NAME = "Wheel"
local C = Brand.Colours
local rgb = Color3.fromRGB
local ROBUX = utf8.char(0xE002)

-- Set by Main: whether the chip should step aside, the chip it stands beside, and a Lucky Box won
-- (shown with the box's own reveal).
WheelPanel.hidden = function(): boolean
	return false
end
WheelPanel.beside = function(): GuiObject?
	return nil
end
WheelPanel.reveal = function(_result: { [string]: any }) end
-- (A test can make the wheel turn at once: called once a tick, with the seconds to the next.)
WheelPanel.hop = function(seconds: number)
	task.wait(seconds)
end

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

-- What a prize says on its wedge.
local function words(p: { [string]: any }): string
	if p.kind == "gilt" and type(p.gilt) == "number" then
		return (if p.jackpot then "JACKPOT\n" else "") .. Fortune.short(p.gilt) .. " GILT"
	end
	return string.upper(tostring(p.name))
end

local function chanceText(x: number): string
	return if x >= 1 then string.format("%d%%", math.floor(x + 0.5)) else string.format("%.1f%%", x)
end

-- (Build 134) Each prize's wedge: its colour (deep jewel tones round the wheel, the jackpot in
-- gold) and the colour of the words on it.
local WEDGE: { [string]: { Color3 } } = {
	purse = { rgb(46, 38, 30), rgb(246, 236, 214) },
	xp = { rgb(18, 70, 78), rgb(200, 244, 250) },
	fuller = { rgb(104, 24, 38), rgb(255, 222, 226) },
	overtime = { rgb(20, 88, 56), rgb(200, 255, 222) },
	hour = { rgb(84, 60, 22), rgb(255, 232, 180) },
	box = { rgb(66, 28, 84), rgb(240, 214, 255) },
	three = { rgb(26, 44, 104), rgb(214, 226, 255) },
	jackpot = { rgb(226, 182, 74), rgb(24, 18, 10) },
}
local CYCLE = { rgb(46, 38, 30), rgb(104, 24, 38), rgb(18, 70, 78), rgb(66, 28, 84) }
local function wedgeOf(p: { [string]: any }, i: number): (Color3, Color3)
	local w = WEDGE[tostring(p.id)]
	if p.jackpot then
		w = WEDGE.jackpot
	end
	if w then
		return w[1], w[2]
	end
	return CYCLE[(i - 1) % #CYCLE + 1], rgb(246, 236, 214)
end

local spinning = false
-- Where the wheel was left (so a redraw after a spin doesn't jump it back). Before any spin it rests
-- with the first prize (the commonest) under the pointer.
local resting: number? = nil
local draw: (s: { [string]: any }) -> ()

local function circle(parent: Instance, name: string, d: number, colour: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromOffset(d, d)
	f.BackgroundColor3 = colour
	f.BorderSizePixel = 0
	f.ZIndex = z
	corner(f, math.ceil(d / 2))
	f.Parent = parent
	return f
end
local function shade(f: GuiObject, a: Color3, b: Color3, rotation: number?)
	local g = Instance.new("UIGradient")
	g.Rotation = rotation or 90
	g.Color = ColorSequence.new(a, b)
	g.Parent = f
end

-- (Build 134) The wheel itself: a gold rim with lamps, eight wedges (each drawn as a fan of thin
-- bars, gold spokes between them), the prize and its chance on each, SPIN in the hub, and a
-- pointer fixed at the top. The disc turns; the pointer shows what was won.
type Built = { ring: Frame, disc: Frame, spin: TextButton, left: TextLabel, labels: { Frame }, bulbs: { Frame }, pointer: Frame }
local function buildWheel(parent: Instance, S: number, prizes: { any }, spins: number, order: number): Built
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.BackgroundTransparency = 1
	ring.Size = UDim2.fromOffset(S, S + 10)
	ring.LayoutOrder = order
	ring.Parent = parent
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 1)
	stage.Position = UDim2.fromScale(0.5, 1)
	stage.Size = UDim2.fromOffset(S, S)
	stage.Parent = ring
	local rim = circle(stage, "Rim", S, Color3.new(1, 1, 1), 2)
	shade(rim, rgb(255, 230, 160), rgb(150, 100, 36))
	local rs = Instance.new("UIStroke")
	rs.Color = rgb(90, 60, 20)
	rs.Thickness = 2
	rs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rs.Parent = rim
	local band = math.max(12, math.floor(S * 0.034))
	circle(stage, "RimInner", S - 2 * band, rgb(24, 18, 12), 3)
	-- The lamps round the rim.
	local bulbs: { Frame } = {}
	local bd = math.max(6, math.floor(S * 0.022))
	for k = 1, 24 do
		local a = math.rad((k - 1) * 15)
		local b = circle(stage, "Lamp", bd, if k % 2 == 1 then rgb(255, 248, 220) else rgb(200, 150, 70), 4)
		b.Position = UDim2.new(0.5, math.floor(math.sin(a) * (S / 2 - band / 2) + 0.5), 0.5, math.floor(-math.cos(a) * (S / 2 - band / 2) + 0.5))
		bulbs[k] = b
	end
	-- The disc (it turns).
	local D = S - 2 * band - 4
	local disc = Instance.new("Frame")
	disc.Name = "Disc"
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.5)
	disc.Size = UDim2.fromOffset(D, D)
	disc.BackgroundTransparency = 1
	disc.Rotation = resting or (-(180 / math.max(1, #prizes))) % 360
	disc.ZIndex = 4
	disc.Parent = stage
	circle(disc, "Base", D, rgb(16, 13, 10), 4)
	local n = math.max(1, #prizes)
	local step = 360 / n
	local rr = D / 2
	local hubD = math.floor(S * 0.3)
	local r0 = hubD / 2 - 2
	local per = 24 -- bars to a wedge
	local d = math.rad(step / per)
	local bw = math.ceil(rr * d * 1.25 + 1)
	local function bar(name: string, angle: number, from: number, to: number, width: number, colour: Color3, z: number): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		local mid = (from + to) / 2
		local a = math.rad(angle)
		f.Position = UDim2.new(0.5, math.sin(a) * mid, 0.5, -math.cos(a) * mid)
		f.Size = UDim2.fromOffset(width, to - from)
		f.Rotation = angle
		f.BackgroundColor3 = colour
		f.BorderSizePixel = 0
		f.ZIndex = z
		f.Parent = disc
		return f
	end
	local labels: { Frame } = {}
	for i, p in prizes do
		local base, ink = wedgeOf(p, i)
		local rim_ = base:Lerp(Color3.new(1, 1, 1), if p.jackpot then 0.35 else 0.22)
		for k = 1, per do
			local f = bar("Wedge" .. i, (i - 1) * step + (k - 0.5) * step / per, r0, rr, bw, Color3.new(1, 1, 1), 5)
			-- (Light at the rim, deep toward the hub.)
			shade(f, rim_, base)
		end
		-- Its words: the prize and its chance, across the wedge (turned the other way on the lower
		-- half, so all of them read while the wheel stands still).
		local centre = (i - 1) * step + step / 2
		local turn = if centre > 90 and centre < 270 then centre + 180 else centre
		local lw = math.floor(2 * rr * 0.62 * math.sin(math.rad(step / 2)) * 1.05)
		local lh = math.floor(rr * 0.36)
		local t = Instance.new("Frame")
		t.Name = "Prize" .. i
		t.BackgroundTransparency = 1
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		local ca = math.rad(centre)
		local at = r0 + (rr - r0) * 0.52
		t.Position = UDim2.new(0.5, math.sin(ca) * at, 0.5, -math.cos(ca) * at)
		t.Size = UDim2.fromOffset(lw, lh)
		t.Rotation = turn
		t.ZIndex = 7
		t.Parent = disc
		local what = Theme.text(t, words(p), 13, "caps", {
			Size = UDim2.new(1, 0, 0.66, 0),
			AutomaticSize = Enum.AutomaticSize.None,
			TextColor3 = ink,
			TextWrapped = true,
			ZIndex = 8,
		})
		what.Name = "What"
		what.TextYAlignment = Enum.TextYAlignment.Bottom
		Theme.fit(what, 13, 8)
		local chance = Theme.text(t, chanceText(tonumber(p.chance) or 0), 12, "caps", {
			Position = UDim2.fromScale(0, 0.68),
			Size = UDim2.new(1, 0, 0.32, 0),
			AutomaticSize = Enum.AutomaticSize.None,
			TextColor3 = ink,
			ZIndex = 8,
		})
		chance.Name = "Chance"
		chance.TextYAlignment = Enum.TextYAlignment.Top
		labels[i] = t
	end
	-- The gold spokes between the wedges (broad by the hub, fine at the rim: they cover the
	-- wedges' meeting edges).
	local L = rr - r0
	for i = 1, n do
		local a = (i - 1) * step
		bar("Spoke", a, r0, r0 + L * 0.35, math.ceil(bw * 0.9), rgb(232, 196, 120), 6)
		bar("Spoke", a, r0 + L * 0.35 - 1, r0 + L * 0.7, math.ceil(bw * 0.65), rgb(232, 196, 120), 6)
		bar("Spoke", a, r0 + L * 0.7 - 1, rr, math.max(2, math.ceil(bw * 0.5)), rgb(232, 196, 120), 6)
	end
	-- The hub: SPIN, and the spins left.
	local hubRing = circle(stage, "HubRing", hubD + 12, Color3.new(1, 1, 1), 9)
	shade(hubRing, rgb(255, 236, 180), rgb(160, 110, 40))
	local hs = Instance.new("UIStroke")
	hs.Color = rgb(80, 54, 18)
	hs.Thickness = 2
	hs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	hs.Parent = hubRing
	local spin = Instance.new("TextButton")
	spin.Name = "Spin"
	spin.AutoButtonColor = false
	spin.AnchorPoint = Vector2.new(0.5, 0.5)
	spin.Position = UDim2.fromScale(0.5, 0.5)
	spin.Size = UDim2.fromOffset(hubD, hubD)
	spin.BackgroundColor3 = Color3.new(1, 1, 1)
	spin.BorderSizePixel = 0
	spin.ZIndex = 10
	spin.Text = if spins > 0 then "SPIN" else "TOMORROW"
	spin.FontFace = Brand.Fonts.heavy
	spin.TextSize = Theme.textSize(if spins > 0 then 22 else 13, "caps")
	spin.TextColor3 = if spins > 0 then rgb(24, 18, 10) else rgb(70, 56, 36)
	corner(spin, math.ceil(hubD / 2))
	shade(spin, if spins > 0 then rgb(250, 230, 176) else rgb(150, 136, 110), if spins > 0 then rgb(204, 156, 76) else rgb(96, 84, 64))
	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, math.floor(hubD * 0.16))
	pad.Parent = spin
	spin.Parent = stage
	local scale = Instance.new("UIScale")
	scale.Parent = spin
	spin.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 1.06 }):Play()
	end)
	spin.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end)
	local left = Theme.text(stage, if spins > 0 then string.format("%d LEFT", spins) else "NONE LEFT", 10, "caps", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, math.floor(hubD * 0.14)),
		Size = UDim2.fromOffset(hubD - 10, 16),
		AutomaticSize = Enum.AutomaticSize.None,
		TextColor3 = if spins > 0 then rgb(70, 50, 20) else rgb(60, 50, 36),
		ZIndex = 11,
	})
	left.Name = "Left"
	-- The pointer, fixed at the top: a gold diamond over the rim, its point into the wheel.
	local pd = math.max(18, math.floor(S * 0.07))
	local pointer = Instance.new("Frame")
	pointer.Name = "Pointer"
	pointer.AnchorPoint = Vector2.new(0.5, 0.5)
	pointer.Position = UDim2.new(0.5, 0, 0, math.floor(10 + band * 0.5))
	pointer.Size = UDim2.fromOffset(pd, pd)
	pointer.Rotation = 45
	pointer.BackgroundColor3 = Color3.new(1, 1, 1)
	pointer.BorderSizePixel = 0
	pointer.ZIndex = 12
	corner(pointer, 3)
	shade(pointer, rgb(255, 240, 196), rgb(196, 140, 52), 45)
	local ps = Instance.new("UIStroke")
	ps.Color = rgb(70, 46, 14)
	ps.Thickness = 2
	ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ps.Parent = pointer
	pointer.Parent = ring
	local jewel = circle(pointer, "Jewel", math.floor(pd * 0.36), rgb(150, 24, 40), 13)
	jewel.Rotation = -45
	return { ring = ring, disc = disc, spin = spin, left = left, labels = labels, bulbs = bulbs, pointer = pointer }
end

draw = function(s: { [string]: any })
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	local phone = Root.phone()
	local spins = tonumber(s.spins) or 0
	local prizes = if type(s.prizes) == "table" then s.prizes else {}
	local n = math.max(1, #prizes)
	-- (Build 134) Wide where there's room (the wheel beside its odds and keys: short enough for a
	-- phone's screen), else the wheel above the rest.
	local wideW = Root.panelWidth(860)
	local wide = wideW >= 760
	local w = if wide then wideW else Root.panelWidth(600)
	local inner = w - 48
	local sideW = if wide then math.min(360, math.floor(inner * 0.44)) else inner
	-- (Tall enough for the panel to fit without scrolling: its top at 66, a margin, its padding.)
	local tall = Root.size().Y - 66 - 12 - 48 - 14
	local S = if wide then math.floor(math.clamp(math.min(inner - sideW - 24, tall), 280, 430)) else math.floor(math.min(inner, if phone then 400 else 380))
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, if wide then 520 else 720))
	local list = Theme.list(content, 8)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local body: Instance = content
	local side: Instance = content
	if wide then
		local row = Instance.new("Frame")
		row.Name = "Body"
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 0, 0)
		row.AutomaticSize = Enum.AutomaticSize.Y
		row.LayoutOrder = 1
		row.Parent = content
		local rl = Theme.list(row, 24, true)
		rl.VerticalAlignment = Enum.VerticalAlignment.Top
		rl.HorizontalAlignment = Enum.HorizontalAlignment.Left
		body = row
		local col = Instance.new("Frame")
		col.Name = "Side"
		col.BackgroundTransparency = 1
		col.Size = UDim2.fromOffset(sideW, 0)
		col.AutomaticSize = Enum.AutomaticSize.Y
		col.LayoutOrder = 2
		col.Parent = row
		local cl = Theme.list(col, 9)
		cl.VerticalAlignment = Enum.VerticalAlignment.Top
		cl.HorizontalAlignment = Enum.HorizontalAlignment.Left
		side = col
	end
	local function line(text: string, size: number, kind: string, order: number, props: { [string]: any }?): TextLabel
		local all: { [string]: any } = props or {}
		all.LayoutOrder = order
		if wide then
			all.Size = all.Size or UDim2.fromOffset(sideW, 0)
			all.TextXAlignment = Enum.TextXAlignment.Left
		end
		return Theme.text(side, text, size, kind :: any, all)
	end
	line("The Gilded Wheel", 11, "caps", 1)
	line(if spins == 1 then "A spin is waiting" elseif spins > 1 then string.format("%d spins are waiting", spins) else "No spins left today", if wide then 28 else 24, "display", 2).Name = "Headline"

	local built = buildWheel(body, S, prizes, spins, if wide then 1 else 3)
	local disc = built.disc
	-- The lamps: a slow twinkle at rest, a chase while it turns.
	local chase = 0
	task.spawn(function()
		while built.ring.Parent do
			chase += 1
			for k, b in built.bulbs do
				b.BackgroundColor3 = if (k + chase) % 2 == 0 then rgb(255, 248, 220) else rgb(200, 150, 70)
			end
			task.wait(if spinning then 0.08 else 0.7)
		end
	end)
	local function light(at: number?)
		for i, t in built.labels do
			local sc = t:FindFirstChildOfClass("UIScale")
			if i == at then
				local scale: UIScale = sc or Instance.new("UIScale")
				scale.Parent = t
				scale.Scale = 1.3
				TweenService:Create(scale, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.1 }):Play()
			elseif sc then
				sc.Scale = 1
			end
		end
	end
	local function won(r: { [string]: any })
		pcall(Sound.shimmer)
		pcall(Sound.play, "coinDrop", 0.8)
		if type(r.gilt) == "number" and r.gilt > 0 then
			pcall(function()
				local label = built.labels[tonumber(r.i) or 1]
				require(script.Parent.GiltBurst).fly(label, r.gilt)
			end)
			Toast.show(if r.jackpot then "JACKPOT" else "The Gilded Wheel", string.format("+%s Gilt", Fortune.format(r.gilt)), 4)
		elseif r.kind == "xp" then
			Toast.show("The Gilded Wheel", string.format("+%d XP", tonumber(r.xp) or 0), 3)
		elseif r.kind == "overtime" then
			Toast.show("The Gilded Wheel", string.format("Squad Overtime: your squad earns ×%d for %d minutes.", tonumber(r.mult) or 2, math.floor((tonumber(r.seconds) or 600) / 60)), 4)
		elseif r.kind == "box" and type(r.result) == "table" then
			pcall(WheelPanel.reveal, r.result)
		end
	end
	built.spin.Activated:Connect(function()
		if spinning or spins <= 0 then
			if spins <= 0 then
				Toast.show("The Gilded Wheel", "A free spin every day, and one more for all three Evening Commissions.", 4)
			end
			return
		end
		spinning = true
		pcall(Sound.play, "click", 0.6)
		task.spawn(function()
			local r = ask("wheelSpin")
			if not r or r.ok ~= true then
				spinning = false
				Toast.show("The Gilded Wheel", if r and r.why then tostring(r.why) else "One moment: try again.", 4)
				return
			end
			-- The server has rolled and paid. The disc turns on two whole turns and more, slowing,
			-- and stops with that prize under the pointer, a tick as each wedge passes.
			local target = math.clamp(tonumber(r.i) or 1, 1, n)
			local step = 360 / n
			local centre = (target - 1) * step + step / 2
			local from = disc.Rotation % 360
			disc.Rotation = from
			local to = from + 720 + ((-centre - from) % 360)
			local SECONDS = 4.2
			local turn = TweenService:Create(disc, TweenInfo.new(SECONDS, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Rotation = to })
			turn:Play()
			local ticks = math.max(1, math.floor((to - from) / step))
			local was = 0
			for k = 1, ticks do
				local at = 1 - (1 - k / ticks) ^ (1 / 5)
				WheelPanel.hop((at - was) * SECONDS)
				was = at
				pcall(Sound.play, "click", 0.22)
			end
			turn:Cancel()
			disc.Rotation = to
			resting = to % 360
			light(target)
			won(r)
			spinning = false
			task.wait(0.6)
			local again = ask("wheel")
			if again and again.ok and Root.isOpen(NAME) then
				draw(again)
			end
		end)
	end)

	line("Each prize's chance is on it" .. (if wide then " and below" else "") .. ". A free spin daily (midnight UTC), one more for all three Evening Commissions.", 13, "body", 4, {
		TextColor3 = rgb(186, 178, 166),
		Size = UDim2.fromOffset(if wide then sideW else inner, 0),
	}).Name = "Rules"
	if wide then
		-- The odds, every one, in a list.
		local card = Instance.new("Frame")
		card.Name = "Odds"
		card.BackgroundColor3 = rgb(10, 9, 10)
		card.BackgroundTransparency = 0.25
		card.Size = UDim2.fromOffset(sideW, 0)
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.LayoutOrder = 5
		corner(card, 12)
		local cs = Instance.new("UIStroke")
		cs.Color = C.gold
		cs.Transparency = 0.65
		cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		cs.Parent = card
		local cp = Instance.new("UIPadding")
		cp.PaddingTop = UDim.new(0, 8)
		cp.PaddingBottom = UDim.new(0, 8)
		cp.PaddingLeft = UDim.new(0, 12)
		cp.PaddingRight = UDim.new(0, 12)
		cp.Parent = card
		card.Parent = side
		local ol = Theme.list(card, 2)
		ol.HorizontalAlignment = Enum.HorizontalAlignment.Left
		ol.VerticalAlignment = Enum.VerticalAlignment.Top
		Theme.text(card, "Every prize · its chance", 10, "caps", { LayoutOrder = 0, Size = UDim2.fromOffset(sideW - 24, 0), TextXAlignment = Enum.TextXAlignment.Left })
		for i, p in prizes do
			local base = wedgeOf(p, i)
			local r = Instance.new("Frame")
			r.Name = "Odds" .. i
			r.BackgroundTransparency = 1
			r.Size = UDim2.fromOffset(sideW - 24, 22)
			r.LayoutOrder = i
			r.Parent = card
			local dot = circle(r, "Swatch", 12, base:Lerp(Color3.new(1, 1, 1), 0.15), 4)
			dot.AnchorPoint = Vector2.new(0, 0.5)
			dot.Position = UDim2.new(0, 0, 0.5, 0)
			local ds = Instance.new("UIStroke")
			ds.Color = C.gold
			ds.Transparency = 0.3
			ds.Parent = dot
			Theme.text(r, tostring(p.name), 13, "body", {
				Position = UDim2.fromOffset(22, 0),
				Size = UDim2.new(1, -120, 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = rgb(240, 234, 222),
			}).Name = "Name"
			local figure = if p.kind == "gilt" and type(p.gilt) == "number" then Fortune.short(p.gilt) else ""
			Theme.text(r, figure, 13, "body", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -50, 0, 0),
				Size = UDim2.new(0, 60, 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = C.lightGold,
			}).Name = "Figure"
			Theme.text(r, chanceText(tonumber(p.chance) or 0), 13, "caps", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(0, 46, 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = C.brightGold,
			}).Name = "Chance"
		end
	end
	local keys = Instance.new("Frame")
	keys.Name = "Keys"
	keys.BackgroundTransparency = 1
	keys.AutomaticSize = Enum.AutomaticSize.Y
	keys.Size = if wide then UDim2.fromOffset(sideW, 0) else UDim2.new(1, 0, 0, 0)
	keys.LayoutOrder = 6
	keys.Parent = side
	local kl = Theme.list(keys, 10, true)
	kl.HorizontalAlignment = if wide then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center
	local price = tonumber(s.packPrice)
	if price then
		local k = Theme.key(keys, string.format("%d spins  ·  %s %d", tonumber(s.pack) or 5, ROBUX, price), false, function()
			task.spawn(function()
				local r = ask("wheelBuy")
				if r and r.ok ~= true and r.why then
					Toast.show("The Gilded Wheel", tostring(r.why), 3)
				end
			end)
		end, if wide then sideW - 130 else math.min(260, inner))
		k.Name = "Pack"
		k.LayoutOrder = 1
	end
	Theme.key(keys, "Close", false, function()
		Root.close(NAME)
	end, if wide then 120 else 140).LayoutOrder = 2
	Theme.fitHeight(group, content)
	Root.open(NAME, group)
end

function WheelPanel.open()
	if Root.isOpen(NAME) then
		Root.close(NAME)
		return
	end
	local s = ask("wheel")
	if not s or s.ok ~= true then
		Toast.show("The Gilded Wheel", "One moment: try again.", 3)
		return
	end
	draw(s)
end

function WheelPanel.spinning(): boolean
	return spinning
end

-- The chip beside the play-gift chip.
local chip: TextButton? = nil
function WheelPanel.chip(): TextButton?
	return chip
end

function WheelPanel.start()
	if chip then
		return
	end
	local phone = Root.phone()
	local b = Instance.new("TextButton")
	b.Name = "WheelChip"
	b.AutoButtonColor = false
	b.Text = ""
	b.AnchorPoint = Vector2.new(0, 1)
	b.Size = UDim2.fromOffset(150, if phone then 44 else 46)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BorderSizePixel = 0
	b.Visible = false
	corner(b, 23)
	local fill = Instance.new("UIGradient")
	fill.Rotation = 90
	fill.Color = ColorSequence.new(rgb(60, 36, 74), rgb(20, 12, 26))
	fill.Parent = b
	local edge = Instance.new("UIStroke")
	edge.Color = rgb(230, 170, 255)
	edge.Thickness = 2
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = b
	local holder = Instance.new("Frame")
	holder.Name = "IconBox"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.Position = UDim2.new(0, 10, 0.5, 0)
	holder.Size = UDim2.fromOffset(24, 24)
	holder.Parent = b
	Icons.draw(holder, "spark", rgb(240, 190, 255), 22)
	local words_ = Theme.text(b, "FREE SPIN", if phone then 12 else 13, "caps", {
		Position = UDim2.fromOffset(40, 0),
		Size = UDim2.new(1, -48, 1, 0),
		AutomaticSize = Enum.AutomaticSize.None,
		TextColor3 = rgb(246, 224, 255),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	words_.Name = "Words"
	words_.TextWrapped = false
	b.Parent = Root.hud
	chip = b
	b.Activated:Connect(function()
		pcall(Sound.play, "click", 0.6)
		WheelPanel.open()
	end)
	TweenService:Create(edge, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.7 }):Play()
	local function refresh()
		local n = tonumber(Players.LocalPlayer:GetAttribute("WheelSpins")) or 0
		words_.Text = if n > 1 then string.format("%d SPINS", n) else "FREE SPIN"
		local by = WheelPanel.beside()
		if by and by.Parent and by.Visible then
			local p = by.Position
			b.Position = UDim2.new(p.X.Scale, p.X.Offset + by.Size.X.Offset + 8, p.Y.Scale, p.Y.Offset)
		else
			b.Position = UDim2.new(0, 12, 1, -(34 + Root.bottomClear()))
		end
		b.Visible = n > 0 and not WheelPanel.hidden()
	end
	refresh()
	Players.LocalPlayer:GetAttributeChangedSignal("WheelSpins"):Connect(function()
		pcall(refresh)
	end)
	task.spawn(function()
		while b.Parent do
			pcall(refresh)
			task.wait(1)
		end
	end)
end

return WheelPanel
