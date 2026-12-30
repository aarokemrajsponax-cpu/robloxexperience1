--!strict
-- The hologram over every base that's somebody's: their face, their name and the best pet they have,
-- big enough to read from the other side of the island. Your own is gold, says so, and is seen
-- through anything in the way, so there's never any looking for it; and it has a line more, with how many
-- cocoons are waiting for you there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Look = require(script.Parent.Parent.UI.Look)

local Holo = {}
Holo.calm = false

local ROOF = 36.6 -- the top of the storey over the door
local HIGH = 61 -- the middle of the board: over the trees
local SPOT = Vector3.new(0, 0, -30)
local CLOSE = 40 -- nearer than this it's only in the way
local BLUE = Color3.fromRGB(112, 186, 255)

type Sign = { model: Model, gui: BillboardGui, ring: { BasePart }, ringAt: CFrame, key: string }
local signs: { [number]: Sign } = {}

-- What's in the nests, in a few words, and whether any of it's ready. (Home's `Nests`: "1:Rare:1767052800:120,...")
function Holo.waiting(nests: string, now: number): (string?, boolean)
	local ready, more = 0, 0
	for _, one in string.split(nests, ",") do
		local opens = tonumber(string.split(one, ":")[3])
		if opens and opens <= now then
			ready += 1
		elseif opens then
			more += 1
		end
	end
	if ready + more == 0 then
		return nil, false
	elseif ready == 0 then
		return more .. " hatching", false
	end
	return ready .. " ready" .. (if more > 0 then "  ·  " .. more .. " hatching" else " to open!"), true
end

local function made(k: number, owner: number, name: string, best: string?, finish: string?, own: boolean, key: string, eggs: string?, ready: boolean): Sign
	local colour = if own then Palette.Gold else BLUE
	local base = Plot.frame(k) * CFrame.new(SPOT)
	local m = Instance.new("Model")
	m.Name = "Holo" .. k
	-- A dish on the roof, and light spreading up from it.
	local glow: Kit.Look = { material = Enum.Material.Neon, shadow = false }
	Kit.cylinder(m, "Dish", 7, 0.7, base * CFrame.new(0, ROOF, 0), Palette.Slate, { shadow = false })
	Kit.cylinder(m, "DishGlow", 5.4, 0.8, base * CFrame.new(0, ROOF, 0), colour, glow)
	for _, s in { { 3.4, 17, 0.62 }, { 6, 13, 0.8 }, { 9, 9, 0.88 } } do
		Kit.cylinder(m, "Beam", s[1], s[2], base * CFrame.new(0, ROOF + 0.4 + s[2] / 2, 0), colour, { material = Enum.Material.Neon, shadow = false, fade = s[3] })
	end
	if own then
		-- (Yours goes on up into the sky.)
		Kit.cylinder(m, "Beam", 3.4, 220, base * CFrame.new(0, HIGH + 118, 0), colour, { material = Enum.Material.Neon, shadow = false, fade = 0.6 })
	end
	-- Three short arcs that turn round the light.
	local ring: { BasePart } = {}
	for n = 1, 3 do
		local turn = CFrame.Angles(0, n * math.pi * 2 / 3, 0)
		table.insert(ring, Kit.block(m, "Arc", Vector3.new(4.4, 0.4, 0.4), base * CFrame.new(0, ROOF + 6.2, 0) * turn * CFrame.new(0, 0, -5), colour, glow))
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		end
	end

	local at = Kit.block(m, "Board", Vector3.new(1, 1, 1), base * CFrame.new(0, HIGH, 0), colour, { shadow = false, fade = 1 })
	at.CanCollide, at.CanQuery, at.CanTouch = false, false, false
	local gui = Instance.new("BillboardGui")
	gui.Name = "Words"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	-- (Studs, so it's big close to; and some dots as well, so it can still be read a long way off.)
	-- (`deep`: a board with a line more is that much taller, and everything on it keeps its size.)
	local deep = if eggs then 1.32 else 1
	gui.Size = UDim2.new(42, 66, 12.4 * deep, 22 * deep)
	gui.LightInfluence = 0
	gui.MaxDistance = 700
	gui.AlwaysOnTop = own
	gui.Adornee = at
	gui.Parent = at
	local card = Look.box(gui, "Card", UDim2.fromScale(1, 1), nil, Look.WHITE, if own then 0.06 else 0.14)
	local corner = Look.round(card, 0)
	corner.CornerRadius = UDim.new(0.2 / deep, 0)
	Look.shade(card, if own then Color3.fromRGB(74, 56, 22) else Color3.fromRGB(26, 52, 96), Look.INK)
	Look.edge(card, colour, if own then 4 else 3)
	-- (Their face, from Roblox; their first letter under it for the moment it takes to arrive.)
	local face = Look.box(card, "Face", UDim2.fromScale(0.21, 0.8 / deep), UDim2.fromScale(0.03, 0.5 - 0.4 / deep), Palette.shade(colour, -0.5))
	Look.round(face, 0).CornerRadius = UDim.new(0.24, 0)
	Look.edge(face, colour, 2)
	local function line(parent: Instance, called: string, text: string, x: number, y: number, wide: number, high: number, c: Color3, thick: number): TextLabel
		local t = Look.text(parent, called, 100, true, c)
		t.Text = text
		t.TextScaled = true
		t.TextTruncate = Enum.TextTruncate.None
		t.Position, t.Size = UDim2.fromScale(x, y), UDim2.fromScale(wide, high)
		Look.outline(t, thick)
		return t
	end
	line(face, "Letter", string.upper(string.sub(name, 1, 1)), 0.1, 0.1, 0.8, 0.8, Look.WHITE, 2)
	local pic = Instance.new("ImageLabel")
	pic.Name = "Picture"
	pic.BackgroundTransparency = 1
	pic.Size = UDim2.fromScale(1, 1)
	pic.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", owner)
	pic.ZIndex = 2
	pic.Parent = face
	Look.round(pic, 0).CornerRadius = UDim.new(0.24, 0)
	local pet = if best then Pets.byId[best] else nil
	local rows = {
		line(card, "Name", if own then "YOUR BASE" else name, 0.275, 0.07 / deep, 0.69, 0.52 / deep, if own then Palette.Yellow else Look.WHITE, 3),
		line(card, "Best", if pet and best then Pets.title(best, finish) else "No pets yet", 0.275, 0.6 / deep, 0.69, 0.32 / deep, if pet then Look.bright(Look.rarity(pet.rarity)) else Look.SOFT, 2),
	}
	if eggs then
		table.insert(rows, line(card, "Eggs", eggs, 0.275, 0.94 / deep, 0.69, 0.3 / deep, if ready then Palette.Lime else Look.WHITE, 2))
	end
	for _, t in rows do
		t.TextXAlignment = Enum.TextXAlignment.Left
	end
	local folder = Workspace:FindFirstChild("Holograms") or Instance.new("Folder")
	folder.Name = "Holograms"
	folder.Parent = Workspace
	m.Parent = folder
	return { model = m, gui = gui, ring = ring, ringAt = base * CFrame.new(0, ROOF + 6.2, 0), key = key }
end

local function drop(k: number)
	local s = signs[k]
	if s then
		s.model:Destroy()
		signs[k] = nil
	end
end

-- `own`: your base's number.
function Holo.step(now: number, eye: Vector3, own: number?)
	local shelf = ReplicatedStorage:FindFirstChild("Homes")
	local inside = Plot.indoors(eye)
	for k = 1, Plot.COUNT do
		local data = shelf and shelf:FindFirstChild("Home" .. k)
		local owner = data and data:GetAttribute("Owner")
		if not data or type(owner) ~= "number" then
			drop(k)
			continue
		end
		local name = tostring(data:GetAttribute("OwnerName") or "")
		-- (The first is their finest.)
		local bits = string.split(string.split(tostring(data:GetAttribute("Pets") or ""), ",")[1], ":")
		local best = if bits[2] and bits[2] ~= "" then bits[2] else nil
		local finish = if bits[4] and bits[4] ~= "" then bits[4] else nil
		local eggs, ready = nil, false
		if k == own then
			eggs, ready = Holo.waiting(tostring(data:GetAttribute("Nests") or ""), Workspace:GetServerTimeNow())
		end
		local key = table.concat({ tostring(owner), name, best or "", finish or "", tostring(k == own), eggs or "" }, "|")
		local known: Sign? = signs[k]
		if known and (known.key ~= key or not known.model.Parent) then
			drop(k)
			known = nil
		end
		local s = known or made(k, owner, name, best, finish, k == own, key, eggs, ready)
		signs[k] = s
		local gap = s.ringAt.Position - eye
		s.gui.Enabled = not inside and Vector3.new(gap.X, 0, gap.Z).Magnitude > CLOSE
		if not Holo.calm and gap.Magnitude < 260 then
			for n, p in s.ring do
				p.CFrame = s.ringAt * CFrame.new(0, math.sin(now * 1.3 + k) * 0.5, 0) * CFrame.Angles(0, now * 0.8 + n * math.pi * 2 / 3, 0) * CFrame.new(0, 0, -5)
			end
		end
	end
end

return Holo
