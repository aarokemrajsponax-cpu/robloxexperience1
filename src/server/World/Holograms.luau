--!strict
-- (Build 109) The house's holograms: displays that are part of the architecture, not two flat
-- signs. Each stands on a black lacquer emitter ringed in champagne, a soft column of light rising
-- from its lens to a panel of smoked light framed in fine champagne lines, a few motes drifting up
-- through it. What's on the panel is a SurfaceGui written by the server (the same for every guest);
-- each screen draws its slow scan line and the faint breathing of its glass (World/HologramMotion).
--
--   The Quartermaster's desk (the Executive's Anteroom), either side of him:
--     How to get an invitation   every way there is, plainly, with the house's own figures
--     The Gear Store             the gear and its prices (from shared/Executive), a prompt to buy
--   The Basement Stair:
--     The Best Times             the course's fastest, refreshed with the boards
--     Skip a Stage               the Robux skip at Roblox's own price (Purchases/Catalog), bought
--                                through the house's purchase window and receipts only
--
-- Nothing here grants anything: every purchase goes through the existing secure paths.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Kit = require(script.Parent.Kit)

local L = Kit.Looks

local Holograms = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local CHAMPAGNE = rgb(216, 188, 132)
local IVORY = rgb(244, 238, 227)
local PARCHMENT = rgb(217, 207, 190)
local SOFT = { collide = false, query = false, shadow = false }

export type Hologram = { model: Model, screen: BasePart, gui: SurfaceGui, body: Frame }

local function label(parent: Instance, text: string, size: number, font: Font, colour: Color3, order: number, props: { [string]: any }?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = "Line" .. order
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 0, math.ceil(size * 1.3))
	t.AutomaticSize = Enum.AutomaticSize.Y
	t.Text = text
	t.TextSize = size
	t.FontFace = font
	t.TextColor3 = colour
	t.TextWrapped = true
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.LayoutOrder = order
	t.TextStrokeTransparency = 0.85
	if props then
		for k, v in props do
			(t :: any)[k] = v
		end
	end
	t.Parent = parent
	return t
end

-- A hologram `w` wide and `h` tall, its panel's middle `lift` studs over the floor at `base`
-- (facing the way `base` looks), its light in `accent`.
function Holograms.build(parent: Instance, name: string, base: CFrame, w: number, h: number, lift: number, accent: Color3, pps: number?): Hologram
	local m = Kit.model(parent, name)
	-- The emitter: a low lacquer drum, a champagne ring, and the lens of light on top.
	Kit.cylinder(m, "Emitter", 0.9, math.min(4, w * 0.45), base * CFrame.new(0, 0.45, 0) * CFrame.Angles(0, 0, math.rad(90)), L.blackLacquer, SOFT)
	Kit.cylinder(m, "EmitterRing", 0.12, math.min(4, w * 0.45) + 0.12, base * CFrame.new(0, 0.86, 0) * CFrame.Angles(0, 0, math.rad(90)), { color = CHAMPAGNE, material = Enum.Material.Metal, reflectance = 0.25 }, SOFT)
	local lens = Kit.cylinder(m, "Lens", 0.06, math.min(3, w * 0.32), base * CFrame.new(0, 0.93, 0) * CFrame.Angles(0, 0, math.rad(90)), { color = accent, material = Enum.Material.Neon, transparency = 0.15 }, SOFT)
	-- The column of light from the lens up to the panel's foot.
	local footY = lift - h / 2
	if footY > 1.2 then
		Kit.part(m, "Column", Vector3.new(w * 0.7, footY - 0.95, 0.05), base * CFrame.new(0, 0.95 + (footY - 0.95) / 2, 0), { color = accent, material = Enum.Material.Neon, transparency = 0.9 }, SOFT)
	end
	-- The panel: an unseen glass carrying the display, framed in fine champagne lines of light.
	local panelCf = base * CFrame.new(0, lift, 0)
	local screen = Kit.part(m, "Screen", Vector3.new(w, h, 0.05), panelCf, { color = rgb(10, 12, 16), material = Enum.Material.Glass, transparency = 0.82 }, SOFT)
	local edge = { color = CHAMPAGNE, material = Enum.Material.Neon, transparency = 0.35 }
	Kit.part(m, "FrameTop", Vector3.new(w + 0.16, 0.07, 0.07), panelCf * CFrame.new(0, h / 2, 0), edge, SOFT)
	Kit.part(m, "FrameFoot", Vector3.new(w + 0.16, 0.07, 0.07), panelCf * CFrame.new(0, -h / 2, 0), edge, SOFT)
	Kit.part(m, "FrameLeft", Vector3.new(0.07, h, 0.07), panelCf * CFrame.new(-w / 2, 0, 0), edge, SOFT)
	Kit.part(m, "FrameRight", Vector3.new(0.07, h, 0.07), panelCf * CFrame.new(w / 2, 0, 0), edge, SOFT)
	-- Its light on the floor and the guests in front of it, and a few motes drifting up.
	Kit.pointLight(screen, 0.8, math.max(12, w * 2), accent)
	local motes = Instance.new("Attachment")
	motes.Parent = lens
	local e = Instance.new("ParticleEmitter")
	e.Name = "Motes"
	e.Rate = 3
	e.Lifetime = NumberRange.new(2.5, 4)
	e.Speed = NumberRange.new(0.6, 1.2)
	e.SpreadAngle = Vector2.new(18, 18)
	e.EmissionDirection = Enum.NormalId.Left -- (the lens is a cylinder on its side: Left is up)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	e.Color = ColorSequence.new(accent:Lerp(Color3.new(1, 1, 1), 0.4))
	e.Parent = motes
	-- The display.
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Display"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pps or 60
	gui.LightInfluence = 0
	gui.Brightness = 1.6
	gui.MaxDistance = 120
	gui.ClipsDescendants = true
	gui.Parent = screen
	local glass = Instance.new("Frame")
	glass.Name = "Glass"
	glass.Size = UDim2.fromScale(1, 1)
	glass.BackgroundColor3 = accent:Lerp(rgb(8, 10, 14), 0.82)
	glass.BackgroundTransparency = 0.3
	glass.BorderSizePixel = 0
	glass.Parent = gui
	local sheen = Instance.new("UIGradient")
	sheen.Rotation = 90
	sheen.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.35) })
	sheen.Parent = glass
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Size = UDim2.fromScale(1, 1)
	body.Parent = glass
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.07, 0)
	pad.PaddingBottom = UDim.new(0.06, 0)
	pad.PaddingLeft = UDim.new(0.07, 0)
	pad.PaddingRight = UDim.new(0.07, 0)
	pad.Parent = body
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, 10)
	list.Parent = body
	screen:SetAttribute("Accent", accent)
	CollectionService:AddTag(screen, "MaisonHologram")
	return { model = m, screen = screen, gui = gui, body = body }
end

-- A heading on a hologram: its small capitals, its name, a line of light under it.
function Holograms.heading(body: Frame, kicker: string, title: string, accent: Color3)
	label(body, string.upper(kicker), 24, Brand.Fonts.bodyBold, accent:Lerp(IVORY, 0.45), 1)
	label(body, title, 52, Brand.Fonts.display, IVORY, 2)
	local rule = Instance.new("Frame")
	rule.Name = "Rule"
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = CHAMPAGNE
	rule.Size = UDim2.new(0.6, 0, 0, 2)
	rule.LayoutOrder = 3
	rule.Parent = body
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = rule
end

-- A row: words on the left, a figure on the right (a price, a time), on a faint band of glass.
function Holograms.row(body: Frame, order: number, left: string, sub: string?, right: string?, highlight: boolean?): Frame
	local r = Instance.new("Frame")
	r.Name = "Row" .. order
	r.BackgroundColor3 = if highlight then CHAMPAGNE else Color3.new(1, 1, 1)
	r.BackgroundTransparency = if highlight then 0.82 else 0.94
	r.BorderSizePixel = 0
	r.Size = UDim2.new(1, 0, 0, if sub then 92 else 64)
	r.LayoutOrder = order
	r.Parent = body
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = r
	local s = Instance.new("UIStroke")
	s.Color = CHAMPAGNE
	s.Transparency = if highlight then 0.2 else 0.7
	s.Parent = r
	local words = label(r, left, 30, Brand.Fonts.bodyBold, IVORY, 1, {
		Name = "Left",
		AutomaticSize = Enum.AutomaticSize.None,
		Position = UDim2.fromOffset(20, if sub then 10 else 0),
		Size = UDim2.new(if right then 0.66 else 1, -24, 0, if sub then 40 else 64),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
	})
	local _ = words
	if sub then
		label(r, sub, 22, Brand.Fonts.body, PARCHMENT, 2, {
			Name = "Sub",
			AutomaticSize = Enum.AutomaticSize.None,
			Position = UDim2.fromOffset(20, 50),
			Size = UDim2.new(if right then 0.66 else 1, -24, 0, 32),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextWrapped = false,
		})
	end
	if right then
		label(r, right, 30, Brand.Fonts.figures, CHAMPAGNE:Lerp(IVORY, 0.25), 3, {
			Name = "Right",
			AutomaticSize = Enum.AutomaticSize.None,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -20, 0, 0),
			Size = UDim2.new(0.34, -10, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextWrapped = false,
		})
	end
	return r
end

-- A closing line (how to act on it) at a hologram's foot.
function Holograms.foot(body: Frame, text: string, order: number)
	label(body, text, 22, Brand.Fonts.body, PARCHMENT, order)
end

-- Every row on a hologram cleared (to be written again).
function Holograms.clear(body: Frame)
	for _, c in body:GetChildren() do
		if c:IsA("Frame") and string.sub(c.Name, 1, 3) == "Row" then
			c:Destroy()
		end
	end
end

-- The figures the live holograms show, set by Main (the Basement's boards, the skip's price).
Holograms.leaders = function(): { { name: string, score: number } }
	return {}
end
Holograms.skipPrice = function(): number?
	return nil
end
Holograms.offerSkip = function(_player: Player): (boolean, string?)
	return false, "That isn't on sale yet."
end
Holograms.tell = function(_player: Player, _title: string, _line: string) end

local live: { leaders: Frame?, skip: Frame? } = {}

function Holograms.setLive(kind: string, body: Frame)
	(live :: any)[kind] = body
end

local function clock(seconds: number): string
	local m = math.floor(seconds / 60)
	local s = seconds - m * 60
	return string.format("%d:%05.2f", m, s)
end

-- Writes the live holograms again from the house's figures (every board refresh).
function Holograms.refresh()
	local board = live.leaders
	if board and board.Parent then
		Holograms.clear(board)
		local ok, list = pcall(Holograms.leaders)
		local rows = if ok and type(list) == "table" then list else {}
		if #rows == 0 then
			Holograms.row(board, 10, "Nobody yet", "The first clean run to the Treasury tops it.", nil)
		end
		for i = 1, math.min(5, #rows) do
			local e = rows[i]
			Holograms.row(board, 10 + i, string.format("%s   %s", ({ "I", "II", "III", "IV", "V" })[i], tostring(e.name)), nil, clock(tonumber(e.score) or 0), i == 1)
		end
	end
	local skip = live.skip
	if skip and skip.Parent then
		Holograms.clear(skip)
		local ok, price = pcall(Holograms.skipPrice)
		local p = if ok and type(price) == "number" then price else nil
		local r = Holograms.row(skip, 10, "Skip a Stage", "One stage on, at any depth", if p then utf8.char(0xE002) .. " " .. tostring(p) else "Soon", true)
		-- (Roblox's Robux mark is drawn in Builder Sans: the price is set in it, Roblox's own figure.)
		local right = r:FindFirstChild("Right")
		if p and right and right:IsA("TextLabel") then
			right.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
		end
		Holograms.row(skip, 11, "Paid for once, kept", "Used in your next run if not now", nil)
		Holograms.row(skip, 12, "Never on the boards", "A skipped run isn't timed", nil)
	end
end

function Holograms.start()
	task.spawn(function()
		while true do
			pcall(Holograms.refresh)
			task.wait(30)
		end
	end)
end

return Holograms
