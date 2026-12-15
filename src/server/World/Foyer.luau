--!strict
-- The Grand Foyer: black-and-bone marble, a brass chandelier, the piano, the lectern,
-- the Tonight board, the Wall of Names, four room doors, the roped-off Grand Stair and Boutique.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AttractionList = require(ReplicatedStorage.Shared.Attractions)
local Brand = require(ReplicatedStorage.Shared.Brand)
local Layout = require(ReplicatedStorage.Shared.Layout).raw -- (the house as drawn: see World/Grand)
local PianoKeys = require(ReplicatedStorage.Shared.PianoKeys)
local Rooms = require(ReplicatedStorage.Shared.Rooms)
local Voice = require(ReplicatedStorage.Shared.Voice)
local Kit = require(script.Parent.Kit)

local L = Kit.Looks
local F = Layout.Foyer
local FLOOR = Layout.FLOOR

local Foyer = {}

local TOP = FLOOR + F.height

local function floorTiles(m: Model)
	local tile = 6
	local nx = math.floor((F.maxX - F.minX) / tile)
	local nz = math.ceil((F.maxZ - F.minZ) / tile)
	local dz = (F.maxZ - F.minZ) / nz
	for ix = 0, nx - 1 do
		for iz = 0, nz - 1 do
			local look = if (ix + iz) % 2 == 0 then L.blackMarble else L.boneMarble
			local x = F.minX + tile * (ix + 0.5)
			local z = F.minZ + dz * (iz + 0.5)
			Kit.part(m, "Tile", Vector3.new(tile, 1, dz), CFrame.new(x, FLOOR - 0.5, z), look)
		end
	end
	-- A long runner from the door to the stair.
	Kit.span(m, "Runner", Vector3.new(-4, FLOOR, F.minZ), Vector3.new(4, FLOOR + 0.06, F.stair.fromZ), L.carpet, { collide = false, query = false })
	Kit.span(m, "RunnerEdgeL", Vector3.new(-4.2, FLOOR, F.minZ), Vector3.new(-4, FLOOR + 0.07, F.stair.fromZ), L.brass, { collide = false, query = false })
	Kit.span(m, "RunnerEdgeR", Vector3.new(4, FLOOR, F.minZ), Vector3.new(4.2, FLOOR + 0.07, F.stair.fromZ), L.brass, { collide = false, query = false })
end

-- A wall along Z (at fixed x) with door openings: list of {fromZ, toZ, height}.
local function wallAlongZ(m: Model, name: string, x0: number, x1: number, z0: number, z1: number, openings: { { number } })
	table.sort(openings, function(a, b)
		return a[1] < b[1]
	end)
	local cursor = z0
	for _, o in openings do
		if o[1] > cursor then
			Kit.span(m, name, Vector3.new(x0, FLOOR, cursor), Vector3.new(x1, TOP, o[1]), L.wall)
		end
		Kit.span(m, name .. "OverDoor", Vector3.new(x0, FLOOR + o[3], o[1]), Vector3.new(x1, TOP, o[2]), L.wall)
		cursor = o[2]
	end
	if cursor < z1 then
		Kit.span(m, name, Vector3.new(x0, FLOOR, cursor), Vector3.new(x1, TOP, z1), L.wall)
	end
end

local function wallAlongX(m: Model, name: string, z0: number, z1: number, x0: number, x1: number, openings: { { number } })
	table.sort(openings, function(a, b)
		return a[1] < b[1]
	end)
	local cursor = x0
	for _, o in openings do
		if o[1] > cursor then
			Kit.span(m, name, Vector3.new(cursor, FLOOR, z0), Vector3.new(o[1], TOP, z1), L.wall)
		end
		local bottom = o[4] or FLOOR
		if bottom > FLOOR then
			Kit.span(m, name .. "UnderDoor", Vector3.new(o[1], FLOOR, z0), Vector3.new(o[2], bottom, z1), L.wall)
		end
		Kit.span(m, name .. "OverDoor", Vector3.new(o[1], bottom + o[3], z0), Vector3.new(o[2], TOP, z1), L.wall)
		cursor = o[2]
	end
	if cursor < x1 then
		Kit.span(m, name, Vector3.new(cursor, FLOOR, z0), Vector3.new(x1, TOP, z1), L.wall)
	end
end

local function shell(m: Model)
	local dw = Layout.RoomDoorWidth / 2
	local dh = Layout.RoomDoorHeight
	local D = Layout.RoomDoors
	wallAlongZ(m, "WallWest", F.minX - 2, F.minX, F.minZ - 2, F.maxZ + 2, {
		{ D.salon.centre.Z - dw, D.salon.centre.Z + dw, dh },
		{ D.velvet.centre.Z - dw, D.velvet.centre.Z + dw, dh },
	})
	wallAlongZ(m, "WallEast", F.maxX, F.maxX + 2, F.minZ - 2, F.maxZ + 2, {
		{ D.midnight.centre.Z - dw, D.midnight.centre.Z + dw, dh },
		{ D.obsidian.centre.Z - dw, D.obsidian.centre.Z + dw, dh },
	})
	-- The back wall: the Boutique door and the landing door at the top of the stair.
	local b = F.boutiqueDoor.Position
	local st = F.stair
	wallAlongX(m, "WallNorth", F.maxZ, F.maxZ + 2, F.minX - 2, F.maxX + 2, {
		{ st.x - 4, st.x + 4, 10, FLOOR + st.topY },
		{ b.X - 4, b.X + 4, 10, FLOOR },
		{ Layout.Vault.door.X - Layout.Vault.doorWidth / 2, Layout.Vault.door.X + Layout.Vault.doorWidth / 2, 10, FLOOR },
	})
	-- The front wall either side of the façade (the façade covers the middle).
	local hw = Layout.Street.houseHalfWidth
	Kit.span(m, "WallSouthL", Vector3.new(F.minX - 2, FLOOR, F.minZ - 2), Vector3.new(-hw, TOP, F.minZ), L.wall)
	Kit.span(m, "WallSouthR", Vector3.new(hw, FLOOR, F.minZ - 2), Vector3.new(F.maxX + 2, TOP, F.minZ), L.wall)
	-- (Build 148) The façade's inner face, between those two, is the front's stone; inside the hall it
	-- wears the hall's plaster, round the front door.
	local door = Layout.Door
	local frontHalf = door.width / 2 + 1.2
	local face = { collide = false, query = false }
	Kit.span(m, "WallSouthFacingL", Vector3.new(-hw, FLOOR, F.minZ), Vector3.new(-frontHalf, TOP, F.minZ + 0.15), L.wall, face)
	Kit.span(m, "WallSouthFacingR", Vector3.new(frontHalf, FLOOR, F.minZ), Vector3.new(hw, TOP, F.minZ + 0.15), L.wall, face)
	Kit.span(m, "WallSouthFacingOverDoor", Vector3.new(-frontHalf, FLOOR + door.height + 1.4, F.minZ), Vector3.new(frontHalf, TOP, F.minZ + 0.15), L.wall, face)
	-- The façade only reaches 62 studs; close the top of the entrance hall.
	Kit.span(m, "Ceiling", Vector3.new(F.minX - 2, TOP, F.minZ - 2), Vector3.new(F.maxX + 2, TOP + 1, F.maxZ + 2), L.wall)
	-- Coffers. (Build 148) Real coffering is pale ribs standing proud of the ceiling with the
	-- panels recessed between them, and a brass boss where ribs cross. It used to be the other way
	-- round: a walnut panel hanging under each cell with a full dark-brass plate beneath it, which
	-- from the floor read as a black grid. Each rib is one cell long, so the party (client
	-- AbuseParty, which flies every "Coffer" and "CofferEdge" round the room) still has pieces.
	local coffer = { color = Color3.fromRGB(196, 184, 162), material = Enum.Material.Plaster }
	local trimOnly = { collide = false, query = false, shadow = false }
	local RIB, DROP = 1.2, 0.7
	local cell, x0, z0 = 12, F.minX, F.minZ
	local nx, nz = math.floor((F.maxX - F.minX) / cell), math.floor((F.maxZ - F.minZ) / cell)
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local cx, cz = x0 + cell * (i + 0.5), z0 + cell * (j + 0.5)
			Kit.part(m, "Coffer", Vector3.new(cell - RIB, 0.1, cell - RIB), CFrame.new(cx, TOP - 0.05, cz), coffer, trimOnly)
			-- The rib on the cell's east and north sides, unless that side is a wall (the
			-- cornice finishes it there).
			if i < nx - 1 then
				Kit.part(m, "Coffer", Vector3.new(RIB, DROP, cell), CFrame.new(cx + cell / 2, TOP - DROP / 2, cz), L.moulding, trimOnly)
			end
			if F.maxZ - (cz + cell / 2) > 1 then
				Kit.part(m, "Coffer", Vector3.new(cell, DROP, RIB), CFrame.new(cx, TOP - DROP / 2, cz + cell / 2), L.moulding, trimOnly)
			end
			if i < nx - 1 and F.maxZ - (cz + cell / 2) > 1 then
				Kit.part(m, "CofferEdge", Vector3.new(RIB * 1.5, 0.3, RIB * 1.5), CFrame.new(cx + cell / 2, TOP - DROP - 0.15, cz + cell / 2), L.brass, trimOnly)
			end
		end
	end
	-- Wainscot and a brass hairline around the room, stopping at every doorway (the door frames
	-- finish the ends), so nothing runs across an opening.
	local wain = FLOOR + 4.5
	local frame = 0.7 -- the door frames' width beside each opening
	local westDoors = { { D.salon.centre.Z - dw - frame, D.salon.centre.Z + dw + frame }, { D.velvet.centre.Z - dw - frame, D.velvet.centre.Z + dw + frame } }
	local eastDoors = { { D.midnight.centre.Z - dw - frame, D.midnight.centre.Z + dw + frame }, { D.obsidian.centre.Z - dw - frame, D.obsidian.centre.Z + dw + frame } }
	local vault = Layout.Vault
	local northDoors = {
		{ b.X - 4 - 0.5, b.X + 4 + 0.5 },
		{ vault.door.X - vault.doorWidth / 2 - frame, vault.door.X + vault.doorWidth / 2 + frame },
		-- The Grand Stair rises against the back wall: the panelling stops either side of it.
		{ st.x - 5, st.x + 5 },
	}
	-- Runs from a to b along one axis, leaving out the gaps (each { from, to }).
	local function runs(a: number, b: number, gaps: { { number } }): { { number } }
		table.sort(gaps, function(x, y)
			return x[1] < y[1]
		end)
		local out, cursor = {}, a
		for _, g in gaps do
			if g[1] > cursor then
				table.insert(out, { cursor, g[1] })
			end
			cursor = math.max(cursor, g[2])
		end
		if cursor < b then
			table.insert(out, { cursor, b })
		end
		return out
	end
	local function trim(name: string, look: Kit.Look, y0: number, y1: number, depth: number, opts: { [string]: any })
		for _, r in runs(F.minZ, F.maxZ, table.clone(westDoors)) do
			Kit.span(m, name, Vector3.new(F.minX, y0, r[1]), Vector3.new(F.minX + depth, y1, r[2]), look, opts)
		end
		for _, r in runs(F.minZ, F.maxZ, table.clone(eastDoors)) do
			Kit.span(m, name, Vector3.new(F.maxX - depth, y0, r[1]), Vector3.new(F.maxX, y1, r[2]), look, opts)
		end
		for _, r in runs(F.minX, F.maxX, table.clone(northDoors)) do
			Kit.span(m, name, Vector3.new(r[1], y0, F.maxZ - depth), Vector3.new(r[2], y1, F.maxZ), look, opts)
		end
	end
	trim("Wainscot", L.panel, FLOOR, wain, 0.3, { collide = false, query = false })
	trim("Hairline", L.brass, wain, wain + 0.15, 0.35, { collide = false, query = false, shadow = false })
	-- And a hairline high on the side walls, above the doors.
	for _, spec in {
		{ Vector3.new(F.minX, TOP - 3, F.minZ), Vector3.new(F.minX + 0.35, TOP - 2.85, F.maxZ) },
		{ Vector3.new(F.maxX - 0.35, TOP - 3, F.minZ), Vector3.new(F.maxX, TOP - 2.85, F.maxZ) },
	} do
		Kit.span(m, "Hairline", spec[1], spec[2], L.brass, { collide = false, query = false, shadow = false })
	end
	-- (Build 148) A walnut skirting at the panelling's foot, stopping at the doorways like the
	-- panelling, and a two-step plaster cornice right round the top, where the walls meet the
	-- coffered ceiling. The hall had neither: flat slabs met flat slabs.
	local soft = { collide = false, query = false, shadow = false }
	trim("Skirting", L.skirting, FLOOR, FLOOR + 0.6, 0.42, soft)
	for _, step in { { 0.7, 0.6 }, { 1.1, 0.34 } } do
		local y0, depth = TOP - step[1], step[2]
		Kit.span(m, "Cornice", Vector3.new(F.minX, y0, F.minZ), Vector3.new(F.minX + depth, TOP, F.maxZ), L.moulding, soft)
		Kit.span(m, "Cornice", Vector3.new(F.maxX - depth, y0, F.minZ), Vector3.new(F.maxX, TOP, F.maxZ), L.moulding, soft)
		Kit.span(m, "Cornice", Vector3.new(F.minX, y0, F.maxZ - depth), Vector3.new(F.maxX, TOP, F.maxZ), L.moulding, soft)
		Kit.span(m, "Cornice", Vector3.new(F.minX, y0, F.minZ), Vector3.new(F.maxX, TOP, F.minZ + depth), L.moulding, soft)
	end
end

-- (Build 148) Verde antico, the green marble of old hotel lobbies, for the columns. They were black
-- marble: two black lines the height of the hall.
local VERDE: Kit.Look = { color = Color3.fromRGB(44, 70, 58), material = Enum.Material.Marble, reflectance = 0.08 }

local function column(m: Model, x: number, z: number)
	local base = Vector3.new(x, FLOOR, z)
	Kit.part(m, "Plinth", Vector3.new(3.4, 1, 3.4), CFrame.new(base + Vector3.new(0, 0.5, 0)), L.boneMarble)
	Kit.post(m, "Shaft", F.height - 3, 2.4, base + Vector3.new(0, 1, 0), VERDE)
	Kit.part(m, "Capital", Vector3.new(3.2, 1.2, 3.2), CFrame.new(base + Vector3.new(0, F.height - 1.4, 0)), L.brass)
	Kit.part(m, "CapitalTop", Vector3.new(3.6, 0.8, 3.6), CFrame.new(base + Vector3.new(0, F.height - 0.4, 0)), L.moulding)
end

local function sconce(m: Model, pos: Vector3, facing: Vector3)
	local back = Kit.part(m, "SconcePlate", Vector3.new(0.9, 1.4, 0.2), CFrame.lookAt(pos, pos + facing), L.brass, { collide = false })
	local arm = pos + facing * 0.6 + Vector3.new(0, 0.3, 0)
	Kit.part(m, "SconceArm", Vector3.new(0.15, 0.15, 0.9), CFrame.lookAt(pos + facing * 0.35, pos + facing), L.brass, { collide = false })
	local shade = Kit.part(m, "SconceShade", Vector3.new(0.8, 0.7, 0.8), CFrame.new(arm), L.glassWarm, { collide = false, shadow = false })
	Kit.pointLight(shade, 1.1, 14, Color3.fromRGB(255, 188, 118))
	back.CanQuery = false
end

local function chandelier(m: Model)
	local c = F.chandelier
	local model = Kit.model(m, "Chandelier")
	Kit.cylinder(model, "Chain", TOP - c.Y - 1, 0.25, CFrame.new(c.X, (TOP + c.Y + 1) / 2, c.Z) * CFrame.Angles(0, 0, math.rad(90)), L.brass, { collide = false })
	Kit.ball(model, "Boss", 1.6, c + Vector3.new(0, 0.8, 0), L.brass, { collide = false })
	local tiers = { { radius = 5.2, y = -1.2, candles = 14 }, { radius = 3.4, y = 0.6, candles = 10 }, { radius = 1.8, y = 2.2, candles = 6 } }
	for t, tier in tiers do
		local n = tier.candles
		for i = 1, n do
			local a = i / n * math.pi * 2
			local p = c + Vector3.new(math.cos(a) * tier.radius, tier.y, math.sin(a) * tier.radius)
			local nextA = (i + 1) / n * math.pi * 2
			local q = c + Vector3.new(math.cos(nextA) * tier.radius, tier.y, math.sin(nextA) * tier.radius)
			local seg = (q - p).Magnitude
			Kit.part(model, "Ring", Vector3.new(0.22, 0.22, seg + 0.05), CFrame.lookAt((p + q) / 2, q), L.brass, { collide = false, shadow = false })
			Kit.post(model, "Candle", 0.8, 0.2, p + Vector3.new(0, 0.1, 0), L.bone, { collide = false, shadow = false })
			Kit.part(model, "Flame", Vector3.new(0.16, 0.3, 0.16), CFrame.new(p + Vector3.new(0, 1.05, 0)), { color = Color3.fromRGB(255, 210, 140), material = Enum.Material.Neon }, { collide = false, shadow = false, query = false })
			if i % math.max(1, n // 2) == 0 then
				local arm = (p + c + Vector3.new(0, tier.y, 0)) / 2
				Kit.part(model, "Spoke", Vector3.new(0.14, 0.14, tier.radius), CFrame.lookAt(arm, p), L.brass, { collide = false, shadow = false })
			end
		end
		local core = Kit.part(model, "Glow" .. t, Vector3.new(0.4, 0.4, 0.4), CFrame.new(c + Vector3.new(0, tier.y + 1, 0)), { color = Color3.new(1, 1, 1), material = Enum.Material.SmoothPlastic, transparency = 1 }, { collide = false, query = false, shadow = false })
		Kit.pointLight(core, if t == 1 then 1.8 else 1.1, if t == 1 then 42 else 26, Color3.fromRGB(255, 200, 130), t == 1)
	end
end

local function piano(m: Model)
	local model = Kit.model(m, "GrandPiano")
	local cf = F.piano
	-- Moved to where its spot moved (World/Grand), so the bench meets Layout's pianoSeat.
	model:SetAttribute("GrandAnchor", cf.Position)
	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, z)
	end
	-- Legs
	for _, o in { { -2.4, -2.2 }, { 2.4, -2.2 }, { 0, 3.4 } } do
		Kit.part(model, "Leg", Vector3.new(0.6, 2.6, 0.6), at(o[1], 1.3, o[2]), L.blackLacquer)
	end
	-- The body: a long case that narrows toward the tail
	Kit.part(model, "Case", Vector3.new(5.4, 1.4, 4), at(0, 3.3, -0.6), L.blackLacquer)
	Kit.part(model, "Tail", Vector3.new(3.6, 1.4, 3), at(-0.9, 3.3, 2.8), L.blackLacquer)
	Kit.part(model, "TailRound", Vector3.new(1.4, 3, 3), at(0.9, 3.3, 3.2) * CFrame.Angles(0, 0, math.rad(90)), L.blackLacquer, { shape = Enum.PartType.Cylinder })
	-- Lid, propped open
	Kit.part(model, "Lid", Vector3.new(5.2, 0.12, 6.2), at(-0.5, 5.4, 1.2) * CFrame.Angles(0, 0, math.rad(-28)) * CFrame.new(1.2, 0, 0), L.blackLacquer)
	Kit.part(model, "Prop", Vector3.new(0.08, 2, 0.08), at(1.9, 4.8, 1.2), L.brass)
	Kit.part(model, "Strings", Vector3.new(4.8, 0.05, 5.6), at(-0.3, 3.95, 0.9), L.darkBrass, { collide = false })
	-- Keyboard
	Kit.part(model, "Keybed", Vector3.new(5.2, 0.5, 1.3), at(0, 2.9, -3.2), L.blackLacquer)
	-- The keys, one part each (Key1, the lowest, to Key37), so every note played shows on the
	-- piano itself: the guest's screen presses the key down as it sounds. Low notes are on the
	-- player's left (the piano's +X), as they sit on the bench facing the keys.
	local keyboard = Kit.model(model, "Keyboard")
	local whites = 0
	for _, k in PianoKeys.list do
		if not k.black then
			whites += 1
		end
	end
	local span = 4.8
	local whiteW = span / whites
	local count = 0
	for _, k in PianoKeys.list do
		local key: Part
		if k.black then
			key = Kit.part(keyboard, "Key" .. k.index, Vector3.new(whiteW * 0.56, 0.11, 0.52), at(span / 2 - count * whiteW, 3.315, -3.17), L.ink, { collide = false, shadow = false, query = false })
		else
			key = Kit.part(keyboard, "Key" .. k.index, Vector3.new(whiteW - 0.025, 0.12, 0.9), at(span / 2 - (count + 0.5) * whiteW, 3.2, -3.35), L.bone, { collide = false, shadow = false, query = false })
			count += 1
		end
		key:SetAttribute("Key", k.index)
	end
	Kit.part(model, "MusicDesk", Vector3.new(3, 0.9, 0.1), at(0, 4.2, -2.4) * CFrame.Angles(math.rad(-15), 0, 0), L.blackLacquer, { collide = false })
	-- Bench, and the seat a guest takes to play (shut until they've piano time: Purchases/Piano)
	Kit.part(model, "Bench", Vector3.new(3, 0.5, 1.3), at(0, 2, -5), L.leather)
	local seat = Instance.new("Seat")
	seat.Name = "PianoSeat"
	seat.Size = Vector3.new(2, 0.2, 1.2)
	seat.CFrame = F.pianoSeat
	seat.Transparency = 1
	seat.Anchored = true
	seat.CanCollide = false
	seat.CanTouch = false
	seat.Disabled = true
	seat.Parent = model
	CollectionService:AddTag(seat, "PianoSeat")
	local play = Instance.new("ProximityPrompt")
	play.Name = "PlayPrompt"
	play.ActionText = "Play the piano"
	play.ObjectText = "The grand piano"
	play.KeyboardKeyCode = Enum.KeyCode.E
	play.GamepadKeyCode = Enum.KeyCode.ButtonX
	play.HoldDuration = 0
	play.MaxActivationDistance = 9
	play.RequiresLineOfSight = false
	play.Style = Enum.ProximityPromptStyle.Custom
	play.Parent = seat
	for _, x in { -1.3, 1.3 } do
		Kit.part(model, "BenchLeg", Vector3.new(0.25, 1.8, 0.25), at(x, 0.9, -5), L.blackLacquer)
	end
	local lamp = Kit.part(model, "PianoLamp", Vector3.new(0.4, 0.4, 0.4), at(0, 7.6, -2), L.brass, { collide = false })
	Kit.spotLight(lamp, Enum.NormalId.Bottom, 1.4, 12, 60)
	-- A small brass card on the piano: ask for an encore, or salute the whole house.
	local card = Kit.part(model, "SaluteCard", Vector3.new(0.9, 0.05, 0.6), at(1.8, 4.05, -1.2) * CFrame.Angles(0, math.rad(20), 0), L.brass, { collide = false })
	local p = Instance.new("ProximityPrompt")
	p.Name = "SalutePrompt"
	p.ActionText = "Salute the house"
	p.ObjectText = "An encore, gold confetti, fireworks"
	p.KeyboardKeyCode = Enum.KeyCode.F
	p.GamepadKeyCode = Enum.KeyCode.ButtonY
	p.HoldDuration = 0
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Custom
	p.Parent = card
	CollectionService:AddTag(card, "SaluteDesk")
end

local function lectern(m: Model)
	local model = Kit.model(m, "Lectern")
	local cf = F.lectern
	model:SetAttribute("GrandAnchor", cf.Position) -- (so the season's flowers find it: SeasonDress)
	Kit.part(model, "Base", Vector3.new(2.6, 0.4, 1.6), cf * CFrame.new(0, 0.2, 0), L.darkWood)
	Kit.part(model, "Column", Vector3.new(1.4, 3.4, 0.9), cf * CFrame.new(0, 2.1, 0), L.walnut)
	Kit.part(model, "Top", Vector3.new(2.6, 0.2, 1.8), cf * CFrame.new(0, 3.95, 0) * CFrame.Angles(math.rad(14), 0, 0), L.walnut)
	Kit.part(model, "Trim", Vector3.new(2.7, 0.08, 1.9), cf * CFrame.new(0, 3.83, 0) * CFrame.Angles(math.rad(14), 0, 0), L.brass, { collide = false })
	-- The ledger, open
	Kit.part(model, "LedgerL", Vector3.new(0.9, 0.08, 1.2), cf * CFrame.new(-0.46, 4.1, 0) * CFrame.Angles(math.rad(14), 0, math.rad(4)), L.bone, { collide = false })
	Kit.part(model, "LedgerR", Vector3.new(0.9, 0.08, 1.2), cf * CFrame.new(0.46, 4.1, 0) * CFrame.Angles(math.rad(14), 0, math.rad(-4)), L.bone, { collide = false })
	local lamp = Kit.part(model, "LecternLamp", Vector3.new(0.7, 0.35, 0.35), cf * CFrame.new(0.9, 4.6, 0.5), L.greenVelvet, { collide = false })
	Kit.post(model, "LampStem", 0.6, 0.1, (cf * CFrame.new(0.9, 4.05, 0.5)).Position, L.brass, { collide = false })
	Kit.pointLight(lamp, 1, 8, Color3.fromRGB(255, 214, 150))
	-- The Black Card, a single black card with a gold edge laid beside the book (§12). Each
	-- guest's screen hides it in their first minutes, or while the card isn't offered.
	local cardCf = cf * CFrame.new(-0.95, 4.12, 0.35) * CFrame.Angles(math.rad(14), math.rad(8), 0)
	Kit.part(model, "BlackCardEdge", Vector3.new(0.62, 0.02, 0.4), cardCf * CFrame.new(0, -0.012, 0), L.brass, { collide = false, shadow = false })
	local card = Kit.part(model, "BlackCard", Vector3.new(0.58, 0.03, 0.36), cardCf, { color = Color3.fromRGB(6, 6, 8), material = Enum.Material.Glass }, { collide = false, shadow = false })
	local p = Instance.new("ProximityPrompt")
	p.Name = "BlackCardPrompt"
	p.ActionText = "Look"
	p.ObjectText = "The Black Card"
	-- Its own key, so it never takes the Concierge's.
	p.KeyboardKeyCode = Enum.KeyCode.F
	p.GamepadKeyCode = Enum.KeyCode.ButtonY
	p.HoldDuration = 0
	p.MaxActivationDistance = 7
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Custom
	p:SetAttribute("Offset", 0.4)
	p.Parent = card
	CollectionService:AddTag(card, "BlackCardLectern")
end

local function board(m: Model, name: string, cf: CFrame, width: number, height: number): Part
	local model = Kit.model(m, name)
	Kit.part(model, "Frame", Vector3.new(width + 1, height + 1, 0.5), cf * CFrame.new(0, 0, -0.1), L.brass)
	local face = Kit.part(model, "Face", Vector3.new(width, height, 0.2), cf * CFrame.new(0, 0, -0.4), L.ink)
	face:SetAttribute("Board", name)
	CollectionService:AddTag(face, "MaisonBoard")
	local lampPos = (cf * CFrame.new(0, height / 2 + 1.4, -1.4)).Position
	local lamp = Kit.part(model, "PictureLight", Vector3.new(width * 0.6, 0.3, 0.4), CFrame.lookAt(lampPos, lampPos + cf.LookVector), L.brass, { collide = false })
	Kit.spotLight(lamp, Enum.NormalId.Bottom, 1.6, 16, 80)
	return face
end

local function wallOfNames(m: Model)
	local face = board(m, "WallOfNames", F.wallOfNames, 12, 12)
	local lines: { { text: string, size: number, font: Font?, color: Color3? } } = {
		{ text = Voice.Foyer.wall, size = 0.07, font = Brand.Fonts.display },
		{ text = Voice.Foyer.foundingTerm, size = 0.05, font = Brand.Fonts.display, color = Brand.Colours.smoke },
	}
	for i = 1, 10 do
		table.insert(lines, { text = string.rep("·", 3) .. "  " .. Voice.roman(i) .. "  " .. string.rep("·", 3), size = 0.055, font = Brand.Fonts.display, color = Brand.Colours.deepGold })
	end
	Kit.engrave(face, Enum.NormalId.Front, lines, { ppu = 40, brightness = 1.2 })
	-- Livre d'Or on its lectern
	local cf = F.livreDOr
	local model = Kit.model(m, "LivreDOr")
	Kit.part(model, "Stand", Vector3.new(1.2, 3.4, 0.8), cf * CFrame.new(0, 1.7, 0), L.walnut)
	Kit.part(model, "Top", Vector3.new(2.2, 0.2, 1.5), cf * CFrame.new(0, 3.5, 0) * CFrame.Angles(math.rad(16), 0, 0), L.walnut)
	local book = Kit.part(model, "Book", Vector3.new(1.7, 0.3, 1.2), cf * CFrame.new(0, 3.75, 0) * CFrame.Angles(math.rad(16), 0, 0), L.leather)
	Kit.part(model, "Gilt", Vector3.new(1.72, 0.08, 1.22), cf * CFrame.new(0, 3.72, 0) * CFrame.Angles(math.rad(16), 0, 0), L.brass, { collide = false })
	Kit.engrave(book, Enum.NormalId.Top, { { text = Voice.Foyer.livre, size = 0.4, font = Brand.Fonts.display } }, { ppu = 80 })
	-- The Livre d'Or is where Circles are founded and joined (§9.7).
	local p = Instance.new("ProximityPrompt")
	p.Name = "CirclePrompt"
	p.ActionText = "Circles"
	p.ObjectText = "The Livre d'Or"
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.GamepadKeyCode = Enum.KeyCode.ButtonX
	p.HoldDuration = 0
	p.MaxActivationDistance = 8
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Custom
	p.Parent = book
	CollectionService:AddTag(book, "CircleBook")
	-- ...and where guests sign their name with a line for the next guest to read. (Its own part,
	-- so each prompt opens its own page.)
	local page = Kit.part(model, "Page", Vector3.new(1.4, 0.02, 1), cf * CFrame.new(0, 3.92, 0) * CFrame.Angles(math.rad(16), 0, 0), L.bone, { collide = false, shadow = false })
	local sign = Instance.new("ProximityPrompt")
	sign.Name = "SignPrompt"
	sign.ActionText = "Sign the book"
	sign.ObjectText = "The Livre d'Or"
	sign.KeyboardKeyCode = Enum.KeyCode.F
	sign.GamepadKeyCode = Enum.KeyCode.ButtonY
	sign.HoldDuration = 0
	sign.MaxActivationDistance = 8
	sign.RequiresLineOfSight = false
	sign.Style = Enum.ProximityPromptStyle.Custom
	sign.Parent = page
	CollectionService:AddTag(page, "GuestBook")
end

local function stair(m: Model)
	-- (Build 148) Cream marble steps under the red runner and brass nosings. They were black marble,
	-- solid to the floor, so the stair's whole side was a black sawtooth.
	local model = Kit.model(m, "GrandStair")
	local st = F.stair
	local steps = st.topY
	local depth = (st.toZ - st.fromZ) / steps
	for i = 1, steps do
		local z0 = st.fromZ + (i - 1) * depth
		Kit.span(model, "Step", Vector3.new(st.x - 5, FLOOR, z0), Vector3.new(st.x + 5, FLOOR + i, z0 + depth), L.boneMarble)
		Kit.span(model, "Nosing", Vector3.new(st.x - 5, FLOOR + i - 0.1, z0 - 0.05), Vector3.new(st.x + 5, FLOOR + i + 0.02, z0 + 0.2), L.brass, { collide = false, query = false })
		Kit.span(model, "StairRunner", Vector3.new(st.x - 3, FLOOR + i, z0), Vector3.new(st.x + 3, FLOOR + i + 0.05, z0 + depth), L.carpet, { collide = false, query = false })
		-- (Build 148) ...and down the riser in front of it, so the runner reads from the floor.
		Kit.span(model, "StairRunner", Vector3.new(st.x - 3, FLOOR + i - 1, z0 - 0.06), Vector3.new(st.x + 3, FLOOR + i, z0 - 0.01), L.carpet, { collide = false, query = false })
	end
	Kit.span(model, "Landing", Vector3.new(st.x - 5, FLOOR, st.toZ), Vector3.new(st.x + 5, FLOOR + steps, F.maxZ), L.boneMarble)
	-- Balustrades: a brass rail on posts following the slope
	for _, x in { st.x - 5, st.x + 5 } do
		for i = 0, steps, 2 do
			local z = st.fromZ + i * depth
			Kit.post(model, "Baluster", 3.2, 0.2, Vector3.new(x, FLOOR + i, z), L.brass)
		end
		local a = Vector3.new(x, FLOOR + 3.2, st.fromZ)
		local b = Vector3.new(x, FLOOR + steps + 3.2, st.toZ)
		Kit.part(model, "Handrail", Vector3.new(0.3, 0.3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), L.brass)
	end
	-- The landing opens onto the Club Floor: a brass-framed arch, no door.
	local archPos = Vector3.new(st.x, FLOOR + steps + 5, F.maxZ + 1)
	Kit.part(model, "ArchL", Vector3.new(0.6, 10.6, 2.4), CFrame.new(archPos + Vector3.new(-4.3, 0.3, 0)), L.brass)
	Kit.part(model, "ArchR", Vector3.new(0.6, 10.6, 2.4), CFrame.new(archPos + Vector3.new(4.3, 0.3, 0)), L.brass)
	Kit.part(model, "ArchHead", Vector3.new(9.2, 0.8, 2.4), CFrame.new(archPos + Vector3.new(0, 5.4, 0)), L.brass)
	local nameplate = Kit.part(model, "ArchName", Vector3.new(8, 1.2, 0.1), CFrame.new(archPos + Vector3.new(0, 6.6, -1.25)), { color = Color3.new(), material = Enum.Material.SmoothPlastic, transparency = 1 }, { collide = false, query = false, shadow = false })
	Kit.engrave(nameplate, Enum.NormalId.Front, { { text = Voice.Foyer.stair, size = 0.7, font = Brand.Fonts.display, color = Brand.Colours.lightGold } }, { ppu = 60, lit = false })
	Kit.plaque(nameplate, 0.25)
	-- A sign at the foot of the stair, facing the front door, saying where it goes.
	local signAt = Vector3.new(st.x - 6.6, FLOOR, st.fromZ - 1.2)
	Kit.sign(model, "StairSign", CFrame.lookAt(signAt, signAt + Vector3.new(0, 0, -1)), 3, 1.5, {
		{ text = "The Club Floor", size = 0.42, font = Brand.Fonts.display, color = Brand.Colours.lightGold },
		{ text = "The Library  ·  The Grand Ballroom", size = 0.22, font = Brand.Fonts.body, color = Brand.Colours.bone },
	}, 3.3)
end

local function roomDoor(m: Model, roomId: string)
	local spec = Layout.RoomDoors[roomId]
	local room = Rooms.get(roomId)
	local model = Kit.model(m, "Door_" .. roomId)
	Kit.persist(model)
	model:SetAttribute("Room", roomId)
	model:SetAttribute("Open", spec.open)
	CollectionService:AddTag(model, "RoomDoor")
	local w, h = Layout.RoomDoorWidth, Layout.RoomDoorHeight
	local facing = spec.facing
	local centre = spec.centre
	local base = CFrame.lookAt(centre, centre + facing) -- LookVector points into the Foyer
	-- Brass architrave
	Kit.part(model, "JambL", Vector3.new(0.6, h + 0.6, 2.4), base * CFrame.new(-w / 2 - 0.3, h / 2 + 0.3, 0), L.brass)
	Kit.part(model, "JambR", Vector3.new(0.6, h + 0.6, 2.4), base * CFrame.new(w / 2 + 0.3, h / 2 + 0.3, 0), L.brass)
	Kit.part(model, "Head", Vector3.new(w + 1.8, 0.8, 2.4), base * CFrame.new(0, h + 0.4, 0), L.brass)
	-- Door leaves (visual; clients swing open the ones that open): walnut, two raised panels each,
	-- a long brass pull at the meeting edge. The panels and pulls ride with their leaf.
	for side = -1, 1, 2 do
		local hinge = base * CFrame.new(side * w / 2, 0, 0)
		local leaf = Kit.part(model, if side < 0 then "LeafL" else "LeafR", Vector3.new(w / 2 - 0.1, h - 0.1, 0.3), hinge * CFrame.new(-side * (w / 4), h / 2, 0), L.walnut)
		leaf:SetAttribute("Side", side)
		leaf:SetAttribute("Hinge", hinge)
		local panelW = w / 2 - 1.2
		Kit.part(model, "Inset", Vector3.new(panelW, h * 0.44, 0.06), leaf.CFrame * CFrame.new(0, h * 0.18, -0.18), L.darkWood, { collide = false, query = false })
		Kit.part(model, "Inset", Vector3.new(panelW, h * 0.28, 0.06), leaf.CFrame * CFrame.new(0, -h * 0.27, -0.18), L.darkWood, { collide = false, query = false })
		Kit.part(model, "Knob", Vector3.new(0.18, 2.4, 0.18), leaf.CFrame * CFrame.new(-side * (w / 4 - 0.55), 0, -0.32), L.brass, { collide = false, query = false, shadow = false })
		if spec.open then
			leaf.CanCollide = false
		end
		if spec.gated then
			leaf:SetAttribute("Gated", true)
		end
	end
	-- The room's name, in serif, above the door (the client fades it in as you approach).
	-- A part's Front face is its LookVector, which here faces into the Foyer.
	local namePlate = Kit.part(model, "NamePlate", Vector3.new(w, 1.4, 0.1), base * CFrame.new(0, h + 1.6, -1.25), { color = Color3.new(), material = Enum.Material.SmoothPlastic, transparency = 1 }, { collide = false, query = false, shadow = false })
	-- (A room that's an attraction's way in now goes by that name: the Luxe Lounge, and so on.)
	local attraction = AttractionList.byRoom[roomId]
	local roomName = if attraction then attraction.roomName elseif room then room.name else roomId
	Kit.engrave(namePlate, Enum.NormalId.Front, { { text = roomName, size = 0.8, font = Brand.Fonts.display, color = Brand.Colours.lightGold } }, { ppu = 60, lit = false, brightness = 1.2 })
	CollectionService:AddTag(namePlate, "RoomName")
	-- And at eye level, beside the door, where a guest walking across the Foyer reads it: a black
	-- lacquer board on a brass easel, the room's name in gold, how hard it is, a pip a step.
	if room then
		-- (Beside the door on whichever side has the room: the Luxe Lounge's right-hand side ran
		-- into the Foyer's north wall and the board stood half inside it. Build 87.)
		local F = Layout.Foyer
		local function clearance(c: CFrame): number
			local p = c.Position
			return math.min(p.X - F.minX, F.maxX - p.X, p.Z - F.minZ, F.maxZ - p.Z)
		end
		local right = base * CFrame.new(w / 2 + 3.4, 0, -3.4)
		local left = base * CFrame.new(-(w / 2 + 3.4), 0, -3.4)
		local stand = if clearance(right) >= 4.5 or clearance(right) >= clearance(left) then right else left
		for _, sx in { -0.9, 0.9 } do
			Kit.post(model, "EaselLeg", 4.4, 0.22, (stand * CFrame.new(sx, 0, 0.35)).Position, L.brass, { collide = false, query = false })
		end
		Kit.part(model, "EaselFoot", Vector3.new(2.6, 0.2, 1.2), stand * CFrame.new(0, 0.1, 0.35), L.brass, { collide = false, query = false })
		local board = Kit.part(model, "RoomSign", Vector3.new(5.4, 3.1, 0.18), stand * CFrame.new(0, 4.4, 0) * CFrame.Angles(math.rad(6), 0, 0), L.blackLacquer, { collide = false, query = false })
		Kit.part(model, "RoomSignEdge", Vector3.new(5.6, 3.3, 0.12), board.CFrame * CFrame.new(0, 0, 0.06), L.brass, { collide = false, query = false, shadow = false })
		local pips = string.rep("●", room.level) .. string.rep("○", 4 - room.level)
		Kit.engrave(board, Enum.NormalId.Front, if attraction
			then {
				{ text = string.upper(attraction.roomName), size = 0.56, font = Brand.Fonts.display, color = Brand.Colours.brightGold },
				{ text = string.upper(attraction.name), size = 0.38, font = Brand.Fonts.bodyBold, color = Brand.Colours.bone },
				{ text = string.upper(attraction.tag), size = 0.28, font = Brand.Fonts.bodyBold, color = Brand.Colours.gold },
			}
			else {
				{ text = string.upper(room.name), size = 0.62, font = Brand.Fonts.display, color = Brand.Colours.brightGold },
				{ text = string.upper(room.tag), size = 0.34, font = Brand.Fonts.bodyBold, color = Brand.Colours.bone },
				{ text = pips, size = 0.34, font = Brand.Fonts.bodyBold, color = Brand.Colours.gold },
			}, { ppu = 90, lit = false, brightness = 1.5, maxDistance = 160, oneLine = true })
		CollectionService:AddTag(board, "RoomSign")
	end
	-- A room that's earned is roped until it is (none now: the Executive Suite's invitation is
	-- checked at its lift).
	if spec.gated then
		local p = { -w / 2 + 0.6, w / 2 - 0.6 }
		for _, x in p do
			local pos = (base * CFrame.new(x, 0, -2.2)).Position
			Kit.post(model, "Stanchion", 3.2, 0.3, pos, L.brass)
			Kit.ball(model, "StanchionTop", 0.5, pos + Vector3.new(0, 3.3, 0), L.brass)
		end
		local a = (base * CFrame.new(p[1], 3, -2.2)).Position
		local b = (base * CFrame.new(p[2], 3, -2.2)).Position
		Kit.part(model, "Rope", Vector3.new(0.25, 0.25, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), L.rope)
	end
	-- Open rooms: warm light spills under the doors onto the marble.
	if spec.open or spec.gated then
		-- (Lifted clear of the marble sill under the doorway, so the two never flicker.)
		Kit.part(model, "Spill", Vector3.new(w - 0.6, 0.05, 1.4), base * CFrame.new(0, 0.11, -0.75), { color = Color3.fromRGB(255, 186, 112), material = Enum.Material.Neon, transparency = 0.72 }, { collide = false, query = false, shadow = false })
	end
	-- Closed rooms: a wall behind the leaves so the doorway never shows the void.
	if not spec.open and not spec.gated then
		Kit.part(model, "Backing", Vector3.new(w, h, 0.4), base * CFrame.new(0, h / 2, 1.1), L.wall)
	end
end

local function boutiqueDoor(m: Model)
	local model = Kit.model(m, "BoutiqueDoor")
	local cf = F.boutiqueDoor
	-- Open glass doors in a brass frame: the Boutique is a room you walk into.
	Kit.part(model, "FrameL", Vector3.new(0.4, 10.4, 1.2), cf * CFrame.new(-4.2, 5.2, 0.6), L.brass)
	Kit.part(model, "FrameR", Vector3.new(0.4, 10.4, 1.2), cf * CFrame.new(4.2, 5.2, 0.6), L.brass)
	Kit.part(model, "FrameTop", Vector3.new(8.8, 0.5, 1.2), cf * CFrame.new(0, 10.25, 0.6), L.brass)
	for _, side in { -1, 1 } do
		-- Each leaf swung back against the wall inside.
		local hinge = cf * CFrame.new(side * 4.1, 0, 1.2)
		Kit.part(model, "Leaf", Vector3.new(0.15, 9.6, 3.8), hinge * CFrame.new(-side * 0.2, 4.8, 1.9), { color = Color3.fromRGB(60, 50, 40), material = Enum.Material.Glass, reflectance = 0.35, transparency = 0.45 }, { collide = false })
		Kit.part(model, "LeafFrame", Vector3.new(0.2, 9.8, 0.2), hinge * CFrame.new(-side * 0.2, 4.9, 3.8), L.brass, { collide = false })
	end
	local sign = Kit.part(model, "Sign", Vector3.new(6, 1.2, 0.1), cf * CFrame.new(0, 11.6, -0.3), { color = Color3.new(), material = Enum.Material.SmoothPlastic, transparency = 1 }, { collide = false, query = false, shadow = false })
	Kit.engrave(sign, Enum.NormalId.Front, { { text = Voice.Foyer.boutique, size = 0.7, font = Brand.Fonts.display, color = Brand.Colours.lightGold } }, { ppu = 60, lit = false })
	-- (Build 105) The Boutique shines from across the Foyer: its doorway outlined in gold light, a
	-- line under its name (what's inside: the Brainrot Market and the rarest pieces), and a warm
	-- wash of light at its feet.
	local GLOW = { color = Color3.fromRGB(255, 206, 110), material = Enum.Material.Neon }
	local NOTHING = { collide = false, query = false, shadow = false }
	Kit.part(model, "GlowL", Vector3.new(0.18, 10.6, 0.18), cf * CFrame.new(-4.45, 5.3, -0.05), GLOW, NOTHING)
	Kit.part(model, "GlowR", Vector3.new(0.18, 10.6, 0.18), cf * CFrame.new(4.45, 5.3, -0.05), GLOW, NOTHING)
	Kit.part(model, "GlowTop", Vector3.new(9.1, 0.18, 0.18), cf * CFrame.new(0, 10.6, -0.05), GLOW, NOTHING)
	local under = Kit.part(model, "SignLine", Vector3.new(7.6, 0.6, 0.1), cf * CFrame.new(0, 12.55, -0.32), { color = Color3.new(), material = Enum.Material.SmoothPlastic, transparency = 1 }, NOTHING)
	Kit.engrave(under, Enum.NormalId.Front, { { text = "BRAINROT MARKET  ·  RARE PIECES  ·  NEW EVERY DAY", size = 0.36, font = Brand.Fonts.bodyBold, color = Color3.fromRGB(255, 226, 160) } }, { ppu = 60, lit = false })
	-- (Build 148) The name and its line on one plaque: the wall behind them is ivory now.
	local both = Kit.part(model, "SignPlate", Vector3.new(7.6, 1.85, 0.1), cf * CFrame.new(0, 11.925, -0.32), { color = Color3.new(), material = Enum.Material.SmoothPlastic, transparency = 1 }, NOTHING)
	Kit.plaque(both, 0.25)
	local wash = Kit.part(model, "Wash", Vector3.new(0.4, 0.4, 0.4), cf * CFrame.new(0, 9.8, -1.6), { color = Color3.new(), material = Enum.Material.SmoothPlastic, transparency = 1 }, NOTHING)
	Kit.spotLight(wash, Enum.NormalId.Bottom, 1.6, 14, 80, Color3.fromRGB(255, 214, 160), false)
end

local function entranceDoors(m: Model)
	-- The front doors, opened by the Doorman (clients swing them locally).
	local model = Kit.model(m, "FrontDoors")
	Kit.persist(model)
	CollectionService:AddTag(model, "FrontDoors")
	local d = Layout.Door
	local z = Layout.Street.facadeZ + 1
	for side = -1, 1, 2 do
		local hinge = CFrame.lookAt(Vector3.new(side * d.width / 2, FLOOR, z), Vector3.new(side * d.width / 2, FLOOR, z - 10))
		local leaf = Kit.part(model, if side < 0 then "LeafL" else "LeafR", Vector3.new(d.width / 2 - 0.1, d.height - 0.1, 0.35), hinge * CFrame.new(-side * d.width / 4, d.height / 2, 0), L.blackLacquer, { collide = false })
		leaf:SetAttribute("Side", side)
		leaf:SetAttribute("Hinge", hinge)
		Kit.part(model, "Knob", Vector3.new(0.3, 0.3, 0.3), leaf.CFrame * CFrame.new(side * (d.width / 4 - 0.6), -0.5, -0.3), L.brass, { collide = false, shape = Enum.PartType.Ball }).Name = "Knob"
	end
end

function Foyer.build(parent: Instance): Model
	local root = Kit.model(parent, "Foyer")
	floorTiles(root)
	shell(root)
	for _, x in { -22, 22 } do
		for _, z in { 8, 28 } do
			column(root, x, z)
		end
	end
	for _, z in { -2, 16, 25 } do
		-- (The west wall at z 16 carries the Tonight board, lit by its own picture light.)
		if z ~= 16 then
			sconce(root, Vector3.new(F.minX + 0.3, FLOOR + 9, z), Vector3.new(1, 0, 0))
		end
		sconce(root, Vector3.new(F.maxX - 0.3, FLOOR + 9, z), Vector3.new(-1, 0, 0))
	end
	for _, x in { -26, 26 } do
		sconce(root, Vector3.new(x, FLOOR + 9, F.maxZ - 0.3), Vector3.new(0, 0, -1))
	end
	chandelier(root)
	piano(root)
	lectern(root)
	local tonight = board(root, "TonightBoard", F.tonightBoard, 9, 11)
	tonight:SetAttribute("Kind", "tonight")
	wallOfNames(root)
	stair(root)
	for _, id in Rooms.order do
		roomDoor(root, id)
	end
	boutiqueDoor(root)
	entranceDoors(root)
	-- A soft fill so the marble never goes pitch black.
	local fill = Kit.part(root, "FillLight", Vector3.new(1, 1, 1), CFrame.new(0, FLOOR + 14, 16), { color = Color3.new(), material = Enum.Material.SmoothPlastic, transparency = 1 }, { collide = false, query = false, shadow = false })
	Kit.pointLight(fill, 0.5, 60, Color3.fromRGB(200, 170, 140))

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "FoyerSpawn"
	spawn.Anchored = true
	spawn.Enabled = false -- the server places guests itself; this marks the spot
	spawn.Size = Vector3.new(4, 0.2, 4)
	spawn.CFrame = CFrame.new(F.spawn.Position.X, FLOOR + 0.1, F.spawn.Position.Z) * F.spawn.Rotation
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.Duration = 0
	spawn.Parent = root
	-- (Build 109) A round gold carpet where guests appear: a brass rim, gold velvet, and a small
	-- bright medallion at its heart. Flat on the marble, nothing to trip on.
	do
		local at = Vector3.new(F.spawn.Position.X, FLOOR, F.spawn.Position.Z)
		local flat = CFrame.Angles(0, 0, math.rad(90))
		local soft = { collide = false, query = false, shadow = false }
		Kit.cylinder(root, "SpawnCarpetRim", 0.08, 10, CFrame.new(at + Vector3.new(0, 0.04, 0)) * flat, { color = Color3.fromRGB(176, 128, 46), material = Enum.Material.Metal }, soft)
		Kit.cylinder(root, "SpawnCarpet", 0.12, 9.2, CFrame.new(at + Vector3.new(0, 0.06, 0)) * flat, { color = Color3.fromRGB(226, 178, 72), material = Enum.Material.Fabric }, soft)
		Kit.cylinder(root, "SpawnCarpetRing", 0.14, 6.4, CFrame.new(at + Vector3.new(0, 0.07, 0)) * flat, { color = Color3.fromRGB(176, 128, 46), material = Enum.Material.Fabric }, soft)
		Kit.cylinder(root, "SpawnCarpetInner", 0.16, 6, CFrame.new(at + Vector3.new(0, 0.08, 0)) * flat, { color = Color3.fromRGB(236, 192, 88), material = Enum.Material.Fabric }, soft)
		Kit.cylinder(root, "SpawnCarpetHeart", 0.18, 1.6, CFrame.new(at + Vector3.new(0, 0.09, 0)) * flat, { color = Color3.fromRGB(255, 222, 130), material = Enum.Material.Metal }, soft)
	end
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	return root
end

return Foyer
