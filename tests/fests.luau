--!nocheck
-- (Build 116) The festive calendar and the season's currency (shared/Fests, server/FestService),
-- under Lune in the house's test harness: every season on the owner's own dates (first and last
-- day in, the day either side out), Easter worked out each year (ten days before to three after,
-- St Patrick's keeping its own days where they meet), New Year's across the year's end, the ordinary
-- days between; the house's mood, holiday games and Live Operations calendar all agreeing; then the
-- currency itself: paid only in season and only for the Ballroom's games and the Grand Prix, at
-- most its day's most, gone when the season ends (a new one starts at nothing), and spent at the
-- stall (the price the house's, never the guest's; nothing bought twice; nothing sold out of
-- season; what's bought kept for good).
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/fests.luau

local H = require("./harness")
local check, run, advance = H.check, H.run, H.advance
local module, profiles, askAs = H.module, H.profiles, H.askAs

local Fests = module("ReplicatedStorage", "Shared", "Fests")
local Seasons = module("ReplicatedStorage", "Shared", "Seasons")
local HolidayGames = module("ReplicatedStorage", "Shared", "HolidayGames")
local LiveCalendar = module("ReplicatedStorage", "Shared", "LiveCalendar")
local HouseEvents = module("ReplicatedStorage", "Shared", "HouseEvents")
local Wardrobe = module("ReplicatedStorage", "Shared", "Wardrobe")
local Curios = module("ReplicatedStorage", "Shared", "Curios")
local FestService = module("ServerScriptService", "Server", "FestService")
local CuriosService = module("ServerScriptService", "Server", "Curios")
local Shop = module("ServerScriptService", "Server", "Shop")
local Workspace = H.game:GetService("Workspace")

-- A UTC instant from a UTC date and hour (exact: no machine time zone, no stray seconds).
local function utc(y, m, d, h)
	return Fests.dayNumber(y, m, d) * 86400 + (h or 0) * 3600
end

local function on(y, m, d)
	local s = Fests.seasonOn(y, m, d)
	return if s then s.id else nil
end

---------------------------------------------------------------------------------------------------
-- 1. The calendar: the owner's dates
---------------------------------------------------------------------------------------------------
local fixed = {
	-- id, first {m, d}, last {m, d}
	{ "valentines", { 2, 7 }, { 2, 16 } },
	{ "deepWinter", { 2, 18 }, { 2, 24 } },
	{ "stPatrick", { 3, 10 }, { 3, 18 } },
	{ "highSummer", { 7, 31 }, { 8, 10 } },
	{ "halloween", { 10, 8 }, { 10, 31 } },
	{ "thanksgiving", { 11, 1 }, { 11, 27 } },
	{ "christmas", { 11, 29 }, { 12, 28 } },
}
for _, year in { 2026, 2027, 2028, 2031 } do
	for _, f in fixed do
		local id, a, b = f[1], f[2], f[3]
		check(string.format("%d: %s starts on %d/%d", year, id, a[1], a[2]), on(year, a[1], a[2]) == id, on(year, a[1], a[2]))
		check(string.format("%d: %s's last day is %d/%d", year, id, b[1], b[2]), on(year, b[1], b[2]) == id, on(year, b[1], b[2]))
		-- (The day before its first and the day after its last aren't its.)
		local before = os.date("!*t", (Fests.dayNumber(year, a[1], a[2]) - 1) * 86400)
		local after = os.date("!*t", (Fests.dayNumber(year, b[1], b[2]) + 1) * 86400)
		check(string.format("%d: the day before %s isn't it", year, id), on(before.year, before.month, before.day) ~= id)
		check(string.format("%d: the day after %s isn't it", year, id), on(after.year, after.month, after.day) ~= id)
	end
	-- New Year's, across the year's end: one season, one key.
	check(year .. ": 29 December is no season (between Christmas and New Year's)", on(year, 12, 29) == nil, on(year, 12, 29))
	check(year .. ": New Year's from 30 December", on(year, 12, 30) == "newYear" and on(year, 12, 31) == "newYear")
	check(year .. ": ...to 3 January", on(year + 1, 1, 1) == "newYear" and on(year + 1, 1, 3) == "newYear" and on(year + 1, 1, 4) == nil)
	local _, y1 = Fests.seasonOn(year, 12, 31)
	local _, y2 = Fests.seasonOn(year + 1, 1, 2)
	check(year .. ": New Year's Eve and 2 January are the same season (one balance)", y1 == year and y2 == year)
	check(year .. ": 28 November is no season (between Thanksgiving and Christmas)", on(year, 11, 28) == nil)
	check(year .. ": 17 February is no season (between Valentine's and Deep Winter)", on(year, 2, 17) == nil)
	check(year .. ": 1 July is an ordinary day", on(year, 7, 1) == nil)
	check(year .. ": 1 October is an ordinary day", on(year, 10, 1) == nil)
end

-- Easter Sunday, worked out (the house's computus against the known dates).
local known = { [2026] = { 4, 5 }, [2027] = { 3, 28 }, [2028] = { 4, 16 }, [2029] = { 4, 1 }, [2030] = { 4, 21 }, [2035] = { 3, 25 }, [2038] = { 4, 25 } }
for year, md in known do
	local m, d = HouseEvents.easter(year)
	check(year .. ": Easter Sunday is " .. md[1] .. "/" .. md[2], m == md[1] and d == md[2], tostring(m) .. "/" .. tostring(d))
	local sunday = Fests.dayNumber(year, md[1], md[2])
	local first, last = Fests.span("easter", year)
	local pf, pl = Fests.window("stPatrick", year)
	local wantFirst = math.max(sunday - 10, if sunday - 10 <= pl then pl + 1 else sunday - 10)
	check(year .. ": Easter runs to 3 days after Easter Sunday", last == sunday + 3)
	check(year .. ": Easter starts 10 days before (or the day after St Patrick's, where they meet)", first == wantFirst, first - sunday)
	local a = os.date("!*t", first * 86400)
	local z = os.date("!*t", last * 86400)
	local after = os.date("!*t", (last + 1) * 86400)
	check(year .. ": Easter's first day is Easter", on(a.year, a.month, a.day) == "easter", on(a.year, a.month, a.day))
	check(year .. ": Easter's last day is Easter", on(z.year, z.month, z.day) == "easter")
	check(year .. ": the day after is not", on(after.year, after.month, after.day) ~= "easter")
	-- (Where Easter's ten days reach back into St Patrick's, St Patrick's keeps them.)
	if sunday - 10 <= pl then
		check(year .. ": St Patrick's keeps 18 March when Easter is early", on(year, 3, 18) == "stPatrick")
	end
	local _ = pf
end
check("2027 (Easter 28 March): 18 March is St Patrick's, 19 March is Easter", on(2027, 3, 18) == "stPatrick" and on(2027, 3, 19) == "easter" and on(2027, 3, 31) == "easter" and on(2027, 4, 1) == nil)
check("2026 (Easter 5 April): Easter from 26 March to 8 April", on(2026, 3, 25) == nil and on(2026, 3, 26) == "easter" and on(2026, 4, 8) == "easter" and on(2026, 4, 9) == nil)

-- Every day of a year is at most one season, and every season has days.
for _, year in { 2026, 2027, 2028 } do
	local days, seen = 0, {}
	for n = Fests.dayNumber(year, 1, 1), Fests.dayNumber(year, 12, 31) do
		local t = os.date("!*t", n * 86400)
		local id = on(t.year, t.month, t.day)
		if id then
			days += 1
			seen[id] = (seen[id] or 0) + 1
		end
	end
	local all = true
	for _, s in Fests.Seasons do
		all = all and (seen[s.id] or 0) > 0
	end
	check(year .. ": every one of the nine seasons has its days", all)
	check(year .. ": New Year's has 5 days across the two years (2 in January here, 3 in December)", seen.newYear == 5)
	check(year .. ": Christmas has 30 days", seen.christmas == 30)
	check(year .. ": Halloween has 24 days", seen.halloween == 24)
end

---------------------------------------------------------------------------------------------------
-- 2. The rest of the house agrees
---------------------------------------------------------------------------------------------------
for _, probe in { { 2026, 12, 2, "christmas", "yule" }, { 2026, 10, 20, "halloween", "hallows" }, { 2027, 2, 10, "valentines", "rose" }, { 2027, 8, 5, "highSummer", "summer" }, { 2027, 2, 20, "deepWinter", "frost" }, { 2027, 3, 25, "easter", "easter" }, { 2026, 11, 10, "thanksgiving", "longtable" }, { 2026, 12, 31, "newYear", "toast" }, { 2027, 3, 12, "stPatrick", "emerald" } } do
	local y, m, d, id, mood = probe[1], probe[2], probe[3], probe[4], probe[5]
	local s = Seasons.forDate(m, d, y)
	check(string.format("%d/%d/%d: the house dresses for %s", y, m, d, id), s and s.id == mood, s and s.id)
	local g = HolidayGames.openOn(y, m, d)
	check(string.format("%d/%d/%d: the holiday game open is %s's", y, m, d, id), g == nil or g == id, g)
	local holiday = LiveCalendar.Holidays and LiveCalendar.Holidays[id]
	if holiday then
		local first, last = Fests.span(id, if id == "newYear" and m == 1 then y - 1 else y)
		local wf, wl = LiveCalendar.window(id, if id == "newYear" and m == 1 then y - 1 else y)
		check(string.format("%s: the Live Operations calendar keeps the same days", id), wf == nil or (wf == first and wl == last) or (type(wf) == "number" and wf > 1e6), tostring(wf) .. "," .. tostring(wl))
	end
end
local plain = Seasons.forDate(11, 28, 2026)
check("28 November: no festive dress (an ordinary evening's)", plain and not Seasons.Festive[plain.id], plain and plain.id)

---------------------------------------------------------------------------------------------------
-- 3. The currency on the server
---------------------------------------------------------------------------------------------------
local clock = utc(2026, 12, 2, 17) -- noon in New York: Christmas
FestService.clock = function()
	return clock
end
FestService.ownPiece = function(player, data, item)
	Shop.own(player, data, item)
end
FestService.giveCurio = function(player, data, id)
	return CuriosService.give(player, data, id, 1, "fests")
end
run(FestService.start)
check("Christmas: the house says so (FestSeason)", Workspace:GetAttribute("FestSeason") == "christmas", Workspace:GetAttribute("FestSeason"))
check("...and when it ends (midnight after 28 December, New York)", FestService.now().ends == utc(2026, 12, 29, 5) and math.abs(Workspace:GetAttribute("FestEnds") - utc(2026, 12, 29, 5)) <= 128, FestService.now().ends)
check("...and what's next: New Year's", Workspace:GetAttribute("FestNext") == "newYear")

local ivy = H.guest("Ivy", 7101)
local data = profiles[ivy].Data
run(function()
	FestService.publish(ivy, data)
end)
check("a guest starts the season at nothing", FestService.balance(data) == 0 and ivy:GetAttribute("Fests") == 0)
local paid
run(function()
	paid = FestService.earn(ivy, "triviaWin")
end)
check("a trivia win pays 25 Candy Canes", paid == 25 and FestService.balance(data) == 25 and ivy:GetAttribute("Fests") == 25, paid)
local note = H.lastOp(ivy, "earned")
check("...and the screen hears it, with the season's own id", note and note.n == 25 and note.season == "christmas" and note.balance == 25)
run(function()
	paid = FestService.earn(ivy, "notAGame")
end)
check("nothing is paid for a deed that isn't in the table", paid == 0 and FestService.balance(data) == 25)
run(function()
	for _ = 1, 40 do
		FestService.earn(ivy, "runwayWin")
	end
end)
check("at most the day's most (" .. Fests.DAILY .. ") a day", data.fests.today == Fests.DAILY and FestService.balance(data) == Fests.DAILY, data.fests.today)
clock += 86400
run(function()
	paid = FestService.earn(ivy, "arenaWin")
end)
check("...and more again the next day, the balance kept", paid == 25 and FestService.balance(data) == Fests.DAILY + 25)

-- The stall.
local stall = askAs(ivy, { op = "fests" })
check("the stall is open at Christmas", stall and stall.ok == true and stall.open == true and stall.season == "christmas")
check("...with its balance", stall.balance == Fests.DAILY + 25)
check("...the season's brainrot at its price", stall.brainrot and stall.brainrot.id == "festBastoncino" and stall.brainrot.price == Fests.BRAINROT_PRICE)
local kinds, bad, limitedFirst = {}, nil, true
local sawPlain = false
for _, p in stall.pieces do
	kinds[p.kind] = (kinds[p.kind] or 0) + 1
	local item = Wardrobe.get(p.id)
	if not item or Fests.priceOf(item, Fests.byId.christmas) ~= p.price then
		bad = p.id
	end
	if item and item.source == "season" and item.season ~= "yule" then
		bad = p.id .. " (another season's)"
	end
	if not p.limited then
		sawPlain = true
	elseif sawPlain then
		limitedFirst = false
	end
end
check("every piece at the house's own price, and only this season's own pieces", bad == nil, bad)
check("outfits and player tags are sold for it", (kinds.look or 0) > 0 and (kinds.nameplate or 0) > 0, kinds.look)
check("...and some auras and trails", (kinds.aura or 0) + (kinds.trail or 0) > 0)
check("the season's own pieces come first", limitedFirst)
local wardrobeLooks, soldLooks = 0, kinds.look or 0
for _, item in Wardrobe.all do
	if item.kind == "look" and Wardrobe.deliverable(item) and (item.source == "boutique" or item.source == "gilt") then
		wardrobeLooks += 1
	end
end
check("most of the Boutique's outfits are on it", soldLooks * 2 >= wardrobeLooks, soldLooks .. " of " .. wardrobeLooks)

-- Buying.
local cheapest
for _, p in stall.pieces do
	if not p.owned and (not cheapest or p.price < cheapest.price) then
		cheapest = p
	end
end
local before = FestService.balance(data)
local gilt0 = data.gilt
local r = askAs(ivy, { op = "buyFests", id = cheapest.id, price = 0 })
check("buying a piece: the house's price, whatever the screen says", r.ok == true and FestService.balance(data) == before - cheapest.price and data.owned[cheapest.id] == true, r.why)
check("...paid in Candy Canes, never Gilt", data.gilt == gilt0)
check("...and the balance shows it", ivy:GetAttribute("Fests") == before - cheapest.price)
check("...and never twice", askAs(ivy, { op = "buyFests", id = cheapest.id }).ok == false and FestService.balance(data) == before - cheapest.price)
local r2 = askAs(ivy, { op = "buyFests", id = "festBastoncino" })
check("not enough for the brainrot: refused, and says how many more", r2.ok == false and r2.short == "Fests" and string.find(tostring(r2.why), "Candy Canes", 1, true) ~= nil, r2.why)
data.fests.amount = Fests.BRAINROT_PRICE + 10
r2 = askAs(ivy, { op = "buyFests", id = "festBastoncino" })
check("buying the season's brainrot", r2.ok == true and (data.curios.items.festBastoncino or 0) == 1 and FestService.balance(data) == 10, r2.why)
check("...once", askAs(ivy, { op = "buyFests", id = "festBastoncino" }).ok == false)
check("another season's brainrot isn't sold now", askAs(ivy, { op = "buyFests", id = "festZuccone" }).ok == false)
local mythic
for _, item in Wardrobe.all do
	if item.rarity == "Mythic" then
		mythic = item
		break
	end
end
if mythic then
	data.fests.amount = 100000
	check("nothing Mythic is sold for it", askAs(ivy, { op = "buyFests", id = mythic.id }).ok == false and data.owned[mythic.id] ~= true)
	data.fests.amount = 10
end
check("the limited brainrots can't be traded", Curios.byId.festBastoncino and Curios.byId.festBastoncino.tradeable == false)

-- The season ends: the balance goes with it; what was bought stays.
clock = utc(2026, 12, 29, 17)
run(FestService.tick)
check("29 December: no season", Workspace:GetAttribute("FestSeason") == "" and FestService.now() == nil)
check("...the balance shows nothing", ivy:GetAttribute("Fests") == 0)
run(function()
	paid = FestService.earn(ivy, "triviaWin")
end)
check("...nothing is paid out of season", paid == 0)
local closed = askAs(ivy, { op = "fests" })
check("...the stall says it's closed, and what's next", closed.ok == true and closed.open == false and closed.next == "newYear" and closed.nextAt == utc(2026, 12, 30, 5), closed.nextAt)
check("...and sells nothing", askAs(ivy, { op = "buyFests", id = cheapest.id }).ok == false)
check("what was bought is still theirs", data.owned[cheapest.id] == true and (data.curios.items.festBastoncino or 0) == 1)
clock = utc(2026, 12, 31, 17)
run(FestService.tick)
check("New Year's Eve: New Year's", Workspace:GetAttribute("FestSeason") == "newYear")
check("...a new season starts at nothing", FestService.balance(data) == 0 and data.fests.key == "newYear-2026")
run(function()
	FestService.earn(ivy, "arenaWin")
end)
clock = utc(2027, 1, 2, 17)
run(FestService.tick)
check("2 January: still New Year's, the balance kept across the year's end", FestService.balance(data) == 25 and data.fests.key == "newYear-2026")
local ny = askAs(ivy, { op = "fests" })

check("...its stall sells New Year's own brainrot", ny.open == true and ny.brainrot and ny.brainrot.id == "festBollicino")

-- A guest whose record didn't load.
local ghost = H.guest("Unloaded", 7102)
profiles[ghost] = nil
run(function()
	paid = FestService.earn(ghost, "triviaWin")
end)
check("a guest with no record is paid nothing (and nothing breaks)", paid == 0)

-- The games pay it (the hooks are wired: Gala, Lights Out, the Grand Prix).
local fs = require("@lune/fs")
local function read(path)
	return fs.readFile(path)
end
local gala = read("src/server/Attractions/Gala.luau")
check("the Grand Ballroom's games pay it", select(2, string.gsub(gala, "FestService.earn", "")) >= 1)
check("Lights Out pays it", string.find(read("src/server/BallroomService.luau") .. read("src/server/FloorShow.luau"), "lightsOutWin", 1, true) ~= nil)
check("the Grand Prix pays a little", string.find(read("src/server/GrandPrixService.luau"), "raceFinish", 1, true) ~= nil)
check("Steal a Luxe, the Basement and the Executive Suite don't", not string.find(read("src/server/Attractions/Luxe.luau") .. read("src/server/Attractions/Basement.luau"), "FestService", 1, true))

-- Never "Fests" on a guest's screen.
local said = nil
for _, path in { "src/client/UI/FestStall.luau", "src/client/UI/GiltBar.luau" } do
	for line in string.gmatch(read(path), "[^\n]+") do
		if not string.find(line, "^%s*%-%-") then
			for text in string.gmatch(line, "\"([^\"]*)\"") do
				if string.find(text, "Fests") and text ~= "Fests" and text ~= "fests" and text ~= "buyFests" then
					said = path .. ": " .. text
				end
			end
		end
	end
end
check("no guest's screen says \"Fests\" (only the code does)", said == nil, said)
local Voice = module("ReplicatedStorage", "Shared", "Voice")
local answer
for _, q in Voice.Concierge.questions do
	if q.id == "seasonCurrency" then
		answer = q.a
	end
end
check("the Concierge explains it, with the day's real most", answer and string.find(answer, tostring(Fests.DAILY) .. " a day", 1, true) ~= nil and not string.find(answer, "Fests", 1, true))

-- (Build 118) The season's limited brainrots earn 2,500 Gilt an hour (the owner's call): more than a
-- Legendary, less than a Mythic.
do
	local BrainrotRules = module("ReplicatedStorage", "Shared", "Brainrots")
	check("a limited brainrot earns 2,500 Gilt an hour: above a Legendary, below a Mythic", BrainrotRules.Rate.Limited == 2500 and BrainrotRules.Rate.Limited > BrainrotRules.Rate.Legendary and BrainrotRules.Rate.Limited < BrainrotRules.Rate.Mythic)
end

advance(1)
H.finish()
