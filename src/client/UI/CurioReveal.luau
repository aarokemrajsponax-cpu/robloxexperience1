--!strict
-- The moment a curio comes to you (Build 112: in the round). A brainrot drops out of the light onto
-- a turning pedestal and stands there in 3D, turning slowly: drag it to turn it yourself and see
-- it from every side. Its name slams in under it, with its rarity, why it came, what it earns in
-- your squad and where it puts you in its set. A curio that isn't a brainrot rises as its
-- medallion. Tap anywhere else to put it away early; finds that come together queue.
--
-- The rarer it is, the more it does (its "heat"): a Common is a soft glow and a quick turn; a Rare
-- adds a burst of sparks and a ring of light; an Epic, turning rays, a flash and a chord; a
-- Legendary, confetti, a shockwave and a slam; a Mythic, the screen shaking, cinema bars, orbs
-- circling it and gold sweeping the screen; a Secret or a Limited, all of it, rays in every
-- colour, a stamp across it and a fanfare. A mutation adds to it (a Christmas Star, a Rainbow or a
-- Cosmic one most of all), in its own colour; a Christmas one brings snow. With the Movement
-- setting at Still: no shaking, flashes or confetti, only the moment.
--
-- Shown for what the server has said came to the guest (a find, a gift, a Lucky Box, a mutation
-- caught in Admin Abuse): never on a key press.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Brainrots = require(ReplicatedStorage.Shared.Brainrots)
local BrainrotFigure = require(ReplicatedStorage.Shared.BrainrotFigure)
local Brand = require(ReplicatedStorage.Shared.Brand)
local Curios = require(ReplicatedStorage.Shared.Curios)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Root = require(script.Parent.Root)
local CurioArt = require(script.Parent.CurioArt)
local Sound = require(script.Parent.Parent.Sound)
local CurioState = require(script.Parent.Parent.CurioState)

local CurioReveal = {}

local C = Brand.Colours
type Item = { id: string, line: string, gilt: number, mut: string?, mutated: boolean? }
local queue: { Item } = {}
local showing = false

-- How hot each rarity's moment is (1, a soft glow, to 6, everything).
local HEAT = { Common = 1, Uncommon = 1.5, Rare = 2, Epic = 3, Legendary = 4, Limited = 5.5, Mythic = 5, Secret = 6 }
-- Each family's name, as its line on a find says it.
local SETS: { [string]: string } = { meme = "THE MEME SET", delicacy = "THE DELICACIES", relic = "THE RELICS" }
-- The mutations that bring every colour with them.
local PRISMATIC = { rainbow = true, christmasstar = true, prism = true, cosmic = true }
local CHRISTMAS = { frost = true, candycane = true, christmasstar = true }

-- The canvas everything is laid out on (scaled to fit the screen).
local W, H = 600, 650
local CX, CY = 300, 215

local function round(f: GuiObject)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
end

local function disc(parent: Instance, name: string, size: number, colour: Color3, t: number, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(CX, CY)
	f.Size = UDim2.fromOffset(size, size)
	f.BackgroundColor3 = colour
	f.BackgroundTransparency = t
	f.BorderSizePixel = 0
	f.ZIndex = z
	round(f)
	f.Parent = parent
	return f
end

local function hue(t: number, offset: number?): Color3
	return Color3.fromHSV((t * 0.25 + (offset or 0)) % 1, 0.55, 1)
end

-- Sparks flying out from the middle.
local function sparks(stage: Instance, colour: Color3, count: number, rainbow: boolean)
	for i = 1, count do
		local s = Instance.new("Frame")
		s.Name = "Spark"
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Position = UDim2.fromOffset(CX, CY)
		local size = 5 + (i % 3) * 3
		s.Size = UDim2.fromOffset(size, size)
		s.Rotation = 45
		s.BackgroundColor3 = if rainbow then hue(i / count) else (if i % 3 == 0 then Color3.new(1, 1, 1) else colour)
		s.BorderSizePixel = 0
		s.ZIndex = 9
		s.Parent = stage
		local a = (i / count) * math.pi * 2 + math.random() * 0.3
		local r = 170 + (i % 4) * 45 + math.random() * 40
		Ease.play(s, Ease.info(0.8 + (i % 3) * 0.2, Enum.EasingStyle.Quint), {
			Position = UDim2.fromOffset(CX + math.cos(a) * r, CY + math.sin(a) * r),
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(2, 2),
			Rotation = 45 + 180,
		})
		task.delay(1.5, function()
			s:Destroy()
		end)
	end
end

-- A ring of light going out from the middle.
local function shockwave(stage: Instance, colour: Color3, delay: number, big: number)
	task.delay(delay, function()
		if not stage.Parent then
			return
		end
		local ring = disc(stage, "Shockwave", 120, colour, 1, 4)
		local edge = Instance.new("UIStroke")
		edge.Color = colour
		edge.Thickness = 5
		edge.Transparency = 0.1
		edge.Parent = ring
		Ease.play(ring, Ease.info(0.9, Enum.EasingStyle.Quint), { Size = UDim2.fromOffset(big, big) })
		Ease.play(edge, Ease.info(0.9, Enum.EasingStyle.Quad), { Transparency = 1, Thickness = 1 })
		task.delay(1, function()
			ring:Destroy()
		end)
	end)
end

-- Confetti falling over the whole screen.
local function confetti(layer: Instance, colours: { Color3 }, count: number)
	for i = 1, count do
		local p = Instance.new("Frame")
		p.Name = "Confetti"
		p.BorderSizePixel = 0
		p.BackgroundColor3 = colours[(i % #colours) + 1]
		p.Size = UDim2.fromOffset(6 + (i % 3) * 3, 10 + (i % 2) * 6)
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = math.random()
		p.Position = UDim2.new(x, 0, -0.05, -math.random(0, 120))
		p.Rotation = math.random(0, 360)
		p.ZIndex = 70
		p.Parent = layer
		local fall = 1.8 + math.random() * 1.6
		Ease.play(p, Ease.info(fall, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
			Position = UDim2.new(x + (math.random() - 0.5) * 0.25, 0, 1.08, 0),
			Rotation = p.Rotation + math.random(-540, 540),
		})
		task.delay(fall + 0.1, function()
			p:Destroy()
		end)
	end
end

-- Snow drifting down (a Christmas mutation).
local function snow(layer: Instance, count: number)
	for i = 1, count do
		local f = Instance.new("Frame")
		f.Name = "Snow"
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BackgroundTransparency = 0.15 + (i % 3) * 0.2
		local size = 3 + (i % 4) * 2
		f.Size = UDim2.fromOffset(size, size)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = math.random()
		f.Position = UDim2.new(x, 0, -0.03, -math.random(0, 200))
		f.ZIndex = 69
		round(f)
		f.Parent = layer
		local fall = 3 + math.random() * 3
		Ease.play(f, Ease.info(fall, Enum.EasingStyle.Linear), { Position = UDim2.new(x + (math.random() - 0.5) * 0.12, 0, 1.05, 0) })
		task.delay(fall + 0.1, function()
			f:Destroy()
		end)
	end
end

-- The figure on its pedestal, in a ViewportFrame: returns the frame and a function that turns it.
type Stand = { frame: ViewportFrame, model: Model, orbs: { BasePart }, ring: BasePart? }
local function stand(stage: Instance, id: string, colour: Color3, mut: string?, heat: number): Stand?
	local info = if mut then Brainrots.Mutations[mut] else nil
	local c = Curios.byId[id]
	local ok, model = pcall(BrainrotFigure.build, id, 4, if c then c.colour else nil, if info then info.colour else nil)
	if not ok or not model then
		return nil
	end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Figure"
	vp.AnchorPoint = Vector2.new(0.5, 0.5)
	vp.Position = UDim2.fromOffset(CX, CY)
	vp.Size = UDim2.fromOffset(360, 360)
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(150, 140, 135)
	vp.LightColor = Color3.fromRGB(255, 244, 226)
	vp.LightDirection = Vector3.new(-0.6, -1, -0.8)
	vp.ZIndex = 6
	vp.Parent = stage
	local world = Instance.new("WorldModel")
	world.Parent = vp
	model.Parent = world
	-- The pedestal: a dark disc with a ring of the rarity's light round its edge.
	local function cylinder(name: string, d: number, h: number, y: number, col: Color3, neon: boolean): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Cylinder
		p.Anchored = true
		p.Size = Vector3.new(h, d, d)
		p.CFrame = CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90))
		p.Color = col
		p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Parent = world
		return p
	end
	cylinder("Pedestal", 4.6, 0.5, -0.25, Color3.fromRGB(22, 20, 24), false)
	-- (The ring is a band round the pedestal's edge, below its top, so the figure stands on dark.)
	local ring = cylinder("Ring", 4.85, 0.18, -0.3, colour, true)
	cylinder("Step", 5.4, 0.3, -0.62, Color3.fromRGB(36, 30, 26), false)
	-- Orbs circling it (a Mythic and up, or a mutation).
	local orbs: { BasePart } = {}
	if heat >= 4.5 or info then
		for k = 1, (if heat >= 5.5 then 8 else 5) do
			local o = Instance.new("Part")
			o.Name = "Orb"
			o.Shape = Enum.PartType.Ball
			o.Anchored = true
			o.Material = Enum.Material.Neon
			o.Size = Vector3.new(0.32, 0.32, 0.32) * (1 + (k % 2) * 0.4)
			o.Color = if info then info.colour else colour
			o.Parent = world
			table.insert(orbs, o)
		end
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 2.9, 12), Vector3.new(0, 1.9, 0))
	camera.Parent = vp
	vp.CurrentCamera = camera
	return { frame = vp, model = model, orbs = orbs, ring = ring }
end

local function showNext()
	local item = table.remove(queue, 1)
	if not item then
		showing = false
		return
	end
	showing = true
	local c = Curios.byId[item.id]
	if not c then
		showNext()
		return
	end
	local still = Ease.motionScale < 0.3
	local heat = HEAT[c.rarity] or 1
	local colour = Curios.RarityColour[c.rarity] or C.gold
	if c.rarity == "Secret" then
		colour = Color3.fromRGB(200, 196, 230)
	end
	local mutInfo = if item.mut then Brainrots.Mutations[item.mut] else nil
	if mutInfo then
		heat = math.min(7, heat + mutInfo.rank * 1.2)
		colour = mutInfo.colour
	end
	local prismatic = c.rarity == "Secret" or c.rarity == "Limited" or (item.mut ~= nil and PRISMATIC[item.mut] == true)
	local christmas = item.mut ~= nil and CHRISTMAS[item.mut] == true

	local layer = Instance.new("TextButton")
	layer.Name = "CurioReveal"
	layer.Text = ""
	layer.AutoButtonColor = false
	layer.BackgroundColor3 = Color3.new(0, 0, 0)
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 50
	layer.Parent = Root.toasts
	Ease.play(layer, Ease.info(0.3), { BackgroundTransparency = if heat >= 3 then 0.22 else 0.45 })

	-- Cinema bars (a Mythic and up).
	local bars: { Frame } = {}
	if heat >= 5 then
		for k = 0, 1 do
			local bar = Instance.new("Frame")
			bar.Name = "Bar"
			bar.BackgroundColor3 = Color3.new(0, 0, 0)
			bar.BorderSizePixel = 0
			bar.AnchorPoint = Vector2.new(0, k)
			bar.Position = UDim2.fromScale(0, k)
			bar.Size = UDim2.new(1, 0, 0, 0)
			bar.ZIndex = 71
			bar.Parent = layer
			Ease.play(bar, Ease.info(0.45, Enum.EasingStyle.Quint), { Size = UDim2.new(1, 0, 0.075, 0) })
			table.insert(bars, bar)
		end
	end

	-- Everything else on one canvas, scaled to the screen.
	local size = Root.size()
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromOffset(W, H)
	stage.ZIndex = 51
	stage.Parent = layer
	local fit = Instance.new("UIScale")
	fit.Scale = math.clamp(math.min(size.X / W, size.Y / H) * 0.98, 0.42, 1.3)
	fit.Parent = stage
	local home = stage.Position

	-- The light behind it: a glow, a halo, and (an Epic and up) turning rays.
	local glow = disc(stage, "Glow", 60, colour, 0.55, 2)
	Ease.play(glow, Ease.info(0.7, Enum.EasingStyle.Quint), { Size = UDim2.fromOffset(300 + heat * 30, 300 + heat * 30), BackgroundTransparency = 0.84 })
	local halo = disc(stage, "Halo", 60, colour, 1, 3)
	local haloEdge = Instance.new("UIStroke")
	haloEdge.Color = colour
	haloEdge.Thickness = 3
	haloEdge.Transparency = 0.35
	haloEdge.Parent = halo
	Ease.play(halo, Ease.info(0.6, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(270, 270) })
	local raySets: { { frame: Frame, speed: number } } = {}
	local rayFrames: { Frame } = {}
	if heat >= 3 then
		for set = 1, (if heat >= 5 then 2 else 1) do
			local holder = Instance.new("Frame")
			holder.Name = "Rays"
			holder.BackgroundTransparency = 1
			holder.Size = UDim2.fromScale(1, 1)
			holder.ZIndex = 1
			holder.Parent = stage
			local count = if set == 1 then 12 else 8
			for i = 0, count - 1 do
				local ray = Instance.new("Frame")
				ray.Name = "Ray"
				ray.AnchorPoint = Vector2.new(0.5, 0.5)
				ray.Position = UDim2.fromOffset(CX, CY)
				ray.Size = UDim2.fromOffset(if set == 1 then 640 else 520, if i % 2 == 0 then 16 else 9)
				ray.Rotation = i * (180 / count) + (if set == 2 then 11 else 0)
				ray.BackgroundColor3 = if prismatic then hue(i / count) else colour
				ray.BackgroundTransparency = 1
				ray.BorderSizePixel = 0
				ray.ZIndex = 1
				ray.Parent = holder
				local g = Instance.new("UIGradient")
				g.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.35, 0.35),
					NumberSequenceKeypoint.new(0.46, 1),
					NumberSequenceKeypoint.new(0.54, 1),
					NumberSequenceKeypoint.new(0.65, 0.35),
					NumberSequenceKeypoint.new(1, 1),
				})
				g.Parent = ray
				Ease.play(ray, Ease.info(0.5, Enum.EasingStyle.Quad), { BackgroundTransparency = if set == 1 then 0.55 else 0.7 })
				table.insert(rayFrames, ray)
			end
			table.insert(raySets, { frame = holder, speed = if set == 1 then 14 else -22 })
		end
	end

	-- The piece itself: a brainrot in the round, or a curio's medallion.
	local fig = if Brainrots.is(c.id) then stand(stage, c.id, colour, item.mut, heat) else nil
	local medal: Frame? = nil
	if not fig then
		local m = CurioArt.medallion(stage, c.id, 180)
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		m.Position = UDim2.fromOffset(CX, CY)
		m.ZIndex = 7
		CurioArt.mutate(m, item.mut)
		for _, d in m:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 8
			end
		end
		local pop = Instance.new("UIScale")
		pop.Scale = if still then 1 else 0.15
		pop.Parent = m
		Ease.play(pop, Ease.info(0.6, Enum.EasingStyle.Back), { Scale = 1 })
		medal = m
	end

	-- The words, coming in under it.
	local function line(name: string, text: string, size: number, font: Font, y: number, tint: Color3, delay: number): TextLabel
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Position = UDim2.fromOffset(CX, y + (if still then 0 else 14))
		t.Size = UDim2.fromOffset(W - 40, size + 10)
		t.Text = text
		t.TextWrapped = true
		t.FontFace = font
		t.TextSize = size
		t.TextColor3 = tint
		t.TextTransparency = 1
		t.ZIndex = 20
		t.Parent = stage
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = size
		limit.MinTextSize = math.max(10, math.floor(size * 0.55))
		limit.Parent = t
		t.TextScaled = true
		Ease.play(t, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, delay), { TextTransparency = 0, Position = UDim2.fromOffset(CX, y) })
		return t
	end
	local y = 392
	if item.mutated and mutInfo then
		local kick = line("Kicker", "IT MUTATED!", 18, Brand.Fonts.heavy, 30, colour, 0.1)
		local kickEdge = Instance.new("UIStroke")
		kickEdge.Color = Color3.new(0, 0, 0)
		kickEdge.Thickness = 2
		kickEdge.Parent = kick
	end
	-- (Build 146) A Maison original says so: a brainrot only this house has.
	local rarityText = (if mutInfo then string.upper(mutInfo.name) .. "  ·  " else "") .. string.upper(c.rarity) .. (if Brainrots.is(c.id) then (if c.original then "  ·  MAISON ORIGINAL" else "  ·  BRAINROT") else "")
	line("Rarity", if heat >= 4 then "✦  " .. rarityText .. "  ✦" else rarityText, 16, Brand.Fonts.heavy, y, colour, 0.25)
	local title = line("Name", c.name, if heat >= 4 then 46 else 38, Brand.Fonts.display, y + 22, C.bone, 0.3)
	local titleEdge = Instance.new("UIStroke")
	titleEdge.Color = colour
	titleEdge.Thickness = if heat >= 4 then 2.5 else 1.5
	titleEdge.Transparency = 0.25
	titleEdge.Parent = title
	local titleGrad: UIGradient? = nil
	if prismatic then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 200)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 240, 160)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(150, 240, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 160, 255)),
		})
		g.Parent = title
		titleGrad = g
	end
	-- (A Legendary and up: the name slams down from big.)
	if heat >= 4 and not still then
		local slam = Instance.new("UIScale")
		slam.Scale = 2.4
		slam.Parent = title
		Ease.play(slam, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.3), { Scale = 1 })
	end
	line("Why", item.line .. (if item.gilt > 0 then string.format("  +%d Gilt", item.gilt) else ""), 16, Brand.Fonts.body, y + 78, C.smoke, 0.4)
	local nextY = y + 104
	if Brainrots.is(c.id) then
		local n = math.max(1, CurioState.count(c.id))
		line("Earns", string.format("Earns +%d Gilt an hour in your squad%s", Brainrots.rate(c.id, n, item.mut), if mutInfo then string.format("  ·  ×%s %s", tostring(mutInfo.mult), mutInfo.name) else ""), 16, Brand.Fonts.bodyBold, nextY, Color3.fromRGB(110, 235, 140), 0.45)
		nextY += 26
	end
	-- Where it puts the guest in its set (not for a mutation: nothing new came).
	if not item.mutated then
		local kinds, all = 0, 0
		for _, other in Curios.List do
			if other.family == c.family then
				all += 1
				if other.id == c.id or CurioState.count(other.id) > 0 then
					kinds += 1
				end
			end
		end
		if all > 0 then
			local fresh = CurioState.count(c.id) <= 1
			line("Set", string.format("%s  ·  %d OF %d IN %s", if fresh then "NEW TO YOUR COLLECTION" else "ONE MORE FOR YOUR SHELF", kinds, all, SETS[c.family] or "THE COLLECTION"), 12, Brand.Fonts.bodyBold, nextY, C.lightGold, 0.5)
			local track = Instance.new("Frame")
			track.Name = "SetTrack"
			track.AnchorPoint = Vector2.new(0.5, 0)
			track.Position = UDim2.fromOffset(CX, nextY + 22)
			track.Size = UDim2.fromOffset(260, 4)
			track.BackgroundColor3 = Color3.new(1, 1, 1)
			track.BackgroundTransparency = 0.85
			track.BorderSizePixel = 0
			track.ZIndex = 20
			track.Parent = stage
			round(track)
			local fill = Instance.new("Frame")
			fill.Name = "SetFill"
			fill.Size = UDim2.fromScale(math.max(0.02, (kinds - 1) / all), 1)
			fill.BackgroundColor3 = colour
			fill.BorderSizePixel = 0
			fill.ZIndex = 21
			fill.Parent = track
			round(fill)
			task.delay(0.6, function()
				if fill.Parent then
					Ease.play(fill, Ease.info(0.7, Enum.EasingStyle.Quart), { Size = UDim2.fromScale(math.max(0.02, kinds / all), 1) })
				end
			end)
			nextY += 34
		end
	end
	local hint = line("Hint", if fig then "Drag it to turn it  ·  Tap anywhere to carry on" else "Tap anywhere to carry on", 12, Brand.Fonts.body, math.max(nextY + 8, 590), Color3.fromRGB(170, 160, 150), 0.9)
	hint.TextTransparency = 1

	-- A stamp across it: LIMITED, SECRET, or a mutation's name (the hottest moments).
	local stampWord = if c.rarity == "Limited" then "LIMITED" elseif c.rarity == "Secret" then "SECRET" elseif mutInfo and heat >= 5 then string.upper(mutInfo.name) else nil
	if stampWord then
		local stamp = Instance.new("TextLabel")
		stamp.Name = "Stamp"
		stamp.AnchorPoint = Vector2.new(0.5, 0.5)
		-- (Build 148: lower and less tilted than it was, at CY - 120 and 14 degrees. On a phone its
		-- corner ran under the cinema bar, so "CHRISTMAS STAR" lost its first letters.)
		stamp.Position = UDim2.fromOffset(CX + 140, CY - 95)
		stamp.Size = UDim2.fromOffset(190, 46)
		stamp.Rotation = 10
		stamp.BackgroundColor3 = colour
		stamp.BackgroundTransparency = 0.05
		stamp.Text = stampWord
		stamp.TextColor3 = Color3.fromRGB(20, 14, 10)
		stamp.FontFace = Brand.Fonts.heavy
		stamp.TextSize = 22
		stamp.TextScaled = true
		stamp.ZIndex = 30
		stamp.Visible = false
		stamp.Parent = stage
		local sc = Instance.new("UICorner")
		sc.CornerRadius = UDim.new(0, 6)
		sc.Parent = stamp
		local sl = Instance.new("UITextSizeConstraint")
		sl.MaxTextSize = 22
		sl.Parent = stamp
		local se = Instance.new("UIStroke")
		se.Color = Color3.new(1, 1, 1)
		se.Thickness = 2
		se.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		se.Parent = stamp
		local slam = Instance.new("UIScale")
		slam.Scale = if still then 1 else 3
		slam.Parent = stamp
		task.delay(0.75, function()
			if stamp.Parent then
				stamp.Visible = true
				Ease.play(slam, Ease.info(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			end
		end)
	end

	-- The landing (0.5 s in): a flash, sparks, rings of light, confetti, and the sound.
	local landed = false
	task.delay(0.5, function()
		if not layer.Parent then
			return
		end
		landed = true
		if heat >= 3 and not still then
			local flash = Instance.new("Frame")
			flash.Name = "Flash"
			flash.BackgroundColor3 = Color3.new(1, 1, 1)
			flash.BackgroundTransparency = if heat >= 5 then 0.25 else 0.55
			flash.BorderSizePixel = 0
			flash.Size = UDim2.fromScale(1, 1)
			flash.ZIndex = 72
			flash.Parent = layer
			Ease.play(flash, Ease.info(0.45, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
			task.delay(0.5, function()
				flash:Destroy()
			end)
		end
		if heat >= 2 then
			sparks(stage, colour, math.floor(10 + heat * 8), prismatic)
			for k = 1, math.floor(1 + heat / 2) do
				shockwave(stage, if prismatic then hue(k / 4) else colour, (k - 1) * 0.18, 380 + heat * 50)
			end
		end
		if heat >= 4 and not still then
			local colours = { colour, C.gold, Color3.new(1, 1, 1), C.lightGold }
			if prismatic then
				colours = { hue(0), hue(0.2), hue(0.4), hue(0.6), hue(0.8), C.gold }
			end
			confetti(layer, colours, math.floor(30 + heat * 12))
		end
		if christmas and not still then
			snow(layer, 70)
		end
		if heat >= 5 then
			local sheen = Instance.new("Frame")
			sheen.Name = "Sheen"
			sheen.BackgroundColor3 = C.lightGold
			sheen.BackgroundTransparency = 0.65
			sheen.BorderSizePixel = 0
			sheen.Rotation = 12
			sheen.Size = UDim2.new(0.22, 0, 1.4, 0)
			sheen.Position = UDim2.fromScale(-0.35, -0.2)
			sheen.ZIndex = 52
			sheen.Parent = layer
			Ease.play(sheen, Ease.info(1.2, Enum.EasingStyle.Sine), { Position = UDim2.fromScale(1.15, -0.2), BackgroundTransparency = 1 })
		end
		pcall(function()
			if heat >= 5 then
				Sound.play("showDrop", 0.7)
				task.delay(0.15, function()
					Sound.play("celebrate", 0.9)
				end)
				task.delay(0.4, function()
					Sound.play("regalFanfare", 0.7)
				end)
			elseif heat >= 4 then
				Sound.play("sonicBoom", 0.6)
				Sound.play("celebrate", 0.85)
			elseif heat >= 3 then
				Sound.chime(6)
				Sound.play("crystal", 0.6)
			elseif heat >= 2 then
				Sound.shimmer()
			else
				Sound.play("reward", 0.5)
			end
		end)
	end)

	-- Every frame: the figure turns (or follows a drag), drops in and bobs, its orbs circle, the
	-- rays turn, the colours run, and the hottest moments shake the screen as it lands.
	local t0 = os.clock()
	local yaw = math.pi
	local spinSpeed = if still then 0.6 else 14
	local dragging = false
	local lastX = 0
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function(dt: number)
		if not layer.Parent then
			if conn then
				conn:Disconnect()
			end
			return
		end
		local t = os.clock() - t0
		if fig then
			if not dragging then
				spinSpeed = math.max(0.7, spinSpeed * (1 - math.min(1, dt * 2.2)))
				yaw += spinSpeed * dt
			end
			local drop = if still then 0 else math.max(0, 1 - t / 0.5)
			local fall = drop * drop * 7
			local bounce = if t > 0.5 and t < 0.95 and not still then math.sin((t - 0.5) / 0.45 * math.pi) * 0.35 else 0
			local bob = if t > 1 then math.sin(t * 2) * 0.12 else 0
			pcall(function()
				fig.model:PivotTo(CFrame.new(0, fall + bounce + bob, 0) * CFrame.Angles(0, yaw, 0))
			end)
			for k, o in fig.orbs do
				local a = t * 1.6 + k / #fig.orbs * math.pi * 2
				o.CFrame = CFrame.new(math.cos(a) * 2.6, 1.8 + math.sin(t * 2 + k) * 0.9, math.sin(a) * 2.6)
				if prismatic then
					o.Color = hue(t, k / #fig.orbs)
				end
			end
			if prismatic and fig.ring then
				(fig.ring :: BasePart).Color = hue(t)
			end
		end
		if not still then
			for _, r in raySets do
				r.frame.Rotation = t * r.speed
			end
			if prismatic then
				for i, ray in rayFrames do
					ray.BackgroundColor3 = hue(t, i / #rayFrames)
				end
				haloEdge.Color = hue(t)
				if titleGrad then
					(titleGrad :: UIGradient).Offset = Vector2.new(math.sin(t * 1.5) * 0.5, 0)
				end
			end
			-- The shake (a Mythic and up), for the second after it lands.
			if heat >= 5 and landed and t < 1.6 then
				local amp = (1.6 - t) * 9
				stage.Position = home + UDim2.fromOffset(math.random(-100, 100) / 100 * amp, math.random(-100, 100) / 100 * amp)
			elseif stage.Position ~= home then
				stage.Position = home
			end
		end
		if t > 1.1 and hint.TextTransparency > 0.3 then
			hint.TextTransparency = 0.3
		end
	end)

	-- Drag the figure to turn it (its own patch of the screen: a tap there doesn't close it).
	local links: { RBXScriptConnection } = {}
	if fig then
		local grab = Instance.new("TextButton")
		grab.Name = "Turn"
		grab.Text = ""
		grab.BackgroundTransparency = 1
		grab.AnchorPoint = Vector2.new(0.5, 0.5)
		grab.Position = UDim2.fromOffset(CX, CY)
		grab.Size = UDim2.fromOffset(300, 330)
		grab.ZIndex = 40
		grab.Parent = stage
		grab.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				lastX = input.Position.X
			end
		end)
		table.insert(links, UserInputService.InputChanged:Connect(function(input: InputObject)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local dx = input.Position.X - lastX
				lastX = input.Position.X
				yaw += dx * 0.012
			end
		end))
		table.insert(links, UserInputService.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if dragging then
					dragging = false
					spinSpeed = 0.7
				end
			end
		end))
	end
	if medal and not still then
		task.delay(0.55, function()
			local Flourish = require(script.Parent.Flourish) :: any
			if medal and medal.Parent then
				Flourish.dance(medal, 1.2)
			end
		end)
	end

	local done = false
	local function close()
		if done then
			return
		end
		done = true
		dragging = false
		for _, l in links do
			l:Disconnect()
		end
		Ease.play(layer, Ease.info(0.35), { BackgroundTransparency = 1 })
		for _, d in layer:GetDescendants() do
			if d:IsA("TextLabel") then
				Ease.play(d, Ease.info(0.3), { TextTransparency = 1, BackgroundTransparency = 1 })
			elseif d:IsA("ViewportFrame") then
				Ease.play(d, Ease.info(0.3), { ImageTransparency = 1 })
			elseif d:IsA("Frame") then
				Ease.play(d, Ease.info(0.3), { BackgroundTransparency = 1 })
			elseif d:IsA("UIStroke") then
				Ease.play(d, Ease.info(0.3), { Transparency = 1 })
			end
		end
		task.delay(0.4, function()
			if conn then
				conn:Disconnect()
			end
			layer:Destroy()
			showNext()
		end)
	end
	local opened = os.clock()
	layer.Activated:Connect(function()
		-- (Not in the first moment: a tap meant for something else mustn't throw it away.)
		if os.clock() - opened > 0.6 then
			close()
		end
	end)
	task.delay(if heat >= 5 then 6.5 elseif heat >= 4 then 5.4 elseif heat >= 3 then 4.4 elseif heat >= 2 then 3.6 else 3, close)
end

-- (Build 123) Whether a reveal is on the screen (or waiting its turn): the first steps wait for it.
function CurioReveal.showing(): boolean
	return showing
end

-- Shows (or queues) a curio coming to this guest. `mutated`: it's one they had, that's just caught
-- a mutation (Admin Abuse).
function CurioReveal.show(id: string, line: string?, gilt: number?, mut: string?, mutated: boolean?)
	table.insert(queue, { id = id, line = line or "", gilt = gilt or 0, mut = mut, mutated = mutated })
	if not showing then
		showNext()
	end
end

return CurioReveal
