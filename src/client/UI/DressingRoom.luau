--!strict
-- (Build 127) The Dressing Room: everything you can wear, and you in 3D beside it.
--
-- Four tabs (Outfits, Titles, Auras, Trails). On the left only what you already own or have
-- unlocked, each in a frame the colour of its rarity, the ones on you marked WEARING. On the
-- right you, standing on a lit gold pedestal, turning slowly (drag to turn yourself): tap a
-- piece and you see it on you before you wear it. Under you its name, its rarity, its line, and
-- Wear / Take off.
--
-- Outfits are layered: a hat, shades, earrings, a chain, a coat and a cape all at once, one of
-- each part of the body (the server keeps them, server/Dressing). The chips over the grid filter
-- by part, a dot on each part you've something on.
--
-- The Boutique's pieces (ShopAsk) and the Gem Shop's (GemAsk) are shown together. Wearing an aura
-- or a trail from one takes off the other's, so what you chose is what everyone sees.
--
-- A ViewportFrame draws no particles or beams, so an aura is shown here as rings and motes of
-- neon light in its colour, a trail as a ribbon of light from your back, a title over your head.
-- The camera circles you only while this is open (a RenderStepped connection, let go on close).
-- Everything else in the wardrobe (tables, lamps, chimes, cards...) and what's still to find:
-- "Full wardrobe".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Curios = require(ReplicatedStorage.Shared.Curios)
local Ease = require(ReplicatedStorage.Shared.Ease)
local GemList = require(ReplicatedStorage.Shared.GemShop)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Closet = require(script.Parent.Parent.Closet)
local Sound = require(script.Parent.Parent.Sound)
local Wearables = require(script.Parent.Parent.World.Wearables)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local DressingRoom = {}

local NAME = "DressingRoom"
local C = Brand.Colours
local rgb = Color3.fromRGB

-- Set by Main: the rest of the wardrobe (tables, lamps... and what's still to find).
DressingRoom.openFull = function() end

DressingRoom.Tabs = { { "look", "Outfits" }, { "title", "Titles" }, { "aura", "Auras" }, { "trail", "Trails" } }

local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Limited = 5 }

export type Entry = {
	key: string, -- "<source>:<id>"
	source: string, -- "closet" (the Boutique's) or "gem" (the Gem Shop's)
	kind: string, -- the kind its own counter knows it by (look, aura, trail, nameplate, title)
	tab: string,
	id: string,
	name: string,
	rarity: string,
	colour: Color3,
	accent: Color3?,
	rainbow: boolean,
	line: string,
	slot: string?, -- an outfit piece's part of the body; "Title" or "Nameplate" on the Titles tab
	glyph: string?,
	worn: boolean,
}

local function rarityColour(r: string): Color3
	return Curios.RarityColour[r] or C.gold
end

local function colourOf(style: any): Color3
	if type(style) == "table" then
		for _, k in { "colour", "frame", "felt", "back" } do
			if typeof(style[k]) == "Color3" then
				return style[k]
			end
		end
		if type(style.colours) == "table" and typeof(style.colours[1]) == "Color3" then
			return style.colours[1]
		end
	end
	return C.gold
end

local function gemAsk(request: { [string]: any }): any
	local ok, result = pcall(function()
		return Remotes.func("GemAsk"):InvokeServer(request)
	end)
	return if ok then result else nil
end

-- Everything wearable that's yours, from both counters, by tab. (Pure: the tests call it too.)
function DressingRoom.entries(closet: any, gems: any): { [string]: { Entry } }
	local out: { [string]: { Entry } } = { look = {}, title = {}, aura = {}, trail = {} }
	local kinds = if type(closet) == "table" and type(closet.kinds) == "table" then closet.kinds else {}
	local equipped = if type(closet) == "table" and type(closet.equipped) == "table" then closet.equipped else {}
	local outfit = if type(closet) == "table" and type(closet.outfit) == "table" then closet.outfit else nil
	local seen: { [string]: boolean } = {}
	for _, pair in { { "look", "look" }, { "aura", "aura" }, { "trail", "trail" }, { "nameplate", "title" } } do
		local kind, tab = pair[1], pair[2]
		for _, p in (if type(kinds[kind]) == "table" then kinds[kind] else {}) do
			if type(p) == "table" and type(p.id) == "string" and not seen["closet:" .. p.id] and p.owned ~= false then
				seen["closet:" .. p.id] = true
				local style = if type(p.style) == "table" then p.style else {}
				local worn: boolean
				if kind == "look" then
					if p.worn ~= nil then
						worn = p.worn == true
					elseif outfit then
						worn = false
						for _, id in outfit do
							if id == p.id then
								worn = true
							end
						end
					else
						worn = equipped.look == p.id
					end
				else
					worn = equipped[kind] == p.id
				end
				local item = Wardrobe.get(p.id)
				local slot: string? = nil
				if kind == "look" then
					local s = if type(p.slot) == "string" then p.slot elseif item then Wardrobe.slotOf(item) else "body"
					slot = Wardrobe.SlotNames[s] or "Body"
				elseif kind == "nameplate" then
					slot = "Nameplate"
				end
				table.insert(out[tab], {
					key = "closet:" .. p.id,
					source = "closet",
					kind = kind,
					tab = tab,
					id = p.id,
					name = tostring(p.name or p.id),
					rarity = if type(p.rarity) == "string" and RANK[p.rarity] then p.rarity else "Common",
					colour = colourOf(style),
					accent = if typeof(style.accent) == "Color3" then style.accent else nil,
					rainbow = style.rainbow == true,
					line = tostring(p.line or ""),
					slot = slot,
					glyph = nil,
					worn = worn,
				})
			end
		end
	end
	if type(gems) == "table" and type(gems.owned) == "table" then
		for id, has in gems.owned do
			local item = GemList.byId[id]
			if has and item and (item.kind == "aura" or item.kind == "trail" or item.kind == "title") then
				local style: any = item.style or {}
				local kind: string = item.kind
				table.insert(out[kind], {
					key = "gem:" .. id,
					source = "gem",
					kind = kind,
					tab = kind,
					id = id,
					name = item.name,
					rarity = GemList.rarityOf(item),
					colour = colourOf(style),
					accent = if type(style.colours) == "table" and typeof(style.colours[2]) == "Color3" then style.colours[2] else nil,
					rainbow = style.rainbow == true,
					line = item.line,
					slot = if item.kind == "title" then "Title" else nil,
					glyph = item.glyph,
					worn = gems[item.kind] == id,
				})
			end
		end
	end
	-- What's on you first, then the rarest, then by name.
	for _, list in out do
		table.sort(list, function(a, b)
			if a.worn ~= b.worn then
				return a.worn
			end
			local ra, rb = RANK[a.rarity] or 0, RANK[b.rarity] or 0
			if ra ~= rb then
				return ra > rb
			end
			return a.name < b.name
		end)
	end
	return out
end

-- The outfit to show on the stand-in: what's worn, with `try` (a piece tapped) in its part.
function DressingRoom.tryOn(list: { Entry }, try: Entry?): { string }
	local bySlot: { [string]: string } = {}
	for _, e in list do
		if e.worn and e.slot then
			bySlot[e.slot] = e.id
		end
	end
	if try and try.tab == "look" and try.slot then
		bySlot[try.slot] = try.id
	end
	local ids: { string } = {}
	for _, s in Wardrobe.Slots do
		local id = bySlot[Wardrobe.SlotNames[s]]
		if id then
			table.insert(ids, id)
		end
	end
	return ids
end

---------------------------------------------------------------------------------------------------
-- The stage: you, in 3D
---------------------------------------------------------------------------------------------------
type Stage = {
	frame: ViewportFrame,
	world: WorldModel,
	camera: Camera,
	model: Model?,
	fx: Folder,
	angle: number,
	dragging: boolean,
	spin: number,
	lastX: number?,
}

local FEET = 0 -- the pedestal's top; the stand-in stands on it

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, colour: Color3, material: Enum.Material, shape: Enum.PartType?, transparency: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = colour
	p.Material = material
	p.Transparency = transparency or 0
	p.Parent = parent
	return p
end

-- A plain gold-and-black mannequin: when there's no character to copy.
local function mannequin(): Model
	local m = Instance.new("Model")
	m.Name = "Likeness"
	local skin = rgb(226, 184, 146)
	local suit = rgb(34, 30, 40)
	local function limb(name: string, size: Vector3, y: number, x: number, colour: Color3): Part
		return part(m, name, size, CFrame.new(x, FEET + y, 0), colour, Enum.Material.SmoothPlastic)
	end
	limb("LeftLowerLeg", Vector3.new(0.9, 2, 0.9), 1, -0.5, rgb(22, 20, 26))
	limb("RightLowerLeg", Vector3.new(0.9, 2, 0.9), 1, 0.5, rgb(22, 20, 26))
	limb("UpperTorso", Vector3.new(2, 2, 1), 3, 0, suit)
	limb("LeftUpperArm", Vector3.new(0.9, 2, 0.9), 3, -1.5, suit)
	limb("RightUpperArm", Vector3.new(0.9, 2, 0.9), 3, 1.5, suit)
	limb("HumanoidRootPart", Vector3.new(2, 2, 1), 3, 0, suit).Transparency = 1
	local head = part(m, "Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, FEET + 4.65, 0), skin, Enum.Material.SmoothPlastic)
	head.Shape = Enum.PartType.Ball
	return m
end

-- A still copy of your own character, its feet on the pedestal, facing the camera's start.
local function likeness(): Model
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") or not character:FindFirstChild("Head") then
		return mannequin()
	end
	local was = character.Archivable
	local ok, copy = pcall(function(): Instance?
		character.Archivable = true
		return character:Clone()
	end)
	pcall(function()
		character.Archivable = was
	end)
	if not ok or not copy or not copy:IsA("Model") then
		return mannequin()
	end
	local m = copy :: Model
	m.Name = "Likeness"
	local fine = pcall(function()
		-- Its feet at the pedestal's top: the root's own height above the ground it stood on.
		local hum = m:FindFirstChildOfClass("Humanoid")
		local hip = if hum then hum.HipHeight else 2
		local rootPart = m:FindFirstChild("HumanoidRootPart") :: BasePart
		local lift = hip + rootPart.Size.Y / 2
		local move = CFrame.new(0, FEET + lift, 0) * (rootPart.CFrame - rootPart.CFrame.Position):Inverse() * CFrame.new(-rootPart.CFrame.Position)
		local drop: { Instance } = {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CFrame = move * d.CFrame
			elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("BillboardGui") or d:IsA("Sound") or d:IsA("Light") or (d:IsA("Folder") and d.Name == "MaisonOutfit") then
				table.insert(drop, d)
			end
			-- (The aura you wear in the house, its box and its magic circle: the preview draws its own.)
			if d.Name == "MaisonAuraBody" or d.Name == "MaisonCircleHub" then
				table.insert(drop, d)
			end
		end
		for _, d in drop do
			d:Destroy()
		end
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end)
	if not fine then
		m:Destroy()
		return mannequin()
	end
	return m
end

local function placeCamera(st: Stage)
	local r = 12.5
	local a = st.angle
	local eye = Vector3.new(math.sin(a) * r, FEET + 4.2, -math.cos(a) * r)
	local target = Vector3.new(0, FEET + 2.7, 0)
	st.camera.CFrame = CFrame.lookAt(eye, target)
	-- (The light comes from over the camera's shoulder, wherever it is.)
	st.frame.LightDirection = (target - eye).Unit + Vector3.new(0, -0.9, 0)
end

local function newStage(parent: Instance): Stage
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Avatar"
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.ZIndex = 3
	vp.Ambient = rgb(120, 110, 120)
	vp.LightColor = rgb(255, 238, 210)
	vp.Parent = parent
	local world = Instance.new("WorldModel")
	world.Parent = vp
	-- The pedestal: black lacquer, a gold rim and a ring of light round its foot.
	local up = CFrame.Angles(0, 0, math.rad(90))
	part(world, "Pedestal", Vector3.new(0.7, 5.6, 5.6), CFrame.new(0, FEET - 0.35, 0) * up, rgb(18, 16, 22), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	part(world, "Rim", Vector3.new(0.14, 5.75, 5.75), CFrame.new(0, FEET - 0.02, 0) * up, C.gold, Enum.Material.Metal, Enum.PartType.Cylinder)
	part(world, "Ring", Vector3.new(0.1, 6.3, 6.3), CFrame.new(0, FEET - 0.68, 0) * up, C.glow, Enum.Material.Neon, Enum.PartType.Cylinder)
	local fx = Instance.new("Folder")
	fx.Name = "Preview"
	fx.Parent = world
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = vp
	vp.CurrentCamera = camera
	local st: Stage = { frame = vp, world = world, camera = camera, model = nil, fx = fx, angle = 0, dragging = false, spin = 0.35, lastX = nil }
	local model = likeness()
	model.Parent = world
	st.model = model
	placeCamera(st)
	return st
end

-- An aura as light the viewport can draw: a glowing ring at your feet, motes circling you, and
-- for the rarest a great circle on the floor with columns of light round it.
local function previewAura(st: Stage, e: Entry)
	local rank = RANK[e.rarity] or 1
	local up = CFrame.Angles(0, 0, math.rad(90))
	local c1 = e.colour
	local c2 = e.accent or c1:Lerp(Color3.new(1, 1, 1), 0.5)
	part(st.fx, "AuraRing", Vector3.new(0.08, 3.4, 3.4), CFrame.new(0, FEET + 0.08, 0) * up, c1, Enum.Material.Neon, Enum.PartType.Cylinder, 0.15)
	local motes = 6 + rank * 2
	for i = 1, motes do
		local a = i / motes * math.pi * 2
		local y = FEET + 0.6 + (i % 4) * 1.15
		local r = 1.9 + (i % 3) * 0.25
		part(st.fx, "Mote", Vector3.one * (0.18 + (i % 2) * 0.1), CFrame.new(math.cos(a) * r, y, math.sin(a) * r), if i % 2 == 0 then c1 else c2, Enum.Material.Neon, Enum.PartType.Ball, 0.1)
	end
	if rank >= 5 then
		-- The magic circle: two rings, and bars between them like a star.
		part(st.fx, "Circle", Vector3.new(0.06, 8.4, 8.4), CFrame.new(0, FEET - 0.62, 0) * up, c1, Enum.Material.Neon, Enum.PartType.Cylinder, 0.25)
		part(st.fx, "CircleInner", Vector3.new(0.07, 7.6, 7.6), CFrame.new(0, FEET - 0.6, 0) * up, rgb(10, 8, 12), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		for i = 1, 5 do
			local a = i / 5 * math.pi * 2
			part(st.fx, "Star", Vector3.new(0.12, 0.05, 6.9), CFrame.new(0, FEET - 0.55, 0) * CFrame.Angles(0, a, 0) * CFrame.new(1.6, 0, 0) * CFrame.Angles(0, math.rad(54), 0), c2, Enum.Material.Neon, nil, 0.2)
		end
		local beams = if rank >= 6 then 6 else 4
		for i = 1, beams do
			local a = i / beams * math.pi * 2 + 0.4
			part(st.fx, "Beam", Vector3.new(0.12, 6.5, 0.12), CFrame.new(math.cos(a) * 3.6, FEET + 2.6, math.sin(a) * 3.6) * CFrame.Angles(0, 0, math.rad(8)), c2, Enum.Material.Neon, nil, 0.35)
		end
	end
end

-- A trail: a long ribbon of light from your back, narrowing and fading as it goes.
local function previewTrail(st: Stage, e: Entry)
	local rank = RANK[e.rarity] or 1
	local n = 9 + rank
	local rainbow = { rgb(70, 255, 170), rgb(80, 200, 255), rgb(170, 90, 255), rgb(255, 120, 200), rgb(255, 214, 110) }
	for i = 1, n do
		local t = (i - 1) / (n - 1)
		local width = 2.2 * (1 - t * 0.75) * (if rank >= 5 then 1.25 else 1)
		local colour = if e.rainbow then rainbow[(i - 1) % #rainbow + 1] else e.colour:Lerp(e.accent or Color3.new(1, 1, 1), t * 0.5)
		-- Out from the back (+Z is behind you here), curving a little to the side and down.
		local z = 0.7 + i * 0.85
		local x = math.sin(t * 2.2) * 0.9
		local y = FEET + 3.1 - t * 1.4
		part(st.fx, "Ribbon", Vector3.new(0.06, width, 0.9), CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(90), 0), colour, Enum.Material.Neon, nil, 0.1 + t * 0.7)
		if rank >= 3 and i % 2 == 0 then
			part(st.fx, "Spark", Vector3.one * 0.16, CFrame.new(x + 0.6, y + width * 0.4, z), Color3.new(1, 1, 1):Lerp(colour, 0.3), Enum.Material.Neon, Enum.PartType.Ball, 0.2 + t * 0.6)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The panel
---------------------------------------------------------------------------------------------------
local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function stroke(parent: Instance, colour: Color3, transparency: number, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = colour
	s.Transparency = transparency
	s.Thickness = thickness or 1
	s.Parent = parent
	return s
end

local function label(parent: Instance, name: string, text: string, size: number, font: Font, colour: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextSize = Theme.textSize(size, "body")
	t.FontFace = font
	t.TextColor3 = colour
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Parent = parent
	return t
end

function DressingRoom.open(startTab: string?)
	if Root.isOpen(NAME) then
		return
	end
	local size = Root.size()
	local w = Root.panelWidth(1060)
	local h = math.max(300, math.min(660, size.Y - 66 - 22))
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, h))
	Theme.list(content, 8).VerticalAlignment = Enum.VerticalAlignment.Top
	local inner = w - 40
	local wide = inner >= 560
	-- (A short screen, a phone held sideways: a slimmer header, and no row of keys at the foot:
	-- the panel's own close is at its corner, and "Full wardrobe" moves up into the header.)
	local short = Root.phone() or size.Y < 520
	-- Header: the name, how it works, and the rest of the wardrobe.
	local head = Instance.new("Frame")
	head.Name = "Head"
	head.BackgroundTransparency = 1
	head.LayoutOrder = 1
	head.Size = UDim2.new(1, 0, 0, if short then 32 else 52)
	head.Parent = content
	if not short then
		local kicker = label(head, "Kicker", "THE MAISON", 11, Brand.Fonts.bodyBold, C.gold)
		kicker.Size = UDim2.new(0.6, 0, 0, 14)
	end
	local title = label(head, "Title", "The Dressing Room", if short then 22 else 26, Brand.Fonts.display, C.bone)
	title.Position = UDim2.fromOffset(0, if short then 0 else 16)
	title.Size = UDim2.new(0.6, 0, 0, if short then 30 else 34)
	if short then
		local more = Instance.new("TextButton")
		more.Name = "FullWardrobe"
		more.AnchorPoint = Vector2.new(1, 0.5)
		more.Position = UDim2.new(1, -44, 0.5, 0)
		more.AutomaticSize = Enum.AutomaticSize.X
		more.Size = UDim2.fromOffset(0, 28)
		more.BackgroundColor3 = rgb(26, 22, 30)
		more.Text = "Full wardrobe ›"
		more.FontFace = Brand.Fonts.bodyBold
		more.TextSize = Theme.textSize(12, "body")
		more.TextColor3 = C.lightGold
		more.Parent = head
		corner(more, 14)
		stroke(more, C.gold, 0.5, 1)
		local mp = Instance.new("UIPadding")
		mp.PaddingLeft = UDim.new(0, 12)
		mp.PaddingRight = UDim.new(0, 12)
		mp.Parent = more
		more.Activated:Connect(function()
			Theme.playClick()
			Root.close(NAME)
			DressingRoom.openFull()
		end)
	else
		local hint = label(head, "Hint", "Only what's yours · tap to try it on", 13, Brand.Fonts.body, C.smoke)
		hint.AnchorPoint = Vector2.new(1, 0)
		hint.Position = UDim2.new(1, 0, 0, 22)
		hint.Size = UDim2.new(0.4, 0, 0, 18)
		hint.TextXAlignment = Enum.TextXAlignment.Right
	end

	local tab = if startTab == "title" or startTab == "aura" or startTab == "trail" then startTab else "look"
	local slotFilter = "All"
	local chosenKey: string? = nil
	local entries: { [string]: { Entry } } = { look = {}, title = {}, aura = {}, trail = {} }
	local closetData: any = nil
	local gemData: any = nil
	local loaded = false
	local busy = false

	-- The body: the grid on the left, you on the right (stacked on a narrow screen).
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.LayoutOrder = 3
	body.Size = UDim2.new(1, 0, 0, 300)
	body.Parent = content
	local leftW = if wide then math.floor(inner * 0.54) else inner
	local left = Instance.new("Frame")
	left.Name = "Owned"
	left.BackgroundTransparency = 1
	left.Size = if wide then UDim2.new(0, leftW, 1, 0) else UDim2.new(1, 0, 0.5, -6)
	left.Position = if wide then UDim2.new() else UDim2.new(0, 0, 0.5, 6)
	left.Parent = body
	-- (The parts of the body in a row that scrolls sideways where it's wider than the screen.)
	local chips = Instance.new("ScrollingFrame")
	chips.Name = "Chips"
	chips.BackgroundTransparency = 1
	chips.BorderSizePixel = 0
	chips.Size = UDim2.new(1, 0, 0, 30)
	chips.CanvasSize = UDim2.new()
	chips.AutomaticCanvasSize = Enum.AutomaticSize.X
	chips.ScrollingDirection = Enum.ScrollingDirection.X
	chips.ScrollBarThickness = 0
	chips.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	chips.Parent = left
	Theme.list(chips, 6, true).HorizontalAlignment = Enum.HorizontalAlignment.Left
	local grid = Instance.new("ScrollingFrame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.Position = UDim2.fromOffset(0, 38)
	grid.Size = UDim2.new(1, 0, 1, -38)
	grid.CanvasSize = UDim2.new()
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.ScrollingDirection = Enum.ScrollingDirection.Y
	grid.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	grid.ScrollBarThickness = 4
	grid.ScrollBarImageColor3 = C.gold
	grid.Parent = left
	local gpad = Instance.new("UIPadding")
	gpad.PaddingTop = UDim.new(0, 4)
	gpad.PaddingLeft = UDim.new(0, 4)
	gpad.PaddingRight = UDim.new(0, 10)
	gpad.PaddingBottom = UDim.new(0, 8)
	gpad.Parent = grid
	local cols = if leftW >= 470 then 3 else 2
	local cellW = (leftW - 14 - 12 * (cols - 1)) / cols
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(1 / cols, -math.ceil(12 * (cols - 1) / cols) - 1, 0, 136)
	layout.CellPadding = UDim2.fromOffset(12, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid

	-- The stage.
	local stageBox = Instance.new("Frame")
	stageBox.Name = "Stage"
	stageBox.BackgroundColor3 = rgb(14, 11, 18)
	stageBox.BorderSizePixel = 0
	stageBox.ClipsDescendants = true
	stageBox.Size = if wide then UDim2.new(1, -(leftW + 20), 1, 0) else UDim2.new(1, 0, 0.5, -6)
	stageBox.Position = if wide then UDim2.new(0, leftW + 20, 0, 0) else UDim2.new()
	stageBox.Parent = body
	corner(stageBox, 18)
	local edge = stroke(stageBox, C.gold, 0.25, 1.5)
	Theme.edge(edge)
	local floor = Instance.new("UIGradient")
	floor.Rotation = 90
	floor.Color = ColorSequence.new(rgb(36, 28, 44), rgb(8, 7, 10))
	floor.Parent = stageBox
	-- A spotlight from above, and the glow of an aura behind you.
	local spot = Instance.new("Frame")
	spot.Name = "Spotlight"
	spot.AnchorPoint = Vector2.new(0.5, 0)
	spot.Position = UDim2.fromScale(0.5, 0)
	spot.Size = UDim2.fromScale(0.55, 0.8)
	spot.BackgroundColor3 = rgb(255, 241, 200)
	spot.BorderSizePixel = 0
	spot.ZIndex = 1
	spot.Parent = stageBox
	local sg = Instance.new("UIGradient")
	sg.Rotation = 90
	sg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(1, 1) })
	sg.Parent = spot
	local halo = Instance.new("Frame")
	halo.Name = "AuraGlow"
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.fromScale(0.5, 0.42)
	halo.Size = UDim2.fromScale(0.62, 0.7)
	halo.BorderSizePixel = 0
	halo.ZIndex = 2
	halo.Visible = false
	halo.Parent = stageBox
	corner(halo, 999)
	local hg = Instance.new("UIGradient")
	hg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) })
	hg.Parent = halo
	local view = Instance.new("Frame")
	view.Name = "View"
	view.BackgroundTransparency = 1
	view.Size = UDim2.new(1, 0, 1, -122)
	view.ZIndex = 3
	view.Parent = stageBox
	local st = newStage(view)
	local titleOver = label(stageBox, "TitlePreview", "", 18, Brand.Fonts.display, C.lightGold)
	titleOver.AnchorPoint = Vector2.new(0.5, 0)
	titleOver.Position = UDim2.new(0.5, 0, 0, 14)
	titleOver.Size = UDim2.new(1, -40, 0, 24)
	titleOver.TextXAlignment = Enum.TextXAlignment.Center
	titleOver.ZIndex = 5
	titleOver.Visible = false
	local turnHint = label(stageBox, "TurnHint", "⟲  Drag to turn", 12, Brand.Fonts.bodyBold, C.smoke)
	turnHint.AnchorPoint = Vector2.new(0.5, 1)
	turnHint.Position = UDim2.new(0.5, 0, 1, -128)
	turnHint.Size = UDim2.new(1, 0, 0, 16)
	turnHint.TextXAlignment = Enum.TextXAlignment.Center
	turnHint.TextTransparency = 0.35
	turnHint.ZIndex = 5

	-- The details: name, rarity, line, Wear / Take off.
	local det = Instance.new("Frame")
	det.Name = "Details"
	det.AnchorPoint = Vector2.new(0, 1)
	det.Position = UDim2.fromScale(0, 1)
	det.Size = UDim2.new(1, 0, 0, 120)
	det.BackgroundColor3 = rgb(8, 7, 10)
	det.BackgroundTransparency = 0.15
	det.BorderSizePixel = 0
	det.ZIndex = 6
	det.Parent = stageBox
	local detLine = Instance.new("Frame")
	detLine.Name = "Hairline"
	detLine.BackgroundColor3 = C.gold
	detLine.BackgroundTransparency = 0.6
	detLine.BorderSizePixel = 0
	detLine.Size = UDim2.new(1, 0, 0, 1)
	detLine.ZIndex = 7
	detLine.Parent = det
	local pieceName = label(det, "PieceName", "", 20, Brand.Fonts.display, C.bone)
	pieceName.Position = UDim2.fromOffset(18, 12)
	pieceName.Size = UDim2.new(1, -150, 0, 26)
	pieceName.ZIndex = 7
	-- (Build 137) A long name a size or two smaller, rather than cut short.
	Theme.fit(pieceName, pieceName.TextSize, 14)
	local chip = Instance.new("TextLabel")
	chip.Name = "Rarity"
	chip.AnchorPoint = Vector2.new(1, 0)
	chip.Position = UDim2.new(1, -16, 0, 14)
	chip.Size = UDim2.fromOffset(110, 22)
	chip.BackgroundTransparency = 0.82
	chip.FontFace = Brand.Fonts.heavy
	chip.TextSize = Theme.textSize(11, "body")
	chip.ZIndex = 7
	chip.Parent = det
	corner(chip, 11)
	local chipEdge = stroke(chip, C.gold, 0, 1)
	local pieceLine = label(det, "PieceLine", "", 12, Brand.Fonts.body, C.smoke)
	pieceLine.Position = UDim2.fromOffset(18, 42)
	pieceLine.Size = UDim2.new(1, -36, 0, 18)
	pieceLine.ZIndex = 7
	local keys = Instance.new("Frame")
	keys.Name = "Keys"
	keys.AnchorPoint = Vector2.new(1, 1)
	keys.Position = UDim2.new(1, -14, 1, -10)
	keys.Size = UDim2.new(1, -28, 0, 40)
	keys.BackgroundTransparency = 1
	keys.ZIndex = 7
	keys.Parent = det
	Theme.list(keys, 8, true).HorizontalAlignment = Enum.HorizontalAlignment.Right
	local keyW = math.clamp(math.floor((inner - (if wide then leftW + 20 else 0) - 50) / 2), 110, 170)

	-- Keeps the body exactly as tall as the panel leaves it.
	local rebuild: () -> ()
	local wear: (e: Entry) -> ()
	local takeOff: (e: Entry) -> ()

	local function current(): Entry?
		for _, e in entries[tab] do
			if e.key == chosenKey then
				return e
			end
		end
		return nil
	end

	local function showPreview()
		for _, c in st.fx:GetChildren() do
			c:Destroy()
		end
		local e = current()
		-- The outfit: what's on you, with the piece tapped tried on in its part.
		if st.model then
			pcall(Wearables.dress, st.model, DressingRoom.tryOn(entries.look, if e and e.tab == "look" then e else nil))
		end
		-- An aura or a trail: the one tapped, else the one you wear.
		local function wornIn(t: string): Entry?
			for _, x in entries[t] do
				if x.worn then
					return x
				end
			end
			return nil
		end
		local aura = if e and e.tab == "aura" then e else wornIn("aura")
		local trail = if e and e.tab == "trail" then e else wornIn("trail")
		if aura then
			previewAura(st, aura)
			halo.Visible = true
			halo.BackgroundColor3 = aura.colour
		else
			halo.Visible = false
		end
		if trail then
			previewTrail(st, trail)
		end
		local t = if e and e.tab == "title" then e else wornIn("title")
		if t then
			titleOver.Visible = true
			titleOver.Text = if t.slot == "Nameplate" then "— " .. t.name .. " —" else "« " .. t.name .. " »"
			titleOver.TextColor3 = t.colour
		else
			titleOver.Visible = false
		end
	end

	local function showDetails()
		for _, c in keys:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local e = current()
		if not e then
			pieceName.Text = if loaded then "Nothing here yet" else "One moment..."
			pieceLine.Text = if loaded then "The Boutique, the Gem Shop, your levels and ranks all bring pieces here." else ""
			chip.Visible = false
			local k = Theme.key(keys, "Full wardrobe", false, function()
				Root.close(NAME)
				DressingRoom.openFull()
			end, keyW)
			k.ZIndex = 8
			return
		end
		pieceName.Text = e.name
		pieceLine.Text = if e.slot and e.tab == "look" then e.slot .. " · " .. e.line else e.line
		local rc = rarityColour(e.rarity)
		chip.Visible = true
		chip.Text = string.upper(e.rarity)
		chip.TextColor3 = rc
		chip.BackgroundColor3 = rc
		chipEdge.Color = rc
		if e.worn then
			local off = Theme.key(keys, "Take off", false, function()
				takeOff(e)
			end, keyW)
			off.ZIndex = 8
			local on = Theme.key(keys, "Wearing ✓", true, function()
				Toast.show(e.name, "Already on you.", 2)
			end, keyW)
			on.ZIndex = 8
		else
			local on = Theme.key(keys, "Wear", true, function()
				wear(e)
			end, keyW)
			on.ZIndex = 8
		end
	end

	local function card(e: Entry, order: number)
		local rc = rarityColour(e.rarity)
		local chosen = e.key == chosenKey
		local b = Instance.new("TextButton")
		b.Name = "Card_" .. e.id
		b.LayoutOrder = order
		b.AutoButtonColor = false
		b.Text = ""
		b.BackgroundColor3 = rgb(28, 22, 34)
		b.BorderSizePixel = 0
		b.Parent = grid
		corner(b, 14)
		local bg = Instance.new("UIGradient")
		bg.Rotation = 90
		bg.Color = ColorSequence.new(rgb(36, 28, 44), rgb(16, 13, 20))
		bg.Parent = b
		local ring = stroke(b, if chosen then C.bone else rc, if chosen or e.worn then 0 else 0.45, if chosen or e.worn then 2.5 else 1.5)
		-- Its art: a glow of its rarity, and its colour (or its glyph) in a gold-rimmed medallion.
		local art = Instance.new("Frame")
		art.Name = "Art"
		art.BackgroundColor3 = rc
		art.BorderSizePixel = 0
		art.Position = UDim2.fromOffset(8, 8)
		art.Size = UDim2.new(1, -16, 0, 74)
		art.Parent = b
		corner(art, 10)
		local ag = Instance.new("UIGradient")
		ag.Rotation = 90
		ag.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 0.62), NumberSequenceKeypoint.new(1, 0.9) })
		ag.Parent = art
		local medal = Instance.new("Frame")
		medal.Name = "Swatch"
		medal.AnchorPoint = Vector2.new(0.5, 0.5)
		-- (Below the WEARING tag on a narrow card.)
		local small = cellW < 165
		medal.Position = UDim2.fromScale(0.5, if small then 0.62 else 0.52)
		medal.Size = if small then UDim2.fromOffset(38, 38) else UDim2.fromOffset(46, 46)
		medal.BackgroundColor3 = e.colour
		medal.BorderSizePixel = 0
		medal.Parent = art
		corner(medal, 99)
		stroke(medal, if RANK[e.rarity] and RANK[e.rarity] >= 5 then C.brightGold else C.lightGold, 0.15, 2)
		if e.rainbow then
			local rg = Instance.new("UIGradient")
			rg.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, rgb(70, 255, 170)),
				ColorSequenceKeypoint.new(0.5, rgb(170, 90, 255)),
				ColorSequenceKeypoint.new(1, rgb(255, 214, 110)),
			})
			rg.Parent = medal
			medal.BackgroundColor3 = Color3.new(1, 1, 1)
		end
		if e.glyph then
			local g = Instance.new("TextLabel")
			g.Name = "Glyph"
			g.BackgroundTransparency = 1
			g.Size = UDim2.fromScale(1, 1)
			g.Text = e.glyph
			g.TextSize = 24
			g.Font = Enum.Font.SourceSans
			g.Parent = medal
		end
		if e.worn then
			local tag = Instance.new("TextLabel")
			tag.Name = "Wearing"
			tag.BackgroundColor3 = C.gold
			tag.Position = UDim2.fromOffset(6, 6)
			tag.AutomaticSize = Enum.AutomaticSize.X
			tag.Size = UDim2.fromOffset(0, 18)
			local tp = Instance.new("UIPadding")
			tp.PaddingLeft = UDim.new(0, 7)
			tp.PaddingRight = UDim.new(0, 7)
			tp.Parent = tag
			tag.Text = "WEARING"
			tag.FontFace = Brand.Fonts.heavy
			tag.TextSize = Theme.textSize(10, "body")
			tag.TextColor3 = rgb(28, 20, 6)
			tag.Parent = art
			corner(tag, 9)
		end
		local nm = label(b, "PieceName", e.name, 14, Brand.Fonts.bodyBold, C.bone)
		nm.Position = UDim2.fromOffset(12, 90)
		nm.Size = UDim2.new(1, -24, 0, 18)
		-- (Build 137) A long name ("Diamond Tennis Chain") a size smaller, and on two lines if it
		-- still won't fit: never cut short.
		local room = math.floor(cellW) - 24
		if Theme.measure(e.name, nm.TextSize, nm.FontFace).X > room then
			nm.TextSize = Theme.textSize(12, "body")
			if Theme.measure(e.name, nm.TextSize, nm.FontFace).X > room then
				nm.TextWrapped = true
				nm.TextTruncate = Enum.TextTruncate.None
				nm.TextYAlignment = Enum.TextYAlignment.Top
				nm.Position = UDim2.fromOffset(12, 84)
				nm.Size = UDim2.new(1, -24, 0, 32)
			end
		end
		local twoLines = nm.TextWrapped
		-- (Its part of the body, or Title / Nameplate, in a small tag at the art's top right.)
		if e.slot then
			local slotTag = Instance.new("TextLabel")
			slotTag.Name = "Slot"
			slotTag.AnchorPoint = Vector2.new(1, 0)
			slotTag.Position = UDim2.new(1, -6, 0, 6)
			slotTag.AutomaticSize = Enum.AutomaticSize.X
			slotTag.Size = UDim2.fromOffset(0, 18)
			slotTag.BackgroundColor3 = rgb(8, 7, 10)
			slotTag.BackgroundTransparency = 0.25
			slotTag.Text = string.upper(e.slot)
			slotTag.FontFace = Brand.Fonts.bodyBold
			slotTag.TextSize = Theme.textSize(10, "body")
			slotTag.TextColor3 = C.lightGold
			slotTag.Parent = art
			corner(slotTag, 9)
			local sp = Instance.new("UIPadding")
			sp.PaddingLeft = UDim.new(0, 7)
			sp.PaddingRight = UDim.new(0, 7)
			sp.Parent = slotTag
		end
		local rl = label(b, "Rarity", string.upper(e.rarity), 11, Brand.Fonts.bodyBold, rc)
		rl.Position = UDim2.fromOffset(12, if twoLines then 117 else 110)
		rl.Size = UDim2.new(1, -24, 0, 14)
		b.MouseEnter:Connect(function()
			if e.key ~= chosenKey then
				ring.Transparency = 0.1
			end
			Theme.playHover()
		end)
		b.MouseLeave:Connect(function()
			if e.key ~= chosenKey then
				ring.Transparency = if e.worn then 0 else 0.45
			end
		end)
		b.Activated:Connect(function()
			Theme.playClick()
			chosenKey = e.key
			rebuild()
		end)
		return b
	end

	local function fillChips()
		for _, c in chips:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local names: { string } = {}
		if tab == "look" then
			for _, s in Wardrobe.Slots do
				table.insert(names, Wardrobe.SlotNames[s])
			end
		elseif tab == "title" then
			names = { "Title", "Nameplate" }
		end
		if #names == 0 then
			local n = #entries[tab]
			local t = label(chips, "Count", if n == 1 then "1 owned" else tostring(n) .. " owned", 13, Brand.Fonts.bodyBold, C.smoke)
			t.Size = UDim2.new(1, 0, 1, 0)
			return
		end
		local wornIn: { [string]: boolean } = {}
		for _, e in entries[tab] do
			if e.worn and e.slot then
				wornIn[e.slot] = true
			end
		end
		table.insert(names, 1, "All")
		for i, n in names do
			local b = Instance.new("TextButton")
			b.Name = "Slot_" .. n
			b.LayoutOrder = i
			b.AutoButtonColor = false
			b.AutomaticSize = Enum.AutomaticSize.X
			b.Size = UDim2.fromOffset(0, 28)
			b.BackgroundColor3 = if slotFilter == n then C.gold else rgb(26, 22, 30)
			b.BackgroundTransparency = if slotFilter == n then 0 else 0.15
			b.Text = (if wornIn[n] then "• " else "") .. n
			b.FontFace = Brand.Fonts.bodyBold
			b.TextSize = Theme.textSize(12, "body")
			b.TextColor3 = if slotFilter == n then rgb(28, 20, 6) else C.bone
			b.Parent = chips
			corner(b, 14)
			stroke(b, C.lightGold, if slotFilter == n then 0.2 else 0.75, 1)
			local p = Instance.new("UIPadding")
			p.PaddingLeft = UDim.new(0, 12)
			p.PaddingRight = UDim.new(0, 12)
			p.Parent = b
			b.Activated:Connect(function()
				Theme.playClick()
				slotFilter = n
				rebuild()
			end)
		end
	end

	rebuild = function()
		if not grid.Parent then
			return
		end
		for _, c in grid:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local list = entries[tab]
		if chosenKey == nil or current() == nil then
			chosenKey = if list[1] then list[1].key else nil
		end
		fillChips()
		local shown = 0
		for i, e in list do
			if slotFilter == "All" or e.slot == slotFilter then
				card(e, i)
				shown += 1
			end
		end
		if shown == 0 then
			local empty = label(grid, "Empty", if not loaded then "One moment..." elseif #list == 0 then "None yet. The Boutique, the Gem Shop and your levels bring them here." else "Nothing worn here yet.", 13, Brand.Fonts.body, C.smoke)
			empty.TextWrapped = true
			empty.TextTruncate = Enum.TextTruncate.None
		end
		showDetails()
		showPreview()
	end

	local function load()
		task.spawn(function()
			local data = Closet.ask({ op = "wardrobe" })
			local gems = gemAsk({ op = "state" })
			if not grid.Parent then
				return
			end
			if type(data) == "table" and data.kinds then
				closetData = data
			end
			if type(gems) == "table" and type(gems.owned) == "table" then
				gemData = gems
			end
			loaded = true
			entries = DressingRoom.entries(closetData, gemData)
			rebuild()
		end)
	end

	local function done(ok: boolean, name: string, put: boolean)
		if ok then
			pcall(Sound.shimmer)
			Toast.show("The Dressing Room", if put then name .. ", worn." else name .. ", taken off.", 2)
		else
			Toast.show("The Dressing Room", "That can't be changed just now.", 2)
		end
	end

	wear = function(e: Entry)
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local r: any
			if e.source == "closet" then
				r = Closet.ask({ op = "equip", kind = e.kind, id = e.id })
				-- (One aura and one trail at a time, whichever counter it's from.)
				if type(r) == "table" and r.ok and (e.kind == "aura" or e.kind == "trail") and gemData and type(gemData[e.kind]) == "string" and gemData[e.kind] ~= "" then
					gemAsk({ op = "equip", kind = e.kind, id = "" })
				end
			else
				r = gemAsk({ op = "equip", kind = e.kind, id = e.id })
				local ok = type(r) == "table" and r.ok
				local equipped = if closetData and type(closetData.equipped) == "table" then closetData.equipped else {}
				if ok and (e.kind == "aura" or e.kind == "trail") and type(equipped[e.kind]) == "string" and equipped[e.kind] ~= "" then
					Closet.ask({ op = "equip", kind = e.kind, id = "" })
				end
			end
			busy = false
			done(type(r) == "table" and r.ok == true, e.name, true)
			load()
		end)
	end

	takeOff = function(e: Entry)
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local r: any
			if e.source == "closet" then
				local slot: string? = nil
				if e.kind == "look" then
					for _, s in Wardrobe.Slots do
						if Wardrobe.SlotNames[s] == e.slot then
							slot = s
						end
					end
				end
				r = Closet.ask({ op = "equip", kind = e.kind, id = "", slot = slot })
			else
				r = gemAsk({ op = "equip", kind = e.kind, id = "" })
			end
			busy = false
			done(type(r) == "table" and r.ok == true, e.name, false)
			load()
		end)
	end

	local tabs = Theme.tabs(content, DressingRoom.Tabs, tab, function(id: string)
		tab = id
		slotFilter = "All"
		chosenKey = nil
		rebuild()
	end, 2)
	local _ = tabs
	local foot = Instance.new("Frame")
	foot.Visible = not short
	foot.Name = "Foot"
	foot.BackgroundTransparency = 1
	foot.LayoutOrder = 4
	foot.Size = UDim2.new(1, 0, 0, 44)
	foot.Parent = content
	Theme.list(foot, 10, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
	Theme.key(foot, "Full wardrobe", false, function()
		Root.close(NAME)
		DressingRoom.openFull()
	end, 200)
	Theme.key(foot, "Close", true, function()
		Root.close(NAME)
	end, 200)
	Theme.fillRest(body)

	-- Turning: slowly on its own (not for a guest who's asked for stillness), or by dragging.
	local conns: { RBXScriptConnection } = {}
	table.insert(conns, view.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			st.dragging = true
			st.lastX = input.Position.X
		end
	end))
	table.insert(conns, UserInputService.InputChanged:Connect(function(input: InputObject)
		if st.dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local x = input.Position.X
			if st.lastX then
				st.angle -= (x - st.lastX) * 0.012
			end
			st.lastX = x
			placeCamera(st)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			st.dragging = false
			st.lastX = nil
		end
	end))
	table.insert(conns, RunService.RenderStepped:Connect(function(dt: number)
		if st.dragging or Ease.motionScale < 0.3 then
			return
		end
		st.angle = (st.angle + dt * st.spin) % (math.pi * 2)
		placeCamera(st)
	end))
	table.insert(conns, Closet.ThingsChanged:Connect(load))
	Root.open(NAME, group, function()
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
	end)
	rebuild()
	load()
end

return DressingRoom
