--!nocheck
-- (Build 115) The Executive Suite's HOURLY HEIST on the server (server/Attractions/Executive,
-- ExecutiveBuild, World/Lobbies), under Lune on a fake clock, in the house's test harness.
--
-- What this is: an AUTOMATED SIMULATION. Twenty-one harness guests (fake Player objects driven by
-- this script: they stand where they're put and ask what they're told to) go through one heist
-- together, with a twenty-first spilling into a second copy. Nothing here is a real Roblox client
-- or a real network: it checks the server's rules, not how twenty real people play.
--
--   1  the Anteroom (the lift, the Quartermaster, the heist's clock and boards)
--   2  the Stealth Toolkit (server prices, levels, never sold past its best, old gear carried over)
--   3  the schedule (joining only in the five minutes before the hour; twenty a copy; leaving the
--      lobby gives the place up)
--   4  the descent (everyone in the car together; the ride skipped only by those who've been down)
--   5  the maze: seven clues, the ten-digit code shared with everyone, each clue paid to its finders
--   6  detection: the camera meter, alarms (three levels at most), the guards (thirteen at most),
--      a tag back to the Grand Hall, the Mirror Coat
--   7  the keypad (checked here; a wrong code waits), the vault, the maze's rewards
--   8  his treasury (each guest's own, 450,000 at the live scale at most, held for, once each)
--   9  the surprise and the showdown (points, lockdowns, scans and cover, waves: eight bodyguards
--      at most, the master key to the lift)
--  10  extraction (completion, the least a heist pays, the report, home), a disconnect and rejoin
--      (nothing paid twice), the second copy running out of time
--  11  the economy, modelled: a thousand completed runs at the live scale
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/executive.luau

local H = require("./harness")
local check, run, advance = H.check, H.run, H.advance
local Vector3, CFrame = H.Vector3, H.CFrame
local module, profiles = H.module, H.profiles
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
local Plan = module("ReplicatedStorage", "Shared", "Executive")
local FortuneShared = module("ReplicatedStorage", "Shared", "Fortune")
local Attractions = module("ServerScriptService", "Server", "Attractions")
local Game = module("ServerScriptService", "Server", "Attractions", "Executive")
local Lobbies = module("ServerScriptService", "Server", "World", "Lobbies")
local C = Config.data.Attractions.executive
local SEC = Plan.Security
local R = Plan.Rewards

-- The server's clock: an hour boundary 400 seconds ahead when the test starts.
local HOUR = 3600 * 470000
local BASE = HOUR - 400 - H.now()
Game.now = function()
	return BASE + H.now()
end
local function now()
	return Game.now()
end

local workspace = H.game:GetService("Workspace")
Lobbies.build(workspace)
local guests = {}
for i = 1, 21 do
	guests[i] = H.guest("Guest" .. i, 9100 + i)
end
run(Attractions.start)

local ask = Remotes.funcs.AttractionAsk.OnServerInvoke
local function askAs(g, request)
	advance(0.4)
	local r
	run(function()
		r = ask(g, request)
	end)
	return r
end
local function act(g, a, what)
	return askAs(g, { op = "act", id = "executive", act = a, what = what })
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
	return Game.page(data(g))
end
local function stand(g, at, y)
	g.Character = g.body
	g.root.CFrame = CFrame.new(at + Vector3.new(0, y or 3, 0))
end
local inst -- copy 0, once there is one
local function standIn(g, v, y)
	stand(g, inst.origin + v, y)
end
local function member(g)
	return (Game.member(g))
end
local function flat(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function relOf(g)
	return g.root.CFrame.Position - inst.origin
end

for _, g in guests do
	data(g).gilt = 0
	data(g).gems = 0
end

---------------------------------------------------------------------------------------------------
-- 1. The Anteroom
---------------------------------------------------------------------------------------------------
do
	local kinds = {}
	for _, p in H.tagged.AttractionPrompt or {} do
		kinds[p:GetAttribute("Kind") .. ":" .. p:GetAttribute("Attraction")] = p
	end
	local veil = kinds["go:executive"] and kinds["go:executive"].Parent
	check("the lift down stands in the Midnight Room (the Executive's Anteroom)", veil ~= nil and Layout.zoneAt(veil.CFrame.Position) == "midnight")
	check("...with the Quartermaster's desk (the Stealth Toolkit)", kinds["panel:executive"] ~= nil)
	check("...and the heist's clock over the lift", H.tagged.HeistClock ~= nil and #H.tagged.HeistClock >= 1)
	check("twenty guests a heist, by Config", C.capacity == 20 and Plan.CAPACITY == 20)
	check("no invitations, no group, no line any more", C.invitePrice == nil and C.inviteHaul == nil and C.groupMost == nil)
	check("the owner's old 'invite' grants nothing (the Suite is open to everyone)", Attractions.invite(guests[1]) == false)
	check("the old revive window is gone from the Suite", Game.reviveOpen == nil and Game.revives == nil)
	check("nothing is carried as a tool any more (no stun pistol)", next(Game.carried(Attractions.ctx, guests[1])) == nil)
end

---------------------------------------------------------------------------------------------------
-- 2. The Stealth Toolkit
---------------------------------------------------------------------------------------------------
do
	local g = guests[1]
	local r = act(g, "buy", "veil")
	check("no Gilt: Insufficient Gilt, nothing given", r.ok == false and r.why == "Insufficient Gilt" and page(g).toolkit.veil == 0, r.why)
	data(g).gilt = 100000000
	r = act(g, "buy", "veil")
	check("the Shadow Veil, level 1, for exactly its price", r.ok == true and r.level == 1 and page(g).toolkit.veil == 1 and data(g).gilt == 100000000 - Plan.toolById.veil.prices[1])
	r = act(g, "buy", "veil")
	check("...level 2, for exactly its price", r.ok == true and r.level == 2 and data(g).gilt == 100000000 - Plan.toolById.veil.prices[1] - Plan.toolById.veil.prices[2])
	r = act(g, "buy", "veil")
	check("...level 3", r.ok == true and r.level == 3)
	local before = data(g).gilt
	r = act(g, "buy", "veil")
	check("never sold past its best", r.ok == false and data(g).gilt == before and page(g).toolkit.veil == 3)
	r = act(g, "buy", "pistol")
	check("only what the toolkit holds is sold", r.ok == false)
	r = askAs(g, { op = "act", id = "executive", act = "buy", what = "veil", n = 1 })
	check("a price from the screen changes nothing (the server's own price)", r.ok == false and data(g).gilt == before)
	data(g).gilt = 0
	-- Gear bought before Build 115 carries over, once: each piece a first level of its tool.
	local old = guests[2]
	data(old).attractions = data(old).attractions or {}
	data(old).attractions.executive = { kit = { disguise = true, vest = true, decoy = false }, invites = 2, wins = 3 }
	local pg = page(old)
	check("old gear: the disguise is a Shadow Veil, the vest a Mirror Coat (level 1 each)", pg.toolkit.veil == 1 and pg.toolkit.mirror == 1 and pg.toolkit.decoy == 0)
	check("...the old record kept as it was (invitations, wins, the kit itself)", pg.invites == 2 and pg.wins == 3 and pg.kit.disguise == true)
	pg.toolkit.veil = 0
	check("...and carried over only once", page(old).toolkit.veil == 0)
end

---------------------------------------------------------------------------------------------------
-- 3. The schedule: joining in the five minutes before the hour, twenty a copy
---------------------------------------------------------------------------------------------------
local function goIn(g)
	stand(g, Layout.Midnight.arrival)
	return askAs(g, { op = "go", id = "executive" })
end
do
	local r = goIn(guests[1])
	check("before joining opens: refused, with how long until it does", r.ok == false and string.find(r.why, "Joining opens in", 1, true) ~= nil, r.why)
	check("...nothing joined", Attractions.inside(guests[1]) == nil)
	advance(1)
	check("the house says when the next heist leaves (for every screen's clock)", workspace:GetAttribute("HeistStart") == HOUR and workspace:GetAttribute("HeistOpen") == false)
	advance(100 + 2)
	check("five minutes before the hour: joining is open", workspace:GetAttribute("HeistOpen") == true, now() - HOUR)
	for i = 1, 20 do
		r = goIn(guests[i])
		if r.ok ~= true then
			print("  (guest " .. i .. ": " .. tostring(r.why) .. ")")
		end
	end
	inst = Game.instances[0]
	local inside = 0
	for i = 1, 20 do
		if Attractions.inside(guests[i]) == "executive" then
			inside += 1
		end
	end
	check("twenty guests join the first copy", inside == 20 and inst.count == 20 and inst.phase == "waiting")
	check("...each waits in the lift lobby", (function()
		for i = 1, 20 do
			if Plan.where(relOf(guests[i])) ~= "lobby" then
				return false
			end
		end
		return true
	end)())
	check("...and the house shows how many are in", workspace:GetAttribute("HeistJoined") == 20)
	r = goIn(guests[21])
	check("the twenty-first: the second copy of the Suite", r.ok == true and (select(2, Game.member(guests[21]))).k == 1)
	-- Leaving the lobby gives the place up.
	advance(2.5)
	run(function()
		Attractions.home(guests[20])
	end)
	advance(0.5)
	check("leaving the lobby before it starts gives the place up", inst.count == 19 and inst.members[guests[20].UserId] == nil)
	advance(2.5)
	r = goIn(guests[20])
	check("...and it can be taken again", r.ok == true and inst.count == 20)
	check("one copy is never more than twenty", inst.count <= C.capacity)
end

---------------------------------------------------------------------------------------------------
-- 4. The descent and the Grand Hall
---------------------------------------------------------------------------------------------------
-- (The cameras and the guards are blinded until section 6 tests them: the clues are tested alone.)
local saved = { cameraRange = SEC.cameraRange, guardRange = SEC.guardRange }
SEC.cameraRange = 0
SEC.guardRange = 0
do
	advance(HOUR - now() + 0.3)
	check("at the top of the hour, everyone rides down together", inst.phase == "descent")
	check("...all twenty in the car, held still for the ride", (function()
		for i = 1, 20 do
			local g = guests[i]
			if Plan.where(relOf(g)) ~= "car" or g.root.Anchored ~= true then
				return false
			end
		end
		return true
	end)())
	check("...the car's doors shut", inst.built.doorShut.carLobby == true and inst.built.doorShut.carHall == true)
	check("joining has closed", workspace:GetAttribute("HeistOpen") == false)
	local d = last(guests[1], "descent")
	check("the ride is not skippable on a first heist", d ~= nil and d.skippable == false)
	local r = act(guests[1], "skip")
	check("...so a skip is refused", r.ok == false)
	page(guests[2]).heists = 1
	r = act(guests[2], "skip")
	check("been down before: the ride skipped, straight into the Grand Hall", r.ok == true and Plan.where(relOf(guests[2])) == "hall" and guests[2].root.Anchored == false)
	advance(Plan.Timing.descent)
	check("the doors open on the Grand Hall", inst.phase == "hall" and inst.built.doorShut.carHall == false and guests[1].root.Anchored == false)
	check("...the maze's gate still shut", inst.built.doorShut.mazeGate == true)
	advance(Plan.Timing.hall + 0.2)
	check("the maze opens", inst.phase == "maze" and inst.built.doorShut.mazeGate == false)
	check("...a guard on his round in each of the seven rooms", #inst.guards == 7)
	check("the code: ten digits, made for this heist", #inst.code == 10 and string.match(inst.code, "^%d+$") ~= nil)
	-- EXPORT=<file>: the built Suite (copy 0) as JSON for the 3D viewer (tools/view), the maze open.
	local process = require("@lune/process")
	if process.env.EXPORT then
		local Color3 = require("@lune/roblox").Color3
		local night = { ClockTime = 0.2, Brightness = 1.4, Ambient = Color3.fromRGB(34, 39, 40), OutdoorAmbient = Color3.fromRGB(66, 78, 92), ExposureCompensation = 0.35 } -- (the house's own, as tests/smoke exports it)
		require("../tools/view/export")(workspace, night, process.env.EXPORT)
	end
end

---------------------------------------------------------------------------------------------------
-- 5. The seven clues
---------------------------------------------------------------------------------------------------
local function cluePaid(g, n)
	return member(g).paid["clue" .. n] == true
end
do
	local g1, g2, g3, g4, g5 = guests[1], guests[2], guests[3], guests[4], guests[5]
	-- 1. Held at the great portrait.
	local c1 = Plan.Clues[1]
	standIn(g1, c1.at)
	advance(0.2)
	local r = act(g1, "clue", 1)
	check("a clue asked for at once (the hold not held): refused", r.ok == false and r.why == "Hold it a little longer.", r.why)
	advance(c1.hold)
	local giltBefore = data(g1).gilt
	r = act(g1, "clue", 1)
	check("held long enough: clue 1 found", r.ok == true and inst.clues[1] ~= nil)
	local msg = last(g5, "clue")
	check("...its digits on everyone's screen (shared), with who found it", msg ~= nil and msg.n == 1 and msg.digits == string.sub(inst.code, 1, 2) and msg.by == "Guest1")
	check("...paid to its finder alone", cluePaid(g1, 1) and not cluePaid(g5, 1) and data(g1).gilt - giltBefore == Plan.scaled(R.clue))
	r = act(g2, "clue", 1)
	check("...and not found twice", r.ok == false and string.find(r.why, "Already found", 1, true) ~= nil)
	-- 2. The terminal: held out of sight.
	local c2 = Plan.Clues[2]
	standIn(g2, c2.at)
	advance(c2.hold)
	member(g2).lastSeen = now() - 1
	r = act(g2, "clue", 2)
	check("the terminal, with a camera on you within its hold: the connection breaks", r.ok == false and string.find(r.why, "camera saw you", 1, true) ~= nil, r.why)
	member(g2).lastSeen = -math.huge
	r = act(g2, "clue", 2)
	check("...out of sight: clue 2", r.ok == true and inst.clues[2] ~= nil)
	-- 3. The high plinth: the floor beneath doesn't count.
	local c3 = Plan.Clues[3]
	standIn(g3, Vector3.new(c3.at.X, 0, c3.at.Z))
	advance(c3.seconds + 1)
	check("under the high plinth, on the floor: nothing", inst.clues[3] == nil)
	standIn(g3, c3.at)
	advance(c3.seconds + 0.3)
	check("up on it for its seconds: clue 3", inst.clues[3] ~= nil and cluePaid(g3, 3))
	-- 4. Three valves, any order, any hands.
	local c4 = Plan.Clues[4]
	standIn(g4, c4.parts[1])
	r = act(g4, "valve", 1)
	standIn(g5, c4.parts[2])
	r = act(g5, "valve", 2)
	check("two valves of three: not yet", inst.clues[4] == nil and last(guests[9], "valve").open == 2)
	standIn(g4, c4.parts[3])
	r = act(g4, "valve", 3)
	check("the third: clue 4, paid to everyone who turned one", inst.clues[4] ~= nil and cluePaid(g4, 4) and cluePaid(g5, 4) and not cluePaid(guests[6], 4))
	-- 5. The telescope.
	local c5 = Plan.Clues[5]
	standIn(g5, c5.at)
	advance(c5.hold)
	r = act(g5, "clue", 5)
	check("the telescope held: clue 5", r.ok == true and inst.clues[5] ~= nil)
	-- 6. The ticker: a full cycle at the mark.
	local c6 = Plan.Clues[6]
	standIn(guests[6], c6.at + Vector3.new(3, 0, 0))
	advance(c6.seconds + 0.3)
	check("at the ticker for its seconds: clue 6", inst.clues[6] ~= nil and cluePaid(guests[6], 6))
	-- 7. The ledgers: the right one is chosen each heist.
	local c7 = Plan.Clues[7]
	local wrong = (inst.ledgerRight % #c7.parts) + 1
	standIn(guests[7], c7.parts[wrong])
	r = act(guests[7], "ledger", wrong)
	check("a wrong ledger: a blank spine, nothing worse", r.ok == false and string.find(r.why, "blank", 1, true) ~= nil and inst.clues[7] == nil)
	standIn(guests[7], c7.parts[inst.ledgerRight])
	advance(1.1)
	r = act(guests[7], "ledger", inst.ledgerRight)
	check("the right one: clue 7", r.ok == true and inst.clues[7] ~= nil)
	msg = last(guests[15], "clue")
	check("all seven: the whole code on everyone's tracker, and the keypad's ready", msg.ready == true and msg.partial == inst.code)
	check("a clue's digits only ever go to the heist that made them", last(guests[21], "clue") == nil)
end

---------------------------------------------------------------------------------------------------
-- 6. Detection: the cameras, the alarm, the guards
---------------------------------------------------------------------------------------------------
do
	-- (Everyone who found a clue back to the Grand Hall, out of the cameras' rooms.)
	for i = 1, 20 do
		if i ~= 8 then
			standIn(guests[i], Plan.HallCheckpoint + Vector3.new((i % 5) * 4 - 8, 0, math.floor(i / 5) * 4))
		end
	end
	advance(0.2)
	SEC.cameraRange = saved.cameraRange
	local g = guests[8]
	local cam = Plan.Cameras[1]
	local function inTheLight(seconds, untilAlarm)
		local t = 0
		local alarms = member(g).alarms
		while t < seconds and not (untilAlarm and member(g).alarms > alarms) do
			local look = Plan.cameraLook(cam, now())
			standIn(g, Vector3.new(cam.at.X, 0, cam.at.Z) + look * 9)
			advance(0.1)
			t += 0.1
		end
	end
	inTheLight(1)
	check("in a camera's light: the meter fills", member(g).meter > 0.2 and member(g).meter < 1, member(g).meter)
	standIn(g, Vector3.new(-30, 0, -278))
	local was = member(g).meter
	advance(1)
	check("out of it: it drains", member(g).meter < was)
	inTheLight(SEC.noticeSeconds + 0.5, true)
	check("full: an alarm, level 1, two more guards", inst.alarm == 1 and #inst.guards == 9 and last(guests[14], "alarm").level == 1)
	check("...the meter of whoever set it off drops back", member(g).meter < 0.5 and member(g).alarms == 1)
	for _ = 1, 3 do
		inTheLight(SEC.noticeSeconds + 0.5, true)
	end
	check("the alarm rises no higher than three", inst.alarm == 3 and member(g).alarms == 4)
	check("...and never more than thirteen guards in the maze", #inst.guards <= Plan.MAX_MAZE_GUARDS and #inst.guards == 13)
	standIn(g, Vector3.new(-30, 0, -278))
	advance(SEC.alarmDecay + 0.3)
	check("an alarm calms after a while without another (and two guards go)", inst.alarm == 2 and #inst.guards == 11)
	-- The Shadow Veil: slower to notice.
	local plain = member(g)
	plain.toolkit.veil = 0
	plain.meter = 0
	inTheLight(1)
	local without = plain.meter
	plain.meter = 0
	plain.toolkit.veil = 3
	inTheLight(1)
	check("the Shadow Veil: the light fills the meter more slowly", plain.meter < without * 0.7, { without, plain.meter })
	plain.toolkit.veil = 0
	plain.meter = 0
	standIn(g, Vector3.new(-30, 0, -278))
	SEC.cameraRange = 0
	-- A guard who sees you chases; a tag is a walk back to the Grand Hall, nothing worse.
	SEC.guardRange = saved.guardRange
	local guard = inst.guards[1]
	local gp = guard.root.CFrame.Position - inst.origin
	local victim = guests[9]
	standIn(victim, Vector3.new(gp.X, 0, gp.Z) + guard.facing * 2)
	advance(0.3)
	check("seen by a guard close by: tagged", member(victim).tags == 1 and last(victim, "tagged") ~= nil and last(victim, "tagged").where == "hall")
	check("...back at the Grand Hall's checkpoint, held a moment", flat(relOf(victim), Plan.HallCheckpoint) < 1 and victim.root.Anchored == true)
	advance(SEC.tagHold + 0.3)
	check("...then free to go again (never knocked out)", victim.root.Anchored == false and Attractions.inside(victim) == "executive")
	-- The Mirror Coat shrugs a tag off.
	local coat = guests[10]
	member(coat).mirrorLeft = 1
	gp = guard.root.CFrame.Position - inst.origin
	standIn(coat, Vector3.new(gp.X, 0, gp.Z) + guard.facing * 2)
	local at = relOf(coat)
	advance(0.3)
	check("the Mirror Coat: a tag shrugged off, once", member(coat).tags == 0 and member(coat).mirrorLeft == 0 and last(coat, "shrugged") ~= nil and flat(relOf(coat), at) < 0.5)
	standIn(coat, Vector3.new(-30, 0, -278))
	SEC.guardRange = 0
end

---------------------------------------------------------------------------------------------------
-- 7. The keypad and the vault
---------------------------------------------------------------------------------------------------
do
	local g = guests[11]
	standIn(g, Vector3.new(0, 0, -150))
	local r = act(g, "keypad", 1)
	check("the keypad, from down the corridor: closer", r.ok == false and r.why == "Closer.")
	standIn(g, Plan.Keypads[1] + Vector3.new(0, 0, 2))
	r = act(g, "keypad", 1)
	check("at the keypad: the screen gets the code as far as it's known (all of it, now)", r.ok == true and r.send.op == "keypad" and r.send.partial == inst.code)
	local wrongCode = string.sub(inst.code, 1, 9) .. tostring((tonumber(string.sub(inst.code, 10)) + 1) % 10)
	r = act(g, "code", wrongCode)
	check("a wrong code: Incorrect", r.ok == false and r.why == "Incorrect" and inst.phase == "maze")
	r = act(g, "code", inst.code)
	check("...and a moment's wait before the next try", r.ok == false and r.why == "One moment.")
	r = act(g, "code", "12345")
	advance(Plan.KEYPAD_COOLDOWN)
	r = act(g, "code", "12345")
	check("not ten digits: refused", r.ok == false and r.why == "Ten digits.")
	advance(Plan.KEYPAD_COOLDOWN)
	r = act(g, "code", inst.code)
	check("the right code: the vault opens", r.ok == true and r.opened == true and inst.phase == "treasure" and inst.built.doorShut.vault == false)
	check("...the maze's guards gone", #inst.guards == 0)
	check("...everyone who played the maze is paid for the vault", member(guests[1]).paid.vault == true and member(guests[11]).paid.vault == true)
	check("...a quiet run paid (no alarm of theirs), not to the one who set four off", member(guests[1]).paid.quiet == true and member(guests[8]).paid.quiet ~= true)
	check("...a guest who never left the car isn't paid for a maze they didn't play", member(guests[16]).paid.vault ~= true)
	check("...and the maze's quickness bonus, in full this quickly", member(guests[1]).ledger.maze >= Plan.scaled(R.clue + R.vault + R.quiet + R.mazeFast))
end

---------------------------------------------------------------------------------------------------
-- 8. His treasury
---------------------------------------------------------------------------------------------------
do
	local g = guests[1]
	local t1 = Plan.Treasures[1]
	standIn(g, t1.at)
	advance(0.15)
	local r = act(g, "treasure", t1.id)
	check("a piece taken at once (its hold not held): refused", r.ok == false and r.why == "Hold it a little longer.", r.why)
	local before = member(g).ledger.treasure
	for _, t in Plan.Treasures do
		standIn(g, t.at)
		advance(t.hold * 0.8 + 0.15)
		r = act(g, "treasure", t.id)
		if r.ok ~= true then
			print("  (" .. t.id .. ": " .. tostring(r.why) .. ")")
		end
	end
	check("every piece of his treasury, taken by one guest", member(g).ledger.treasure - before == Plan.treasureMost())
	r = act(g, "treasure", t1.id)
	check("...each once", r.ok == false and r.why == "You've taken this one.")
	standIn(guests[2], t1.at)
	advance(t1.hold)
	r = act(guests[2], "treasure", t1.id)
	check("another guest takes the same piece for themselves (nobody loses what another takes)", r.ok == true and r.send.gilt == Plan.scaled(t1.value))
	standIn(guests[12], Plan.treasureById.piano.at)
	advance(1.2)
	r = act(guests[12], "treasure", "piano")
	check("the smallest piece, for the guest who'll do little else", r.ok == true)
	-- The cap at the live scale.
	local scale = Config.data.Gilt.payoutScale
	Config.data.Gilt.payoutScale = 10
	check("his treasury pays a guest 900,000 Gilt at most at the live scale (Build 118: doubled)", Plan.treasureMost() == 900000)
	check("...the Executive pays twice the base payout scale, and clearly the most (Config.Gilt.gameScale.executive)", Plan.scale() == FortuneShared.scale() * 2 and Plan.scaled(R.cap) == 2000000)
	Config.data.Gilt.payoutScale = scale
	check("...and the guest's own screen is told only what was paid", last(g, "paid") ~= nil and last(g, "paid").total == member(g).total)
	local waited = 0
	while inst.phase == "treasure" and waited < Plan.Timing.treasure + 1 do
		advance(0.5)
		waited += 0.5
	end
	check("time's up in the treasury: make for the lift", inst.phase == "toLift" and last(guests[3], "toLift") ~= nil)
	r = act(guests[3], "treasure", "globe")
	check("...nothing more taken from it", r.ok == false)
end

---------------------------------------------------------------------------------------------------
-- 9. The surprise and the showdown
---------------------------------------------------------------------------------------------------
local walk = Game.walk
Game.walk = function() end -- (his bodyguards and he himself stand still unless a test moves them)
do
	for i = 1, 20 do
		standIn(guests[i], Plan.LiftCall + Vector3.new((i % 5) * 2 - 4, 0, -10 - math.floor(i / 5) * 2))
	end
	advance(0.3)
	check("at the lift: the Executive steps out of it (the surprise)", inst.phase == "surprise" and inst.boss ~= nil and last(guests[4], "surprise") ~= nil)
	check("...everyone held still for it", guests[4].root.Anchored == true)
	check("...his line", last(guests[4], "surprise").line == Plan.Lines.surprise)
	advance(Plan.Timing.surprise + 0.2)
	check("the showdown begins, everyone back in the Suite and free", inst.phase == "showdown" and Plan.where(relOf(guests[4])) == "suite" and guests[4].root.Anchored == false)
	inst.nextScan = math.huge
	inst.nextLock = math.huge
	local bossAt = Vector3.new(0, 0, 40)
	inst.boss.root.CFrame = CFrame.new(inst.origin + bossAt + Vector3.new(0, 3, 0))
	-- Everyone out of the way, by the windows.
	for i = 1, 20 do
		standIn(guests[i], Vector3.new(60, 0, 100 - i))
	end
	advance(0.2)
	-- A scan: wound up, then everyone in the beam not behind his furniture is tagged.
	local open, hidden = guests[13], guests[14]
	standIn(open, Vector3.new(-4, 0, 48))
	standIn(hidden, Vector3.new(-13, 0, 62))
	local dir = (Vector3.new(-13, 0, 62) - bossAt).Unit
	inst.scan = { state = "windup", fireAt = now() + Plan.SCAN_WINDUP, dir = dir, from = bossAt }
	advance(Plan.SCAN_WINDUP + 0.2)
	check("his scan: the guest in the open is tagged back to the Suite's entrance", member(open).showTags == 1 and flat(relOf(open), Plan.SuiteEntry) < 1)
	check("...the one behind the piano isn't (cover)", member(hidden).showTags == 0 and member(hidden).dodged == 1)
	check("...and nobody is ever knocked out", Attractions.inside(open) == "executive")
	inst.nextScan = math.huge
	advance(SEC.tagHold + 0.2)
	-- A lockdown: a quarter warned, then shut; its point can't be taken meanwhile.
	inst.nextLock = now()
	advance(0.2)
	local q = inst.lock and inst.lock.quarter
	check("a lockdown is warned first", inst.lock ~= nil and inst.lock.state == "warn" and last(guests[1], "lockdown").state == "warn")
	advance(Plan.LOCKDOWN_WARN + 0.2)
	check("...then the quarter is shut", inst.lock.state == "locked" and inst.built.locks[q].Transparency < 1)
	local pt
	for _, p in Plan.Points do
		if Plan.quarterOf(p.at) == q then
			pt = p
		end
	end
	standIn(guests[1], pt.at)
	advance(3)
	check("...its point doesn't move while it's shut", inst.points[pt.id].progress == 0)
	standIn(guests[1], Vector3.new(60, 0, 99))
	advance(Plan.LOCKDOWN_SECONDS)
	check("...then it opens again", inst.lock == nil and inst.built.locks[q].Transparency == 1)
	inst.nextLock = math.huge
	standIn(guests[1], Vector3.new(60, 0, 99))
	-- The points: one guest alone, then three together (faster), each paid for their part.
	local A, B = Plan.Points[1], Plan.Points[2]
	standIn(guests[1], A.at)
	standIn(guests[15], A.at + Vector3.new(A.radius + 4, 0, 0))
	advance(Plan.CAPTURE_SECONDS * 0.5)
	check("one guest in a ring: half taken in half the time", math.abs(inst.points.A.progress - 0.5) < 0.06, inst.points.A.progress)
	standIn(guests[15], A.at + Vector3.new(1, 0, 0))
	advance(1.2)
	standIn(guests[15], Vector3.new(60, 0, 85))
	advance(Plan.CAPTURE_SECONDS)
	check("the Study taken; paid to the guest who held it", inst.points.A.taken == true and member(guests[1]).paid.pointA == true)
	check("...not to one who stood in it for a second", member(guests[15]).paid.pointA ~= true)
	local t0 = now()
	for _, i in { 3, 4, 5 } do
		standIn(guests[i], B.at + Vector3.new(i - 4, 0, 0))
	end
	while not inst.points.B.taken and now() - t0 < 10 do
		advance(0.1)
	end
	check("three in a ring take it twice as fast", inst.points.B.taken and now() - t0 <= Plan.CAPTURE_SECONDS / 2 + 0.4, now() - t0)
	check("...each of them paid", member(guests[3]).paid.pointB and member(guests[4]).paid.pointB and member(guests[5]).paid.pointB)
	for _, p in { Plan.Points[3], Plan.Points[4] } do
		standIn(guests[6], p.at)
		standIn(guests[7], p.at + Vector3.new(1, 0, 0))
		advance(Plan.CAPTURE_SECONDS * 0.7)
	end
	check("all four taken: the master key on his desk", inst.key.state == "desk" and inst.built.keyPrompt.Enabled == true)
	-- The bodyguards: four waves of two, ninety seconds apart; never more than eight.
	local seen = 0
	while now() - inst.showAt < 10 + 3 * Plan.WAVE_GAP + 2 do
		advance(1)
		local n = 0
		for _, a in inst.guards do
			if a.kind == "bodyguard" then
				n += 1
			end
		end
		seen = math.max(seen, n)
	end
	check("four waves of two bodyguards", inst.waves == 4 and seen == 8 and last(guests[2], "wave").n == 4)
	advance(Plan.WAVE_GAP + 1)
	check("...and never a fifth (eight at most)", inst.waves == 4 and #inst.guards == 8)
	check("his sharpness follows how the group does (between 0.8 and 1.2)", inst.diff >= 0.8 and inst.diff <= 1.2, inst.diff)
	-- The key to the lift.
	local carrier = guests[1]
	standIn(carrier, Plan.KeyAt)
	local r = act(carrier, "key")
	check("the master key taken from his desk", r.ok == true and inst.key.state == "carried" and inst.key.carrier == carrier.UserId)
	standIn(carrier, Plan.LiftCall)
	advance(0.3)
	check("brought to the lift: he's beaten", inst.phase == "won" and member(carrier).paid.key == true and last(guests[9], "won").line == Plan.Lines.beaten)
	check("...his last line as he runs for the door", last(guests[9], "won").exit == Plan.Lines.exit)
	check("...not tagged in the showdown, and playing: paid for it", member(guests[3]).paid.untagged == true and member(guests[13]).paid.untagged ~= true)
	check("...the bodyguards gone, the lift's doors open", #inst.guards == 0 and inst.built.doorShut.lift == false)
	advance(Plan.Timing.exitRun + 0.2)
	check("he's gone out of his private exit; the lift waits", inst.boss == nil and inst.phase == "extract")
end
Game.walk = walk

---------------------------------------------------------------------------------------------------
-- 10. Extraction, the report, a disconnect and a rejoin, the second copy
---------------------------------------------------------------------------------------------------
do
	-- A disconnect: gone, and back again before the lift.
	local gone = guests[17]
	local paidBefore = member(gone).total
	local giltBefore = data(gone).gilt
	gone.Parent = nil
	advance(0.5)
	check("a guest who drops out keeps their place (and everything they were paid)", inst.members[gone.UserId] ~= nil and member(gone).player == nil and member(gone).total == paidBefore)
	gone.Parent = H.PlayersService
	advance(2.5)
	local r = goIn(gone)
	check("...and back in, at the Suite's checkpoint", r.ok == true and Plan.where(relOf(gone)) == "suite")
	check("...nothing paid twice", data(gone).gilt == giltBefore)
	-- Into the lift.
	local g = guests[1]
	local before = data(g).gilt
	standIn(g, Vector3.new(0, 0, 118))
	advance(0.3)
	local res = last(g, "results")
	check("into the lift: completion and extraction paid, and the report", member(g).paid.complete and member(g).paid.extract and res ~= nil and res.outcome == "complete")
	check("...its total is exactly what they were paid, category by category", res.total == member(g).total and res.ledger.maze + res.ledger.treasure + res.ledger.showdown + res.ledger.extract == res.total)
	check("...the last of it reached their Gilt", data(g).gilt - before == Plan.scaled(R.complete + R.extract))
	check("...with the run's figures and no kills (nobody is hurt in this heist)", res.stats.clues == 1 and res.stats.treasures == 14 and res.stats.kills == nil and res.stats.tagged ~= nil)
	check("...a rating", res.rating ~= nil and res.ratingName ~= nil)
	check("...within the most a heist pays", res.total <= Plan.scaled(R.cap))
	check("their record: a heist, a win, their best", page(g).heists == 1 and page(g).wins == 1 and page(g).bestHeist == res.total)
	-- A guest who did nothing at all.
	local idle = guests[16]
	standIn(idle, Vector3.new(2, 0, 118))
	advance(0.3)
	check("a guest who did nothing: a quarter of the completion, the extraction, nothing more", member(idle).total == Plan.scaled(math.floor(R.complete * R.idleComplete) + R.extract))
	-- A guest who took part but little: never less than the least.
	local little = guests[12]
	standIn(little, Vector3.new(-2, 0, 118))
	advance(0.3)
	check("a guest who took part, even a little: never less than the least a heist pays", member(little).total >= Plan.scaled(R.least), member(little).total)
	local scale = Config.data.Gilt.payoutScale
	Config.data.Gilt.payoutScale = 10
	check("...which is 200,000 Gilt at the live scale (Build 118: the Executive pays twice the base)", Plan.scaled(R.least) == 200000)
	Config.data.Gilt.payoutScale = scale
	-- Skipping the report changes nothing.
	local held = data(g).gilt
	r = act(g, "skip")
	advance(0.3)
	check("the report skipped: home, the Gilt already theirs", r.ok == true and Attractions.inside(g) == nil and data(g).gilt == held)
	-- The rest walk in; those who don't are shown what they were paid when time runs out.
	for i = 2, 15 do
		standIn(guests[i], Vector3.new((i % 4) * 3 - 5, 0, 114 + (i % 3) * 3))
	end
	advance(0.3)
	advance(Plan.Timing.extract)
	local late = last(guests[18], "results")
	check("time's up at the lift: those still out are shown what they were paid (outcome late)", late ~= nil and late.outcome == "late" and member(guests[18]).paid.complete ~= true)
	advance(Plan.Timing.results + 1)
	check("everyone is sent home after their report", (function()
		for i = 1, 20 do
			if Attractions.inside(guests[i]) ~= nil then
				return false
			end
		end
		return true
	end)())
	-- Every guest: their Gilt went up by exactly what their report says, never past the cap.
	local exact = true
	local over = false
	for i = 1, 20 do
		local m = inst.members[guests[i].UserId]
		if m.results and m.results.total ~= m.total then
			exact = false
		end
		if m.total > Plan.scaled(R.cap) then
			over = true
		end
	end
	check("every report matches what was paid; nobody past the cap", exact and not over)
	-- The second copy, alone: out of time in the maze.
	local solo = select(2, Game.member(guests[21]))
	check("the second copy ran its own heist", solo.phase == "maze" or solo.phase == "hall")
	-- (Build 133) A slow group's tips from the inside: at half, seven tenths and seventeen twentieths
	-- of the maze's time, the lowest clue nobody has found, on every screen, paid to nobody.
	if solo.phase == "hall" then
		solo.phaseEnds = now()
		advance(0.3)
	end
	local function found()
		local n = 0
		for _ in solo.clues do
			n += 1
		end
		return n
	end
	local function tipsSeen()
		local n = 0
		for _, m in guests[21].inbox do
			if m.op == "clue" and m.tip == true and m.by == Plan.TIP_BY then
				n += 1
			end
		end
		return n
	end
	local late = now() - solo.mazeAt
	check("(the second copy's guest, alone and slow: deep into the maze)", solo.phase == "maze" and late >= Plan.Timing.maze * Plan.Tips[#Plan.Tips])
	check("a slow group gets three tips from the inside, each one clue nobody had found", solo.tips == #Plan.Tips and tipsSeen() == #Plan.Tips)
	local unpaid = true
	for n, c in solo.clues do
		if c.by == Plan.TIP_BY and (member(guests[21]).paid["clue" .. n] or member(guests[21]).clues[n]) then
			unpaid = false
		end
	end
	check("...paid to nobody, and never the whole code", unpaid and found() < #Plan.Clues)
	-- The same maze from the start: no tip while there's time, then one at a time.
	solo.clues = {}
	solo.tips = 0
	solo.mazeAt = now() - 10
	solo.phaseEnds = now() + Plan.Timing.maze - 10
	advance(1)
	check("a fresh maze: no tip while there's time", solo.tips == 0 and found() == 0)
	solo.mazeAt = now() - Plan.Timing.maze * Plan.Tips[1] - 1
	advance(0.3)
	local tip = last(guests[21], "clue")
	check("half its time gone: a tip gives the lowest clue nobody found", solo.tips == 1 and found() == 1 and solo.clues[1] ~= nil and solo.clues[1].by == Plan.TIP_BY and tip ~= nil and tip.n == 1 and tip.tip == true)
	advance(2)
	check("...and just the one until the next share of the time", solo.tips == 1 and found() == 1)
	check("tipClue: the lowest clue not found, nothing once the code is complete", Plan.tipClue({ [1] = true, [3] = true }) == 2 and Plan.tipClue({ true, true, true, true, true, true, true }) == nil)
	solo.phaseEnds = now()
	advance(0.3)
	local fail = last(guests[21], "results")
	check("out of time in the maze: the heist ends there, and the report says so", fail ~= nil and fail.outcome == "failed")
	advance(Plan.Timing.results + 3)
	check("...and home", Attractions.inside(guests[21]) == nil and solo.phase == "idle")
	-- Back to idle: the next hour's heist can be joined.
	check("after it, the copy is free for the next hour", inst.phase == "idle" or inst.phase == "ending")
end

---------------------------------------------------------------------------------------------------
-- 11. The economy, modelled (not real players): a thousand completed runs at the live scale
---------------------------------------------------------------------------------------------------
do
	-- Each guest gets a skill (0..1); the heist's own pace is shared. The model follows the server's
	-- rules (the same figures, paid by the same keys); the behaviour is assumed, not measured.
	local seed = 115
	local rng = {}
	function rng:NextNumber(a, b)
		seed = (seed * 1103515245 + 12345) % 2147483648
		local f = seed / 2147483648
		return if a then a + (b - a) * f else f
	end
	function rng:NextInteger(a, b)
		return math.min(b, a + math.floor(self:NextNumber() * (b - a + 1)))
	end
	local scale = 10
	local function S(x)
		return math.floor(x * scale + 0.5)
	end
	local totals = {}
	local least, most, sum, n = math.huge, 0, 0, 0
	for heist = 1, 50 do
		local mazeTime = rng:NextNumber(300, 700)
		local showTime = rng:NextNumber(200, 420)
		local keyHolder = rng:NextInteger(1, 20)
		for guest = 1, 20 do
			local u = rng:NextNumber()
			local total = 0
			total += S(R.clue) * math.clamp(math.floor(u * 2.2 + rng:NextNumber() * 0.8), 0, 3)
			total += S(R.vault)
			if rng:NextNumber() < 0.4 + 0.5 * u then
				total += S(R.quiet)
			end
			total += S(Plan.fastBonus(R.mazeFast, mazeTime, R.mazeFastFrom, R.mazeFastTo))
			local share = math.clamp(0.25 + 0.65 * u + (rng:NextNumber() - 0.5) * 0.2, 0.05, 1)
			total += math.floor(Plan.TREASURE_BASE * share) * scale
			for _ = 1, 4 do
				if rng:NextNumber() < 0.3 + 0.4 * u then
					total += S(R.point)
				end
			end
			if guest == keyHolder then
				total += S(R.key)
			end
			if rng:NextNumber() < 0.3 + 0.5 * u then
				total += S(R.untagged)
			end
			total += S(Plan.fastBonus(R.showdownFast, showTime, R.showFastFrom, R.showFastTo))
			total += S(R.complete) + S(R.extract)
			total = math.max(total, S(R.least))
			total = math.min(total, S(R.cap))
			table.insert(totals, total)
			least = math.min(least, total)
			most = math.max(most, total)
			sum += total
			n += 1
			local _ = heist
		end
	end
	local average = sum / n
	print(string.format("  (modelled: %d completed runs, average %d, least %d, most %d Gilt)", n, math.floor(average), least, most))
	check("modelled completed runs average about 550,000 Gilt at the live scale", average >= 500000 and average <= 600000, average)
	check("...none below 100,000 (a guest who took part and got out)", least >= 100000)
	check("...none above 1,000,000", most <= 1000000)
	local everything = 0
	for k, v in R do
		if k ~= "cap" and k ~= "least" and k ~= "idleComplete" and k ~= "mazeFastFrom" and k ~= "mazeFastTo" and k ~= "showFastFrom" and k ~= "showFastTo" then
			everything += if k == "clue" then v * 7 elseif k == "point" then v * 4 else v
		end
	end
	everything += Plan.TREASURE_BASE
	check("every reward added up, all seven clues and all four points to one guest, stays under the cap", everything <= R.cap, everything)
end

-- (Build 122) Open the Executive Suite (Robux): a heist now, between the hours, its lift two
-- minutes away; and the room's count is out of one heist's twenty.
do
	local was = Game.now
	local mid = HOUR + 3600 * 10 + 1800
	Game.now = function()
		return mid
	end
	local can = Game.canOpenNow()
	check("Build 122: between heists, one can be opened now", can == true)
	check("...opened, joining is open at once and the lift goes down in two minutes", Game.openNow("Ada") == true and Game.schedule().open == true and math.abs(Game.schedule().startsIn - 120) < 1)
	local again, why = Game.canOpenNow()
	check("...and not a second time while it's opening", again == false and type(why) == "string")
	run(function()
		Game.step(Attractions.ctx, 0.1)
	end)
	check("...the room counts out of one heist's twenty (it said sixty)", workspace:GetAttribute("HeistCapacity") == 20, workspace:GetAttribute("HeistCapacity"))
	Game.now = was
end

SEC.cameraRange = saved.cameraRange
SEC.guardRange = saved.guardRange
H.finish()
