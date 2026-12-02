--!nocheck
-- The Maison Basement on the server (server/Attractions/Basement, BasementBuild, World/Lobbies),
-- under Lune on a fake clock, in the house's test harness: a course that can be run (every jump
-- within a guest's reach, a pit under every stage), going down from the Basement Stair, checkpoints
-- in order (and only in order), the Gilt at each and each part's purse, falling and the machinery
-- sending you back (never on a moment's brush), the Treasury (its Gilt, the brainrot, the time,
-- the boards), skipping a stage (never timed, never the Treasury), and the lifts home.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/basement.luau

local H = require("./harness")
local check, run, advance = H.check, H.run, H.advance
local Vector3, CFrame = H.Vector3, H.CFrame
local module, profiles, broadcasts = H.module, H.profiles, H.broadcasts
local Remotes, Config = H.Remotes, H.Config

H.stubs["ServerScriptService.Server.Staff.Rig"] = function()
	return {
		build = function()
			error("no rigs under Lune")
		end,
		look = function()
			return {}
		end,
	}
end

local Layout = module("ReplicatedStorage", "Shared", "Layout")
local AttractionList = module("ReplicatedStorage", "Shared", "Attractions")
local Plan = module("ReplicatedStorage", "Shared", "Basement")
local CurioList = module("ReplicatedStorage", "Shared", "Curios")
local BadgeBook = module("ReplicatedStorage", "Shared", "BadgeBook")
local Attractions = module("ServerScriptService", "Server", "Attractions")
local Game = module("ServerScriptService", "Server", "Attractions", "Basement")
local Lobbies = module("ServerScriptService", "Server", "World", "Lobbies")
local Fortune = module("ServerScriptService", "Server", "Fortune")
local Herald = module("ServerScriptService", "Server", "Herald")
local C = Config.data.Attractions.basement

-- The server's clock: the tests move it.
local T = 1000
Game.clock = function()
	return T
end
-- Skips held: a count the tests set.
local held = {}
local offered = 0
Game.skipsHeld = function(p)
	return held[p] or 0
end
Game.useSkip = function(p)
	if (held[p] or 0) > 0 then
		held[p] -= 1
		return true
	end
	return false
end
Game.offerSkip = function()
	offered += 1
	return true
end
Game.skipOnSale = function()
	return true
end
Game.friends = function(_, userId)
	return userId == 777
end
-- (The House Course for the tests of the course itself; section 8 lets it turn over.)
Game.variantNow = function()
	return 1
end

local awards, tallies = {}, {}
Attractions.award = function(p, key)
	table.insert(awards, { p = p, key = key })
end
Attractions.tally = function(p, stat, n)
	tallies[p.UserId .. ":" .. stat] = (tallies[p.UserId .. ":" .. stat] or 0) + n
end

local workspace = H.game:GetService("Workspace")
Lobbies.build(workspace)
local ada = H.guest("Ada", 601)
local bo = H.guest("Bo", 602)
run(Herald.start)
run(Attractions.start)
local O = Game.origin()

local ask = Remotes.funcs.AttractionAsk.OnServerInvoke
local function askAs(g, request)
	advance(0.4)
	local r
	run(function()
		r = ask(g, request)
	end)
	return r
end
local function last(g, op)
	for i = #g.inbox, 1, -1 do
		if g.inbox[i].op == op then
			return g.inbox[i]
		end
	end
	return nil
end
local function count(g, op)
	local n = 0
	for _, m in g.inbox do
		if m.op == op then
			n += 1
		end
	end
	return n
end
local function data(g)
	return profiles[g].Data
end
local function stand(g, at)
	g.Character = g.body
	g.root.CFrame = CFrame.new(at + Vector3.new(0, 3, 0))
end
local function standIn(g, v)
	stand(g, O + v)
end
local function steps(n)
	for _ = 1, n do
		advance(0.1)
	end
end
-- On checkpoint n's pad (its middle).
local function onCheckpoint(g, n)
	standIn(g, Plan.Checkpoints[n].at)
	steps(1)
end

---------------------------------------------------------------------------------------------------
-- 1. The course can be run
---------------------------------------------------------------------------------------------------
check("thirty-two stages in eight parts, a checkpoint after each", Plan.STAGES == 32 and #Plan.Zones == 8 and Plan.Checkpoints[0] ~= nil and Plan.Checkpoints[32] ~= nil)
do
	local covered = {}
	for _, z in Plan.Zones do
		for n = z.from, z.to do
			covered[n] = (covered[n] or 0) + 1
		end
	end
	local ok = true
	for n = 1, Plan.STAGES do
		if covered[n] ~= 1 then
			ok = false
		end
	end
	check("every stage is in exactly one part", ok)
	local rising = true
	for z = 2, #Plan.Zones do
		if Plan.Zones[z].purse <= Plan.Zones[z - 1].purse then
			rising = false
		end
	end
	check("each part's purse is bigger than the last", rising)
	check("each of the eight parts its own place, four stages each", (function()
		local names = {}
		for i, z in Plan.Zones do
			if names[z.name] or z.to - z.from ~= 3 or z.from ~= (i - 1) * 4 + 1 then
				return false
			end
			names[z.name] = true
		end
		return true
	end)())
	check("every stage has its own name", (function()
		local names = {}
		for n = 1, Plan.STAGES do
			local name = Plan.StageNames[n]
			if type(name) ~= "string" or names[name] then
				return false
			end
			names[name] = true
		end
		return true
	end)())
	local downhill = true
	for n = 1, Plan.STAGES do
		if Plan.Checkpoints[n].at.Y > Plan.Checkpoints[n - 1].at.Y + 0.01 then
			downhill = false
		end
	end
	check("the course only goes down, checkpoint to checkpoint", downhill)
	check("the Treasury is far below the start", Plan.Checkpoints[32].at.Y < -60)
	-- Every jump within reach: from each thing to stand on to the next (in the order of the run),
	-- the gap across is at most 5 studs and the step up at most 2 (the truss is climbed).
	local worst, worstWhere, rise, riseWhere = 0, "", 0, ""
	for n = 1, Plan.STAGES do
		local list = { { at = Plan.Checkpoints[n - 1].at - Vector3.new(0, 0.5, 0), size = Vector3.new(12, 1, 8), kind = "pad" } }
		for _, e in Plan.Elements do
			if e.stage == n and e.variant == nil and e.lane == nil and (e.kind == "pad" or e.kind == "beam" or e.kind == "vanish" or e.kind == "mover" or e.kind == "conveyor") then
				table.insert(list, e)
			end
		end
		table.insert(list, { at = Plan.Checkpoints[n].at - Vector3.new(0, 0.5, 0), size = Plan.Checkpoints[n].size * Vector3.new(1, 0, 1) + Vector3.new(0, 1, 0), kind = "pad" })
		for k = 1, #list - 1 do
			local a, b = list[k], list[k + 1]
			-- (A mover's x runs between its two ends: across from wherever it comes nearest.)
			local function span(e, axis)
				local lo = e.at[axis] - e.size[axis] / 2
				local hi = e.at[axis] + e.size[axis] / 2
				if e.kind == "mover" and e.b then
					lo = math.min(lo, e.b[axis] - e.size[axis] / 2)
					hi = math.max(hi, e.b[axis] + e.size[axis] / 2)
				end
				return lo, hi
			end
			local ax0, ax1 = span(a, "X")
			local bx0, bx1 = span(b, "X")
			local az0, az1 = span(a, "Z")
			local bz0, bz1 = span(b, "Z")
			local gx = math.max(0, math.max(ax0, bx0) - math.min(ax1, bx1))
			local gz = math.max(0, math.max(az0, bz0) - math.min(az1, bz1))
			local gap = math.sqrt(gx * gx + gz * gz)
			local up = (b.at.Y + b.size.Y / 2) - (a.at.Y + a.size.Y / 2)
			if gap > worst then
				worst, worstWhere = gap, string.format("stage %d, step %d", n, k)
			end
			if up > rise and n ~= 10 and n ~= 20 then
				rise, riseWhere = up, string.format("stage %d, step %d", n, k)
			end
		end
	end
	check("no gap anywhere wider than 5 studs (a guest jumps about 8 at a walk)", worst <= 5.01, string.format("%.2f at %s", worst, worstWhere))
	-- (Build 86) The twin lanes: each the same way through, from its bridge off the landing to its
	-- bridge onto the checkpoint, every hop as makeable; and clear of the course and the walls.
	local laneWorst, laneWhere, laneRise, lanes, clash = 0, "", 0, 0, ""
	for n = 1, Plan.STAGES do
		for _, side in { -1, 1 } do
			local list = {}
			for _, e in Plan.Elements do
				if e.stage == n and e.lane == side and e.variant == nil and (e.kind == "pad" or e.kind == "beam" or e.kind == "vanish" or e.kind == "mover" or e.kind == "conveyor") then
					table.insert(list, e)
				end
			end
			if #list == 0 then
				continue
			end
			lanes += 1
			-- (The bridges were laid last: the landing's first of them, the checkpoint's second.)
			local bridges = {}
			for i = #list, 1, -1 do
				if list[i].bridge then
					table.insert(bridges, 1, table.remove(list, i))
				end
			end
			table.insert(list, 1, bridges[1])
			table.insert(list, bridges[2])
			for k = 1, #list - 1 do
				local a, b = list[k], list[k + 1]
				local function span(e, axis)
					local lo, hi = e.at[axis] - e.size[axis] / 2, e.at[axis] + e.size[axis] / 2
					if e.kind == "mover" and e.b then
						lo, hi = math.min(lo, e.b[axis] - e.size[axis] / 2), math.max(hi, e.b[axis] + e.size[axis] / 2)
					end
					return lo, hi
				end
				local ax0, ax1 = span(a, "X")
				local bx0, bx1 = span(b, "X")
				local az0, az1 = span(a, "Z")
				local bz0, bz1 = span(b, "Z")
				local gx = math.max(0, math.max(ax0, bx0) - math.min(ax1, bx1))
				local gz = math.max(0, math.max(az0, bz0) - math.min(az1, bz1))
				local gap = math.sqrt(gx * gx + gz * gz)
				if gap > laneWorst then
					laneWorst, laneWhere = gap, string.format("stage %d, side %d, step %d", n, side, k)
				end
				local up = (b.at.Y + b.size.Y / 2) - (a.at.Y + a.size.Y / 2)
				if n ~= 10 and n ~= 20 then
					laneRise = math.max(laneRise, up)
				end
			end
			for _, e in list do
				if not e.bridge then
					local lo, hi = e.at.X - e.size.X / 2, e.at.X + e.size.X / 2
					if math.max(math.abs(lo), math.abs(hi)) > Plan.HALF_WIDTH - 1 then
						clash ..= string.format("stage %d by the wall; ", n)
					end
					for _, f in Plan.Elements do
						if f.stage == n and f.lane == nil and f.kind ~= "pit" then
							local flo, fhi = f.at.X - f.size.X / 2, f.at.X + f.size.X / 2
							if f.b then
								flo, fhi = math.min(flo, f.b.X - f.size.X / 2), math.max(fhi, f.b.X + f.size.X / 2)
							end
							if math.max(lo, flo) < math.min(hi, fhi) and math.abs(e.at.Z - f.at.Z) < (e.size.Z + f.size.Z) / 2 then
								clash ..= string.format("stage %d over the course; ", n)
							end
						end
					end
				end
			end
		end
	end
	check("twin lanes either side of most stages, filling the wide hall", lanes >= 20, lanes)
	check("...each lane's every hop makeable, as on the course itself", laneWorst <= 5.01 and laneRise <= 2.01, string.format("%.2f at %s, rise %.2f", laneWorst, laneWhere, laneRise))
	check("...clear of the course and of the walls", clash == "", clash)
	-- (Each course's own ledges: a short hop from the way through, or the launch pad's throw.)
	local farLedge = ""
	for _, e in Plan.Elements do
		if e.variant and e.kind == "pad" then
			local best, bestUp = math.huge, 0
			for _, f in Plan.Elements do
				if f.stage == e.stage and f.variant == nil and f.lane == e.lane and (f.kind == "pad" or f.kind == "beam" or f.kind == "vanish" or f.kind == "mover" or f.kind == "conveyor") then
					local function span(x, axis)
						local lo, hi = x.at[axis] - x.size[axis] / 2, x.at[axis] + x.size[axis] / 2
						if x.kind == "mover" and x.b then
							lo, hi = math.min(lo, x.b[axis] - x.size[axis] / 2), math.max(hi, x.b[axis] + x.size[axis] / 2)
						end
						return lo, hi
					end
					local a0, a1 = span(e, "X")
					local b0, b1 = span(f, "X")
					local c0, c1 = span(e, "Z")
					local d0, d1 = span(f, "Z")
					local gx = math.max(0, math.max(a0, b0) - math.min(a1, b1))
					local gz = math.max(0, math.max(c0, d0) - math.min(c1, d1))
					local gap = math.sqrt(gx * gx + gz * gz)
					if gap < best then
						best, bestUp = gap, (e.at.Y + e.size.Y / 2) - (f.at.Y + f.size.Y / 2)
					end
				end
			end
			local thrown = false
			for _, b in Plan.Elements do
				if b.kind == "bouncer" and b.variant == e.variant and b.stage == e.stage and b.lane == e.lane then
					local apex = (b.bounce or 0) ^ 2 / (2 * 196.2)
					thrown = (Vector3.new(e.at.X, 0, e.at.Z) - Vector3.new(b.at.X, 0, b.at.Z)).Magnitude < 6 and (e.at.Y - b.at.Y) < apex
				end
			end
			if not thrown and (best > 3 or bestUp > 1) then
				farLedge ..= string.format("stage %d (%.1f across, %.1f up) ", e.stage, best, bestUp)
			end
		end
	end
	check("each course's own ledges are a short hop from the way through (or the launch pad throws you there)", farLedge == "", farLedge)
	check("no step up higher than 2 studs (a guest jumps about 3)", rise <= 2.01, string.format("%.2f at %s", rise, riseWhere))
	local climbs = {}
	for _, e in Plan.Elements do
		if e.kind == "truss" and e.lane == nil then
			climbs[e.stage] = true
		end
	end
	check("the climbs are up a truss: the Truss, and the Clock Tower below it", climbs[10] == true and climbs[20] == true)
	local under = true
	for n = 1, Plan.STAGES do
		local pit = Plan.Pits[n]
		for _, e in Plan.Elements do
			if e.stage == n and e.kind ~= "pit" and e.at.Y - e.size.Y / 2 < pit.at.Y + pit.size.Y / 2 + 4 then
				under = false
			end
		end
	end
	check("a pit under every stage, well below everything in it", under)
	local inside = true
	local b = AttractionList.BOUNDS.basement
	for _, e in Plan.Elements do
		local p = e.at
		if p.X < b.min.X or p.X > b.max.X or p.Y < b.min.Y or p.Y > b.max.Y or p.Z < b.min.Z or p.Z > b.max.Z then
			inside = false
		end
	end
	check("the whole course is inside the Basement's own place", inside)
	check("the Basement's place is nowhere near the Maison, nor Steal a Luxe", AttractionList.areaAt(Layout.Foyer.spawn.Position) == nil and AttractionList.areaAt(O + Vector3.new(0, 3, 300)) == "basement" and AttractionList.areaAt(AttractionList.origin("luxe") + Vector3.new(0, 3, 0)) == "luxe")
	-- The machinery's sums.
	local tile
	for _, e in Plan.Elements do
		if e.kind == "vanish" then
			tile = tile or e
		end
	end
	local solid, gone = 0, 0
	for k = 0, 99 do
		if Plan.solid(tile, k * tile.period / 100) then
			solid += 1
		else
			gone += 1
		end
	end
	check("a sinking tile is there most of the time, and gone for a while", solid > 50 and gone > 25, solid .. "/" .. gone)
	local m
	for _, e in Plan.Elements do
		if e.kind == "mover" then
			m = m or e
		end
	end
	local a0 = Plan.moverAt(m, -(m.phase or 0) * m.period)
	local a1 = Plan.moverAt(m, (0.5 - (m.phase or 0)) * m.period)
	check("a piston runs from one end to the other and back", (a0 - m.at).Magnitude < 1e-3 and (a1 - m.b).Magnitude < 1e-3)
	check("a time reads as minutes, seconds and hundredths", Plan.clock(185.456) == "3:05.46" and Plan.clock(59.999) == "1:00.00")
	check("Topo Tesoriere is a real brainrot", CurioList.byId.topoTesoriere ~= nil)
	check("the Basement's badges are in the Badge Book", BadgeBook.byKey.basementClear ~= nil and BadgeBook.byKey.basementQuick ~= nil and BadgeBook.byKey.crownJewel ~= nil)
end

---------------------------------------------------------------------------------------------------
-- 2. What's built
---------------------------------------------------------------------------------------------------
do
	local built = Game.built()
	check("the Basement is built at its own place", built ~= nil and workspace.Attractions:FindFirstChild("MaisonBasement") ~= nil)
	local n = 0
	for _ in built.checkpoints do
		n += 1
	end
	check("thirty-three checkpoints (the start, thirty-one, the Treasury)", n == 33, n)
	check("a lift up at the end of the first seven parts", (function()
		for z = 1, 7 do
			if built.lifts[z * 4] == nil then
				return false
			end
		end
		return built.lifts[32] == nil
	end)())
	check("the Treasury's chest", built.chest ~= nil)
	local studdedAt = {}
	for _, d in workspace.Attractions.MaisonBasement:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Pad" and d.TopSurface == H.Enum.SurfaceType.Studs and d.Material == H.Enum.Material.Plastic then
			for n = 0, Plan.STAGES - 1 do
				if (d.CFrame.Position - (O + Plan.Checkpoints[n].at)).Magnitude < 0.6 then
					studdedAt[n] = true
				end
			end
		end
	end
	local every = true
	for n = 0, Plan.STAGES - 1 do
		every = every and studdedAt[n] == true
	end
	check("(Build 90) every checkpoint pad in the house's studs: the safe ground, known at a glance", every)
	-- (Build 91) Every plain jumping stone in studs too; the themed pieces keep what they're made of.
	local Color3 = require("@lune/roblox").Color3
	local stones, studdedStones, themedStudded = 0, 0, 0
	for _, d in workspace.Attractions.MaisonBasement:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Pad" then
			local studded = d.TopSurface == H.Enum.SurfaceType.Studs and d.Material == H.Enum.Material.Plastic
			if d.Color == Color3.fromRGB(66, 57, 52) then
				stones += 1
				if studded then
					studdedStones += 1
				end
			elseif studded and d.Color ~= Color3.fromRGB(64, 54, 40) and d.Color ~= Color3.fromRGB(50, 46, 56) then
				themedStudded += 1
			end
		elseif d:IsA("BasePart") and (d.Name == "Beam" or d.Name == "Tile" or d.Name == "Belt" or d.Name == "Piston") and d.TopSurface == H.Enum.SurfaceType.Studs then
			themedStudded += 1
		end
	end
	check("(Build 91) every plain jumping stone in studs, the themed pieces as they were", stones >= 50 and studdedStones == stones and themedStudded == 0, stones, studdedStones, themedStudded)
	local kinds = {}
	for _, tag in { "BasementMover", "BasementVanish", "BasementSteam", "BasementLaser", "BasementSpinner" } do
		kinds[tag] = #(H.tagged[tag] or {})
	end
	local planned = {}
	for _, e in Plan.Elements do
		planned[e.kind] = (planned[e.kind] or 0) + 1
	end
	check("its machinery is tagged for every screen to move: pistons, tiles, steam, lasers, valves (the twin lanes' too)", kinds.BasementMover == planned.mover and kinds.BasementVanish == planned.vanish and kinds.BasementSteam == planned.steam and kinds.BasementLaser == planned.laser and kinds.BasementSpinner == planned.spinner and planned.vanish > 12, kinds)
	check("and the courses' own: the crushers, the launch pads, eight secrets (never copied), every edge's glow", #(H.tagged.BasementCrusher or {}) == planned.crusher and #(H.tagged.BasementBouncer or {}) == planned.bouncer and #(H.tagged.BasementSecret or {}) == 8 and #(H.tagged.BasementGuide or {}) > 60)
	do
		-- (Build 87) The way forward: two gold chevrons on every pad but the Treasury's, each
		-- pointing on down the course (its two bars meet further along than they start).
		local arrows = H.tagged.BasementArrow or {}
		local byPad: { [number]: number } = {}
		local forward = true
		for _, a in arrows do
			local nearest, best = -1, math.huge
			for n = 0, Plan.STAGES - 1 do
				local d = (a.CFrame.Position - (O + Plan.Checkpoints[n].at)).Magnitude
				if d < best then
					nearest, best = n, d
				end
			end
			byPad[nearest] = (byPad[nearest] or 0) + 1
			-- (Each bar's inner end, toward the pad's middle line, is further down the course.)
			local mid = O.X + Plan.Checkpoints[nearest].at.X
			local inner = a.CFrame * Vector3.new(if a.CFrame.Position.X > mid then -0.78 else 0.78, 0, 0)
			if inner.Z <= a.CFrame.Position.Z + 0.3 then
				forward = false
			end
		end
		local every = true
		for n = 0, Plan.STAGES - 1 do
			if byPad[n] ~= 4 then
				every = false
			end
		end
		check("gold chevrons on every pad show the way forward", #arrows == 4 * Plan.STAGES and every and forward, #arrows)
	end
	local versions = H.tagged.BasementVariant or {}
	local each = {}
	for _, m in versions do
		each[m:GetAttribute("Variant")] = true
	end
	check("each course's own pieces are kept together, for each screen to show only its run's", #versions == 4 and each[1] and each[2] and each[3] and each[4])
	local belts = 0
	for _, d in workspace.Attractions.MaisonBasement:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Belt" and d.AssemblyLinearVelocity.Magnitude > 5 then
			belts += 1
		end
	end
	check("its belts really run (the lanes' too)", belts == planned.conveyor and belts >= 2, belts)
	local trusses = 0
	for _, d in workspace.Attractions.MaisonBasement:GetDescendants() do
		if d:IsA("TrussPart") then
			trusses += 1
		end
	end
	check("a truss to climb (and the lanes' own)", trusses == planned.truss and trusses >= 1)
	local kindsHere = {}
	for _, p in H.tagged.AttractionPrompt or {} do
		kindsHere[p:GetAttribute("Kind") .. ":" .. p:GetAttribute("Attraction")] = p
	end
	local veil = kindsHere["go:basement"] and kindsHere["go:basement"].Parent
	check("the Basement Stair, in the Obsidian Room: the way down", veil ~= nil and Layout.zoneAt(veil.CFrame.Position) == "obsidian")
	check("...and the best times at its lectern", kindsHere["panel:basement"] ~= nil)
end

---------------------------------------------------------------------------------------------------
-- 3. Down the Basement
---------------------------------------------------------------------------------------------------
data(ada).gilt = 0
data(ada).gems = 0
stand(ada, Layout.Velvet.arrival)
local r = askAs(ada, { op = "go", id = "basement" })
check("from another room, the way down is refused: it's in the Basement Stair", r.ok == false and r.why == "Its entrance is in The Basement Stair, off the Foyer.", r.why)
stand(ada, Layout.Obsidian.arrival)
r = askAs(ada, { op = "go", id = "basement" })
check("from the Basement Stair, down they go", r.ok == true and Attractions.inside(ada) == "basement" and ada:GetAttribute("Attraction") == "basement", r.why)
check("they arrive on the start", Plan.checkpointAt(ada.root.CFrame.Position - O) == 0)
-- (Build 82) Held still on arrival; a screen that never says it's ready is let go at the most.
do
	local c = Config.data.Attractions
	check("held still on arrival", Attractions.held[ada] ~= nil and ada.root.Anchored == true)
	steps(math.ceil(c.loadIn * 10) + 5)
	check("...past the few seconds, still held while their screen hasn't said it's ready", Attractions.held[ada] ~= nil)
	steps(math.ceil((c.loadInMost - c.loadIn) * 10))
	check("...and let go at the most, ready or not", Attractions.held[ada] == nil and ada.root.Anchored == false and last(ada, "unheld") ~= nil)
end
steps(2)
local hud = last(ada, "basement")
check("their screen is told the stage, its part and that the clock hasn't started", hud ~= nil and hud.stage == 1 and hud.stageName == "The Cellar Steps" and hud.zone == "The Wine Cellar" and hud.started == nil)
-- Off the start: the clock starts.
standIn(ada, Vector3.new(0, -1, 10.5))
T = 1000
steps(1)
check("stepping off the start starts the clock", Game.runs[ada].started == 1000)
-- Out of order: nothing.
onCheckpoint(ada, 3)
check("a checkpoint out of order counts for nothing", Game.runs[ada].checkpoint == 0)
-- In order.
local giltWas = data(ada).gilt
onCheckpoint(ada, 1)
local cp = last(ada, "checkpoint")
check("the next checkpoint, in order: reached", Game.runs[ada].checkpoint == 1 and cp ~= nil and cp.n == 1)
check("...with a little Gilt", cp.gilt > 0 and data(ada).gilt == giltWas + cp.gilt, cp.gilt)
steps(3)
check("standing on it again pays nothing more", count(ada, "checkpoint") == 1)
local estateWas = Fortune.page(data(ada)).estate
for n = 2, 4 do
	onCheckpoint(ada, n)
end
check("the end of the Wine Cellar: its purse to the Estate", last(ada, "checkpoint").n == 4 and last(ada, "checkpoint").purse == Plan.Zones[1].purse and Fortune.page(data(ada)).estate == estateWas + Plan.Zones[1].purse)

-- Falling into a pit: back to the checkpoint.
steps(25) -- (past the moment's grace after coming in)
local pit = Plan.Pits[5]
standIn(ada, pit.at + Vector3.new(0, pit.size.Y / 2, 0))
steps(1)
local fell = last(ada, "fell")
check("into the pit: back at the last checkpoint", fell ~= nil and fell.why == "fall" and fell.checkpoint == 4 and Plan.checkpointAt(ada.root.CFrame.Position - O - Vector3.new(0, 3, 0)) == 4)
check("...and the run goes on from there", Game.runs[ada].checkpoint == 4 and Game.runs[ada].falls == 1)
-- Steam: only while it burns, and only for more than a moment.
onCheckpoint(ada, 5) -- (cheating the stage for the test: it's the next in order)
check("(on to the Pipes' end)", Game.runs[ada].checkpoint == 5)
steps(20) -- (past the grace after the fall)
local steamEl
for _, e in Plan.Elements do
	if e.kind == "steam" and e.stage == 8 then
		steamEl = e
	end
end
for n = 6, 7 do
	onCheckpoint(ada, n)
end
check("(at the Great Valve's end)", Game.runs[ada].checkpoint == 7)
steps(20)
local fallsWas = Game.runs[ada].falls
-- A moment when it isn't burning.
local period = steamEl.period
local base = math.ceil(T / period) * period - steamEl.phase * period -- (the start of a cycle)
T = base + period * (steamEl.on + 0.1)
standIn(ada, steamEl.at - Vector3.new(0, steamEl.size.Y / 2 - 0.2, 0))
steps(3)
check("over a vent while it isn't burning: nothing", Game.runs[ada].falls == fallsWas)
T = base + period + 0.2
steps(1)
check("a moment's brush with the steam: nothing yet", Game.runs[ada].falls == fallsWas)
T += 0.1
steps(1)
check("caught in it: back to the checkpoint", Game.runs[ada].falls == fallsWas + 1 and last(ada, "fell").why == "steam")
steps(1)
check("...and for a moment after, nothing sends them back again", Game.runs[ada].falls == fallsWas + 1)
-- The valve's bar.
steps(20)
local bar
for _, e in Plan.Elements do
	if e.kind == "spinner" and e.stage == 7 and e.variant == nil then
		bar = e
	end
end
-- (Back to the valve's stage: their checkpoint is 7, so the stage behind is judged too.)
fallsWas = Game.runs[ada].falls
local frame = Plan.spinnerFrame(bar, T - 0.1) -- (judged as the guest's screen saw it, a beat behind: Build 87)
standIn(ada, (frame * CFrame.new(bar.size.X / 2 - 1, 0, 0)).Position - Vector3.new(0, 3, 0))
steps(2)
check("swept by the valve's bar: back to the checkpoint", Game.runs[ada].falls == fallsWas + 1 and last(ada, "fell").why == "valve")

-- On down: the parts' purses, the lasers' hall, to the Treasury.
steps(20)
local beam
for _, e in Plan.Elements do
	if e.kind == "laser" and e.variant == nil and e.lane == nil and not beam then
		beam = e
	end
end
for n = 8, beam.stage - 1 do
	onCheckpoint(ada, n)
end
-- (Build 87) A hazard already burning catches a guest who walks or runs into it, between two looks
-- as much as at one; one that's off never does.
steps(20)
fallsWas = Game.runs[ada].falls
local cycleStart = math.ceil(T / beam.period) * beam.period - beam.phase * beam.period
-- (Feet a little under the beam: it crosses their legs. Two looks before it, one past it.)
local function runThrough()
	standIn(ada, beam.at + Vector3.new(0, -1.4, -2.4))
	steps(2)
	standIn(ada, beam.at + Vector3.new(0, -1.4, 2.4))
	steps(1)
end
T = cycleStart + beam.period * (beam.on + (1 - beam.on) * 0.5) -- (the beam is off)
runThrough()
check("running through a laser while it's off: nothing", Game.runs[ada].falls == fallsWas)
T = cycleStart + beam.period * beam.on * 0.6 -- (burning a while already)
runThrough()
check("running through a laser that's already burning: back to the checkpoint", Game.runs[ada].falls == fallsWas + 1 and last(ada, "fell").why == "laser")
steps(20)
fallsWas = Game.runs[ada].falls
T = cycleStart + beam.period * beam.on * 0.6
standIn(ada, beam.at + Vector3.new(0, -1.4, -2.4))
steps(2)
standIn(ada, beam.at + Vector3.new(0, -1.4, 0))
steps(1)
check("stepping into a laser that's already burning, and stopping there: caught at once", Game.runs[ada].falls == fallsWas + 1)
steps(20)
for n = beam.stage, Plan.STAGES - 1 do
	onCheckpoint(ada, n)
end
check("(at the Last Corridor's end)", Game.runs[ada].checkpoint == Plan.STAGES - 1)
local function purses(upTo: number): number
	local t = 0
	for z = 1, upTo do
		t += Plan.Zones[z].purse
	end
	return t
end
check("each part's purse paid at its end", Fortune.page(data(ada)).estate == estateWas + purses(7))
local gemsWas, giltWas = data(ada).gems, data(ada).gilt
-- (The day's soft cap set aside, to see the chest's own amount.)
data(ada).giltDay.earned = 0
T = 1000 + 205.5
onCheckpoint(ada, Plan.STAGES)
local tr = last(ada, "treasury")
check("the Treasury: the run's time, from leaving the start", tr ~= nil and math.abs(tr.seconds - 205.5) < 1e-6 and tr.timed == true, tr and tr.seconds)
check("...the last purse", Fortune.page(data(ada)).estate == estateWas + purses(8))
local BS = module("ReplicatedStorage", "Shared", "Fortune").gameScale("basement") -- (Build 116: x3)
check("...the chest's Gilt, the first clear of the day (Build 116: x3)", tr.chest == C.chestGilt * BS and data(ada).gilt >= giltWas + C.chestGilt * BS, tr.chest)
check("...and the chests after it are Gilt as everywhere in the house: under the day's soft cap", (function()
	local was = data(ada).gilt
	data(ada).giltDay.earned = 100000000
	local paid = Attractions.ctx.gilt(ada, C.chestGilt, "test")
	data(ada).gilt = was
	return paid > 0 and paid < C.chestGilt
end)())
check("...and never a Gem: those come only from Robux", tr.gems == nil and data(ada).gems == gemsWas)
check("...Topo Tesoriere, the first time ever", tr.first == true and tr.brainrot == "topoTesoriere" and (data(ada).curios.items.topoTesoriere or 0) == 1)
check("...the badges: the Treasury, and under four minutes", (function()
	local got = {}
	for _, a in awards do
		if a.p == ada then
			got[a.key] = true
		end
	end
	return got.basementClear == true and got.basementQuick == true
end)())
check("...the best time kept", Game.page(Attractions.ctx, data(ada)).best == 205.5)
check("...and on the boards", Game.boards.all[1] ~= nil and Game.boards.all[1].userId == 601 and math.abs(Game.boards.all[1].score - 205.5) < 1e-6)
steps(80)
local told = false
for _, b in broadcasts do
	if b.remote == "Empire" and b.message.op == "feat" and b.message.kind == "basement" then
		told = true
	end
end
check("the first time down to the Treasury is told to the house", told)
check("the run is over: nothing more is judged", (function()
	local was = Game.runs[ada].falls
	standIn(ada, Plan.Pits[Plan.STAGES].at + Vector3.new(0, 1, 0))
	steps(2)
	return Game.runs[ada].falls == was
end)())

---------------------------------------------------------------------------------------------------
-- 4. A second run: a slower time isn't a record; the day's second chest pays less
---------------------------------------------------------------------------------------------------
r = askAs(ada, { op = "home" })
check("home from the Treasury", r.ok == true and Attractions.inside(ada) == nil and Layout.zoneAt(ada.root.CFrame.Position) == "obsidian")
advance(3)
r = askAs(ada, { op = "go", id = "basement" })
check("(down again)", r.ok == true)
T = 5000
standIn(ada, Vector3.new(0, -1, 10.5))
steps(1)
for n = 1, Plan.STAGES - 1 do
	onCheckpoint(ada, n)
end
T = 5000 + 300
gemsWas = data(ada).gems
data(ada).giltDay.earned = 0
onCheckpoint(ada, Plan.STAGES)
tr = last(ada, "treasury")
check("a slower run isn't a record, and the best stands", tr.record == false and Game.page(Attractions.ctx, data(ada)).best == 205.5)
check("the day's second chest pays its smaller Gilt (no Gems)", tr.chest == C.chestGiltAgain * BS and data(ada).gems == gemsWas, tr.chest)
check("no second Topo Tesoriere", tr.brainrot == nil and (data(ada).curios.items.topoTesoriere or 0) == 1)

---------------------------------------------------------------------------------------------------
-- 5. Skipping a stage
---------------------------------------------------------------------------------------------------
advance(3)
askAs(ada, { op = "home" })
advance(3)
askAs(ada, { op = "go", id = "basement" })
T = 9000
standIn(ada, Vector3.new(0, -1, 10.5))
steps(1)
data(ada).gems = 10
giltWas = data(ada).gilt
r = askAs(ada, { op = "act", id = "basement", act = "skip", what = "gems" })
check("a skip for Gems without them is refused, with its price", r.ok == false and r.why == "That's " .. C.skipGems .. " Gems.", r.why)
data(ada).gems = C.skipGems + 3
r = askAs(ada, { op = "act", id = "basement", act = "skip", what = "gems" })
check("with them: on to the next checkpoint, for exactly its price", r.ok == true and Game.runs[ada].checkpoint == 1 and data(ada).gems == 3)
check("Build 100: ...the stage skipped pays its Gilt too (counted as bought, off the Wealthiest board)", data(ada).gilt > giltWas and last(ada, "checkpoint").skipped == true and last(ada, "checkpoint").gilt == data(ada).gilt - giltWas)
check("...and the guest is moved there", Plan.checkpointAt(ada.root.CFrame.Position - O - Vector3.new(0, 3, 0)) == 1)
r = askAs(ada, { op = "act", id = "basement", act = "skip" })
check("with no skip held, the purchase window (never a skip given)", r.ok == false and r.prompted == true and offered == 1 and Game.runs[ada].checkpoint == 1)
held[ada] = 1
r = askAs(ada, { op = "act", id = "basement", act = "skip" })
check("a skip held is used", r.ok == true and Game.runs[ada].checkpoint == 2 and held[ada] == 0)
-- The deeper the stage, the more a skip costs.
check("the price rises with every stage: 25 Gems at the first, 15 more each stage after", Plan.skipGems(1) == C.skipGems and Plan.skipGems(2) == C.skipGems + C.skipGemsStep and Plan.skipGems(15) == C.skipGems + 14 * C.skipGemsStep and Plan.skipGems(15) == 235 and Plan.skipGems(31) == 475)
check("Build 100: ...and one skip held is one stage, at any depth", Plan.skipsNeeded(1) == 1 and Plan.skipsNeeded(9) == 1 and Plan.skipsNeeded(31) == 1)
check("the guest's screen is told this stage's price", last(ada, "basement").stage == 3 and last(ada, "basement").skipGems == Plan.skipGems(3) and last(ada, "basement").skipNeed == 1)
do
	-- (Build 102) What the screen showed for the next checkpoint (its raw Gilt, quoted with the
	-- boosts published on the guest) is exactly what reaching it pays.
	local Rules = module("ReplicatedStorage", "Shared", "Fortune")
	local GiltM = module("ServerScriptService", "Server", "Gilt")
	GiltM.publish(ada, data(ada))
	local view = last(ada, "basement")
	local shown = Rules.quoteFor(ada, view.nextRaw)
	local was = data(ada).gilt
	onCheckpoint(ada, 3)
	check("Build 102: the next checkpoint's shown Gilt is exactly what reaching it pays", view.stage == 3 and shown > 0 and last(ada, "checkpoint").gilt == shown and data(ada).gilt - was == shown, tostring(shown) .. " / " .. tostring(last(ada, "checkpoint").gilt))
end
for n = 4, 8 do
	onCheckpoint(ada, n)
end
-- (Stage 9, in the third part: 145 Gems, or three skips.)
data(ada).gems = Plan.skipGems(9) - 1
r = askAs(ada, { op = "act", id = "basement", act = "skip", what = "gems" })
check("a deep stage for the first stage's price is refused, with its own price", r.ok == false and r.why == "That's 145 Gems." and Game.runs[ada].checkpoint == 8 and data(ada).gems == 144, r.why)
held[ada] = 0
offered = 0
r = askAs(ada, { op = "act", id = "basement", act = "skip" })
check("no skip held at a deep stage: none used, the purchase window for one", r.ok == false and r.prompted == true and r.need == 1 and r.held == 0 and offered == 1 and Game.runs[ada].checkpoint == 8, r)
held[ada] = 1
r = askAs(ada, { op = "act", id = "basement", act = "skip" })
check("Build 100: one skip held skips a deep stage too, one stage on", r.ok == true and Game.runs[ada].checkpoint == 9 and held[ada] == 0)
data(ada).gems = Plan.skipGems(10)
r = askAs(ada, { op = "act", id = "basement", act = "skip", what = "gems" })
check("...or Gems, for exactly that stage's price", r.ok == true and Game.runs[ada].checkpoint == 10 and data(ada).gems == 0)
for n = 11, Plan.STAGES - 1 do
	onCheckpoint(ada, n)
end
held[ada] = 1
r = askAs(ada, { op = "act", id = "basement", act = "skip" })
check("the Treasury can never be skipped to", r.ok == false and Game.runs[ada].checkpoint == Plan.STAGES - 1 and held[ada] == 1, r.why)
T = 9000 + 100
onCheckpoint(ada, Plan.STAGES)
tr = last(ada, "treasury")
check("a run with a skip isn't timed for the boards (even a fast one)", tr.timed == false and Game.page(Attractions.ctx, data(ada)).best == 205.5)
r = askAs(ada, { op = "act", id = "basement", act = "skip", what = "gems", price = 0 })
check("a screen can't name its own price", r.ok == false)
-- A skip that arrives by receipt while in the Basement is used at once.
advance(3)
askAs(ada, { op = "home" })
advance(3)
askAs(ada, { op = "go", id = "basement" })
held[ada] = 1
local used = Game.useHeldSkip(Attractions.ctx, ada)
check("a skip bought in the Basement is used at once", used == true and Game.runs[ada].checkpoint == 1 and held[ada] == 0)

---------------------------------------------------------------------------------------------------
-- 6. The lifts, and leaving early
---------------------------------------------------------------------------------------------------
for n = 2, 4 do
	onCheckpoint(ada, n)
end
local estateBefore = Fortune.page(data(ada)).estate
local lift = Game.built().lifts[4]
advance(3)
lift.Triggered:Fire(ada)
check("the lift up takes them home", Attractions.inside(ada) == nil and Layout.zoneAt(ada.root.CFrame.Position) == "obsidian")
check("...with everything already paid kept", Fortune.page(data(ada)).estate == estateBefore and Game.runs[ada] == nil)

---------------------------------------------------------------------------------------------------
-- 7. The boards
---------------------------------------------------------------------------------------------------
H.orderedStores[C.store] = H.orderedStores[C.store] or {}
H.orderedStores[C.store]["777"] = 19000
H.orderedStores[C.store]["888"] = 15000
H.orderedStores[C.store]["999"] = 40000
run(function()
	Game.refreshBoards(Attractions.ctx)
end)
local bd = askAs(ada, { op = "act", id = "basement", act = "boards", what = "all" })
check("all time: the fastest first", bd.ok == true and bd.entries[1].userId == 888 and bd.entries[2].userId == 777 and bd.entries[3].userId == 601 and bd.entries[4].userId == 999, bd.entries[1] and bd.entries[1].userId)
check("...in seconds", math.abs(bd.entries[1].score - 150) < 1e-6)
bd = askAs(ada, { op = "act", id = "basement", act = "boards", what = "friends" })
check("friends: only their friends, and themselves", #bd.entries == 2 and bd.entries[1].userId == 777 and bd.entries[2].userId == 601)
bd = askAs(ada, { op = "act", id = "basement", act = "boards", what = "week" })
check("this week: their week's best", bd.ok == true and bd.weekBest == 205.5)
local st = askAs(ada, { op = "state", id = "basement" })
check("the board is told their best, clears and deepest", st.ok == true and st.best == 205.5 and st.clears == 3 and st.deepest == Plan.STAGES)

---------------------------------------------------------------------------------------------------
-- 8. Build 78: the course turns over every five minutes; a run keeps its own course
---------------------------------------------------------------------------------------------------
Game.variantNow = function(t)
	return Plan.variantAt(t)
end
check("four courses, each up for five minutes in turn by the server's clock", #Plan.Variants == 4 and Plan.variantAt(0) == 1 and Plan.variantAt(299) == 1 and Plan.variantAt(300) == 2 and Plan.variantAt(600) == 3 and Plan.variantAt(900) == 4 and Plan.variantAt(1200) == 1 and Plan.variantEnds(10) == 300)
check("each course's machinery runs at its own pace", Plan.paced(1, 100) == 100 and math.abs(Plan.paced(2, 100) - 140) < 1e-9 and Plan.paced(3, 100) < 100)
local perCourse = true
for n = 1, #Plan.Variants do
	if Plan.secretsIn(n) ~= 2 then
		perCourse = false
	end
end
check("two secrets on each course, eight in all", #Plan.Secrets == 8 and perCourse)
local guestsDown = {}
-- A run on Double Time (up at 9000 + 300 * k: 9300 is period 31, the 4th course... found here).
local function periodOf(n)
	local p = 40
	while Plan.variantAt(p * Plan.VARIANT_SECONDS) ~= n do
		p += 1
	end
	return p * Plan.VARIANT_SECONDS
end
local dt0 = periodOf(2)
T = dt0 + 10
data(bo).gilt = 0
advance(3)
stand(bo, Layout.Obsidian.arrival)
r = askAs(bo, { op = "go", id = "basement" })
check("(Bo goes down)", r.ok == true, r.why)
steps(2)
check("a run takes the course that's up: told to the screen, in the guest's own attribute", Game.runs[bo].variant == 2 and bo:GetAttribute("BasementVariant") == 2 and last(bo, "basement").course == "Double Time")
-- Not yet begun: the course turns, and the run takes the new one.
T = dt0 + Plan.VARIANT_SECONDS + 1
steps(1)
check("a run not yet begun takes the next course when it turns", Game.runs[bo].variant == 3 and bo:GetAttribute("BasementVariant") == 3)
-- Begun: the run keeps its course.
standIn(bo, Vector3.new(0, -1, 10.5))
steps(1)
check("(off the start: the clock runs)", Game.runs[bo].started ~= nil)
T = dt0 + 2 * Plan.VARIANT_SECONDS - 25
steps(1)
local soon = last(bo, "course")
check("thirty seconds before a turn, everyone down here is told what's next", soon ~= nil and soon.soon == Plan.Variants[4].name and soon.seconds == 25)
T = dt0 + 2 * Plan.VARIANT_SECONDS + 1
steps(1)
local turned = last(bo, "course")
check("when it turns, they're told, and a run under way keeps its own course to the Treasury", turned ~= nil and turned.now == Plan.Variants[4].name and turned.keeps == Plan.Variants[3].name and Game.runs[bo].variant == 3)
check("its screen says which course the run is on and which is up", last(bo, "basement").course == "Blackout" and last(bo, "basement").upNow == "The Gauntlet")
-- A crusher: of the Gauntlet only.
local crush
for _, e in Plan.Elements do
	if e.kind == "crusher" and e.stage == 2 then
		crush = e
	end
end
local function downAt(e, n, from)
	local t = from
	while not (Plan.burning(e, Plan.paced(n, t)) and Plan.burning(e, Plan.paced(n, t - 0.15))) do
		t += 0.05
	end
	return t
end
Game.runs[bo].checkpoint = 1
Game.runs[bo].grace = 0
local fallsWas = Game.runs[bo].falls
T = downAt(crush, 3, T)
standIn(bo, crush.at - Vector3.new(0, crush.size.Y / 2 - 0.5, 0))
steps(3)
check("on another course, the Gauntlet's crusher isn't there: nothing", Game.runs[bo].falls == fallsWas)
Game.runs[bo].variant = 4
Game.runs[bo].grace = 0
T = downAt(crush, 4, T + 0.5)
standIn(bo, crush.at - Vector3.new(0, crush.size.Y / 2 - 0.5, 0))
steps(1)
T += 0.1
steps(1)
check("on the Gauntlet, caught under a crusher as it comes down: back to the checkpoint", Game.runs[bo].falls == fallsWas + 1 and last(bo, "fell").why == "crusher", last(bo, "fell") and last(bo, "fell").why)
local up = T
while Plan.burning(crush, Plan.paced(4, up)) or Plan.burning(crush, Plan.paced(4, up - 0.15)) or Plan.crusherLift(crush, Plan.paced(4, up)) < 6.5 do
	up += 0.05
end
check("its warning comes before it drops", (function()
	local t = up
	while not Plan.crusherWarns(crush, Plan.paced(4, t)) do
		t += 0.05
	end
	return not Plan.burning(crush, Plan.paced(4, t))
end)())
-- The launch pad tells the movement watch it's the house throwing them up.
local moves = 0
local movedWas = Attractions.ctx.moved
Attractions.ctx.moved = function(p)
	moves += 1
	return movedWas(p)
end
local pad
for _, e in Plan.Elements do
	if e.kind == "bouncer" then
		pad = e
	end
end
Game.runs[bo].checkpoint = 9
Game.runs[bo].grace = 0
standIn(bo, pad.at + Vector3.new(0, pad.size.Y / 2, 0))
steps(2)
check("standing on the Gauntlet's launch pad, the movement watch is told the house is throwing them up", moves >= 1)
Attractions.ctx.moved = movedWas
-- Secrets: each paid once, for good; another course's isn't there.
local key, other
for _, e in Plan.Secrets do
	if e.variant == 4 and e.stage == 10 then
		key = e
	elseif e.variant == 1 and not other then
		other = e
	end
end
local giltWas = data(bo).gilt
standIn(bo, key.at - Vector3.new(0, 3, 0))
steps(2)
local found = last(bo, "secret")
check("a secret of this run's course, touched: found, and its Gilt paid", found ~= nil and found.id == "trussKey" and found.found == 1 and found.of == 8 and data(bo).gilt - giltWas == found.gilt and found.gilt > 0)
check("...kept with their ledger, for good", Game.page(Attractions.ctx, data(bo)).secrets.trussKey == true)
steps(5)
check("...and paid only once", count(bo, "secret") == 1)
Game.runs[bo].checkpoint = other.stage - 1
standIn(bo, other.at - Vector3.new(0, 3, 0))
steps(2)
check("another course's secret isn't there to find", count(bo, "secret") == 1)
-- Each course keeps its own best.
Game.runs[bo].checkpoint = Plan.STAGES - 1
Game.runs[bo].started = T - 222.5
onCheckpoint(bo, Plan.STAGES)
local tr = last(bo, "treasury")
check("at the Treasury: the course it was run on, and that course's own best", tr ~= nil and tr.course == "The Gauntlet" and math.abs(tr.coursePb - 222.5) < 1e-6 and Game.page(Attractions.ctx, data(bo)).bests.gauntlet ~= nil and tr.secretsOf == 8)
local dir = Game.directory(Attractions.ctx, bo)
check("the Directory's card says which course is up, and the secrets found", dir.course == Plan.Variants[Plan.variantAt(T)].name and dir.secrets == 1 and dir.secretsOf == 8)

---------------------------------------------------------------------------------------------------
-- Build 82: a hall half as wide again and nearly twice as tall, run-ups that grow with each stage,
-- and no skipping a stage by dropping onto the platforms ahead
---------------------------------------------------------------------------------------------------
do
	-- Every hop of every run-up: from the checkpoint, platform to platform, to the landing.
	local hopsOk, grows, longest = true, true, 0
	local prev = 0
	for n = 1, Plan.STAGES do
		local hops = {}
		for _, e in Plan.Elements do
			if e.stage == n and e.runUp then
				hops[e.runUp] = e
			end
		end
		local count = Plan.runUpOf(n)
		grows = grows and #hops == count + 1 and count >= prev
		prev = count
		local from = Plan.Checkpoints[n - 1]
		local lastTop, lastFar, lastHalfX, lastX = from.at.Y, from.at.Z + from.size.Z / 2, from.size.X / 2, from.at.X
		for i = 1, #hops do
			local e = hops[i]
			local top = e.at.Y + e.size.Y / 2
			local gapZ = (e.at.Z - e.size.Z / 2) - lastFar
			local gapX = math.max(0, math.abs(e.at.X - lastX) - (e.size.X / 2 + lastHalfX))
			local reach = math.sqrt(gapZ * gapZ + gapX * gapX)
			longest = math.max(longest, reach)
			if reach > 5 + 1e-6 or top - lastTop > 1 + 1e-6 or gapZ < 1 then
				hopsOk = false
			end
			lastTop, lastFar, lastHalfX, lastX = top, e.at.Z + e.size.Z / 2, e.size.X / 2, e.at.X
		end
	end
	check("every stage opens with a run-up, longer the deeper the stage", grows and Plan.runUpOf(1) == 1 and Plan.runUpOf(16) >= 8)
	check("...every hop of it makeable: no gap wider than 5 studs, no step up higher than 1", hopsOk, longest)
	check("the course is over twice as long as it was (757 studs)", Plan.LENGTH > 757 * 2, Plan.LENGTH)
	local wide = true
	for _, e in Plan.Elements do
		if e.kind ~= "pit" and math.abs(e.at.X) + e.size.X / 2 > Plan.HALF_WIDTH - 1 then
			wide = false
		end
	end
	check("the hall is half as wide again (and everything stands inside its walls)", Plan.HALF_WIDTH >= 27 and wide and Plan.HEADROOM >= 30)
	local walls = 0
	for _, d in workspace.Attractions:GetDescendants() do
		if d.Name == "Wall" and d:IsA("BasePart") and math.abs(math.abs(d.CFrame.Position.X - O.X) - Plan.HALF_WIDTH) < 0.01 then
			walls += 1
		end
	end
	check("...its walls built where the plan says, either side of every stage", walls == Plan.STAGES * 2, walls)
	-- Dropping ahead: on stage 3's way (checkpoint 2), standing on a stage 5 platform far below.
	local run = Game.runs[bo]
	run.done = false
	run.checkpoint = 2
	run.grace = 0
	local ahead = nil
	for _, e in Plan.Elements do
		if e.stage > 3 and e.kind == "pad" and not e.variant and not ahead and e.at.Y + e.size.Y / 2 + 3 < Plan.Floors[3] - Plan.FALL_BELOW then
			ahead = e
		end
	end
	local fallsWas2 = run.falls
	standIn(bo, ahead.at + Vector3.new(0, ahead.size.Y / 2, 0))
	steps(2)
	check("dropping onto a later stage's platforms well below: a fall, back to the checkpoint", ahead ~= nil and run.falls == fallsWas2 + 1 and last(bo, "fell").checkpoint == 2 and run.checkpoint == 2)
	-- A later stage's pit (the old way through the floor): a fall too.
	run.grace = 0
	steps(20)
	local fallsWas3 = run.falls
	local pit9 = Plan.Pits[9]
	standIn(bo, pit9.at + Vector3.new(0, pit9.size.Y / 2, 0))
	steps(2)
	check("...and so is any pit, whichever stage's", run.falls == fallsWas3 + 1)
	-- On their own stage, at its lowest, nothing happens.
	steps(20)
	local fallsWas4 = run.falls
	local low = nil
	for _, e in Plan.Elements do
		if e.stage == 3 and e.kind == "pad" and not e.variant and (not low or e.at.Y < low.at.Y) then
			low = e
		end
	end
	standIn(bo, low.at + Vector3.new(0, low.size.Y / 2, 0))
	steps(4)
	check("...but their own stage's lowest platform is no fall", run.falls == fallsWas4)
	-- Times on the old, shorter course: kept under their own names; the new course starts afresh.
	local pg = Game.page(Attractions.ctx, data(bo))
	pg.course = nil
	pg.best = 300
	pg.bests = { house = 300 }
	pg = Game.page(Attractions.ctx, data(bo))
	check("the old course's times are kept as they were (bestV1), and the new course's bests start afresh", pg.bestV1 == 300 and pg.bestsV1.house == 300 and pg.best == nil and next(pg.bests) == nil and pg.course == 3)
	pg.best = 400
	pg = Game.page(Attractions.ctx, data(bo))
	check("...once: a best on the new course stays", pg.best == 400 and pg.bestV1 == 300)
	-- (Build 89) Times on the sixteen-stage course: kept as bestV2; the thirty-two's start afresh.
	pg.course = 2
	pg.best = 350
	pg.bests = { gauntlet = 350 }
	pg = Game.page(Attractions.ctx, data(bo))
	check("the sixteen-stage course's times are kept too (bestV2), the thirty-two's start afresh", pg.bestV2 == 350 and pg.bestsV2.gauntlet == 350 and pg.bestV1 == 300 and pg.best == nil and next(pg.bests) == nil and pg.course == 3)
	pg.best = 900
	pg = Game.page(Attractions.ctx, data(bo))
	check("...once", pg.best == 900 and pg.bestV2 == 350)
	check("the boards are the new course's own", C.store == "Basement_v3")
end

-- (Build 95) The words count the course as it is: eight chambers (Plan.Zones), thirty-two stages.
do
	local Directory = module("ReplicatedStorage", "Shared", "Directory")
	local words = { [4] = "four", [8] = "eight" }
	local n = words[#Plan.Zones]
	local entry
	for _, e in Directory.List do
		if e.id == "basement" then
			entry = e
		end
	end
	local all = AttractionList.byId.basement.line .. " " .. table.concat(entry and entry.steps or {}, " ") .. " " .. table.concat(entry and entry.intro or {}, " ")
	check("Build 95: the Basement's card and sign say " .. tostring(n) .. " chambers, as the course has", n ~= nil and string.find(all, n .. " chambers", 1, true) ~= nil and string.find(all, "four chambers", 1, true) == nil, all)
end

-- (Build 96) Every number the house says about the Basement is the course's own: its stages
-- (Plan.STAGES) in every word a guest reads, and on the game's page (LAUNCH.md), the trends doc
-- and the README's current section; never the old sixteen.
do
	local fs = require("@lune/fs")
	local words = { [16] = "sixteen", [24] = "twenty-four", [32] = "thirty-two", [40] = "forty" }
	local stages = words[Plan.STAGES]
	local found, stale = {}, {}
	local function scan(path)
		for _, name in fs.readDir(path) do
			local full = path .. "/" .. name
			if fs.isDir(full) then
				scan(full)
			elseif string.sub(name, -5) == ".luau" then
				local text = string.lower(fs.readFile(full))
				for line in string.gmatch(text, "[^\n]+") do
					-- (Player-facing words only: what's in quotes, not the code's own comments.)
					local said = string.match(line, "\"([^\"]*stages[^\"]*)\"")
					if said and string.find(said, "%a+ stages") then
						local count = string.match(said, "([%a%-]+) stages")
						if count == stages then
							table.insert(found, full)
						elseif count == "sixteen" or count == "twelve" or count == "twenty-four" then
							table.insert(stale, full .. ": " .. said)
						end
					end
				end
			end
		end
	end
	scan("src")
	check("Build 96: the Basement's stages are said as " .. tostring(stages) .. " wherever a guest reads them", stages ~= nil and #found >= 6 and #stale == 0, table.concat(stale, " | "))
	local launch = string.lower(fs.readFile("LAUNCH.md"))
	local trends = string.lower(fs.readFile("TRENDS.md"))
	check("...and on the game's page and in the trends doc", string.find(launch, stages .. " stages", 1, true) ~= nil and string.find(launch, "sixteen stages", 1, true) == nil and string.find(trends, "sixteen stages", 1, true) == nil)
end

-- (Build 105) Basement Push: a shove at a guest in reach, paid for only when it lands.
do
	local function into(g)
		if Attractions.inside(g) ~= "basement" then
			if Attractions.inside(g) then
				askAs(g, { op = "home" })
			end
			advance(3)
			stand(g, Layout.Obsidian.arrival)
			local rr = askAs(g, { op = "go", id = "basement" })
			check("(" .. g.Name .. " down for the Push)", rr.ok == true, rr.why)
			askAs(g, { op = "ready", id = "basement" })
			steps(math.ceil(Config.data.Attractions.loadInMost * 10) + 2)
		end
	end
	into(ada)
	into(bo)
	local held, spent, offered = 0, 0, 0
	local kept = table.clone(Game.mischief)
	Game.mischief.held = function()
		return held
	end
	Game.mischief.spend = function()
		if held > 0 then
			held -= 1
			spent += 1
			return true
		end
		return false
	end
	Game.mischief.onSale = function()
		return true
	end
	Game.mischief.offer = function()
		offered += 1
		return true, nil
	end
	local start = ada.root.CFrame.Position - Vector3.new(0, 3, 0)
	stand(ada, start)
	stand(bo, start + Vector3.new(Game.PUSH.reach + 8, 0, 0))
	local r = askAs(ada, { op = "act", id = "basement", act = "push", n = bo.UserId })
	check("Push: out of reach is refused, and nothing is offered or spent", r.ok == false and offered == 0 and spent == 0, r.why)
	stand(bo, start + Vector3.new(5, 0, 0))
	r = askAs(ada, { op = "act", id = "basement", act = "push", n = bo.UserId })
	check("...in reach with none held: Roblox's purchase window opens, and nobody is shoved", r.ok == false and r.prompted == true and offered == 1 and last(bo, "pushed") == nil)
	r = askAs(ada, { op = "act", id = "basement", act = "push", n = ada.UserId })
	check("...nobody pushes themselves", r.ok == false)
	held = 2
	r = askAs(ada, { op = "act", id = "basement", act = "push", n = bo.UserId })
	local shove = last(bo, "pushed")
	check("with one held: the shove lands on them, away from the pusher, and one play is spent", r.ok == true and spent == 1 and held == 1 and shove ~= nil and shove.x > 0 and shove.y == Game.PUSH.lift and shove.by == ada.DisplayName, r.why)
	r = askAs(ada, { op = "act", id = "basement", act = "push", n = bo.UserId })
	check("a guest just pushed is safe for a while: refused, nothing spent", r.ok == false and spent == 1 and string.find(r.why, "safe") ~= nil, r.why)
	r = askAs(bo, { op = "act", id = "basement", act = "push", n = ada.UserId })
	check("...but may push back (with a play of their own)", r.ok == true and spent == 2 and last(ada, "pushed") ~= nil, r.why)
	advance(Game.PUSH.safe + 1)
	r = askAs(ada, { op = "act", id = "basement", act = "push", n = bo.UserId })
	check("once the safe window is over, they can be pushed again", r.ok == false and r.prompted == true, r.why)
	r = askAs(ada, { op = "act", id = "basement", act = "push", n = "everyone" })
	check("a request that names nobody is refused", r.ok == false)
	for k, v in kept do
		Game.mischief[k] = v
	end
end

-- (Build 109) The holograms at the Basement Stair: the Best Times and the Skip a Stage store.
do
	local Holograms = module("ServerScriptService", "Server", "World", "Holograms")
	local function find(name)
		for _, d in workspace:GetDescendants() do
			if d.Name == name then
				return d
			end
		end
		return nil
	end
	local function texts(root)
		local out = {}
		for _, d in root:GetDescendants() do
			if d:IsA("TextLabel") then
				table.insert(out, d.Text)
			end
		end
		return table.concat(out, "\n")
	end
	local board, store = find("BestTimesHologram"), find("SkipStoreHologram")
	check("Build 109: the Best Times and the Skip a Stage store stand at the Basement Stair as holograms", board ~= nil and store ~= nil and board:FindFirstChild("Display", true) ~= nil and store:FindFirstChild("Display", true) ~= nil)
	Holograms.leaders = function()
		return { { name = "Ada", score = 95.5 }, { name = "Bo", score = 101.25 } }
	end
	Holograms.skipPrice = function()
		return 19
	end
	Holograms.refresh()
	local boardWords, storeWords = texts(board), texts(store)
	check("...the board shows the fastest, first to last, with their times", string.find(boardWords, "I   Ada", 1, true) ~= nil and string.find(boardWords, "1:35.50", 1, true) ~= nil and string.find(boardWords, "II   Bo", 1, true) ~= nil, boardWords)
	check("...the store shows Roblox's own price for a skip (never one of its own)", string.find(storeWords, "19", 1, true) ~= nil and string.find(storeWords, "Skip a Stage", 1, true) ~= nil, storeWords)
	Holograms.skipPrice = function()
		return nil
	end
	Holograms.refresh()
	check("...and no price at all while it isn't on sale", string.find(texts(store), "Soon", 1, true) ~= nil)
	local offered, told = 0, nil
	Holograms.offerSkip = function(_p)
		offered += 1
		return false, "That isn't on sale yet."
	end
	Holograms.tell = function(_p, _title, line)
		told = line
	end
	local prompt = store:FindFirstChild("SkipStorePrompt", true)
	if prompt then
		prompt.Triggered:Fire(ada)
	end
	check("...its prompt asks the house's purchase window (and says why when it can't), granting nothing itself", prompt ~= nil and offered == 1 and told == "That isn't on sale yet.")
end

H.finish()
