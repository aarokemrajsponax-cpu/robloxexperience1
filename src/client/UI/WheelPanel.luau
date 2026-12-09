--!strict
-- (Build 131) The Gilded Wheel (shared/Wheel, server/Wheel) on the guest's screen.
--
-- The wheel: its eight prizes in a ring, each with what it gives this guest (Gilt as their own
-- figure, from the server) and its chance beside it; SPIN in the middle with the spins left. A spin
-- is the server's: it rolls and pays first, then a light runs round the ring, slowing, and stops on
-- what was won. Under it the rules in a line, and the pack (only where Roblox allows paid random
-- items, its price from Roblox).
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
-- (A test can make the light run at once.)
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

-- What a prize says on its tile.
local function words(p: { [string]: any }): string
	if p.kind == "gilt" and type(p.gilt) == "number" then
		return (if p.jackpot then "JACKPOT\n" else "") .. Fortune.short(p.gilt) .. " GILT"
	end
	return string.upper(tostring(p.name))
end

local function chanceText(x: number): string
	return if x >= 1 then string.format("%d%%", math.floor(x + 0.5)) else string.format("%.1f%%", x)
end

local spinning = false
local draw: (s: { [string]: any }) -> ()

draw = function(s: { [string]: any })
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	local phone = Root.phone()
	local w = Root.panelWidth(600)
	local inner = w - 48
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, 640))
	local list = Theme.list(content, 8)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.text(content, "The Gilded Wheel", 11, "caps", { LayoutOrder = 1 })
	local spins = tonumber(s.spins) or 0
	Theme.text(content, if spins == 1 then "A spin is waiting" elseif spins > 1 then string.format("%d spins are waiting", spins) else "No spins left today", 24, "display", { LayoutOrder = 2 }).Name = "Headline"

	-- The ring.
	local prizes = if type(s.prizes) == "table" then s.prizes else {}
	-- (Eight tiles on a ring turned half a step, so none sits on the upright: neighbours clear each
	-- other one way or the other, at these sizes.)
	local size = math.min(inner, if phone then 400 else 380)
	local tileW, tileH = if phone then 104 else 100, if phone then 70 else 62
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.BackgroundTransparency = 1
	ring.Size = UDim2.fromOffset(size, size)
	ring.LayoutOrder = 3
	ring.Parent = content
	local disc = Instance.new("Frame")
	disc.Name = "Disc"
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.5)
	disc.Size = UDim2.fromOffset(size - 40, size - 40)
	disc.BackgroundColor3 = rgb(20, 18, 16)
	disc.BackgroundTransparency = 0.2
	corner(disc, (size - 40) // 2)
	local ds = Instance.new("UIStroke")
	ds.Color = C.gold
	ds.Thickness = 2
	ds.Transparency = 0.3
	ds.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ds.Parent = disc
	disc.Parent = ring
	local tiles: { Frame } = {}
	local strokes: { UIStroke } = {}
	local n = #prizes
	local radius = size / 2 - math.max(tileW, tileH) / 2 - 2
	for i, p in prizes do
		local angle = math.rad(-90 + 180 / math.max(1, n) + (i - 1) * 360 / math.max(1, n))
		local t = Instance.new("Frame")
		t.Name = "Prize" .. i
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.new(0.5, math.floor(math.cos(angle) * radius + 0.5), 0.5, math.floor(math.sin(angle) * radius + 0.5))
		t.Size = UDim2.fromOffset(tileW, tileH)
		t.BackgroundColor3 = Color3.new(1, 1, 1)
		t.ZIndex = 2
		corner(t, 10)
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = if p.jackpot then ColorSequence.new(rgb(110, 80, 20), rgb(40, 28, 8)) elseif p.kind == "box" then ColorSequence.new(rgb(46, 26, 48), rgb(14, 10, 16)) else ColorSequence.new(rgb(34, 32, 30), rgb(14, 13, 12))
		g.Parent = t
		local st = Instance.new("UIStroke")
		st.Color = if p.jackpot then C.brightGold else rgb(130, 120, 104)
		st.Thickness = if p.jackpot then 2 else 1
		st.Transparency = 0.2
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = t
		local what = Theme.text(t, words(p), 12, "caps", {
			Position = UDim2.fromOffset(4, 6),
			Size = UDim2.new(1, -8, 1, -28),
			AutomaticSize = Enum.AutomaticSize.None,
			TextColor3 = if p.jackpot then C.brightGold else Color3.new(1, 1, 1),
			TextWrapped = true,
			ZIndex = 3,
		})
		what.Name = "What"
		Theme.fit(what, 12, 8)
		Theme.text(t, chanceText(tonumber(p.chance) or 0), 11, "body", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -5),
			Size = UDim2.new(1, 0, 0, 18),
			AutomaticSize = Enum.AutomaticSize.None,
			TextColor3 = rgb(196, 190, 180),
			ZIndex = 3,
		}).Name = "Chance"
		t.Parent = ring
		tiles[i] = t
		strokes[i] = st
	end
	local key: TextButton
	local function light(at: number)
		for i, st in strokes do
			local p = prizes[i]
			st.Color = if i == at then Color3.new(1, 1, 1) elseif p.jackpot then C.brightGold else rgb(130, 120, 104)
			st.Thickness = if i == at then 4 else if p.jackpot then 2 else 1
			st.Transparency = if i == at then 0 else 0.2
		end
	end
	local function won(r: { [string]: any })
		pcall(Sound.shimmer)
		pcall(Sound.play, "coinDrop", 0.8)
		if type(r.gilt) == "number" and r.gilt > 0 then
			pcall(function()
				local tile = tiles[tonumber(r.i) or 1]
				require(script.Parent.GiltBurst).fly(tile, r.gilt)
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
	key = Theme.key(ring, if spins > 0 then "SPIN" else "TOMORROW", spins > 0, function()
		if spinning or spins <= 0 then
			if spins <= 0 then
				Toast.show("The Gilded Wheel", "A free spin every day, and one more for all three Evening Commissions.", 4)
			end
			return
		end
		spinning = true
		task.spawn(function()
			local r = ask("wheelSpin")
			if not r or r.ok ~= true then
				spinning = false
				Toast.show("The Gilded Wheel", if r and r.why then tostring(r.why) else "One moment: try again.", 4)
				return
			end
			-- The light runs two turns and more, slowing, and stops where the server stopped it.
			local target = math.clamp(tonumber(r.i) or 1, 1, math.max(1, n))
			local steps = 2 * n + target
			for k = 1, steps do
				light((k - 1) % n + 1)
				pcall(Sound.play, "click", 0.25)
				WheelPanel.hop(0.035 + 0.3 * (k / steps) ^ 3)
			end
			light(target)
			won(r)
			spinning = false
			local again = ask("wheel")
			if again and again.ok and Root.isOpen(NAME) then
				draw(again)
			end
		end)
	end, if phone then 150 else 132)
	key.Name = "Spin"
	key.AnchorPoint = Vector2.new(0.5, 0.5)
	key.Position = UDim2.fromScale(0.5, 0.5)
	key.ZIndex = 4
	local left = Theme.text(ring, if spins > 0 then string.format("%d LEFT", spins) else "NONE LEFT", 11, "caps", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 30),
		Size = UDim2.fromOffset(140, 18),
		AutomaticSize = Enum.AutomaticSize.None,
		TextColor3 = rgb(196, 190, 180),
		ZIndex = 4,
	})
	left.Name = "Left"

	Theme.text(content, "Each prize's chance is on it. A free spin daily (midnight UTC), one more for all three Evening Commissions.", 13, "body", {
		LayoutOrder = 4,
		TextColor3 = rgb(176, 170, 160),
		Size = UDim2.fromOffset(inner, 0),
	}).Name = "Rules"
	local keys = Instance.new("Frame")
	keys.Name = "Keys"
	keys.BackgroundTransparency = 1
	keys.AutomaticSize = Enum.AutomaticSize.Y
	keys.Size = UDim2.new(1, 0, 0, 0)
	keys.LayoutOrder = 5
	keys.Parent = content
	local kl = Theme.list(keys, 10, true)
	kl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local price = tonumber(s.packPrice)
	if price then
		local k = Theme.key(keys, string.format("%d spins  ·  %s %d", tonumber(s.pack) or 5, ROBUX, price), false, function()
			task.spawn(function()
				local r = ask("wheelBuy")
				if r and r.ok ~= true and r.why then
					Toast.show("The Gilded Wheel", tostring(r.why), 3)
				end
			end)
		end, math.min(260, inner))
		k.Name = "Pack"
		k.LayoutOrder = 1
	end
	Theme.key(keys, "Close", false, function()
		Root.close(NAME)
	end, 140).LayoutOrder = 2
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
