--!strict
-- The walls, floor and ceiling of a room off the Foyer. The Foyer's own wall has the doorway;
-- this adds the room's facing around it. Walls shared with a neighbouring room are built once
-- (the other room adds only a thin facing), so faces never fight.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout).raw -- (the house as drawn: see World/Grand)
local Kit = require(script.Parent.Kit)

local RoomShell = {}

local FLOOR = Layout.FLOOR

export type Spec = {
	bounds: { minX: number, maxX: number, minZ: number, maxZ: number, height: number },
	foyerSide: "east" | "west", -- which side the Foyer is on
	doorZ: number,
	wall: Kit.Look,
	floor: Kit.Look,
	ceiling: Kit.Look,
	wainscot: Kit.Look?,
	rail: Kit.Look?,
	sharedSouth: boolean?, -- the south wall already exists (built by the room next door)
	sharedNorth: boolean?,
	-- (Build 148) Panel mouldings on the three inner walls, between the wainscot and the picture
	-- rail, in this look (none: plain walls). `keepClear` lists stretches of the far wall to leave
	-- bare (a window), as { from Z, to Z }.
	panels: Kit.Look?,
	keepClear: { { number } }?,
}

function RoomShell.build(m: Model, spec: Spec)
	local b = spec.bounds
	local top = FLOOR + b.height
	local noHit = { collide = false, query = false }
	Kit.span(m, "Floor", Vector3.new(b.minX, FLOOR - 1, b.minZ), Vector3.new(b.maxX, FLOOR, b.maxZ), spec.floor)
	Kit.span(m, "Ceiling", Vector3.new(b.minX - 2, top, b.minZ - 2), Vector3.new(b.maxX + 2, top + 1, b.maxZ + 2), spec.ceiling)

	-- The far wall (opposite the Foyer)
	if spec.foyerSide == "east" then
		Kit.span(m, "WallFar", Vector3.new(b.minX - 2, FLOOR, b.minZ - 2), Vector3.new(b.minX, top, b.maxZ + 2), spec.wall)
	else
		Kit.span(m, "WallFar", Vector3.new(b.maxX, FLOOR, b.minZ - 2), Vector3.new(b.maxX + 2, top, b.maxZ + 2), spec.wall)
	end
	-- South and north walls: full, or just a facing if the neighbour already built the wall.
	if spec.sharedSouth then
		Kit.span(m, "FacingSouth", Vector3.new(b.minX, FLOOR, b.minZ), Vector3.new(b.maxX, top, b.minZ + 0.2), spec.wall, noHit)
	else
		Kit.span(m, "WallSouth", Vector3.new(b.minX - 2, FLOOR, b.minZ - 2), Vector3.new(b.maxX + 2, top, b.minZ), spec.wall)
	end
	if spec.sharedNorth then
		Kit.span(m, "FacingNorth", Vector3.new(b.minX, FLOOR, b.maxZ - 0.2), Vector3.new(b.maxX, top, b.maxZ), spec.wall, noHit)
	else
		Kit.span(m, "WallNorth", Vector3.new(b.minX - 2, FLOOR, b.maxZ), Vector3.new(b.maxX + 2, top, b.maxZ + 2), spec.wall)
	end
	-- Facing on the Foyer side, around the doorway
	local dw = Layout.RoomDoorWidth / 2
	local x0, x1
	if spec.foyerSide == "east" then
		x0, x1 = b.maxX - 0.2, b.maxX
	else
		x0, x1 = b.minX, b.minX + 0.2
	end
	Kit.span(m, "FacingDoorA", Vector3.new(x0, FLOOR, b.minZ), Vector3.new(x1, top, spec.doorZ - dw), spec.wall, noHit)
	Kit.span(m, "FacingDoorB", Vector3.new(x0, FLOOR, spec.doorZ + dw), Vector3.new(x1, top, b.maxZ), spec.wall, noHit)
	Kit.span(m, "FacingDoorC", Vector3.new(x0, FLOOR + Layout.RoomDoorHeight, spec.doorZ - dw), Vector3.new(x1, top, spec.doorZ + dw), spec.wall, noHit)

	-- Wainscot and rails on the three inner walls
	local wain = FLOOR + 3.8
	local farX0, farX1 = if spec.foyerSide == "east" then b.minX else b.maxX - 0.45, if spec.foyerSide == "east" then b.minX + 0.45 else b.maxX
	local inset = if spec.sharedSouth then 0.2 else 0
	local insetN = if spec.sharedNorth then 0.2 else 0
	if spec.wainscot then
		Kit.span(m, "Wainscot", Vector3.new(farX0, FLOOR, b.minZ), Vector3.new(farX1 - 0.05, wain, b.maxZ), spec.wainscot, noHit)
		Kit.span(m, "Wainscot", Vector3.new(b.minX, FLOOR, b.minZ + inset), Vector3.new(b.maxX, wain, b.minZ + inset + 0.4), spec.wainscot, noHit)
		Kit.span(m, "Wainscot", Vector3.new(b.minX, FLOOR, b.maxZ - insetN - 0.4), Vector3.new(b.maxX, wain, b.maxZ - insetN), spec.wainscot, noHit)
	end
	if spec.rail then
		local rail = spec.rail
		local opts = { collide = false, query = false, shadow = false }
		Kit.span(m, "Rail", Vector3.new(farX0, wain, b.minZ), Vector3.new(farX1, wain + 0.18, b.maxZ), rail, opts)
		Kit.span(m, "Rail", Vector3.new(b.minX, wain, b.minZ + inset), Vector3.new(b.maxX, wain + 0.18, b.minZ + inset + 0.45), rail, opts)
		Kit.span(m, "Rail", Vector3.new(b.minX, wain, b.maxZ - insetN - 0.45), Vector3.new(b.maxX, wain + 0.18, b.maxZ - insetN), rail, opts)
		Kit.span(m, "Rail", Vector3.new(b.minX, top - 2.5, b.maxZ - insetN - 0.45), Vector3.new(b.maxX, top - 2.3, b.maxZ - insetN), rail, opts)
		Kit.span(m, "Rail", Vector3.new(b.minX, top - 2.5, b.minZ + inset), Vector3.new(b.maxX, top - 2.3, b.minZ + inset + 0.45), rail, opts)
	end
	RoomShell.carpentry(m, spec)
end

-- (Build 148) The joinery a real room has and these had none of: a skirting board at the foot of
-- the walls, a cornice where they meet the ceiling (two steps, so it reads by its shadow), and,
-- where asked, panel mouldings. Thin and set back, so nothing is walked into (no collisions, no
-- queries), and named so the Grand Scale grows them with their walls.
local SKIRTING = 0.45 -- tall
local PANEL_WIDTH = 5.2 -- a panel's width, at most (as drawn)

-- Each inner wall: where its face is, which way it runs, and which way is into the room.
local function faces(spec: Spec): { { axis: "x" | "z", at: number, from: number, to: number, into: number, far: boolean } }
	local b = spec.bounds
	local inset = if spec.sharedSouth then 0.2 else 0
	local insetN = if spec.sharedNorth then 0.2 else 0
	local farX = if spec.foyerSide == "east" then b.minX else b.maxX
	local farInto = if spec.foyerSide == "east" then 1 else -1
	return {
		{ axis = "z", at = farX, from = b.minZ + inset, to = b.maxZ - insetN, into = farInto, far = true },
		{ axis = "x", at = b.minZ + inset, from = b.minX, to = b.maxX, into = 1, far = false },
		{ axis = "x", at = b.maxZ - insetN, from = b.minX, to = b.maxX, into = -1, far = false },
	}
end

-- A strip along a wall face: from..to along it, y0..y1 up it, standing `out` proud of `proud` (the
-- depth already there: a wainscot), so each strip is in front of what's behind it.
local function strip(m: Model, name: string, f: any, from: number, to: number, y0: number, y1: number, proud: number, out: number, look: Kit.Look)
	local d0, d1 = f.at + f.into * proud, f.at + f.into * (proud + out)
	local opts = { collide = false, query = false, shadow = false }
	if f.axis == "z" then
		Kit.span(m, name, Vector3.new(math.min(d0, d1), y0, from), Vector3.new(math.max(d0, d1), y1, to), look, opts)
	else
		Kit.span(m, name, Vector3.new(from, y0, math.min(d0, d1)), Vector3.new(to, y1, math.max(d0, d1)), look, opts)
	end
end

function RoomShell.carpentry(m: Model, spec: Spec)
	local b = spec.bounds
	local top = FLOOR + b.height
	local wainDepth = if spec.wainscot then 0.45 else 0
	local moulding = Kit.Looks.moulding
	local skirting = Kit.Looks.skirting
	for _, f in faces(spec) do
		-- The skirting, proud of the wainscot (or the wall), and the two-step cornice.
		strip(m, "Skirting", f, f.from, f.to, FLOOR, FLOOR + SKIRTING, wainDepth, 0.12, skirting)
		strip(m, "Cornice", f, f.from, f.to, top - 0.55, top, 0, 0.5, moulding)
		strip(m, "Cornice", f, f.from, f.to, top - 0.85, top - 0.55, 0, 0.28, moulding)
		if spec.panels then
			-- Panels between the wainscot (or the floor) and the picture rail, evenly spaced along
			-- the wall, leaving out what's kept clear.
			local y0 = FLOOR + (if spec.wainscot then 4.7 else 1.4)
			local y1 = top - 3.3
			local runs: { { number } } = { { f.from + 1, f.to - 1 } }
			if f.far and spec.keepClear then
				runs = {}
				local cursor = f.from + 1
				local gaps = table.clone(spec.keepClear)
				table.sort(gaps, function(x, y)
					return x[1] < y[1]
				end)
				for _, g in gaps do
					if g[1] - 0.6 > cursor then
						table.insert(runs, { cursor, g[1] - 0.6 })
					end
					cursor = math.max(cursor, g[2] + 0.6)
				end
				if cursor < f.to - 1 then
					table.insert(runs, { cursor, f.to - 1 })
				end
			end
			for _, r in runs do
				local length = r[2] - r[1]
				local n = math.max(1, math.ceil(length / (PANEL_WIDTH + 0.8)))
				local each = length / n
				if each >= 2 then
					for i = 0, n - 1 do
						local a0, a1 = r[1] + i * each + 0.4, r[1] + (i + 1) * each - 0.4
						local t = 0.18
						strip(m, "Moulding", f, a0, a1, y1 - t, y1, 0, 0.12, spec.panels)
						strip(m, "Moulding", f, a0, a1, y0, y0 + t, 0, 0.12, spec.panels)
						strip(m, "Moulding", f, a0, a0 + t, y0 + t, y1 - t, 0, 0.12, spec.panels)
						strip(m, "Moulding", f, a1 - t, a1, y0 + t, y1 - t, 0, 0.12, spec.panels)
					end
				end
			end
		end
	end
end

return RoomShell
