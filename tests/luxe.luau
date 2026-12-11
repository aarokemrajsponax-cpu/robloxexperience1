--!nocheck
-- Steal a Luxe on the server (server/Attractions, Attractions/Luxe, World/Lobbies), under Lune on a
-- fake clock, in the house's test harness: the Luxe Lounge in the Velvet Room (its entrance, its
-- treadmills, its board), going in only from there, a way through the residence that can be walked,
-- taking a piece (only within reach, only with room in the bag), the weight of the bag, the guards
-- (seeing, chasing, giving up, catching: the bag lost), banking at the car (the Estate, the cash
-- share, the brainrots, never a Gem), the upgrades (their real prices, never the screen's),
-- Stride from the treadmills, and every way out letting go of the guest. Build 78: six wings (the
-- Drop Room with its loft and roof, the Garage, the Secret Stash), lifts that take their hold, the
-- van and the helicopter, the cameras, the alarm and its lockdown, the laser grid, the side jobs,
-- the Limited pieces, and each plinth's own five minutes (kept with the guest's ledger).
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/luxe.luau

local H = require("./harness")
local check, run, advance = H.check, H.run, H.advance
local Vector3, CFrame = H.Vector3, H.CFrame
local module, profiles, broadcasts = H.module, H.profiles, H.broadcasts
local Remotes, Config = H.Remotes, H.Config

-- (No dressed rigs under Lune: the guards are plain figures, as they would be if Roblox couldn't
-- build one.)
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
local Plan = module("ReplicatedStorage", "Shared", "Luxe")
local Speed = module("ReplicatedStorage", "Shared", "Speed")
local CurioList = module("ReplicatedStorage", "Shared", "Curios")
local Attractions = module("ServerScriptService", "Server", "Attractions")
local Luxe = module("ServerScriptService", "Server", "Attractions", "Luxe")
local Lobbies = module("ServerScriptService", "Server", "World", "Lobbies")
-- (The house's calendar, as the tests say: no holiday open unless a test opens one.)
local HolidayGames = module("ReplicatedStorage", "Shared", "HolidayGames")
local holidayOpen = nil
HolidayGames.byCalendar = function()
	return holidayOpen
end
local Fortune = module("ServerScriptService", "Server", "Fortune")
local Herald = module("ServerScriptService", "Server", "Herald")
local C = Config.data.Attractions.luxe

-- The guards: they stand still unless a test lets them walk; nothing stands between them and a
-- guest unless a test puts a wall there.
local walking = false
local walled = false
Luxe.walk = function(g, target, speed)
	if not walking then
		return
	end
	local at = g.root.CFrame.Position
	local d = Vector3.new(target.X - at.X, 0, target.Z - at.Z)
	if d.Magnitude < 1e-3 then
		return
	end
	local stepBy = math.min(d.Magnitude, speed * 0.1)
	local to = at + d.Unit * stepBy
	g.root.CFrame = CFrame.lookAt(to, to + d.Unit)
end
Luxe.clear = function()
	return not walled
end

local tallies, awards = {}, {}
Attractions.tally = function(p, stat, n)
	tallies[p.UserId .. ":" .. stat] = (tallies[p.UserId .. ":" .. stat] or 0) + n
end
Attractions.award = function(p, key)
	table.insert(awards, { p = p, key = key })
end
local seated = {}
Attractions.isSeated = function(p)
	return seated[p] == true
end

local workspace = H.game:GetService("Workspace")
Lobbies.build(workspace)
-- (Guests in the house when it opens: the attractions watch their respawns.)
local ava = H.guest("Ava", 501)
local ben = H.guest("Ben", 502)
run(Herald.start)
run(Attractions.start)

local O = Luxe.origin()
-- (The cameras look away until their own tests: a guest stood still for a test isn't seen by one.)
local camsKept = table.clone(Luxe.cams)
table.clear(Luxe.cams)
local function calm()
	for _, a in Luxe.alarms do
		a.level, a.untilAt = 0, 0
	end
end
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
local function page(g)
	return Luxe.page(Attractions.ctx, data(g))
end
-- Stands a guest at a point in the world (on their feet: the root three studs up).
local function stand(g, at, toward)
	g.Character = g.body
	local p = at + Vector3.new(0, 3, 0)
	g.root.CFrame = if toward then CFrame.lookAt(p, toward + Vector3.new(0, 3, 0)) else CFrame.new(p)
end
-- In the residence (from its origin).
local function standIn(g, v, toward)
	stand(g, O + v, if toward then O + toward else nil)
end
local function steps(n)
	for _ = 1, n do
		advance(0.1)
	end
end
local lobby = Layout.Velvet.arrival
local function inLounge(g)
	stand(g, lobby)
end
-- Every guard out of the way (far off, facing away), but `except`.
local function parkGuards(except)
	for _, g in Luxe.guards do
		if g ~= except then
			g.root.CFrame = CFrame.lookAt(O + Vector3.new(900, 3, 900), O + Vector3.new(1000, 3, 1000))
			g.state, g.target = "patrol", nil
			g.suspicion = {}
		end
	end
end
local function giltOf(g)
	return data(g).gilt
end
-- Stood within reach long enough to lift what's on plinth `s`: its hold, as every screen works it out.
local function holdOn(g, s)
	if s.piece then
		local d = (g.root.CFrame.Position - s.top.CFrame.Position).Magnitude
		local need = Plan.holdFor(s.piece, d, C.hands[page(g).hands] or 1, C.hold)
		steps(math.ceil(need * 10) + 1)
	end
end

---------------------------------------------------------------------------------------------------
-- 1. The plan
---------------------------------------------------------------------------------------------------
check("eight wings: the house's three each sharper than the last, and the three beyond them too", #Plan.Wings == 8 and Plan.Wings[1].sharp < Plan.Wings[2].sharp and Plan.Wings[2].sharp < Plan.Wings[3].sharp and Plan.Wings[4].sharp < Plan.Wings[5].sharp and Plan.Wings[5].sharp < Plan.Wings[6].sharp)
check("(Build 89) the Library and the Master Bedroom, off the Long Gallery, sharper than it", Plan.Wings[7].name == "The Library" and Plan.Wings[8].name == "The Master Bedroom" and Plan.Wings[7].sharp > Plan.Wings[2].sharp and Plan.Wings[8].sharp > Plan.Wings[7].sharp)
do
	local ok = true
	for _, s in Plan.Spots do
		if Plan.wingAt(s.at) ~= s.wing then
			ok = false
		end
	end
	check("every plinth stands in its own wing", ok)
	local crowns = 0
	for _, s in Plan.Spots do
		if s.fixed == "crownJewel" then
			crowns += 1
		end
	end
	check("the Crown Jewel has one plinth of its own, in the Strongroom", crowns == 1 and Plan.Spots[21].fixed == "crownJewel" and Plan.Spots[21].wing == 3)
	local never = true
	for i = 0, 999 do
		local p = Plan.pick(3, i / 1000)
		if p.id == "crownJewel" or p.wing ~= 3 then
			never = false
		end
	end
	check("a plinth in the Strongroom is never given the Crown Jewel by chance", never)
	local worth = { 0, 0, 0, 0, 0, 0, 0, 0 }
	local n = { 0, 0, 0, 0, 0, 0, 0, 0 }
	for _, p in Plan.Pieces do
		if p.weight > 0 then
			worth[p.wing] += p.worth
			n[p.wing] += 1
		end
	end
	check("the deeper the wing, the more its pieces are worth (and the Secret Stash's the most)", worth[1] / n[1] < worth[2] / n[2] and worth[2] / n[2] < worth[3] / n[3] and worth[4] / n[4] < worth[5] / n[5] and worth[5] / n[5] < worth[6] / n[6] and worth[6] / n[6] > worth[3] / n[3])
	check("...the Library's above the Long Gallery's, the Master Bedroom's above the Library's", worth[7] / n[7] > worth[2] / n[2] and worth[8] / n[8] > worth[7] / n[7])
	local labels = true
	for _, r in Plan.Rarities do
		if r.label ~= (r.order >= 3) then
			labels = false
		end
	end
	check("seven grades, Common to Limited: Rare and up wear a label", #Plan.Rarities == 7 and Plan.Rarities[7].id == "Limited" and labels)
	local limitedOk, limitedCount = true, 0
	for _, p in Plan.Pieces do
		if p.rarity == "Limited" then
			limitedCount += 1
			if p.weight ~= 0 or p.limited == nil or HolidayGames.byId[p.limited] == nil then
				limitedOk = false
			end
		elseif p.limited ~= nil then
			limitedOk = false
		end
	end
	check("every Limited piece belongs to a real holiday, and is never set out by chance", limitedOk and limitedCount == 5, limitedCount)
	local sized = true
	for _, p in Plan.Pieces do
		if C.hold.size[p.size or ""] == nil or type(p.mass) ~= "number" then
			sized = false
		end
	end
	check("every piece has a size (how long it takes to lift) and a weight", sized)
	local tiny = Plan.holdFor(Plan.byId.shades, 0, 1, C.hold)
	local huge = Plan.holdFor(Plan.byId.bullion, 0, 1, C.hold)
	local far = Plan.holdFor(Plan.byId.shades, C.reach, 1, C.hold)
	local quick = Plan.holdFor(Plan.byId.bullion, 0, C.hands[#C.hands], C.hold)
	check("a lift takes longer the bigger, rarer and dearer the piece, and the further the reach", tiny < huge and far > tiny and tiny >= C.hold.least and huge <= C.hold.most, tiny, huge, far)
	check("Quick Hands shortens it", quick < huge)
	for _, p in Plan.Pieces do
		if p.curio then
			check("the brainrot " .. p.name .. " is a real collectible", CurioList.byId[p.curio] ~= nil, p.curio)
		end
	end
	for _, w in Plan.Patrols do
		local inside = true
		for _, pt in w.points do
			if Plan.wingAt(pt) ~= w.wing then
				inside = false
			end
		end
		check("a guard's round stays in his wing (wing " .. w.wing .. ")", inside)
	end
	check("the bank is in the courtyard, out of every wing", Plan.wingAt(Vector3.new(0, 0, -108)) == nil and Plan.inBank(Vector3.new(0, 0, -108)))
	check("the garage van is a way out, in the Garage", Plan.bankAt(Vector3.new(110, 3, -50)).id == "van" and Plan.wingAt(Vector3.new(110, 3, -50)) == 5)
	check("the helicopter is a way out, up on the Drop Room's roof (not the floor below it)", Plan.bankAt(Vector3.new(-98, Plan.ROOF + 3, -26)).id == "heli" and Plan.bankAt(Vector3.new(-98, 3, -26)) == nil and Plan.bankAt(Vector3.new(-98, Plan.LOFT + 3, -26)) == nil)
	local camsIn = true
	for _, cam in Plan.Cameras do
		if Plan.wingAt(cam.at) ~= cam.wing then
			camsIn = false
		end
	end
	check("every wing has a camera, each hung in its own wing", camsIn and #Plan.Cameras >= #Plan.Wings)
	local goalsOk = true
	for _, o in Plan.Objectives do
		if Plan.objectiveOf[o.id] ~= o or o.gilt <= 0 then
			goalsOk = false
		end
	end
	check("thirteen side jobs, each paying its Gilt", #Plan.Objectives == 13 and goalsOk)
	check("Stride: no points is level 1; the last step is the top", Plan.strideLevel(0, C.stride) == 1 and Plan.strideLevel(C.stride[#C.stride], C.stride) == #C.stride and select(2, Plan.strideLevel(C.stride[#C.stride], C.stride)) == nil)
end

---------------------------------------------------------------------------------------------------
-- 2. What's built: the residence, far from the house, and the Luxe Lounge in the Velvet Room
---------------------------------------------------------------------------------------------------
check("the residence is built at its own origin, far from the Maison", (O - Vector3.new(-3000, 0, -3000)).Magnitude < 1e-3 and AttractionList.areaAt(O + Vector3.new(0, 3, 0)) == "luxe" and AttractionList.areaAt(Layout.Foyer.spawn.Position) == nil)
do
	local full = 0
	for _, s in Luxe.spots do
		if s.piece and s.model and s.model.Parent then
			full += 1
		end
	end
	check("every plinth has a piece on it when the house opens (" .. #Plan.Spots .. ")", full == #Plan.Spots, full)
	check("the Crown Jewel is on its plinth", Luxe.spots[21].piece and Luxe.spots[21].piece.id == "crownJewel")
	check("a guard for every round walks the residence", #Luxe.guards == #Plan.Patrols and #Plan.Patrols == 14, #Luxe.guards)
	local torches = 0
	for _, g in Luxe.guards do
		if g.model:FindFirstChild("Torch", true) then
			torches += 1
		end
	end
	check("every guard carries a torch (where he looks, everyone can see)", torches == #Plan.Patrols, torches)
	local take = Luxe.spots[1].model:FindFirstChild("Take", true)
	check("a piece can be taken with a prompt", take ~= nil and take:IsA("ProximityPrompt"))
	local holds, labelsOk = true, true
	for _, sp in Luxe.spots do
		local pr = sp.model and sp.model:FindFirstChild("Take", true)
		if not pr or math.abs(pr.HoldDuration - Plan.holdFor(sp.piece, 0, 1, C.hold)) > 1e-3 or pr:GetAttribute("Piece") ~= sp.piece.id then
			holds = false
		end
		local grade = sp.model and sp.model:FindFirstChild("Grade", true)
		local wants = Plan.rarityOf[sp.piece.rarity].label
		if wants ~= (grade ~= nil) or (grade and grade.Chip.Text ~= "<" .. string.upper(sp.piece.rarity) .. ">") then
			labelsOk = false
		end
	end
	check("each piece's prompt holds for its own lift (up close: the screen adds the reach)", holds)
	check("Rare and up wear their grade over them, <RARE> to <EXCLUSIVE>; the rest don't", labelsOk and Luxe.spots[21].model:FindFirstChild("Grade", true).Chip.Text == "<EXCLUSIVE>")
	local res = workspace.Attractions.StealALuxe
	local heads = 0
	for _, cam in camsKept do
		if cam.head and cam.head:FindFirstChild("View") then
			heads += 1
		end
	end
	check("a camera for every camera in the plan, each with a head that turns and a light where it looks", #camsKept == #Plan.Cameras and heads == #Plan.Cameras, heads)
	local beams = 0
	for _, d in res:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Laser" then
			beams += 1
			if d.CanCollide or d.CanQuery then
				beams = -99
			end
		end
	end
	check("the Strongroom's laser grid is built (light only: nothing to bump into or hide behind)", beams == #Plan.Lasers, beams)
	local door = res:FindFirstChild("StashDoor", true)
	local lever = res:FindFirstChild("PullBar", true)
	check("the Secret Stash's panel is shut, and a loose gold bar waits on the last stack on the right", door ~= nil and door.CanCollide and lever ~= nil and lever:IsA("ProximityPrompt"))
	local van = res:FindFirstChild("GarageVan", true)
	local heli = res:FindFirstChild("Helicopter", true)
	check("the van waits in the Garage, the helicopter on the roof", van ~= nil and heli ~= nil and heli:FindFirstChild("Cabin").CFrame.Position.Y > O.Y + Plan.ROOF)
	local stairs, top = 0, 0
	for _, d in res.Architecture.DropRoom:GetChildren() do
		if d.Name == "Stair" then
			stairs += 1
			top = math.max(top, d.CFrame.Position.Y + d.Size.Y / 2 - O.Y)
		end
	end
	check("stairs a stud a step: up to the loft, and on up to the roof", stairs == Plan.ROOF and math.abs(top - Plan.ROOF) < 1e-3, stairs, top)
	local hatch = O + Vector3.new(-120, Plan.ROOF - 0.5, -40)
	local covered = false
	for _, d in res.Architecture.DropRoom:GetChildren() do
		if d.Name == "Roof" then
			local rel = d.CFrame:PointToObjectSpace(hatch)
			if math.abs(rel.X) < d.Size.X / 2 and math.abs(rel.Y) < d.Size.Y / 2 and math.abs(rel.Z) < d.Size.Z / 2 then
				covered = true
			end
		end
	end
	check("and a hatch in the roof over the top flight (nobody bumps their head)", not covered)
end
local R = Layout.Velvet
local belts = H.tagged.LuxeTreadmill or {}
do
	check("the Luxe Lounge has five treadmills, one of them golden", #belts == 5, #belts)
	local golden, inRoom = 0, true
	for _, b in belts do
		if b:GetAttribute("Golden") then
			golden += 1
		end
		local p = b.CFrame.Position
		if p.X - 3 < R.minX or p.X + 3 > R.maxX or p.Z - 6 < R.minZ or p.Z + 6 > R.maxZ then
			inRoom = false
		end
		if Layout.zoneAt(p + Vector3.new(0, 3, 0)) ~= "velvet" then
			inRoom = false
		end
	end
	check("one golden treadmill", golden == 1, golden)
	check("every treadmill stands wholly inside the Velvet Room", inRoom)
	local still, prompted = true, 0
	for _, b in belts do
		-- (Never set now: Roblox's default is still.)
		local ok, v = pcall(function()
			return b.AssemblyLinearVelocity
		end)
		if ok and v.Magnitude > 0.01 then
			still = false
		end
		local p = b.Parent and b.Parent:FindFirstChild("TreadmillPrompt", true)
		if p and p.ActionText == "Use treadmill" and p:GetAttribute("Use") == "treadmill" then
			prompted += 1
		end
	end
	check("Build 122: no belt pulls anyone off its end any more", still)
	check("...each treadmill has its own E prompt: Use treadmill", prompted == #belts, prompted)
	local kinds = {}
	for _, p in H.tagged.AttractionPrompt or {} do
		kinds[p:GetAttribute("Kind") .. ":" .. p:GetAttribute("Attraction")] = p
	end
	check("the Lounge has the way in to Steal a Luxe", kinds["go:luxe"] ~= nil)
	check("and its upgrades board", kinds["panel:luxe"] ~= nil)
	local veil = kinds["go:luxe"] and kinds["go:luxe"].Parent
	check("the way in stands inside the Velvet Room", veil ~= nil and Layout.zoneAt(veil.CFrame.Position) == "velvet")
end

-- A way through the residence that can be walked: from the arrival to the car, through the front
-- door, the Garden Hall, a doorway into the Long Gallery, down it and into the Strongroom, to the
-- Crown Jewel. Nothing solid stands in it (a guest is about two studs across).
do
	local solids = {}
	for _, d in workspace.Attractions:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide and not d:IsDescendantOf(workspace.Attractions.StealALuxe.Pieces) then
			table.insert(solids, d)
		end
	end
	local function blocked(p)
		for _, s in solids do
			local rel = s.CFrame:PointToObjectSpace(p)
			local half = s.Size / 2
			if math.abs(rel.X) <= half.X + 1 and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z + 1 then
				return s
			end
		end
		return nil
	end
	local function walk(points)
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local n = math.ceil((b - a).Magnitude)
			for k = 0, n do
				local p = a:Lerp(b, k / n)
				for _, y in { 1.5, 3, 4.5 } do
					local hit = blocked(O + Vector3.new(p.X, y, p.Z))
					if hit then
						return string.format("%s at (%.0f, %.0f)", hit:GetFullName(), p.X, p.Z)
					end
				end
			end
		end
		return nil
	end
	local route = {
		Plan.Arrival.Position,
		Vector3.new(-10, 0, -118),
		Vector3.new(-10, 0, -100), -- beside the car, in the bank
		Vector3.new(0, 0, -84),
		Vector3.new(0, 0, -64), -- through the front door
		Vector3.new(0, 0, -50),
		Vector3.new(-30, 0, -50), -- round the fountain
		Vector3.new(-35, 0, -20),
		Vector3.new(-35, 0, 8), -- through the west doorway
		Vector3.new(-35, 0, 66), -- down the west gallery
		Vector3.new(0, 0, 66),
		Vector3.new(0, 0, 78), -- into the Strongroom
		Vector3.new(0, 0, 112), -- before the Crown Jewel
	}
	local why = walk(route)
	check("a way from the arrival, past the car, through every wing to the Crown Jewel can be walked", why == nil, why)
	local east = walk({ Vector3.new(0, 0, -50), Vector3.new(30, 0, -50), Vector3.new(35, 0, -20), Vector3.new(35, 0, 8), Vector3.new(35, 0, 66), Vector3.new(0, 0, 66) })
	check("and the east doorway into the Long Gallery too", east == nil, east)
	local drop = walk({ Vector3.new(-40, 0, -26), Vector3.new(-92, 0, -26) })
	check("the Garden Hall's west door leads into the Drop Room", drop == nil, drop)
	local garage = walk({ Vector3.new(40, 0, -26), Vector3.new(96, 0, -26), Vector3.new(96, 0, -40), Vector3.new(105, 0, -45) })
	check("its east door into the Garage, and on to the van", garage == nil and Plan.bankAt(Vector3.new(105, 3, -45)).id == "van", garage)
	local home = walk({ Plan.Arrival.Position, Vector3.new(0, 0, -130) })
	check("the arch home is a few steps from the arrival, with nothing in the way", home == nil and (Plan.HomeArch.Position - Plan.Arrival.Position).Magnitude < 10, home)
end

---------------------------------------------------------------------------------------------------
-- 3. Going in: only from the Lounge
---------------------------------------------------------------------------------------------------
data(ava).gilt = 0
stand(ava, Layout.Foyer.spawn.Position)
local r = askAs(ava, { op = "go", id = "luxe" })
check("from the Foyer, the way in is refused: its entrance is in the Luxe Lounge", r.ok == false and r.why == "Its entrance is in The Luxe Lounge, off the Foyer.", r.why)
check("and nothing changed", ava:GetAttribute("Attraction") == nil and Attractions.inside(ava) == nil)
r = askAs(ava, { op = "go", id = "vault" })
check("a place that isn't an attraction is refused", r.ok == false and r.why == "There's no such place.")
inLounge(ava)
seated[ava] = true
r = askAs(ava, { op = "go", id = "luxe" })
check("from a table, the way in is refused", r.ok == false and r.why == "Leave your table first.", r.why)
seated[ava] = nil
r = askAs(ava, { op = "go", id = "luxe", gilt = 999 })
check("a request with anything else in it is refused", r.ok == false and Attractions.inside(ava) == nil)
r = askAs(ava, { op = "go", id = "luxe" })
check("from the Lounge, a guest goes in", r.ok == true and Attractions.inside(ava) == "luxe", r.why)
check("their screen is told (and shows the HUD only now)", ava:GetAttribute("Attraction") == "luxe" and last(ava, "entered") ~= nil and last(ava, "entered").id == "luxe")
local arrived = ava.root.CFrame.Position
check("they arrive in the courtyard, at the residence's arrival", (arrived - (O + Plan.Arrival.Position + Vector3.new(0, 3, 0))).Magnitude < 0.01, arrived)
check("with no Stride and nothing carried, they move at the house's pace", ava:GetAttribute("SpeedTrained") == nil)
steps(2)
local hud = last(ava, "luxe")
check("the HUD is told the bag, its room, the wing and the worth", hud ~= nil and #hud.bag == 0 and hud.capacity == C.bag[1] and hud.worth == 0 and hud.wing == "The courtyard")
r = askAs(ava, { op = "go", id = "luxe" })
check("once in, asking again is refused", r.ok == false and r.why == "You're already in Steal a Luxe.", r.why)
-- (Build 82) Held still on arrival while their screen makes the place ready.
do
	local LOAD = Config.data.Attractions.loadIn
	local h = Attractions.held[ava]
	check("held still on arrival (their root anchored) while their screen makes the place ready", h ~= nil and ava.root.Anchored == true and last(ava, "entered").hold == LOAD)
	r = askAs(ava, { op = "ready", id = "luxe" })
	check("their screen says it's ready: still held until the few seconds are up", r.ok == true and Attractions.held[ava] ~= nil and Attractions.held[ava].ready == true)
	steps(math.ceil(LOAD * 10))
	check("...then let go: their root free again, and their screen told", Attractions.held[ava] == nil and ava.root.Anchored == false and last(ava, "unheld") ~= nil)
	local bounds = workspace.Attractions:FindFirstChild("Bounds_luxe")
	local b = AttractionList.BOUNDS.luxe
	local wall = bounds and bounds:FindFirstChild("East")
	check("invisible walls round the residence's place: walked into, never seen or hit by a ray", bounds ~= nil and #bounds:GetChildren() == 5 and wall.Transparency == 1 and wall.CanCollide == true and wall.CanQuery == false and math.abs(wall.CFrame.Position.X - (O.X + b.max.X + 1)) < 1e-3)
	check("...round the Basement and the Executive Suite too, not round the island", workspace.Attractions:FindFirstChild("Bounds_basement") ~= nil and workspace.Attractions:FindFirstChild("Bounds_executive") ~= nil and workspace.Attractions:FindFirstChild("Bounds_island") == nil)
end

---------------------------------------------------------------------------------------------------
-- 4. Taking a piece
---------------------------------------------------------------------------------------------------
parkGuards(nil)
steps(25) -- (past the few seconds nobody notices a guest who has just come in)
local function spotNear(g, id)
	local s = Luxe.spots[id]
	local top = s.top.CFrame.Position - O
	standIn(g, Vector3.new(top.X, s.spot.at.Y, top.Z - 4))
	holdOn(g, s)
	return s
end
standIn(ava, Vector3.new(0, 0, -40))
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 1 })
check("a piece out of reach can't be taken", r.ok == false and r.why == "Get closer to it.", r.why)
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 1.5 })
check("a plinth that isn't one is refused", r.ok == false and r.why == "Not that.")
local s1 = spotNear(ava, 1)
local first = s1.piece
local trustedWas = Attractions.ctx.trusted
Attractions.ctx.trusted = function()
	return false
end
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 1 })
check("just after a move nobody could make, nothing can be taken", r.ok == false and r.why == "Not just now.", r.why)
Attractions.ctx.trusted = trustedWas
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 1 })
check("within reach, the piece is taken", r.ok == true and r.piece == first.id, r.why)
check("it's in the bag", #Luxe.runs[ava].bag == 1 and Luxe.runs[ava].bag[1] == first)
check("and gone from its plinth for everyone", s1.piece == nil and s1.model == nil)
check("its plinth says when it's back (five minutes, its own timer), for every screen's countdown", math.abs(s1.top:GetAttribute("BackAt") - (workspace:GetServerTimeNow() + C.respawn)) < 1, s1.top:GetAttribute("BackAt"))
check("the guest is told what they took and its worth", last(ava, "took") ~= nil and last(ava, "took").worth == first.worth)
local slowed = ava:GetAttribute("SpeedTrained")
local function slowFor(bag)
	local mass = 0
	for _, p in bag do
		mass += p.mass or 0
	end
	return math.max(C.slowest, 1 - #bag * C.weight - mass * C.massSlow)
end
check("a piece in the bag slows them a little (and more the heavier it is)", type(slowed) == "number" and math.abs(slowed - slowFor(Luxe.runs[ava].bag)) < 1e-3, slowed)
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 1 })
check("an empty plinth has nothing to take", r.ok == false and r.why == "Someone has been here before you.")
-- Through the prompt, as a guest would.
local s2 = spotNear(ava, 2)
local second = s2.piece
s2.model:FindFirstChild("Take", true).Triggered:Fire(ava)
check("the prompt on a piece takes it too", #Luxe.runs[ava].bag == 2 and Luxe.runs[ava].bag[2] == second)
spotNear(ava, 3)
askAs(ava, { op = "act", id = "luxe", act = "take", n = 3 })
check("a third: the bag (three to begin with) is full", #Luxe.runs[ava].bag == 3)
spotNear(ava, 4)
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 4 })
check("a fourth doesn't fit, and the guest is told how to carry more", r.ok == false and string.find(r.why, "Your bag is full (3)", 1, true) ~= nil, r.why)
check("three pieces: slower again, but never below the slowest", math.abs(ava:GetAttribute("SpeedTrained") - slowFor(Luxe.runs[ava].bag)) < 1e-3)
steps(C.respawn * 10 - 50)
check("a lifted piece isn't back before its five minutes", s1.piece == nil)
steps(60)
check("then the same piece is back on its own plinth", s1.piece == first and s1.model ~= nil and s1.top:GetAttribute("BackAt") == nil)

---------------------------------------------------------------------------------------------------
-- 5. Banking at the car
---------------------------------------------------------------------------------------------------
local bag = Luxe.runs[ava].bag
local worth = 0
for _, p in bag do
	worth += p.worth
end
local estateWas = Fortune.page(data(ava)).estate
local giltWas = giltOf(ava)
-- (Build 102) What each piece said it would pay, as it was lifted (and the HUD's bag total).
local shownGilt = 0
for _, m in ava.inbox do
	if m.op == "took" then
		shownGilt += tonumber(m.gilt) or 0
	end
end
local hudGilt = nil
for i = #ava.inbox, 1, -1 do
	if ava.inbox[i].op == "luxe" then
		hudGilt = ava.inbox[i].gilt
		break
	end
end
standIn(ava, Vector3.new(0, 0, -108))
steps(2)
local banked = last(ava, "banked")
check("walking up to the car with the bag banks it", banked ~= nil and banked.worth == worth and #Luxe.runs[ava].bag == 0, banked and banked.worth)
check("its whole worth goes to the Estate", Fortune.page(data(ava)).estate == estateWas + worth, Fortune.page(data(ava)).estate)
-- (Build 113: each piece pays at least Config.Attractions.luxe.pieceGiltLeast, so the purse may be
-- a little over a fifth of the worth for a bag of small pieces.)
local tookCount = 0
for _, m in ava.inbox do
	if m.op == "took" then
		tookCount += 1
	end
end
local least = tonumber(Config.data.Attractions.luxe.pieceGiltLeast) or 0
check("and a fifth of it to the purse in Gilt (each piece at least its floor)", giltOf(ava) - giltWas == banked.gilt and banked.gilt > 0 and banked.gilt <= (math.floor(worth * Config.data.Fortune.cashShare + 0.5) + tookCount * least) * 2 * module("ReplicatedStorage", "Shared", "Fortune").gameScale("luxe"), banked.gilt, tookCount)
check("Build 102: the Gilt credited is exactly what the pieces showed as they were lifted (the car: no getaway bonus)", shownGilt > 0 and banked.giltPieces == shownGilt and banked.giltBonus == 0 and banked.gilt == shownGilt and giltOf(ava) - giltWas == shownGilt, shownGilt .. " / " .. tostring(banked.gilt))
check("Build 102: ...and the HUD's bag total said the same before banking", hudGilt == shownGilt, tostring(hudGilt))
check("the haul is kept: one haul, its worth, the best", page(ava).hauls == 1 and page(ava).banked == worth and page(ava).best == worth)
check("the first haul is a record", banked.record == true)
check("(Build 96) the very first haul is marked first, for the big celebration, and not big or massive", banked.first == true and banked.size == nil)
check("speed is back to the guest's own with the bag empty", ava:GetAttribute("SpeedTrained") == nil)
check("tallied for the house's records", tallies["501:luxeHauls"] == 1 and tallies["501:luxeWorth"] == worth and tallies["501:luxeTaken"] == 3)
local n = count(ava, "banked")
steps(5)
check("standing by the car with nothing carried banks nothing more", count(ava, "banked") == n)
-- The Collection (Build 82): each piece banked the first time is kept in it.
do
	local distinct, nDistinct = {}, 0
	for _, p in bag do
		if not distinct[p.id] then
			distinct[p.id] = true
			nDistinct += 1
		end
	end
	local total = 0
	for w in Plan.Wings do
		total += #Plan.setOf(w)
	end
	local kept = true
	for id in distinct do
		kept = kept and page(ava).collected[id] == true
	end
	check("the collection: every piece banked for the first time is kept, and the haul says how many", banked.fresh == nDistinct and banked.collected == nDistinct and banked.total == total and kept, banked.fresh, banked.collected)
	check("...the sets leave out the Limited pieces (they come and go with their holiday)", (function()
		for w in Plan.Wings do
			for _, piece in Plan.setOf(w) do
				if piece.rarity == "Limited" then
					return false
				end
			end
		end
		return true
	end)())
	check("...and the rank climbs with everything banked", Plan.rankOf(0) == 1 and Plan.rankOf(Plan.Ranks[2].banked) == 2 and select(2, Plan.rankOf(0)) == Plan.Ranks[2].banked and select(2, Plan.rankOf(math.huge)) == nil)
end

---------------------------------------------------------------------------------------------------
-- 6. The guards
---------------------------------------------------------------------------------------------------
local g1 = Luxe.guards[1]
parkGuards(g1)
-- A frame at `at` looking toward `toward` (on the level). (Lune's CFrame.lookAt turns a look down
-- +Z round the wrong way, so it's made from a turn about the vertical, as Roblox's would be.)
local function facing(at, toward)
	local d = toward - at
	return CFrame.new(at) * CFrame.Angles(0, math.atan2(-d.X, -d.Z), 0)
end
local function faceGuard(at, toward)
	g1.root.CFrame = facing(O + at + Vector3.new(0, 3, 0), O + toward + Vector3.new(0, 3, 0))
	g1.state, g1.target, g1.suspicion = "patrol", nil, {}
end
-- Security asleep (Build 82): a guest who hasn't lifted anything this trip may look round freely.
calm()
faceGuard(Vector3.new(0, 0, -50), Vector3.new(0, 0, 0))
standIn(ava, Vector3.new(0, 0, -35))
steps(15)
check("security asleep: in plain sight, a guest who hasn't lifted anything isn't noticed", (g1.suspicion[ava] or 0) == 0 and g1.state ~= "chase" and not Luxe.runs[ava].awake and last(ava, "luxe").awake == false)
-- A guest standing in front of him, in his wing, in plain sight.
faceGuard(Vector3.new(0, 0, -50), Vector3.new(0, 0, 0))
local s5 = spotNear(ava, 5)
askAs(ava, { op = "act", id = "luxe", act = "take", n = 5 })
check("(a piece in the bag)", #Luxe.runs[ava].bag == 1)
-- Lifting it wakes security: the wing on Alert, and its nearest guard sent after them.
local woke = last(ava, "woke")
check("lifting a piece wakes security: the wing on Alert, and the guest is told", Luxe.runs[ava].awake == true and woke ~= nil and woke.wing == 1 and woke.first == true and woke.chased == true and Luxe.alarms[1].level == 1)
check("...the wing's nearest guard comes after them, after a moment's start", g1.state == "chase" and g1.target == ava and g1.startAt ~= nil and math.abs(g1.startAt - Luxe.now() - C.wakeStart) < 1)
do
	local was = g1.root.CFrame.Position
	walking = true
	standIn(ava, Vector3.new(0, 0, -47))
	steps(math.floor(C.wakeStart * 10) - 6)
	check("...in his moment's start he doesn't set off, and can't catch them", (g1.root.CFrame.Position - was).Magnitude < 0.01 and #Luxe.runs[ava].bag == 1 and last(ava, "luxe").chased == true)
	walking = false
end
calm()
faceGuard(Vector3.new(0, 0, -50), Vector3.new(0, 0, 0))
standIn(ava, Vector3.new(0, 0, -35))
steps(1)
check("in front of a guard, he starts to notice (not all at once)", (g1.suspicion[ava] or 0) > 0 and g1.state == "patrol", g1.suspicion[ava])
local hudNow = last(ava, "luxe")
steps(10)
check("seen long enough, he gives chase", g1.state == "chase" and g1.target == ava)
check("and the guest is told", last(ava, "spotted") ~= nil and last(ava, "spotted").wing == 1)
steps(2)
check("their screen shows the chase", last(ava, "luxe").chased == true)
-- Out of his wing: he gives up.
standIn(ava, Vector3.new(0, 0, -90))
steps(2)
check("out of his wing (in the courtyard), he gives up", g1.state ~= "chase" and g1.target == nil)
check("the bag is still theirs", #Luxe.runs[ava].bag == 1)
-- Behind him: unseen.
faceGuard(Vector3.new(0, 0, -50), Vector3.new(0, 0, 0))
standIn(ava, Vector3.new(0, 0, -62))
steps(15)
check("behind a guard, he doesn't see you", (g1.suspicion[ava] or 0) == 0 and g1.state ~= "chase")
-- Another wing: unseen.
faceGuard(Vector3.new(-35, 0, -10), Vector3.new(-35, 0, 40))
standIn(ava, Vector3.new(-35, 0, 6))
steps(15)
check("a guest in another wing is no business of his", (g1.suspicion[ava] or 0) == 0)
-- Behind a wall: unseen.
faceGuard(Vector3.new(0, 0, -50), Vector3.new(0, 0, 0))
standIn(ava, Vector3.new(0, 0, -35))
walled = true
steps(15)
check("behind a wall, he doesn't see you", (g1.suspicion[ava] or 0) == 0)
walled = false
-- Far off: unseen; nearer with ordinary shoes, seen; with the quietest shoes, unseen again. (The
-- wing calm again first: on Alert its guards see further.)
calm()
faceGuard(Vector3.new(0, 0, -60), Vector3.new(0, 0, 0))
standIn(ava, Vector3.new(0, 0, -60 + C.seeRange + 2))
steps(15)
check("beyond his sight, unseen", (g1.suspicion[ava] or 0) == 0)
local d = C.seeRange * 0.8
faceGuard(Vector3.new(0, 0, -60), Vector3.new(0, 0, 0))
standIn(ava, Vector3.new(0, 0, -60 + d))
steps(4)
check("well within it, seen", (g1.suspicion[ava] or 0) > 0)
faceGuard(Vector3.new(0, 0, -60), Vector3.new(0, 0, 0))
page(ava).quiet = #C.quiet
standIn(ava, Vector3.new(0, 0, -60 + d))
steps(15)
check("with the quietest shoes, the same distance is too far for him", (g1.suspicion[ava] or 0) == 0)
page(ava).quiet = 1
-- Caught: the bag is lost and they're shown out to the courtyard.
calm()
faceGuard(Vector3.new(0, 0, -50), Vector3.new(0, 0, 0))
standIn(ava, Vector3.new(0, 0, -40))
steps(12)
check("(he's after them)", g1.state == "chase")
local carried = 0
for _, p in Luxe.runs[ava].bag do
	carried += p.worth
end
standIn(ava, Vector3.new(0, 0, -47))
steps(1)
local c = last(ava, "caught")
check("within his reach, the guest is caught", c ~= nil and c.lost == carried and c.n == 1, c and c.lost)
check("everything in the bag is lost", #Luxe.runs[ava].bag == 0)
check("they're shown out to the courtyard", (ava.root.CFrame.Position - (O + Plan.Arrival.Position + Vector3.new(0, 3, 0))).Magnitude < 0.01)
check("caught is counted", page(ava).caught == 1)
check("but they're still in the residence (they may try again)", Attractions.inside(ava) == "luxe")
faceGuard(Vector3.new(0, 0, -50), Vector3.new(0, 0, 0))
standIn(ava, Vector3.new(0, 0, -40))
steps(math.floor(C.caughtGrace * 10) - 5)
check("for a few seconds after, nobody notices them", (g1.suspicion[ava] or 0) == 0)
steps(15)
check("caught, security sleeps again: unnoticed until they lift something", (g1.suspicion[ava] or 0) == 0 and g1.state ~= "chase" and not Luxe.runs[ava].awake)
Luxe.runs[ava].awake = true -- (as if they'd lifted something again)
faceGuard(Vector3.new(0, 0, -50), Vector3.new(0, 0, 0))
steps(15)
check("then they can be noticed again", (g1.suspicion[ava] or 0) > 0 or g1.state == "chase")
-- (Build 133) A second wind: caught twice without banking, they're noticed more slowly until they
-- bank (guards and cameras alike); once is just bad luck.
local runA = Luxe.runs[ava]
check("caught once: no second wind yet", runA.caughtRow == 1 and Luxe.windOf(Attractions.ctx, runA) == 1 and c.secondWind ~= true)
local function noticeAfter(row, n)
	runA.caughtRow = row
	runA.grace = 0
	runA.awake = true
	calm()
	g1.suspicion[ava] = nil
	g1.state, g1.target = "patrol", nil
	faceGuard(Vector3.new(0, 0, -60), Vector3.new(0, 0, 0))
	standIn(ava, Vector3.new(0, 0, -60 + C.seeRange * 0.8))
	steps(n)
	return g1.suspicion[ava] or (if g1.state == "chase" then 1 else 0)
end
local plain = noticeAfter(0, 3)
local wind = noticeAfter(C.secondWindAfter, 3)
check("caught twice in a row: a second wind, guards slower to notice them", C.secondWindAfter == 2 and C.secondWind > 1 and Luxe.windOf(Attractions.ctx, runA) == C.secondWind and plain > 0 and wind > 0 and wind < plain * 0.8, plain, wind)
runA.caughtRow = 1
steps(C.dropBack * 10)
check("the plinth they emptied is filled again in a few seconds (not the five-minute wait)", s5.piece ~= nil and s5.model ~= nil)
-- He walks his rounds.
parkGuards(nil)
local g6 = Luxe.guards[6]
g6.root.CFrame = CFrame.new(g6.points[1] + Vector3.new(0, 3, 0))
g6.index, g6.state = 2, "patrol"
walking = true
standIn(ava, Vector3.new(0, 0, -108))
steps(80)
walking = false
check("a guard walks his round, point to point", g6.index ~= 2 or (g6.root.CFrame.Position - (g6.points[1] + Vector3.new(0, 3, 0))).Magnitude > 5)

---------------------------------------------------------------------------------------------------
-- 7. The rarest pieces: the brainrots, never a Gem, the Crown Jewel
---------------------------------------------------------------------------------------------------
parkGuards(nil)
local spotC = Luxe.spots[21]
local function bankOne(g, s, piece)
	-- (A piece put on a plinth for the test, as the residence would; the house quiet.)
	parkGuards(nil)
	calm()
	if s.model then
		s.model:Destroy()
	end
	s.piece = nil
	s.back = 0
	steps(1)
	if piece then
		s.model:Destroy()
		s.piece = piece
		s.model = module("ServerScriptService", "Server", "Attractions", "LuxeBuild").piece(workspace.Attractions.StealALuxe.Pieces, s.top, piece, s.spot.id)
	end
	local top = s.top.CFrame.Position - O
	standIn(g, Vector3.new(top.X, s.spot.at.Y, top.Z - 4))
	holdOn(g, s)
	local res = askAs(g, { op = "act", id = "luxe", act = "take", n = s.spot.id })
	standIn(g, Vector3.new(0, 0, -108))
	steps(2)
	return res, last(g, "banked")
end
local gemsWas = data(ava).gems
Luxe.runs[ava].caughtRow = 2
local res, b2 = bankOne(ava, spotC, nil)
check("(Build 133) banking ends a second wind: their catches count from nothing again", Luxe.runs[ava].caughtRow == 0 and Luxe.windOf(Attractions.ctx, Luxe.runs[ava]) == 1)
check("the Crown Jewel can be taken and banked", res.ok == true and b2 ~= nil and b2.worth == Plan.byId.crownJewel.worth and b2.pieces[1].id == "crownJewel", res.why)
check("(Build 96) a later haul isn't marked first; the Crown Jewel is massive once three are banked", b2 and b2.first == false and (page(ava).hauls <= 3 or b2.size == "massive"), b2 and b2.size)
check("it pays its worth, and never a Gem (those come only from Robux)", b2.gems == nil and data(ava).gems == gemsWas, b2.gems)
check("and earns its achievement", #awards > 0 and awards[#awards].key == "crownJewel")
steps(80)
local feat = nil
for _, bc in broadcasts do
	if bc.remote == "Empire" and bc.message.op == "feat" and bc.message.title == "The Crown Jewel" then
		feat = bc.message
	end
end
check("the house is told (a real feat, by a real guest)", feat ~= nil and feat.worth == b2.worth)
steps(C.respawn * 10 - 80 - 50)
check("the Crown Jewel isn't back before its five minutes", spotC.piece == nil)
steps(70)
check("then it's back on its own plinth", spotC.piece ~= nil and spotC.piece.id == "crownJewel")
local res2, b3 = bankOne(ava, Luxe.spots[9], Plan.byId.ladro)
check("a brainrot piece banked is the guest's to keep as a brainrot", res2.ok == true and b3 ~= nil and b3.brainrots[1] == "ladroLussuoso" and (data(ava).curios.items.ladroLussuoso or 0) == 1, res2.why)
-- Gems: never, however rare the piece or however many are banked.
local gemsNow = data(ava).gems
local anyGem = false
for _, id in { 17, 18, 11, 12, 13, 14 } do
	local _, b = bankOne(ava, Luxe.spots[id], Plan.byId.tiara)
	anyGem = anyGem or b == nil or b.gems ~= nil
end
check("no haul in Steal a Luxe pays a Gem, however rare", not anyGem and data(ava).gems == gemsNow)
check("...and no piece says it would", (function()
	for _, p in Plan.Pieces do
		if (p :: any).gems ~= nil then
			return false
		end
	end
	return true
end)())

---------------------------------------------------------------------------------------------------
-- 8. Upgrades: the house's prices
---------------------------------------------------------------------------------------------------
-- (Build 117: the house's Gilt prices, 7.5 times what they were.)
local Prices = module("ReplicatedStorage", "Shared", "Fortune")
local bag2 = Prices.raise(C.bagPrice[2])
data(ava).gilt = 1000
r = askAs(ava, { op = "act", id = "luxe", act = "upgrade", what = "bag" })
check("a bigger bag without the Gilt is refused, with its real price", r.ok == false and r.why == "That's " .. Prices.format(bag2) .. " Gilt." and bag2 == 11500, r.why)
check("and nothing is taken", data(ava).gilt == 1000 and page(ava).bag == 1)
data(ava).gilt = bag2 + 500
r = askAs(ava, { op = "act", id = "luxe", act = "upgrade", what = "bag" })
check("with it, the bag is bigger and its price paid exactly", r.ok == true and page(ava).bag == 2 and data(ava).gilt == 500 and r.upgrades.bag.now == "carries " .. C.bag[2] .. " pieces")
r = askAs(ava, { op = "act", id = "luxe", act = "upgrade", what = "bag", price = 0 })
check("a screen can't name its own price", r.ok == false and page(ava).bag == 2)
r = askAs(ava, { op = "act", id = "luxe", act = "upgrade", what = "wings" })
check("an upgrade there isn't is refused", r.ok == false and r.why == "There's no such upgrade.")
page(ava).banker = #C.banker
r = askAs(ava, { op = "act", id = "luxe", act = "upgrade", what = "banker" })
check("at the top, no further", r.ok == false and r.why == "That's as good as it gets.")
-- The banker's cut on what's banked.
local res3, b4 = bankOne(ava, Luxe.spots[1], Plan.byId.notes)
check("the banker's cut is added to what's banked", res3.ok == true and b4.worth == math.floor(Plan.byId.notes.worth * (1 + C.banker[#C.banker]) + 0.5) and b4.base == Plan.byId.notes.worth, b4 and b4.worth)
page(ava).banker = 1
-- (Build 96) Big and massive hauls: by the guest's own average, once they've banked three.
do
	local pg = page(ava)
	local notes = Plan.byId.notes.worth
	pg.hauls, pg.banked, pg.best = 10, 10 * math.floor(notes / 3), notes * 100
	pg.lifted = {}
	local r1, plain = bankOne(ava, Luxe.spots[1], Plan.byId.notes)
	check("a haul three times the guest's average (and no record) is big", plain and plain.size == "big" and plain.first == false and plain.record == false, (r1 and r1.why) or (plain and plain.size))
	pg.hauls, pg.banked = 10, 10 * math.floor(notes / 5)
	pg.lifted = {}
	local _, huge = bankOne(ava, Luxe.spots[1], Plan.byId.notes)
	check("five times the average is massive", huge and huge.size == "massive", huge and huge.size)
	pg.hauls, pg.banked = 10, 10 * notes
	pg.lifted = {}
	local _, usual = bankOne(ava, Luxe.spots[1], Plan.byId.notes)
	check("a usual haul is no moment at all (just the toast)", usual and usual.size == nil and usual.first == false and usual.record == false, usual and usual.size)
end
-- (Build 119) The Featured Piece: one Epic or Legendary piece, every half hour, worth double.
do
	local pool = Plan.featuredPool()
	local okPool = #pool >= 6
	for _, pc in pool do
		okPool = okPool and pc.weight > 0 and (pc.rarity == "Epic" or pc.rarity == "Legendary")
	end
	check("(Build 119) the Featured Piece comes from the Epic and Legendary pieces set out by weight", okPool, #pool)
	local seen, repeats, t0 = {}, 0, 1700000000
	local prev = nil
	for i = 0, #pool * 3 - 1 do
		local pc, left = Plan.featuredAt(t0 + i * Plan.FEATURED_SECONDS)
		seen[pc.id] = true
		if prev == pc.id then
			repeats += 1
		end
		prev = pc.id
		if left <= 0 or left > Plan.FEATURED_SECONDS then
			repeats += 100
		end
	end
	local all = true
	for _, pc in pool do
		all = all and seen[pc.id] == true
	end
	check("...never the same piece twice running, every one in turn, a half hour each", repeats == 0 and all, repeats)
	local a = Plan.featuredAt(t0 + 10)
	local b = Plan.featuredAt(t0 + 1700)
	check("...the same piece for every server through its half hour", a.id == Plan.featuredAt(t0).id and (math.floor((t0 + 1700) / 1800) ~= math.floor(t0 / 1800) or a.id == b.id))
	local f = Luxe.featured()
	-- (Off every plinth first: the residence must put it back out itself.)
	for _, sp in Luxe.spots do
		if ((sp.piece and sp.piece.id == f.id) or (not sp.piece and sp.last and sp.last.id == f.id)) and not sp.spot.fixed then
			sp.piece = Plan.byId.notes
			sp.last = Plan.byId.notes
		end
	end
	steps(25)
	local holds = false
	for _, sp in Luxe.spots do
		if sp.piece and sp.piece.id == f.id then
			holds = sp.model and sp.model:FindFirstChild("FeaturedSign") ~= nil and sp.model:GetAttribute("Featured") == true
		end
	end
	check("the residence keeps the Featured Piece out on a plinth, with its sign over it", holds, f.id)
	local pg = page(ava)
	pg.banker = 1
	pg.lifted = {}
	local before = #ava.inbox
	local rf, bf = bankOne(ava, Luxe.spots[1], f)
	local took = nil
	for i = before + 1, #ava.inbox do
		if ava.inbox[i].op == "took" then
			took = ava.inbox[i]
		end
	end
	check("the Featured Piece lifted is worth double, and says so", rf.ok == true and took ~= nil and took.featured == true and took.worth == f.worth * Plan.FEATURED_MULT, (rf and rf.why) or (took and took.worth))
	check("...and banks at double", bf ~= nil and bf.pieces[1].featured == true and bf.base == f.worth * Plan.FEATURED_MULT, bf and bf.base)
	steps(120)
	local told = false
	for _, bc in broadcasts do
		if bc.remote == "Empire" and bc.message.op == "feat" and bc.message.kind == "featured" then
			told = true
		end
	end
	check("...and the house is told who got away with it", told)
	pg.lifted = {}
	local other = nil
	for _, pc in Plan.Pieces do
		if pc.id ~= f.id and pc.weight > 0 and pc.rarity == "Rare" then
			other = pc
		end
	end
	local ro, bo = bankOne(ava, Luxe.spots[1], other)
	check("a piece that isn't featured is worth what it always was", ro.ok == true and bo ~= nil and bo.base == other.worth and bo.pieces[1].featured == nil, bo and bo.base)
	local st = askAs(ava, { op = "state", id = "luxe" })
	check("the residence's state says what's featured, where, and for how long", type(st) == "table" and type(st.featured) == "table" and st.featured.id == f.id and st.featured.worth == f.worth * Plan.FEATURED_MULT and st.featured.left > 0 and st.featured.left <= Plan.FEATURED_SECONDS, st and st.featured and st.featured.id)
end
data(ava).gems = 10
r = askAs(ava, { op = "act", id = "luxe", act = "golden" })
check("the golden treadmill without the Gems is refused, with its price", r.ok == false and r.why == "That's " .. C.goldenGems .. " Gems.", r.why)
data(ava).gems = C.goldenGems + 5
r = askAs(ava, { op = "act", id = "luxe", act = "golden" })
check("with them, it's theirs, for exactly its price", r.ok == true and page(ava).golden == true and data(ava).gems == 5)
r = askAs(ava, { op = "act", id = "luxe", act = "golden" })
check("and it isn't sold twice", r.ok == false and data(ava).gems == 5)
local st = askAs(ava, { op = "state", id = "luxe" })
check("the board is told every upgrade, its level and its next price", st.ok == true and st.upgrades.bag.level == 2 and st.upgrades.bag.price == Prices.raise(C.bagPrice[3]) and st.upgrades.quiet.price == Prices.raise(C.quietPrice[2]) and st.upgrades.golden == true and st.run ~= nil)

---------------------------------------------------------------------------------------------------
-- 8b. Build 78: lifts that take their hold, the side jobs, the van and the helicopter, the cameras,
-- the alarm and its lockdown, the laser grid, the Secret Stash, Limited pieces, the five minutes
---------------------------------------------------------------------------------------------------
local LuxeBuild = module("ServerScriptService", "Server", "Attractions", "LuxeBuild")
local function setPiece(s, piece)
	if s.model then
		s.model:Destroy()
	end
	s.piece = piece
	s.back = 0
	s.model = LuxeBuild.piece(workspace.Attractions.StealALuxe.Pieces, s.top, piece, s.spot.id)
end
local function beside(g, s)
	local top = s.top.CFrame.Position - O
	standIn(g, Vector3.new(top.X, s.spot.at.Y, top.Z - 4))
end
parkGuards(nil)
calm()
page(ava).banker = 1
Luxe.runs[ava].goals = { { id = "dropRoom", done = false }, { id = "van", done = false }, { id = "loft", done = false } }
-- A big piece in the Drop Room: tried at once, refused; held long enough, lifted.
local deckSpot = Luxe.spots[22]
setPiece(deckSpot, Plan.byId.deck)
beside(ava, deckSpot)
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 22 })
check("a big piece lifted at once is refused: a lift takes its hold", r.ok == false and r.why == "Hold it a moment longer.", r.why)
holdOn(ava, deckSpot)
local giltBefore = giltOf(ava)
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 22 })
check("held long enough, it's lifted", r.ok == true and r.piece == "deck", r.why)
local job = last(ava, "objective")
-- (Paid as all Gilt is, under the day's soft cap: the screen is told what was actually paid.)
check("lifting in the Drop Room is a side job: done, and its Gilt paid at once", job ~= nil and job.id == "dropRoom" and job.gilt > 0 and giltOf(ava) - giltBefore == job.gilt and Luxe.runs[ava].goals[1].done == true, job and job.id)
local hud = last(ava, "luxe")
local hudGoals = hud and hud.goals or {}
check("the screen is told the run's side jobs, what each pays and which are done", #hudGoals == 3 and hudGoals[1].line == Plan.objectiveOf.dropRoom.line and hudGoals[1].done == true and hudGoals[2].gilt == Plan.objectiveOf.van.gilt)
-- The van.
standIn(ava, Vector3.new(105, 0, -45))
steps(2)
local bv = last(ava, "banked")
check("the garage van is a way out: walk up to it with the bag and it's banked", bv ~= nil and bv.route == "van" and #Luxe.runs[ava].bag == 0, bv and bv.route)
check("with its bonus (a little more for the side way out)", bv and bv.worth == math.floor(Plan.byId.deck.worth * (1 + C.banker[1] + Plan.Banks[2].bonus) + 0.5), bv and bv.worth)
check("and that side job is done too", last(ava, "objective").id == "van")
-- The loft, and the helicopter on the roof.
local loftSpot = Luxe.spots[28]
setPiece(loftSpot, Plan.byId.headphones)
beside(ava, loftSpot)
holdOn(ava, loftSpot)
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 28 })
check("a piece up on the loft is lifted from the loft (and that's a side job)", r.ok == true and last(ava, "objective").id == "loft", r.why)
standIn(ava, Vector3.new(-98, 0, -26))
steps(2)
check("on the floor under the helipad, nothing is banked", #Luxe.runs[ava].bag == 1)
standIn(ava, Vector3.new(-98, Plan.ROOF, -26))
steps(2)
local bh = last(ava, "banked")
check("up on the roof, the helicopter banks it, with the best bonus of all", bh ~= nil and bh.route == "heli" and #Luxe.runs[ava].bag == 0 and bh.worth == math.floor(Plan.byId.headphones.worth * (1 + C.banker[1] + Plan.Banks[3].bonus) + 0.5), bh and bh.worth)
-- A Legendary lifted puts its wing on Alert.
calm()
local keySpot = Luxe.spots[31]
setPiece(keySpot, Plan.byId.keyFob)
beside(ava, keySpot)
holdOn(ava, keySpot)
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 31 })
check("lifting a Legendary puts its wing on Alert", r.ok == true and Luxe.alarms[5].level == 1 and workspace.Attractions.StealALuxe:GetAttribute("Alarm5") == 1, Luxe.alarms[5].level)
standIn(ava, Vector3.new(0, 0, -108))
steps(2)
-- A wing's set made whole pays its reward, once.
do
	calm()
	parkGuards(nil)
	local set1 = Plan.setOf(1)
	local final = set1[#set1]
	for _, piece in set1 do
		page(ava).collected[piece.id] = if piece ~= final then true else nil
	end
	page(ava).sets["1"] = nil
	local spotId = nil
	for i, sp in Luxe.spots do
		if sp.spot.wing == 1 and not spotId then
			spotId = i
		end
	end
	local function lift()
		local sp = Luxe.spots[spotId]
		page(ava).lifted[tostring(spotId)] = nil
		setPiece(sp, final)
		beside(ava, sp)
		holdOn(ava, sp)
		local rr = askAs(ava, { op = "act", id = "luxe", act = "take", n = spotId })
		standIn(ava, Vector3.new(0, 0, -108))
		steps(2)
		return rr
	end
	local giltWas2 = giltOf(ava)
	local rr = lift()
	local b = last(ava, "banked")
	check("the last piece of a wing's set banked: the set pays its reward", rr.ok == true and b ~= nil and #b.sets == 1 and b.sets[1].wing == 1 and b.sets[1].gilt == Plan.SetGilt[1] and page(ava).sets["1"] == true and giltOf(ava) - giltWas2 == b.gilt + Plan.SetGilt[1], rr.why, b and #b.sets)
	rr = lift()
	b = last(ava, "banked")
	check("...once: banking it again pays the haul, never the set again", rr.ok == true and b ~= nil and #b.sets == 0 and b.fresh == 0)
	local st = askAs(ava, { op = "state", id = "luxe" })
	local col = st.upgrades.collection
	check("the Lounge's board shows the rank and every wing's set, with its reward", col ~= nil and col.rankName == Plan.Ranks[col.rank].name and #col.wings == #Plan.Wings and col.wings[1].paid == true and col.wings[1].have == col.wings[1].of and col.wings[2].gilt == Plan.SetGilt[2])
end

-- The cameras: one held still for the test sees a guest in front of it, in its wing.
for _, cam in camsKept do
	table.insert(Luxe.cams, cam)
end
calm()
parkGuards(nil)
local cam = Luxe.cams[3]
local sweepWas = cam.def.sweep
cam.def.sweep = 0
local look = Plan.cameraLook(cam.def, 0)
local inFront = cam.def.at + look * 14
Luxe.runs[ava].awake = false
local spottedBefore = count(ava, "spotted")
standIn(ava, Vector3.new(inFront.X, 0, inFront.Z))
steps(15)
check("security asleep: a camera doesn't mind a guest who hasn't lifted anything", count(ava, "spotted") == spottedBefore and Luxe.alarms[cam.def.wing].level == 0)
Luxe.runs[ava].awake = true -- (they've lifted something this trip)
steps(15)
local sp = last(ava, "spotted")
check("a camera that sees a guest long enough puts its wing on Alert", count(ava, "spotted") == spottedBefore + 1 and sp.by == "a camera" and Luxe.alarms[cam.def.wing].level == 1, sp and sp.by)
local aimed = CFrame.lookAt(cam.world, cam.world + look + Vector3.new(0, -0.35, 0))
check("its head turns where it looks", (cam.head.CFrame.Position - aimed.Position).Magnitude < 1e-3 and cam.head.CFrame.LookVector:Dot(aimed.LookVector) > 0.999)
local guardsBefore = #Luxe.guards
steps(50)
check("seen again on Alert, the wing locks down", Luxe.alarms[cam.def.wing].level == 2, Luxe.alarms[cam.def.wing].level)
check("more guards come", #Luxe.guards == guardsBefore + C.reinforcements, #Luxe.guards - guardsBefore)
check("every screen can see it (the residence says so) and the guest is told", workspace.Attractions.StealALuxe:GetAttribute("Alarm" .. cam.def.wing) == 2 and last(ava, "alarm") ~= nil and last(ava, "alarm").level == 2)
local behind = cam.def.at - look * 6
standIn(ava, Vector3.new(behind.X, 0, behind.Z))
local n0 = count(ava, "spotted")
steps(30)
check("behind a camera, unseen", count(ava, "spotted") == n0)
standIn(ava, Vector3.new(inFront.X, 0, inFront.Z))
walled = true
steps(30)
check("behind something solid, unseen", count(ava, "spotted") == n0)
walled = false
cam.def.sweep = sweepWas
table.clear(Luxe.cams)
standIn(ava, Vector3.new(0, 0, -108))
steps(math.ceil((C.lockdownFor + C.alertFor) * 10) + 20)
check("then it cools: the lockdown to Alert, Alert to calm, and the extra guards go", Luxe.alarms[cam.def.wing].level == 0 and #Luxe.guards == guardsBefore, Luxe.alarms[cam.def.wing].level)

-- The laser grid: a dark beam can be crossed; a lit one locks the Strongroom down.
calm()
parkGuards(nil)
local t = Luxe.now()
local lit, dark = nil, nil
for _, l in Plan.Lasers do
	if not Plan.laserOn(l, t + 0.1) and not dark then
		dark = l
	end
end
for _, l in Plan.Lasers do
	if Plan.laserOn(l, t + 0.2) and not lit then
		lit = l
	end
end
check("(one beam is dark and one lit)", lit ~= nil and dark ~= nil)
local before = count(ava, "spotted")
standIn(ava, Vector3.new(-20, 0, dark.z))
steps(1)
check("a dark beam can be crossed", count(ava, "spotted") == before and Luxe.alarms[3].level == 0)
standIn(ava, Vector3.new(-20, 0, lit.z))
steps(1)
check("a lit one is seen: the Strongroom locks down", count(ava, "spotted") == before + 1 and last(ava, "spotted").by == "the laser grid" and Luxe.alarms[3].level == 2, Luxe.alarms[3].level)
do
	calm()
	parkGuards(nil)
	Luxe.runs[ava].awake = false
	steps(20)
	calm()
	local t2 = Luxe.now()
	local litNow = nil
	for _, l in Plan.Lasers do
		if Plan.laserOn(l, t2 + 0.1) and not litNow then
			litNow = l
		end
	end
	local n1 = count(ava, "spotted")
	Luxe.runs[ava].awake = false
	standIn(ava, Vector3.new(-20, 0, litNow.z))
	steps(1)
	check("security asleep: a lit beam doesn't mind a guest who hasn't lifted anything", count(ava, "spotted") == n1 and Luxe.alarms[3].level == 0, count(ava, "spotted") - n1, Luxe.alarms[3].level, last(ava, "spotted") and last(ava, "spotted").by)
	Luxe.runs[ava].awake = true
	calm()
end
local shown = true
for _, d in workspace.Attractions.StealALuxe:GetDescendants() do
	if d:IsA("BasePart") and d.Name == "Laser" then
		for _, l in Plan.Lasers do
			if math.abs(d.CFrame.Position.Z - (O.Z + l.z)) < 0.1 and (d.Transparency < 0.5) ~= Plan.laserOn(l, Luxe.now()) then
				shown = false
			end
		end
	end
end
check("each beam shows lit or dark as the server says", shown)
standIn(ava, Vector3.new(-20, 0, lit.z + 1.5))
steps(20)
calm()
parkGuards(nil)

-- The Secret Stash: the loose bar opens its panel; inside, a side job; it shuts again when nobody's
-- in the doorway (never on anyone).
local door = workspace.Attractions.StealALuxe:FindFirstChild("StashDoor", true)
local lever = workspace.Attractions.StealALuxe:FindFirstChild("PullBar", true)
Luxe.runs[ava].goals = { { id = "stash", done = false } }
standIn(ava, Plan.Stash.lever + Vector3.new(-5, 0, 0))
lever.Triggered:Fire(ava)
check("pulled, the panel slides open, and the guest is told", door.CanCollide == false and door.Transparency == 1 and last(ava, "notice").line == "A panel slid open at the back of the Strongroom.")
standIn(ava, Vector3.new(0, 0, 141))
steps(2)
check("walking into the Secret Stash is a side job, done", last(ava, "objective") ~= nil and last(ava, "objective").id == "stash")
steps(Plan.Stash.openFor * 10 + 10)
check("it never shuts on a guest inside", door.CanCollide == false)
standIn(ava, Vector3.new(0, 0, 100))
steps(40)
check("out again, it shuts", door.CanCollide == true and door.Transparency == 0)
local stashSpot = Luxe.spots[37]
check("its plinths hold the finest things in the house", stashSpot.piece ~= nil and stashSpot.piece.wing == 6 and Plan.rarityOf[stashSpot.piece.rarity].order >= 5)
standIn(ava, Vector3.new(0, 0, -108))
steps(2)

-- Each plinth's five minutes, kept with the guest's ledger: a piece they banked can't be lifted by
-- them again sooner (not in a fresh server, not after a restart).
local sX = Luxe.spots[23]
local resX = bankOne(ava, sX, Plan.byId.shades)
check("(banked)", resX.ok == true, resX.why)
setPiece(sX, Plan.byId.shades) -- (as a fresh server would have it: full again at once)
beside(ava, sX)
holdOn(ava, sX)
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 23 })
check("a guest can't lift a piece they banked again before its five minutes, even where it's back sooner", r.ok == false and string.find(r.why, "You banked this one not long ago", 1, true) ~= nil, r.why)
check("it's kept with their ledger", type(page(ava).lifted["23"]) == "number")
H.setWallClock(H.fakeOs.time() + C.respawn + 1)
r = askAs(ava, { op = "act", id = "luxe", act = "take", n = 23 })
check("after its five minutes, it's theirs to lift again", r.ok == true, r.why)
standIn(ava, Vector3.new(0, 0, -108))
steps(2)

-- Limited pieces: set out only while their holiday is open on the house's calendar.
local sL = Luxe.spots[24]
local seen, wrong = 0, 0
local function cycle(n)
	for _ = 1, n do
		if sL.model then
			sL.model:Destroy()
		end
		sL.piece, sL.model, sL.back = nil, nil, 0
		steps(1)
		if sL.piece and sL.piece.rarity == "Limited" then
			if sL.piece.limited == holidayOpen then
				seen += 1
			else
				wrong += 1
			end
		end
	end
end
holidayOpen = nil
cycle(40)
check("with no holiday open, a Limited piece is never set out", seen == 0 and wrong == 0)
holidayOpen = "halloween"
cycle(60)
check("while Halloween is open, the Drop Room sets out its Limited piece now and then (and no other)", seen > 0 and wrong == 0, seen)
local tag = sL.model and sL.model:FindFirstChild("Grade", true)
check("and it wears its label, <LIMITED>", sL.piece.rarity ~= "Limited" or (tag ~= nil and tag.Chip.Text == "<LIMITED>"))
holidayOpen = nil
cycle(1)
check("once the holiday closes, its plinth is given an ordinary piece", sL.piece ~= nil and sL.piece.rarity ~= "Limited")
local logged = {}
for _, e in H.customEvents do
	logged[e.name] = true
end
check("what guests do here is logged for the owner (lifts, banks, side jobs, wings, the stash)", logged["Luxe taken"] and logged["Luxe banked"] and logged["Luxe objective"] and logged["Luxe wing"] and logged["Luxe stash opened"])

---------------------------------------------------------------------------------------------------
-- 9. Every way out lets go of the guest
---------------------------------------------------------------------------------------------------
local s6 = spotNear(ava, 6)
askAs(ava, { op = "act", id = "luxe", act = "take", n = 6 })
check("(a piece in the bag)", #Luxe.runs[ava].bag == 1)
r = askAs(ava, { op = "home" })
check("home: the guest is out", r.ok == true and Attractions.inside(ava) == nil and ava:GetAttribute("Attraction") == nil)
check("their screen is told, and what wasn't banked is lost (and they're told)", last(ava, "left") ~= nil and last(ava, "left").why == "home" and last(ava, "lostOnLeaving") ~= nil and Luxe.runs[ava] == nil)
check("they're back in the Luxe Lounge", Layout.zoneAt(ava.root.CFrame.Position) == "velvet")
check("and their speed is the house's again", ava:GetAttribute("SpeedTrained") == nil)
r = askAs(ava, { op = "home" })
check("home again from the house is refused", r.ok == false)
-- A respawn.
advance(3)
r = askAs(ava, { op = "go", id = "luxe" })
check("(in again)", r.ok == true)
run(function()
	ava.CharacterAdded:Fire()
end)
check("a respawn lets go of them", Attractions.inside(ava) == nil and last(ava, "left").why == "respawn")
-- Moved out of the residence some other way.
inLounge(ava)
advance(3)
r = askAs(ava, { op = "go", id = "luxe" })
check("(in again)", r.ok == true)
-- Right after the way in, the server may still be seeing where the guest stood before (their own
-- computer moves their character): that's never taken for leaving, and after a moment they're
-- put in once more.
stand(ava, lobby)
steps(15)
check("just arrived, still seen where they stood: not let go of (the server's view catches up)", Attractions.inside(ava) == "luxe")
check("...and put in once more", Attractions.ctx.at(ava, "luxe") ~= nil)
-- A moment's odd reading isn't leaving either.
steps(30)
stand(ava, Layout.Foyer.spawn.Position)
steps(5)
check("half a second out of the place: still in", Attractions.inside(ava) == "luxe")
stand(ava, Layout.Foyer.spawn.Position)
steps(16)
check("moved back to the house some other way, for good: let go of", Attractions.inside(ava) == nil and last(ava, "left").why == "away")
-- Too quickly.
inLounge(ava)
advance(3)
askAs(ava, { op = "go", id = "luxe" })
run(function()
	r = ask(ava, { op = "home" })
end)
check("straight back out is a moment too soon", r.ok == false and r.why == "One moment.", r.why)
advance(3)
check("then home", askAs(ava, { op = "home" }).ok == true)
-- The entrance's prompt.
inLounge(ava)
advance(3)
local veilPrompt
for _, p in H.tagged.AttractionPrompt or {} do
	if p:GetAttribute("Kind") == "go" and p:GetAttribute("Attraction") == "luxe" then
		veilPrompt = p
	end
end
veilPrompt.Triggered:Fire(ava)
check("the entrance's prompt takes a guest in", Attractions.inside(ava) == "luxe")
local arch
for _, d in workspace.Attractions.StealALuxe:GetDescendants() do
	if d:IsA("ProximityPrompt") and d.Name == "WayHome" then
		arch = d
	end
end
advance(3)
arch.Triggered:Fire(ava)
check("the arch home takes them home", Attractions.inside(ava) == nil and last(ava, "left").why == "home")
-- Walking through the arch (Build 78): every way in has an entry zone, and walking into it takes a
-- guest in, on any device; once per walk-in, never back in a loop, never through a wall.
local zones = {}
for _, z in H.tagged.AttractionPortal or {} do
	zones[z:GetAttribute("Attraction")] = z
end
local everyWay = true
for _, p in H.tagged.AttractionPrompt or {} do
	if p:GetAttribute("Kind") == "go" and zones[p:GetAttribute("Attraction")] == nil then
		everyWay = false
	end
end
check("every way in has a zone to walk through", everyWay and zones.luxe ~= nil)
local function within(z, at)
	local rel = z.CFrame:PointToObjectSpace(at)
	return math.abs(rel.X) <= z.Size.X / 2 and math.abs(rel.Y) <= z.Size.Y / 2 and math.abs(rel.Z) <= z.Size.Z / 2
end
local loops = {}
for id, z in zones do
	local home = Attractions.lobbyFrame(id).Position + Vector3.new(0, 3, 0)
	for _, other in zones do
		if within(other, home) then
			table.insert(loops, id)
		end
	end
end
check("nobody comes home into a way in (no loops)", #loops == 0, table.concat(loops, ", "))
local zl = zones.luxe
local floorY = zl.CFrame.Position.Y - zl.Size.Y / 2
advance(3)
stand(ava, Vector3.new(zl.CFrame.Position.X, floorY, zl.CFrame.Position.Z))
steps(3)
check("walking into the arch takes a guest in", Attractions.inside(ava) == "luxe")
advance(3)
arch.Triggered:Fire(ava)
steps(3)
check("...and home again, they stay home (the zone isn't where they arrive)", Attractions.inside(ava) == nil)
advance(3)
-- Standing in the zone on arrival doesn't count: they must walk out and in again.
stand(ava, Vector3.new(zl.CFrame.Position.X, floorY, zl.CFrame.Position.Z))
steps(3)
local entered = Attractions.inside(ava) == "luxe"
check("in again by walking in again", entered)
advance(3)
arch.Triggered:Fire(ava)
steps(2)
-- Just through the wall behind the arch (another room): nothing happens.
local behind = zl.CFrame * CFrame.new(0, 0, zl.Size.Z / 2 + 3)
stand(ava, Vector3.new(behind.Position.X, floorY, behind.Position.Z))
steps(3)
check("from the other side of the wall: nothing", Attractions.inside(ava) == nil)
-- A way in that turns a guest back (the Executive Suite outside its joining window: Build 115's
-- hourly heist), walked into: told why, once per walk-in (not every moment they stand there).
local ze = zones.executive
if ze then
	local function count()
		local n = 0
		for _, m in ava.inbox do
			if (m.op == "notice" and type(m.line) == "string" and string.find(m.line, "The Executive Suite opens at the top of every hour.", 1, true) == 1) or (m.op == "panel" and m.id == "executive") then
				n += 1
			end
		end
		return n
	end
	local before = count()
	local fy = ze.CFrame.Position.Y - ze.Size.Y / 2
	advance(3)
	stand(ava, Vector3.new(ze.CFrame.Position.X, fy, ze.CFrame.Position.Z))
	steps(6)
	check("a way in that turns a guest back, walked into: told why once (not every moment they stand there)", count() == before + 1 and Attractions.inside(ava) == nil, count() - before)
	inLounge(ava)
	steps(2)
end
-- Quitting.
inLounge(ava)
advance(3)
askAs(ava, { op = "go", id = "luxe" })
ava.Parent = nil
steps(2)
check("quitting lets go of them", Attractions.inside(ava) == nil and Luxe.runs[ava] == nil)
ava.Parent = H.PlayersService

-- (Build 122) Freeze the Guards (Robux): every guard still for two minutes, for everyone inside.
do
	local Moments = module("ServerScriptService", "Server", "Purchases", "Moments")
	local okOut, whyOut = Moments.can.freeze(ava)
	check("Build 122: Freeze the Guards is only for inside Steal a Luxe", okOut == false and string.find(whyOut or "", "inside", 1, true) ~= nil, whyOut)
	Luxe.freeze(Attractions.ctx, "Ava")
	steps(2)
	local allStill = #Luxe.guards > 0
	for _, g in Luxe.guards do
		allStill = allStill and g.state == "frozen" and g.target == nil
	end
	check("...every guard stands frozen, chasing nobody", Luxe.frozen() and allStill)
	check("...and every screen can count it down", (workspace:GetAttribute("LuxeFrozenUntil") or 0) > 0 and workspace:GetAttribute("LuxeFrozenBy") == "Ava")
	advance(121)
	steps(2)
	local back = true
	for _, g in Luxe.guards do
		back = back and g.state ~= "frozen"
	end
	check("...and after two minutes they're back on their rounds", not Luxe.frozen() and back)
end

---------------------------------------------------------------------------------------------------
-- 10. Stride: the treadmills in the Lounge
---------------------------------------------------------------------------------------------------
local plain, golden
for _, b in belts do
	if b:GetAttribute("Golden") then
		golden = b
	else
		plain = plain or b
	end
end
local Seating = module("ServerScriptService", "Server", "Seating")
stand(ben, (plain.CFrame * CFrame.new(0, 0.1, 0)).Position)
steps(10)
check("Build 122: just standing on a belt trains nothing (the E prompt does)", (page(ben).stride or 0) == 0, page(ben).stride)
stand(ben, (plain.CFrame * CFrame.new(3, 0, 0)).Position)
local onIt = Seating.run(ben, false)
check("E on a treadmill: the guest is put on its belt and runs by themselves", onIt.ok == true and ben:GetAttribute("Exercise") == "treadmill" and (ben.root.CFrame.Position - plain.CFrame.Position).Magnitude < 6, onIt.why)
steps(10)
local pts = page(ben).stride
check("running a treadmill builds Stride, about a point a second", pts > 0.8 and pts < 1.3, pts)
check("the guest's screen counts it", last(ben, "stride") ~= nil)
steps(C.stride[2] * 10)
check("enough Stride: the next level, and they're told", page(ben).stride >= C.stride[2] and last(ben, "strideUp") ~= nil and last(ben, "strideUp").level == 2)
Seating.stopRunning(ben)
check("Get off: down off the end, and the training stops", ben:GetAttribute("Exercise") == nil)
stand(ben, lobby)
local was = page(ben).stride
steps(20)
check("off the treadmill, nothing", page(ben).stride == was)
stand(ben, (golden.CFrame * CFrame.new(3, 0, 0)).Position)
local refused = Seating.run(ben, false)
check("the golden treadmill is refused to a guest without it, saying how to get it", refused.ok == false and string.find(refused.why or "", "Gems", 1, true) ~= nil and ben:GetAttribute("Exercise") == nil, refused.why)
steps(20)
check("...and it trains nothing", page(ben).stride == was)
page(ben).golden = true
check("with it, E puts them on it", Seating.run(ben, false).ok == true and ben:GetAttribute("ExerciseGolden") == true)
steps(10)
check("with it, Stride comes twice as fast", math.abs(page(ben).stride - was - 2) < 0.4, page(ben).stride - was)
Seating.stopRunning(ben)
-- Stride in the residence (and only there).
check("Stride is no faster in the house itself", ben:GetAttribute("SpeedTrained") == nil)
inLounge(ben)
advance(3)
askAs(ben, { op = "go", id = "luxe" })
local level = Plan.strideLevel(page(ben).stride, C.stride)
local expect = 1 + (level - 1) * C.stridePerLevel
check("in the residence, Stride makes them faster", level >= 2 and math.abs((ben:GetAttribute("SpeedTrained") or 1) - expect) < 1e-3, ben:GetAttribute("SpeedTrained"))
local m = Config.data.Movement
check("the walk with Stride is faster than without", Speed.resolve(false, nil, nil, nil, expect, "luxe") > Speed.resolve(false, nil, nil, nil, nil, "luxe"))
check("never past the residence's own cap", Speed.resolve(true, 3, 3, nil, 3, "luxe") == m.trainedMaxSpeed)
check("and its own cap stands for everyone without it", Speed.resolve(true, 3, 3, nil, nil, "luxe") == m.tunedMaxSpeed)
check("the residence keeps the pace its guards were set for", Speed.resolve(false, nil, nil, nil, nil, "luxe") == m.tunedWalkSpeed and Speed.resolve(true, nil, nil, nil, nil, "luxe") == m.tunedRunSpeed)
check("...while the house (drawn grander) is walked faster", Speed.resolve(false, nil, nil, nil, nil, nil) == m.walkSpeed and m.walkSpeed > m.tunedWalkSpeed and Speed.resolve(true, 3, 3, nil, nil) == m.maxSpeed)
check("...and so are the island and the Grand Ballroom", Speed.resolve(false, nil, nil, nil, nil, "island") == m.walkSpeed and Speed.resolve(false, nil, nil, nil, nil, "gala") == m.walkSpeed)
check("a bag never slows anyone below the slowest", Luxe.speedOf(Attractions.ctx, page(ben), 100) >= C.slowest * expect - 1e-6)

---------------------------------------------------------------------------------------------------
-- 11. (Build 89) The Library, the Master Bedroom, and the night staff asleep beside the pieces
---------------------------------------------------------------------------------------------------
do
	local SleepPose = module("ReplicatedStorage", "Shared", "SleepPose")
	local okPlan, odd = true, ""
	for _, d in Plan.Sleepers do
		local spot = Plan.Spots[d.spot]
		local near = if spot then (spot.at - d.at).Magnitude else math.huge
		if not spot or spot.wing ~= d.wing or Plan.wingAt(d.at) ~= d.wing or near > 10 or not (SleepPose.SEAT[d.pose] or d.pose == "bed") or not (d.call == "bell" or d.call == "guard" or d.call == "lockdown") then
			okPlan, odd = false, d.who
		end
	end
	check("eight of the night staff, each asleep beside a piece in their own wing", #Plan.Sleepers == 8 and okPlan, odd)
	check("the Codex on the librarian's desk, the jewellery box by the master's bed, each on its own plinth", Plan.Spots[45].fixed == "codex" and Plan.Spots[51].fixed == "jewelBox" and Plan.Sleepers[5].spot == 45 and Plan.Sleepers[7].spot == 51)
	local tagged = H.tagged.LuxeSleeper or {}
	local asleep = 0
	for _, m in tagged do
		if m:GetAttribute("Sleep") == "asleep" and m:GetAttribute("Pose") ~= nil then
			asleep += 1
		end
	end
	check("all of them in the residence, asleep, tagged for every screen to pose", #tagged == 8 and asleep == 8 and #Luxe.sleepers == 8, #tagged)
	local res = workspace.Attractions:FindFirstChild("StealALuxe")
	check("the Library and the Master Bedroom built, and what each one sleeps on", res ~= nil and res:FindFirstChild("Library", true) ~= nil and res:FindFirstChild("MasterBedroom", true) ~= nil and res:FindFirstChild("Bed_master", true) ~= nil and res:FindFirstChild("Bed_librarian", true) ~= nil and res:FindFirstChild("Bed_dj", true) ~= nil)
	local libPieces, bedPieces = 0, 0
	for id = 40, 51 do
		local sp = Luxe.spots[id]
		if sp and sp.piece then
			if sp.piece.wing == 7 then
				libPieces += 1
			elseif sp.piece.wing == 8 then
				bedPieces += 1
			end
		end
	end
	check("their plinths hold their own wings' pieces, the Codex and the jewellery box on theirs", libPieces == 6 and bedPieces == 6 and Luxe.spots[45].piece.id == "codex" and Luxe.spots[51].piece.id == "jewelBox", libPieces, bedPieces)

	-- (Ben in the residence, nothing lifted; the guards parked, the alarms calm.)
	steps(25)
	parkGuards()
	calm()
	local run = Luxe.runs[ben]
	run.awake = false
	local footman = Luxe.sleepers[1]
	local fd = footman.def
	standIn(ben, fd.at + Vector3.new(3, 0, 0))
	steps(20)
	check("a guest close by stirs them a little", footman.state == "asleep" and footman.stir > 0.1, footman.stir)
	steps(50)
	check("...longer, and they turn over, muttering (every screen told)", footman.state == "stirring" and footman.model:GetAttribute("Sleep") == "stirring", footman.stir)
	standIn(ben, Vector3.new(0, 0, -60))
	steps(45)
	check("left alone, they settle again", footman.state == "asleep" and footman.stir < 0.3, footman.stir)
	standIn(ben, fd.at + Vector3.new(2.5, 0, 0))
	steps(160)
	local said = last(ben, "sleeper")
	check("right beside them long enough: they wake, sit up and get up", footman.state == "awake" and footman.model:GetAttribute("Sleep") == "awake")
	check("...to an empty-handed guest they only grumble: no alarm", said ~= nil and said.grumble == true and said.name == "the footman" and Luxe.alarms[1].level == 0)
	standIn(ben, Vector3.new(0, 0, -60))
	steps(105)
	check("left alone a while, they doze off", footman.state == "dozing" and footman.model:GetAttribute("SleepFor") ~= nil)
	steps(26)
	check("...and are asleep again", footman.state == "asleep" and footman.stir == 0)

	-- A thief wakes the valet: he sends the nearest guard straight after them.
	parkGuards()
	calm()
	run.awake = true
	local valet = Luxe.sleepers[8]
	standIn(ben, valet.def.at + Vector3.new(2.5, 0, 0))
	steps(130)
	said = last(ben, "sleeper")
	local chasing = false
	for _, g in Luxe.guards do
		if g.wing == 8 and g.state == "chase" and g.target == ben then
			chasing = true
		end
	end
	check("the valet wakes to a thief: seen, the wing on Alert, a guard sent after them", valet.state == "awake" and said ~= nil and said.call == "guard" and said.sent == true and chasing and Luxe.alarms[8].level >= 1 and last(ben, "spotted").by == "the valet")
	check("...calling, for every screen (a bell over his head)", valet.model:GetAttribute("Calling") == "guard")

	-- The master of the house, woken: the Master Bedroom locked down.
	parkGuards()
	calm()
	local master = Luxe.sleepers[7]
	standIn(ben, master.def.at + Vector3.new(0, 0, 2))
	steps(260)
	said = last(ben, "sleeper")
	check("the master wakes, and locks his wing down", master.state == "awake" and said ~= nil and said.call == "lockdown" and Luxe.alarms[8].level == 2)

	-- Quiet shoes: the same wait stirs a sleeper less.
	local curator = Luxe.sleepers[2]
	local function listen(quiet)
		page(ben).quiet = quiet
		curator.stir, curator.state = 0, "asleep"
		standIn(ben, curator.def.at + Vector3.new(0, 0, 3))
		steps(30)
		local got = curator.stir
		standIn(ben, Vector3.new(0, 0, -60))
		return got
	end
	local loud = listen(1)
	local soft = listen(#C.quiet)
	page(ben).quiet = 1
	check("quiet shoes: the same wait beside a sleeper stirs them less", soft > 0 and soft < loud * 0.75, loud, soft)

	-- Lifting a piece right beside one asleep: noisy, but they sleep on, and the side job is done.
	parkGuards()
	calm()
	local chauffeur = Luxe.sleepers[4]
	chauffeur.stir, chauffeur.state = 0, "asleep"
	local spot = Luxe.spots[chauffeur.def.spot]
	if not spot.piece then
		spot.back = 0
		steps(1)
	end
	run.goals = { { id = "sleeper", done = false } }
	run.awake = false
	standIn(ben, Plan.Spots[chauffeur.def.spot].at + Vector3.new(4, 0, 0))
	holdOn(ben, spot)
	r = askAs(ben, { op = "act", id = "luxe", act = "take", n = chauffeur.def.spot })
	local job = last(ben, "objective")
	check("a lift right beside a sleeper: they stir with the noise, but sleep on", r.ok == true and chauffeur.state ~= "waking" and chauffeur.state ~= "awake" and chauffeur.stir >= 0.3, r.why, chauffeur.stir)
	check("...and the side job is done, paid", job ~= nil and job.id == "sleeper" and job.gilt == Plan.objectiveOf.sleeper.gilt)
	parkGuards()
	calm()
end

-- (Build 105) Midway Steal: a piece out of a nearby guest's bag, paid for only when it lands.
do
	local function into(g)
		if Attractions.inside(g) ~= "luxe" then
			if Attractions.inside(g) then
				askAs(g, { op = "home" })
			end
			advance(3)
			inLounge(g)
			local rr = askAs(g, { op = "go", id = "luxe" })
			check("(" .. g.Name .. " in for the Midway Steal)", rr.ok == true, rr.why)
			askAs(g, { op = "ready", id = "luxe" })
			steps(math.ceil(Config.data.Attractions.loadIn * 10) + 2)
		end
	end
	into(ava)
	into(ben)
	parkGuards()
	calm()
	local held, spent, offered = 0, 0, 0
	local kept = table.clone(Luxe.mischief)
	Luxe.mischief.held = function()
		return held
	end
	Luxe.mischief.spend = function()
		if held > 0 then
			held -= 1
			spent += 1
			return true
		end
		return false
	end
	Luxe.mischief.onSale = function()
		return true
	end
	Luxe.mischief.offer = function()
		offered += 1
		return true, nil
	end
	local va, vb = Luxe.runs[ava], Luxe.runs[ben]
	va.bag, va.giltOf, va.from = {}, {}, {}
	vb.bag, vb.giltOf, vb.from = {}, {}, {}
	local A = Plan.Arrival.Position
	standIn(ava, A)
	standIn(ben, A + Vector3.new(4, 0, 0))
	r = askAs(ava, { op = "act", id = "luxe", act = "midway", n = ben.UserId })
	check("Midway Steal: someone carrying nothing can't be robbed", r.ok == false and spent == 0 and offered == 0 and string.find(r.why, "isn't carrying") ~= nil, r.why)
	local cheap, dear = Plan.Pieces[1], Plan.Pieces[1]
	for _, p in Plan.Pieces do
		if p.worth < cheap.worth then
			cheap = p
		end
		if p.worth > dear.worth then
			dear = p
		end
	end
	vb.bag, vb.giltOf, vb.from = { cheap, dear }, { 10, 999 }, { 1, 2 }
	ben:SetAttribute("LuxeBag", 2)
	r = askAs(ava, { op = "act", id = "luxe", act = "midway", n = ben.UserId })
	check("...with none held, it opens Roblox's purchase window, and nothing moves", r.ok == false and r.prompted == true and offered == 1 and #vb.bag == 2 and #va.bag == 0)
	held = 1
	standIn(ben, A + Vector3.new(Luxe.MIDWAY.reach + 6, 0, 0))
	r = askAs(ava, { op = "act", id = "luxe", act = "midway", n = ben.UserId })
	check("...out of reach: refused, and nothing spent", r.ok == false and held == 1 and spent == 0 and #vb.bag == 2, r.why)
	r = askAs(ava, { op = "act", id = "luxe", act = "midway", n = ava.UserId })
	check("...nobody robs themselves", r.ok == false and held == 1)
	standIn(ben, A + Vector3.new(4, 0, 0))
	r = askAs(ava, { op = "act", id = "luxe", act = "midway", n = ben.UserId })
	check("in reach with one held: the finest piece moves to the thief's bag, one play spent", r.ok == true and r.piece == dear.id and spent == 1 and held == 0 and #vb.bag == 1 and vb.bag[1] == cheap and #va.bag == 1 and va.bag[1] == dear, r.why)
	check("...its plinth goes with it, and the victim keeps the rest (and its Gilt)", va.from[1] == 2 and vb.from[1] == 1 and vb.giltOf[1] == 10 and #vb.giltOf == 1)
	check("...the thief's Gilt for it is quoted afresh for them", type(r.gilt) == "number" and r.gilt > 0 and va.giltOf[1] == r.gilt)
	check("...both are told", last(ava, "notice") ~= nil and last(ava, "notice").title == "Midway Steal" and last(ben, "notice") ~= nil and last(ben, "notice").title == "Robbed mid-heist")
	steps(1)
	check("...and every screen sees who now carries what", ava:GetAttribute("LuxeBag") == 1 and ben:GetAttribute("LuxeBag") == 1)
	held = 3
	r = askAs(ben, { op = "act", id = "luxe", act = "midway", n = ava.UserId })
	check("the one robbed may steal it straight back (with a play of their own)", r.ok == true and r.piece == dear.id and held == 2 and #vb.bag == 2 and #va.bag == 0, r.why)
	local before = spent
	r = askAs(ava, { op = "act", id = "luxe", act = "midway", n = ben.UserId })
	check("a guest just robbed is safe for a while: refused, nothing spent", r.ok == false and spent == before and string.find(r.why, "safe") ~= nil, r.why)
	for k, v in kept do
		Luxe.mischief[k] = v
	end
	parkGuards()
	calm()
end

-- A malformed request.
r = askAs(ben, "go")
check("a request that isn't one is refused", type(r) == "table" and r.ok == false)
r = askAs(ben, { op = "act", id = "luxe", act = "steal everything" })
check("a request the residence doesn't know is refused", r.ok == false and r.why == "That isn't something the house does.")

H.finish()
