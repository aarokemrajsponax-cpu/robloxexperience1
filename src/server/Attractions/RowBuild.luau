--!strict
-- (Build 150) The Luxe Row's gallery (server/Attractions/Row decides everything in it): the marble
-- floor, the red-carpet runway, twelve vaults with their plinths, gold collect pads, lock plates,
-- laser curtains and nameplates, the odds board by the west door, the way home and the way to the
-- Residence. Geometry from shared/LuxeRow; positions are the Row's origin plus those.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Brand = require(ReplicatedStorage.Shared.Brand)
local LuxePlan = require(ReplicatedStorage.Shared.Luxe)
local LuxeRow = require(ReplicatedStorage.Shared.LuxeRow)
local Kit = require(script.Parent.Parent.World.Kit)
local Portal = require(script.Parent.Parent.Holidays.Portal)

local RowBuild = {}
local L = Kit.Looks
local rgb = Color3.fromRGB
local GOLD = rgb(232, 182, 72)
local SOFT = { collide = false, query = false, shadow = false }

-- Each vault's own colour, round the Row (its floor's inlay, its pads' edge, its nameplate's line).
RowBuild.COLOURS = {
	rgb(214, 62, 92), rgb(232, 182, 72), rgb(90, 160, 255), rgb(110, 210, 130), rgb(190, 110, 255), rgb(255, 140, 70),
	rgb(90, 210, 230), rgb(255, 110, 180), rgb(200, 200, 205), rgb(150, 230, 90), rgb(255, 214, 140), rgb(120, 140, 255),
}

export type VaultParts = {
	model: Model,
	tops: { [number]: BasePart }, -- each plinth's top (a piece stands on it)
	plinths: { [number]: Model },
	collect: BasePart,
	lock: BasePart,
	laser: BasePart,
	name: TextLabel, -- the nameplate's name
	status: TextLabel, -- LOCKED 0:42 / OPEN / CLOSED
	till: TextLabel, -- the till over the collect pad
	rate: TextLabel, -- +12 Gilt a second
}

export type Built = {
	root: Model,
	vaults: { [number]: VaultParts },
	runway: Folder, -- the pieces coming down the carpet
	pieces: Folder, -- the pieces on the vaults' plinths
	homeArch: BasePart?,
	residenceArch: BasePart?,
}

local function label(parent: Instance, text: string, colour: Color3, font: Font?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	t.TextColor3 = colour
	t.TextScaled = true
	t.FontFace = font or Brand.Fonts.display
	t.Parent = parent
	return t
end

-- A sign's face, written by the server as things change (a SurfaceGui with one line on it).
local function face(part: BasePart, normal: Enum.NormalId, text: string, colour: Color3): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = normal
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0
	gui.Brightness = 1.6
	gui.MaxDistance = 160
	gui.Parent = part
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = gui
	return label(gui, text, colour)
end

-- A floating line over a point (a BillboardGui on an invisible anchor).
local function floating(parent: Instance, at: Vector3, w: number, h: number, text: string, colour: Color3, range: number): TextLabel
	local anchor = Kit.part(parent, "Anchor", Vector3.new(0.4, 0.4, 0.4), CFrame.new(at), L.ink, SOFT)
	anchor.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(w, h)
	gui.MaxDistance = range
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.Parent = anchor
	local t = label(gui, text, colour)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = rgb(8, 8, 10)
	stroke.Parent = t
	return t
end

local function pad(parent: Instance, name: string, at: Vector3, colour: Color3, ring: Color3): BasePart
	local half = LuxeRow.PAD_HALF
	Kit.part(parent, name .. "Rim", Vector3.new(half * 2 + 0.8, 0.3, half * 2 + 0.8), CFrame.new(at + Vector3.new(0, 0.15, 0)), { color = ring, material = Enum.Material.Neon }, SOFT)
	local p = Kit.part(parent, name, Vector3.new(half * 2, 0.4, half * 2), CFrame.new(at + Vector3.new(0, 0.2, 0)), { color = colour, material = Enum.Material.Metal, reflectance = 0.25 })
	Kit.pointLight(p, 1.2, 12, ring)
	return p
end

local function vault(parent: Instance, o: Vector3, i: number): VaultParts
	local v = LuxeRow.vault(i)
	local m = Kit.model(parent, "Vault" .. i)
	m:SetAttribute("Vault", i)
	local colour = RowBuild.COLOURS[i] or GOLD
	local s = v.side
	local back = s * LuxeRow.BACK
	local front = s * LuxeRow.FRONT
	local H = LuxeRow.WALL_H
	-- Its floor: dark marble with an inlay of its colour round the edge.
	Kit.span(m, "Floor", o + Vector3.new(v.minX, 0, v.minZ), o + Vector3.new(v.maxX, 0.2, v.maxZ), L.blackMarble)
	-- (A thin border of its colour, not a whole floor of it.)
	local lo, hi = math.min(front, back) + 1.5, math.max(front, back) - 1.5
	local inlay = { color = colour:Lerp(rgb(20, 20, 24), 0.35), material = Enum.Material.Marble }
	Kit.span(m, "Inlay", o + Vector3.new(v.minX + 1.5, 0.2, lo), o + Vector3.new(v.minX + 2.3, 0.26, hi), inlay, SOFT)
	Kit.span(m, "Inlay", o + Vector3.new(v.maxX - 2.3, 0.2, lo), o + Vector3.new(v.maxX - 1.5, 0.26, hi), inlay, SOFT)
	Kit.span(m, "Inlay", o + Vector3.new(v.minX + 1.5, 0.2, lo), o + Vector3.new(v.maxX - 1.5, 0.26, lo + 0.8), inlay, SOFT)
	Kit.span(m, "Inlay", o + Vector3.new(v.minX + 1.5, 0.2, hi - 0.8), o + Vector3.new(v.maxX - 1.5, 0.26, hi), inlay, SOFT)
	-- Its walls: black lacquer to the back and sides, brass along the top.
	Kit.span(m, "BackWall", o + Vector3.new(v.minX - 1, 0, back - 0.5 * s), o + Vector3.new(v.maxX + 1, H, back + 0.5 * s), L.blackLacquer)
	for _, x in { v.minX, v.maxX } do
		Kit.span(m, "SideWall", o + Vector3.new(x - 1, 0, math.min(front, back)), o + Vector3.new(x + 1, H, math.max(front, back)), L.blackLacquer)
		Kit.span(m, "SideCap", o + Vector3.new(x - 1.2, H, math.min(front, back)), o + Vector3.new(x + 1.2, H + 0.5, math.max(front, back)), L.brass, SOFT)
		-- A pier at the front, in the vault's light.
		Kit.part(m, "Pier", Vector3.new(2.6, H + 2, 2.6), CFrame.new(o + Vector3.new(x, (H + 2) / 2, front)), L.blackLacquer)
		Kit.part(m, "PierGlow", Vector3.new(0.3, H - 2, 0.3), CFrame.new(o + Vector3.new(x, H / 2, front - 1.4 * s)), { color = colour, material = Enum.Material.Neon }, SOFT)
	end
	Kit.span(m, "BackCap", o + Vector3.new(v.minX - 1.2, H, back - 0.7 * s), o + Vector3.new(v.maxX + 1.2, H + 0.5, back + 0.7 * s), L.brass, SOFT)
	-- The nameplate over the open front.
	local plate = Kit.part(m, "Nameplate", Vector3.new(LuxeRow.WIDTH - 6, 3.4, 0.4), CFrame.lookAt(o + Vector3.new(v.cx, H + 1, front), o + Vector3.new(v.cx, H + 1, 0)), L.blackLacquer, { collide = false })
	Kit.part(m, "NameplateLine", Vector3.new(LuxeRow.WIDTH - 6, 0.2, 0.5), CFrame.lookAt(o + Vector3.new(v.cx, H - 0.8, front), o + Vector3.new(v.cx, H - 0.8, 0)), { color = colour, material = Enum.Material.Neon }, SOFT)
	local name = face(plate, Enum.NormalId.Front, "VAULT " .. i, rgb(255, 228, 170))
	-- The laser curtain across the front (seen only while it's locked or closed).
	-- (A faint red glass with bright beams across it: the beams say "locked", the vault stays seen.)
	local laser = Kit.part(m, "Laser", Vector3.new(LuxeRow.WIDTH, H - 1, 0.2), CFrame.new(o + Vector3.new(v.cx, (H - 1) / 2, front)), { color = rgb(255, 60, 80), material = Enum.Material.Glass }, SOFT)
	laser.Transparency = 1
	for k = 1, 8 do
		local beam = Kit.part(laser, "Beam", Vector3.new(LuxeRow.WIDTH, 0.1, 0.1), CFrame.new(o + Vector3.new(v.cx, k * 1.75, front)), { color = rgb(255, 60, 80), material = Enum.Material.Neon }, SOFT)
		beam.Transparency = 1
	end
	local status = floating(m, o + Vector3.new(v.cx, H + 4.6, front), 9, 1.6, "OPEN", rgb(140, 255, 170), 140)
	-- The gold collect pad and the lock plate.
	local collect = pad(m, "CollectPad", o + LuxeRow.collectPad(i), rgb(232, 182, 72), rgb(255, 214, 120))
	local lock = pad(m, "LockPlate", o + LuxeRow.lockPlate(i), rgb(60, 64, 76), rgb(255, 70, 90))
	local till = floating(m, o + LuxeRow.collectPad(i) + Vector3.new(0, 6, 0), 7, 1.4, "0 GILT", rgb(255, 214, 120), 90)
	local rate = floating(m, o + LuxeRow.collectPad(i) + Vector3.new(0, 4.4, 0), 6, 0.9, "+0 / s", rgb(200, 240, 200), 70)
	floating(m, o + LuxeRow.lockPlate(i) + Vector3.new(0, 5, 0), 6, 1, "LOCK", rgb(255, 140, 150), 70)
	-- The plinths: two rows of eight.
	local tops: { [number]: BasePart } = {}
	local plinths: { [number]: Model } = {}
	for slot = 1, LuxeRow.PLINTHS_MAX do
		local at = o + LuxeRow.plinth(i, slot)
		local pm = Kit.model(m, "Plinth" .. slot)
		Kit.part(pm, "Base", Vector3.new(4, 0.5, 4), CFrame.new(at + Vector3.new(0, 0.45, 0)), L.blackMarble)
		Kit.part(pm, "Column", Vector3.new(3.2, 2.6, 3.2), CFrame.new(at + Vector3.new(0, 2, 0)), L.blackMarble)
		local top = Kit.part(pm, "Top", Vector3.new(3.7, 0.35, 3.7), CFrame.new(at + Vector3.new(0, 3.45, 0)), L.brass)
		top:SetAttribute("Slot", slot)
		Kit.part(pm, "Glow", Vector3.new(3.3, 0.12, 3.3), CFrame.new(at + Vector3.new(0, 3.2, 0)), { color = colour, material = Enum.Material.Neon, transparency = 0.4 }, SOFT)
		tops[slot] = top
		plinths[slot] = pm
	end
	-- Lit by two brass sconces on the back wall, over the plinths.
	for _, dx in { -10, 10 } do
		local at = o + Vector3.new(v.cx + dx, 11, back - 1.1 * s)
		Kit.part(m, "SconcePlate", Vector3.new(1.4, 2.2, 0.3), CFrame.new(at), L.brass, SOFT)
		local shade = Kit.part(m, "Sconce", Vector3.new(1.2, 1, 1), CFrame.new(at + Vector3.new(0, 0.4, -0.6 * s)), { color = rgb(255, 228, 180), material = Enum.Material.Neon, transparency = 0.15 }, SOFT)
		Kit.pointLight(shade, 1.3, 30, rgb(255, 222, 170))
	end
	return { model = m, tops = tops, plinths = plinths, collect = collect, lock = lock, laser = laser, name = name, status = status, till = till, rate = rate }
end

-- The board by the west door: the runway's odds, as they're used (shared/LuxeRow.Odds).
local function oddsBoard(parent: Instance, o: Vector3)
	local lines = { { text = "THE RUNWAY'S ODDS", size = 0.12, font = Brand.Fonts.display, color = rgb(255, 214, 140) } }
	local total = 0
	for _, r in LuxeRow.Odds do
		total += r.weight
	end
	for _, r in LuxeRow.Odds do
		local grade = LuxePlan.rarityOf[r.rarity]
		table.insert(lines, { text = string.format("%s   %s%%", string.upper(r.rarity), string.format("%g", math.floor(r.weight / total * 1000 + 0.5) / 10)), size = 0.08, font = Brand.Fonts.display, color = if grade then grade.colour else rgb(230, 230, 230) })
	end
	table.insert(lines, { text = string.format("GOLD FINISH %g%% · EARNS x%g", LuxeRow.GOLD_CHANCE * 100, LuxeRow.GOLD_MULT), size = 0.07, font = Brand.Fonts.display, color = GOLD })
	table.insert(lines, { text = "Bought with Gilt only. Never sold for Robux.", size = 0.06, font = Brand.Fonts.display, color = rgb(220, 220, 225) })
	local board = Kit.part(parent, "OddsBoard", Vector3.new(14, 12, 0.4), CFrame.new(o) * LuxeRow.ODDS_BOARD, L.blackLacquer)
	Kit.engrave(board, Enum.NormalId.Front, lines, { ppu = 60, lit = false, brightness = 1.6, maxDistance = 120 })
end

function RowBuild.build(parent: Instance, o: Vector3, goHome: (player: Player) -> (), goResidence: (player: Player) -> ()): Built
	local root = Kit.model(parent, "LuxeRow")
	root:SetAttribute("Attraction", "row")
	local arch = Kit.model(root, "Architecture")
	-- The gallery's floor, its long walls and a lamp line over the runway.
	Kit.span(arch, "Ground", o + Vector3.new(-170, -2, -80), o + Vector3.new(170, 0, 80), L.wetStone)
	Kit.span(arch, "Gallery", o + Vector3.new(-160, 0, -LuxeRow.FRONT), o + Vector3.new(160, 0.15, LuxeRow.FRONT), L.boneMarble)
	Kit.span(arch, "Runway", o + Vector3.new(LuxeRow.RUN_FROM - 4, 0.15, -LuxeRow.RUN_HALF), o + Vector3.new(LuxeRow.RUN_TO + 4, 0.35, LuxeRow.RUN_HALF), L.carpet)
	for _, z in { -LuxeRow.RUN_HALF, LuxeRow.RUN_HALF } do
		Kit.span(arch, "RunwayEdge", o + Vector3.new(LuxeRow.RUN_FROM - 4, 0.15, z - 0.3), o + Vector3.new(LuxeRow.RUN_TO + 4, 0.45, z + 0.3), { color = GOLD, material = Enum.Material.Neon }, SOFT)
	end
	for x = LuxeRow.RUN_FROM, LuxeRow.RUN_TO, 34 do
		for _, z in { -14, 14 } do
			local post = Kit.post(arch, "Lamp", 9, 0.6, o + Vector3.new(x, 0, z), L.darkBrass)
			local globe = Kit.ball(arch, "Globe", 1.6, o + Vector3.new(x, 9.6, z), { color = rgb(255, 230, 190), material = Enum.Material.Neon }, SOFT)
			Kit.pointLight(globe, 1, 26, rgb(255, 222, 170))
			post.CanQuery = false
		end
	end
	-- The two ends: the curtain the pieces come through, and the one they go out by.
	for _, x in { LuxeRow.RUN_FROM - 4, LuxeRow.RUN_TO + 4 } do
		Kit.span(arch, "RunwayCurtain", o + Vector3.new(x - 0.5, 0, -LuxeRow.RUN_HALF - 1), o + Vector3.new(x + 0.5, 9, LuxeRow.RUN_HALF + 1), L.deepVelvet, { collide = false })
	end
	-- The vaults.
	local vaults: { [number]: VaultParts } = {}
	local vf = Kit.folder(root, "Vaults")
	for i = 1, LuxeRow.VAULTS do
		vaults[i] = vault(vf, o, i)
	end
	oddsBoard(arch, o)
	local runway = Kit.folder(root, "Runway")
	local pieces = Kit.folder(root, "Pieces")
	-- The way home (west), and the way to the Residence (east).
	local homeArch: BasePart? = nil
	local residenceArch: BasePart? = nil
	local ok, err = pcall(function()
		homeArch = Portal.build(root, CFrame.new(o) * LuxeRow.HOME_DOOR, "The Luxe Row", goHome)
		local r = Portal.build(root, CFrame.new(o) * LuxeRow.RESIDENCE_DOOR, "The Luxe Row", goResidence)
		residenceArch = r
		-- (Its sign says where it goes.)
		local m = r.Parent
		local sign = m and m:FindFirstChild("Sign")
		if sign and sign:IsA("BasePart") then
			for _, g in sign:GetChildren() do
				if g:IsA("SurfaceGui") then
					for _, t in g:GetDescendants() do
						if t:IsA("TextLabel") then
							t.Text = "THE RESIDENCE · GUARDED"
						end
					end
				end
			end
		end
		if m then
			m.Name = "ResidenceArch"
		end
		local p = r:FindFirstChild("WayHome")
		if p and p:IsA("ProximityPrompt") then
			p.Name = "ToResidence"
			p.ActionText = "Into the Residence"
			p.ObjectText = "Guards inside · bank what you carry out"
		end
	end)
	if not ok then
		warn("[Maison] The Luxe Row's arches couldn't be built: " .. tostring(err))
	end
	return { root = root, vaults = vaults, runway = runway, pieces = pieces, homeArch = homeArch, residenceArch = residenceArch }
end

return RowBuild
