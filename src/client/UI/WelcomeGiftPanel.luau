--!strict
-- (Build 93) The house's welcome gift (server/WelcomeGift): in a new guest's first minute, three
-- brainrots side by side, each with its line and the Gilt it earns an hour. (Build 123) Each one
-- stands in 3D on its own little pedestal, turning slowly; under the pointer it springs up and
-- spins round to face you. (The flat medallion only where a figure can't be drawn.) Choose
-- one: it joins your squad at once and its tip jar starts filling. The server decides what can be
-- had; this card only names the one chosen. "Not now" keeps it: the Concierge offers it again
-- next time you come in.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local BrainrotFigure = require(ReplicatedStorage.Shared.BrainrotFigure)
local Curios = require(ReplicatedStorage.Shared.Curios)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local CurioArt = require(script.Parent.CurioArt)
local FirstSteps = require(script.Parent.FirstSteps)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local WelcomeGiftPanel = {}

local NAME = "WelcomeGift"
local C = Brand.Colours

local function commas(n: number): string
	local text = tostring(math.floor(n))
	local out = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if out:sub(1, 1) == "," then out:sub(2) else out
end

local busy = false

-- (Build 123) A brainrot in 3D on its pedestal, in a little window of light: a camera circles it.
type Stand = { frame: ViewportFrame, camera: Camera, angle: number, hover: boolean, scale: UIScale }

-- Each frame: the camera a little further round (quicker under the pointer, to face you).
local function turn(st: Stand, dt: number)
	if Ease.motionScale < 0.3 then
		dt = 0
	end
	st.angle = (st.angle + dt * (if st.hover then 2.4 else 0.55)) % (math.pi * 2)
	local r = 11.5
	st.camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(st.angle) * r, 3, math.cos(st.angle) * r), Vector3.new(0, 1.9, 0))
end

local function figure(card: Instance, id: string, size: number): Stand?
	local c = Curios.byId[id]
	local ok, model = pcall(BrainrotFigure.build, id, 4, if c then c.colour else nil, nil)
	if not ok or not model then
		return nil
	end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Figure"
	vp.LayoutOrder = 1
	vp.Size = UDim2.fromOffset(size, size)
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(150, 140, 135)
	vp.LightColor = Color3.fromRGB(255, 244, 226)
	vp.LightDirection = Vector3.new(-0.6, -1, -0.8)
	vp.Parent = card
	local scale = Instance.new("UIScale")
	scale.Parent = vp
	local world = Instance.new("WorldModel")
	world.Parent = vp
	model.Parent = world
	local ring = Curios.RarityColour[if c then c.rarity else "Common"] or C.gold
	local function disc(name: string, d: number, h: number, y: number, colour: Color3, neon: boolean)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Cylinder
		p.Anchored = true
		p.Size = Vector3.new(h, d, d)
		p.CFrame = CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90))
		p.Color = colour
		p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Parent = world
	end
	disc("Pedestal", 4.4, 0.5, -0.25, Color3.fromRGB(22, 20, 24), false)
	disc("Ring", 4.65, 0.16, -0.3, ring, true)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.Parent = vp
	vp.CurrentCamera = camera
	local st = { frame = vp, camera = camera, angle = math.random() * 0.6 - 0.3, hover = false, scale = scale }
	turn(st, 0)
	return st
end


local function choose(id: string)
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		local ok, r = pcall(function()
			return Remotes.func("WelcomeGiftAsk"):InvokeServer({ op = "claim", id = id })
		end)
		busy = false
		if ok and type(r) == "table" and r.ok then
			-- (The reveal comes from the server, as for any curio that comes to you.)
			FirstSteps.claimed()
			Root.close(NAME)
		elseif ok and type(r) == "table" and type(r.why) == "string" then
			Toast.show("A welcome gift", r.why, 3)
			Root.close(NAME)
		else
			Toast.show("A welcome gift", "One moment, then choose again.", 3)
		end
	end)
end

-- Shows the three (as the server sent them). Nothing happens if it's already open.
function WelcomeGiftPanel.offer(m: any)
	if type(m) ~= "table" or type(m.choices) ~= "table" or #m.choices == 0 or Root.isOpen(NAME) then
		return
	end
	local size = Root.size()
	local w = Root.panelWidth(720)
	local n = math.min(3, #m.choices)
	local cardW = math.floor((w - 48 - 10 * (n - 1)) / n)
	-- (Build 146) The three cards the same height: each line of words as tall as the longest of
	-- the three (a real brainrot's name can take two lines, "Bombombini Gusini"), so the Choose
	-- keys stand level.
	local inner = cardW - 20
	local nameH, lineH, rateH = 0, 0, 0
	for i, o in m.choices do
		if i <= 3 and type(o) == "table" then
			nameH = math.max(nameH, Theme.measureAs(tostring(o.name or o.id or ""), 15, "bodyMedium", inner).Y)
			lineH = math.max(lineH, Theme.measureAs(tostring(o.line or ""), 12, "body", inner).Y)
			local r = tonumber(o.rate) or 0
			if r > 0 then
				rateH = math.max(rateH, Theme.measureAs("+" .. commas(r) .. " Gilt an hour", 13, "caps", inner).Y)
			end
		end
	end
	local function level(label: TextLabel, h: number)
		if h > 0 then
			label.AutomaticSize = Enum.AutomaticSize.None
			label.Size = UDim2.new(1, 0, 0, h)
		end
	end
	-- (Build 146) The panel as tall as what's on it: the title, the words, the tallest card and
	-- the Not now key (it was a set 400 on a computer, and the cards and Not now ran off its foot),
	-- never taller than the screen.
	local TITLE = "A welcome gift from the house"
	local WORDS = "Choose your first brainrot. It joins your squad and earns Gilt for you every hour, even while you're away. Free, and yours to keep."
	local KEY = 44
	local function neededFor(small: boolean): number
		local cardH = 12 + (if small then 72 else 112) + 6 + nameH + 6 + Theme.measureAs("COMMON", 11, "caps", inner).Y + 6
			+ (if small then 0 else lineH + 6) + (if rateH > 0 then rateH + 6 else 0) + KEY + 12
		return 22 + Theme.measureAs(TITLE, 26, "display", w - 48).Y + 8 + Theme.measureAs(WORDS, 13, "body", w - 48).Y + 8 + cardH + 8 + KEY + 22 + 6
	end
	-- (On a phone, where the words are set larger, or any screen too short for the full card: a
	-- smaller figure and no one-liner, so the whole card fits with its keys. The glass is never
	-- taller than the room under the top keys: Theme.glass.)
	local room = math.max(160, size.Y - 78)
	local compact = Root.scale < 0.95 or neededFor(false) > room
	local medal = if compact then 72 else 112
	local h = math.min(math.max(neededFor(compact), if compact then 300 else 400), room)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h))
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, TITLE, 26, "display", { LayoutOrder = 1 })
	Theme.text(content, WORDS, 13, "body", {
		LayoutOrder = 2,
		TextColor3 = C.smoke,
		TextWrapped = true,
	})
	local row = Instance.new("Frame")
	row.Name = "Choices"
	row.BackgroundTransparency = 1
	row.LayoutOrder = 3
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.Size = UDim2.new(1, 0, 0, 0)
	row.Parent = content
	local rl = Theme.list(row, 10, true)
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rl.VerticalAlignment = Enum.VerticalAlignment.Top
	local stands: { Stand } = {}
	for i, o in m.choices do
		if i > 3 or type(o) ~= "table" or type(o.id) ~= "string" then
			continue
		end
		local id = o.id :: string
		local card = Instance.new("Frame")
		card.Name = "Gift_" .. id
		card.LayoutOrder = i
		card.BackgroundColor3 = Color3.fromRGB(26, 22, 20)
		card.BackgroundTransparency = 0.1
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.Size = UDim2.fromOffset(cardW, 0)
		card.Parent = row
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = card
		local edge = Instance.new("UIStroke")
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = C.gold
		edge.Transparency = 0.45
		edge.Parent = card
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 12)
		pad.PaddingBottom = UDim.new(0, 12)
		pad.PaddingLeft = UDim.new(0, 10)
		pad.PaddingRight = UDim.new(0, 10)
		pad.Parent = card
		local cl = Theme.list(card, 6)
		cl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		cl.VerticalAlignment = Enum.VerticalAlignment.Top
		local stage = figure(card, id, medal)
		if stage then
			table.insert(stands, stage)
			card.MouseEnter:Connect(function()
				stage.hover = true
				Ease.play(stage.scale, Ease.scaled(TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)), { Scale = 1.1 })
				edge.Transparency = 0.1
			end)
			card.MouseLeave:Connect(function()
				stage.hover = false
				Ease.play(stage.scale, Ease.scaled(TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)), { Scale = 1 })
				edge.Transparency = 0.45
			end)
		else
			local holder = Instance.new("Frame")
			holder.Name = "Medal"
			holder.BackgroundTransparency = 1
			holder.LayoutOrder = 1
			holder.Size = UDim2.fromOffset(medal, medal)
			holder.Parent = card
			pcall(CurioArt.medallion, holder, id, medal)
		end
		local nl = Theme.text(card, tostring(o.name or id), 15, "bodyMedium", { LayoutOrder = 2, TextColor3 = C.bone, TextWrapped = true })
		level(nl, nameH)
		-- Its rarity, in its own colour.
		local rarity = tostring(o.rarity or "Common")
		Theme.text(card, string.upper(rarity), 11, "caps", { LayoutOrder = 2, TextColor3 = Curios.RarityColour[rarity] or C.smoke }).Name = "Rarity"
		if not compact then
			local ll = Theme.text(card, tostring(o.line or ""), 12, "body", { LayoutOrder = 3, TextColor3 = C.smoke, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
			level(ll, lineH)
		end
		local rate = tonumber(o.rate) or 0
		if rate > 0 then
			local rl2 = Theme.text(card, "+" .. commas(rate) .. " Gilt an hour", 13, "caps", { LayoutOrder = 4, TextColor3 = C.lightGold })
			level(rl2, rateH)
		end
		Theme.key(card, "Choose", true, function()
			choose(id)
		end, math.min(160, cardW - 20)).LayoutOrder = 5
	end
	local foot = Instance.new("Frame")
	foot.BackgroundTransparency = 1
	foot.LayoutOrder = 4
	foot.AutomaticSize = Enum.AutomaticSize.Y
	foot.Size = UDim2.new(1, 0, 0, 0)
	foot.Parent = content
	Theme.list(foot, 8, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(foot, "Not now", false, function()
		Toast.show("A welcome gift", if FirstSteps.isNew() then "It's kept for you: the what-to-do-next card has it, whenever you're ready." else "The Concierge keeps it for you: it's offered again next time you come in.", 4)
		FirstSteps.declined()
		Root.close(NAME)
	end, 160)
	Root.open(NAME, group)
	-- The figures turn while the card is up (a camera circling each; nothing moves in the house).
	if #stands > 0 then
		local conn: RBXScriptConnection? = nil
		conn = RunService.RenderStepped:Connect(function(dt: number)
			if not group.Parent then
				if conn then
					conn:Disconnect()
				end
				return
			end
			for _, st in stands do
				turn(st, dt)
			end
		end)
	end
end

return WelcomeGiftPanel
