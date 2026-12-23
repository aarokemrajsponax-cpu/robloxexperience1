--!nocheck
-- (Build 150) The Luxe Row: vaults, the runway, income, collecting, locks, stealing and tagging,
-- selling, plinths, saving and the time away, rivals, and the Residence's haul coming home.
local H = require("./harness")
local check, run, advance = H.check, H.run, H.advance
local Vector3, CFrame = H.Vector3, H.CFrame
local module, profiles = H.module, H.profiles
local Remotes = H.Remotes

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

local AttractionList = module("ReplicatedStorage", "Shared", "Attractions")
local LuxeRow = module("ReplicatedStorage", "Shared", "LuxeRow")
local Plan = module("ReplicatedStorage", "Shared", "Luxe")
local Attractions = module("ServerScriptService", "Server", "Attractions")
local Row = module("ServerScriptService", "Server", "Attractions", "Row")
local Luxe = module("ServerScriptService", "Server", "Attractions", "Luxe")
local Lobbies = module("ServerScriptService", "Server", "World", "Lobbies")
local Herald = module("ServerScriptService", "Server", "Herald")

local tallies = {}
Attractions.tally = function(p, stat, n)
	tallies[p.UserId .. ":" .. stat] = (tallies[p.UserId .. ":" .. stat] or 0) + n
end
Attractions.award = function() end

---------------------------------------------------------------------------------------------------
-- 1. The plan
---------------------------------------------------------------------------------------------------
do
	local total = 0
	for _, o in LuxeRow.Odds do
		total += o.weight
	end
	check("the runway's odds add up to 100", math.abs(total - 100) < 1e-6)
	-- The board's odds are exactly what's rolled: an even sweep of the roll lands in proportion.
	local counts = {}
	local N = 100000
	for k = 0, N - 1 do
		local item = LuxeRow.roll((k + 0.5) / N, 0.5, 0.5)
		local r = Plan.byId[item.id].rarity
		counts[r] = (counts[r] or 0) + 1
	end
	local fair = true
	for _, o in LuxeRow.Odds do
		if math.abs((counts[o.rarity] or 0) / N * 100 - o.weight) > 0.01 then
			fair = false
		end
	end
	check("an even sweep of rolls lands on each rarity exactly as often as the odds board says", fair)
	local every = true
	for _, o in LuxeRow.Odds do
		if #LuxeRow.byRarity[o.rarity] == 0 then
			every = false
		end
	end
	check("every rarity on the board has pieces to bring", every)
	check("Gold: shown at its chance, and it never rolls on a high third roll", not LuxeRow.roll(0.1, 0.1, 0.5).gold and LuxeRow.roll(0.1, 0.1, 0).gold == true)
	-- The rarer, the longer a piece takes to pay for itself (the ladder up).
	local paybacks = {}
	for _, o in LuxeRow.Odds do
		local worst = 0
		for _, p in LuxeRow.byRarity[o.rarity] do
			worst = math.max(worst, LuxeRow.price(p.id) / LuxeRow.income(p.id))
		end
		table.insert(paybacks, worst)
	end
	local rising = true
	for k = 2, #paybacks do
		if paybacks[k] <= paybacks[k - 1] * 0.7 then
			rising = false
		end
	end
	check("the rarer the piece, the longer it takes to pay for itself (roughly)", rising)
	check("a Common pays for itself in a few minutes at most", LuxeRow.price("pearls") / LuxeRow.income("pearls") < 240)
	check("a Gold piece earns and costs more", LuxeRow.income("pearls", true) > LuxeRow.income("pearls") and LuxeRow.price("pearls", true) > LuxeRow.price("pearls"))
	check("selling pays half the price back", LuxeRow.sellPrice("tiara") == math.floor(LuxeRow.price("tiara") * 0.5 + 0.5))
	check("plinths: 8 to start, 16 at most, each pair dearer", LuxeRow.plinthPrice(8) and LuxeRow.plinthPrice(10) > LuxeRow.plinthPrice(8) and LuxeRow.plinthPrice(16) == nil)
	-- The gallery: no vault overlaps another, and everything a vault has stands inside it.
	local apart, inside = true, true
	for i = 1, LuxeRow.VAULTS do
		local a = LuxeRow.vault(i)
		for j = i + 1, LuxeRow.VAULTS do
			local b = LuxeRow.vault(j)
			if a.minX < b.maxX and b.minX < a.maxX and a.minZ < b.maxZ and b.minZ < a.maxZ then
				apart = false
			end
		end
		for slot = 1, LuxeRow.PLINTHS_MAX do
			if LuxeRow.vaultAt(LuxeRow.plinth(i, slot) + Vector3.new(0, 3, 0)) ~= i then
				inside = false
			end
		end
		if LuxeRow.vaultAt(LuxeRow.collectPad(i) + Vector3.new(0, 3, 0)) ~= i or LuxeRow.vaultAt(LuxeRow.lockPlate(i) + Vector3.new(0, 3, 0)) ~= i or LuxeRow.vaultAt(LuxeRow.arrival(i).Position + Vector3.new(0, 3, 0)) ~= i then
			inside = false
		end
	end
	check("twelve vaults, none overlapping another", apart)
	check("every plinth, pad and arrival stands inside its own vault", inside)
	check("the runway runs clear of every vault", LuxeRow.vaultAt(Vector3.new(0, 3, 0)) == nil and LuxeRow.vaultAt(Vector3.new(LuxeRow.RUN_TO, 3, 0)) == nil)
	check("the Row is listed, gone into from anywhere, and not tied to a room", AttractionList.byId.row ~= nil and AttractionList.byId.row.anywhere == true and AttractionList.byRoom.foyer == nil)
end

---------------------------------------------------------------------------------------------------
-- 2. The house opens: vaults, rivals, the runway
---------------------------------------------------------------------------------------------------
local workspace = H.game:GetService("Workspace")
Lobbies.build(workspace)
run(Herald.start)
run(Attractions.start)
local O = AttractionList.origin("row")
local ask = Remotes.funcs.AttractionAsk.OnServerInvoke
local function askAs(g, request)
	advance(0.4)
	local r
	run(function()
		r = ask(g, request)
	end)
	return r
end
local function steps(n)
	for _ = 1, n do
		advance(0.1)
	end
end
local function data(g)
	return profiles[g].Data
end
local function stand(g, rel)
	g.Character = g.body
	g.root.CFrame = CFrame.new(O + rel + Vector3.new(0, 3, 0))
end
local function last(g, kind)
	for i = #g.inbox, 1, -1 do
		local m = g.inbox[i]
		if m.op == "row" and m.kind == kind then
			return m
		end
	end
	return nil
end

do
	local rivals, stocked = 0, true
	for i = 1, LuxeRow.VAULTS do
		local v = Row.vaults[i]
		if v.rival then
			rivals += 1
		end
		local n = 0
		for _ in v.items do
			n += 1
		end
		if n ~= LuxeRow.RIVAL_PIECES then
			stocked = false
		end
	end
	check("with nobody here, all twelve vaults are rivals', each with its pieces", rivals == 12 and stocked)
	check("the runway is already under way as the house opens", #Row.runway >= 5)
end

local ava = H.guest("Ava", 601)
local ben = H.guest("Ben", 602)
steps(2)
check("a guest arriving in the house holds a vault at once (the lowest free one)", Row.holder[ava] == 1 and Row.holder[ben] == 2)
do
	local v = Row.vaults[1]
	local n = 0
	for _ in v.items do
		n += 1
	end
	check("a first visit's vault starts with two pieces, earning from the first second", n == 2 and v.rate > 0 and v.owner == ava and v.rival == nil)
	check("its plinths: eight", v.plinths == 8)
	check("a first visit's vault is shielded for its first minutes", v.shieldUntil > Row.now())
	check("the guest's screen reads their vault", ava:GetAttribute("RowVault") == 1)
end

---------------------------------------------------------------------------------------------------
-- 3. Earning and collecting
---------------------------------------------------------------------------------------------------
do
	local v = Row.vaults[1]
	local before = v.till
	steps(100)
	check("the vault's till fills at its rate, wherever its owner is", math.abs((v.till - before) - v.rate * 10) < v.rate * 0.6)
	stand(ava, Vector3.new(0, 0, 0) - O + Vector3.new(-20, 3, 12)) -- (in the Foyer)
	local r = askAs(ava, { op = "go", id = "row" })
	check("into the Row from anywhere in the house", r and r.ok == true and Attractions.inside(ava) == "row")
	check("arriving in the Row: in their own vault", LuxeRow.vaultAt(ava.root.CFrame.Position - O) == 1)
	check("arriving locks the vault for a while", Row.vaults[1].lockUntil > Row.now() + 20)
	steps(2)
	local welcome = last(ava, "welcome")
	check("the screen's told it's their vault", welcome ~= nil and welcome.vault == 1)
	local gilt = data(ava).gilt
	local till = v.till
	stand(ava, LuxeRow.collectPad(1))
	steps(2)
	check("stepping on the gold pad collects the till", data(ava).gilt > gilt and v.till < 1 and till >= 1)
	check("the screen's told what was collected", last(ava, "collected") ~= nil)
end

---------------------------------------------------------------------------------------------------
-- 4. The runway: buying
---------------------------------------------------------------------------------------------------
do
	local v = Row.vaults[1]
	local r = Row.runway[#Row.runway]
	local at = LuxeRow.runAt(Row.now() - r.born)
	data(ava).gilt = 0
	stand(ava, at + Vector3.new(0, 0, 8))
	local res = askAs(ava, { op = "act", id = "row", act = "buy", n = r.uid })
	check("no Gilt, no piece", res.ok == false and res.short == "Gilt")
	data(ava).gilt = 10000000
	r = Row.runway[#Row.runway]
	at = LuxeRow.runAt(Row.now() + 0.4 - r.born)
	stand(ava, at + Vector3.new(0, 0, 8))
	local price = LuxeRow.price(r.item.id, r.item.gold)
	res = askAs(ava, { op = "act", id = "row", act = "buy", n = r.uid })
	check("bought from the runway: placed in the guest's vault, priced as shown", res.ok == true and v.items[res.slot] ~= nil and v.items[res.slot].id == r.item.id and data(ava).gilt == 10000000 - price)
	check("gone from the runway", (function()
		for _, x in Row.runway do
			if x.uid == r.uid then
				return false
			end
		end
		return true
	end)())
	-- Too far from it.
	local far = Row.runway[1]
	stand(ava, LuxeRow.arrival(1).Position)
	res = askAs(ava, { op = "act", id = "row", act = "buy", n = far.uid })
	check("too far from a piece on the runway: not bought", res.ok == false)
	-- The vault full.
	for slot = 1, v.plinths do
		if not v.items[slot] then
			v.items[slot] = { id = "pearls", at = -math.huge }
		end
	end
	r = Row.runway[#Row.runway]
	at = LuxeRow.runAt(Row.now() + 0.4 - r.born)
	stand(ava, at + Vector3.new(0, 0, 8))
	res = askAs(ava, { op = "act", id = "row", act = "buy", n = r.uid })
	check("a full vault: sell a piece or add plinths first", res.ok == false and res.short == "Full")
	-- More plinths.
	local plinths = v.plinths
	res = askAs(ava, { op = "act", id = "row", act = "plinths" })
	check("two more plinths, for Gilt", res.ok == true and v.plinths == plinths + 2)
	-- Selling.
	local gilt = data(ava).gilt
	res = askAs(ava, { op = "act", id = "row", act = "sell", n = 3 })
	check("selling a piece pays Gilt and frees its plinth", res.ok == true and data(ava).gilt > gilt and v.items[3] == nil)
end

---------------------------------------------------------------------------------------------------
-- 5. Stealing, tagging, locks
---------------------------------------------------------------------------------------------------
do
	-- Ben steals from a rival's vault, when it's open.
	stand(ben, Vector3.new(0, 0, 0) - O + Vector3.new(-16, 3, 12))
	askAs(ben, { op = "go", id = "row" })
	check("Ben in the Row, in vault 2", Attractions.inside(ben) == "row" and Row.holder[ben] == 2)
	local i = 5
	local rv = Row.vaults[i]
	-- Wait for its lock to open.
	local guard = 0
	while select(1, LuxeRow.rivalLocked(i, Row.now())) and guard < 800 do
		steps(1)
		guard += 1
	end
	local slot = next(rv.items)
	stand(ben, LuxeRow.plinth(i, slot) + Vector3.new(0, 0, -3 * LuxeRow.vault(i).side))
	local res = askAs(ben, { op = "act", id = "row", act = "steal", n = i * 100 + slot })
	check("lifting a piece off an open rival vault", res.ok == true and Row.carrying[ben] ~= nil and rv.items[slot] == nil)
	check("carrying slows you", ben:GetAttribute("SpeedTrained") ~= nil and ben:GetAttribute("SpeedTrained") < 1)
	check("the screen's told what's carried", ben:GetAttribute("RowCarry") ~= nil)
	res = askAs(ben, { op = "act", id = "row", act = "steal", n = i * 100 + (next(rv.items)) })
	check("one piece at a time", res.ok == false)
	local filledBefore = 0
	for _ in Row.vaults[2].items do
		filledBefore += 1
	end
	stand(ben, LuxeRow.arrival(2).Position)
	steps(3)
	local filledAfter = 0
	for _ in Row.vaults[2].items do
		filledAfter += 1
	end
	check("carried home: it's Ben's", Row.carrying[ben] == nil and filledAfter == filledBefore + 1 and last(ben, "stolen") ~= nil)
	check("and his pace is his own again", ben:GetAttribute("SpeedTrained") == nil)
	check("a rival's taken piece is replaced in time", (function()
		steps(math.ceil(LuxeRow.RIVAL_BACK * 10) + 5)
		return rv.items[slot] ~= nil
	end)())
end

do
	-- Ben tries Ava's vault: shielded (her first visit), then locked, then open; Ava tags him.
	local v = Row.vaults[1]
	local slot = next(v.items)
	for _, it in v.items do
		it.at = -math.huge
	end
	stand(ben, LuxeRow.plinth(1, slot) + Vector3.new(0, 0, -3))
	local res = askAs(ben, { op = "act", id = "row", act = "steal", n = 100 + slot })
	check("a new guest's vault can't be stolen from for its first minutes", res.ok == false and string.find(res.why, "new guest") ~= nil)
	v.shieldUntil = 0
	v.lockUntil = Row.now() + 30
	res = askAs(ben, { op = "act", id = "row", act = "steal", n = 100 + slot })
	check("a locked vault can't be stolen from", res.ok == false and string.find(res.why, "locked") ~= nil)
	-- (Stood inside a locked vault that isn't yours: the lasers put you out.)
	stand(ben, LuxeRow.plinth(1, slot) + Vector3.new(0, 0, -3))
	steps(2)
	check("a thief inside a locked vault is put out of it", LuxeRow.vaultAt(ben.root.CFrame.Position - O) ~= 1)
	v.lockUntil = 0
	-- Ava away from the Row: her vault is closed.
	local avaWas = ava.root.CFrame
	run(function()
		Attractions.home(ava)
	end)
	steps(25)
	stand(ben, LuxeRow.plinth(1, slot) + Vector3.new(0, 0, -3))
	res = askAs(ben, { op = "act", id = "row", act = "steal", n = 100 + slot })
	check("an owner away from the Row: their vault is closed to thieves", res.ok == false and string.find(res.why, "away") ~= nil)
	stand(ava, Vector3.new(0, 0, 0) - O + Vector3.new(-20, 3, 12))
	askAs(ava, { op = "go", id = "row" })
	steps(25)
	Row.vaults[1].lockUntil = 0
	stand(ben, LuxeRow.plinth(1, slot) + Vector3.new(0, 0, -3))
	res = askAs(ben, { op = "act", id = "row", act = "steal", n = 100 + slot })
	check("open, its owner here: a piece can be lifted", res.ok == true)
	check("its owner is told at once", last(ava, "robbing") ~= nil)
	-- Ava catches him before he's home.
	stand(ben, Vector3.new(LuxeRow.vault(1).cx, 0, 0))
	stand(ava, Vector3.new(LuxeRow.vault(1).cx + 2, 0, 1))
	steps(2)
	check("its owner tags the thief: it goes back", Row.carrying[ben] == nil and v.items[slot] ~= nil and last(ben, "tagged") ~= nil and last(ava, "saved") ~= nil)
	res = askAs(ben, { op = "act", id = "row", act = "steal", n = 100 + slot })
	check("a tagged thief catches their breath before lifting again", res.ok == false)
	-- The lock plate.
	Row.vaults[1].lockUntil = 0
	stand(ava, LuxeRow.lockPlate(1))
	steps(2)
	check("stepping on the lock plate locks the vault for a minute", Row.vaults[1].lockUntil > Row.now() + 50 and last(ava, "locked") ~= nil)
	check("the Row's first steps, each kept once: bought, collected, locked (Ava)", ava:GetAttribute("RowFirsts") == "bcl" and data(ava).attractions.row.firsts.b == true)
	check("...and Ben's: stole one home", string.find(ben:GetAttribute("RowFirsts") or "", "s", 1, true) ~= nil)
	local _ = avaWas
end

do
	-- A thief who leaves the Row drops what they carry: it goes home.
	stand(ava, LuxeRow.arrival(1).Position)
	local v = Row.vaults[1]
	v.lockUntil, v.shieldUntil = 0, 0
	steps(100)
	local slot = next(v.items)
	stand(ben, LuxeRow.plinth(1, slot) + Vector3.new(0, 0, -3))
	local res = askAs(ben, { op = "act", id = "row", act = "steal", n = 100 + slot })
	check("(lifted again)", res.ok == true)
	run(function()
		Attractions.home(ben)
	end)
	steps(5)
	check("leaving the Row with it: it goes back to its vault", Row.carrying[ben] == nil and v.items[slot] ~= nil)
end

do
	-- A rival's vault taken by a newcomer while one of its pieces is carried: a failed theft
	-- doesn't hand it to the newcomer.
	local i = 4
	local rv = Row.vaults[i]
	rv.rivalBack = {}
	local guard = 0
	while select(1, LuxeRow.rivalLocked(i, Row.now())) and guard < 800 do
		steps(1)
		guard += 1
	end
	stand(ben, Vector3.new(0, 0, 0) - O + Vector3.new(-16, 3, 12))
	askAs(ben, { op = "go", id = "row" })
	steps(25)
	guard = 0
	while select(1, LuxeRow.rivalLocked(i, Row.now())) and guard < 800 do
		steps(1)
		guard += 1
	end
	local slot = next(rv.items)
	stand(ben, LuxeRow.plinth(i, slot) + Vector3.new(0, 0, -3 * LuxeRow.vault(i).side))
	local res = askAs(ben, { op = "act", id = "row", act = "steal", n = i * 100 + slot })
	check("(lifted from a rival)", res.ok == true)
	-- The rival's vault changes hands (a newcomer is given it).
	local cara = H.guest("Cara", 603)
	steps(2)
	local caraVault = Row.holder[cara]
	if caraVault ~= i then
		-- (Make it hers: as if it were the lowest free one.)
		Row.vaults[caraVault].owner = nil
		Row.holder[cara] = nil
		rv.owner = cara
		rv.rival = nil
		Row.holder[cara] = i
	end
	local before = 0
	for _ in rv.items do
		before += 1
	end
	run(function()
		Attractions.home(ben)
	end)
	steps(5)
	local after = 0
	for _ in rv.items do
		after += 1
	end
	check("a failed theft from a vault that changed hands doesn't hand the piece to its new holder", Row.carrying[ben] == nil and after == before)
	run(function()
		H.PlayersService.PlayerRemoving:Fire(cara)
	end)
	steps(2)
end

---------------------------------------------------------------------------------------------------
-- 6. Saved, and the time away
---------------------------------------------------------------------------------------------------
do
	local v = Row.vaults[1]
	local count = 0
	for _ in v.items do
		count += 1
	end
	local rate = v.rate
	local pageA = Row.vaults[1] and data(ava).attractions.row
	check("the vault is saved with the guest", pageA and #pageA.items == count and pageA.plinths == v.plinths)
	-- Ava leaves the house: her vault is a rival's again.
	run(function()
		H.PlayersService.PlayerRemoving:Fire(ava)
	end)
	steps(2)
	check("a guest gone: their vault is a rival's again", Row.vaults[1].owner == nil and Row.vaults[1].rival ~= nil and Row.holder[ava] == nil)
	-- Back two hours later: what's saved, and a share of what it earned while away.
	data(ava).attractions.row.savedAt = H.fakeOs.time() - 7200
	data(ava).attractions.row.till = 0
	run(function()
		Row.arrived(Attractions.ctx, ava)
	end)
	local again = Row.vaults[Row.holder[ava]]
	local n = 0
	for _ in again.items do
		n += 1
	end
	local want = math.floor(rate * LuxeRow.OFFLINE_SHARE * 7200)
	check("back again: every saved piece in their vault", n == count)
	check("and a fifth of what it would have earned while they were away", math.abs(again.till - want) <= 2)
	check("no shield on a returning guest's vault", again.shieldUntil <= Row.now())
	-- Twelve hours at most.
	run(function()
		H.PlayersService.PlayerRemoving:Fire(ava)
	end)
	data(ava).attractions.row.savedAt = H.fakeOs.time() - 86400 * 3
	data(ava).attractions.row.till = 0
	run(function()
		Row.arrived(Attractions.ctx, ava)
	end)
	again = Row.vaults[Row.holder[ava]]
	check("the time away counts for twelve hours at most", math.abs(again.till - math.floor(rate * LuxeRow.OFFLINE_SHARE * 12 * 3600)) <= 2)
end

---------------------------------------------------------------------------------------------------
-- 7. The Residence's haul comes home
---------------------------------------------------------------------------------------------------
do
	local i = Row.holder[ben]
	local v = Row.vaults[i]
	local before = 0
	for _ in v.items do
		before += 1
	end
	local went = Luxe.toVault(ben, "tiara")
	local after = 0
	for _ in v.items do
		after += 1
	end
	check("the finest piece of a Residence haul goes to the vault", went == true and after == before + 1)
	check("the Row's east arch is wired into the Residence", type(Row.toResidence) == "function")
end

H.finish()
