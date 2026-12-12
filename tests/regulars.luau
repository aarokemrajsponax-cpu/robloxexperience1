--!nocheck
-- (Build 143) The House Regulars on the server (server/Regulars + shared/Regulars), under Lune in the
-- house's test harness: a day counted once; four days make a regular week, counted for good and
-- never in a row; the analytics the owner reads ("Regular week", "Regular came back", "Regulars
-- rung", "Rest day used"); the ladder paid once a rung, its pieces never sold; rest days banked by
-- regular weeks (two at most) that keep the daily streak through days away, and only when there
-- are enough; what the Regulars tab is told (and that it's what's paid); a damaged record mended;
-- and the owner's switch.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/regulars.luau

local H = require("./harness")
local check, run, advance = H.check, H.run, H.advance
local module, profiles = H.module, H.profiles

local Config = module("ReplicatedStorage", "Shared", "Config")
local Rules = module("ReplicatedStorage", "Shared", "Regulars")
local Wardrobe = module("ReplicatedStorage", "Shared", "Wardrobe")
local Regulars = module("ServerScriptService", "Server", "Regulars")
local StreakS = module("ServerScriptService", "Server", "Streak")
local IncomeS = module("ServerScriptService", "Server", "Income")
local LivingS = module("ServerScriptService", "Server", "LivingHouse")

---------------------------------------------------------------------------------------------------
-- 1. The ladder, checked against the Wardrobe
---------------------------------------------------------------------------------------------------
local ascending, piecesOk, why = true, true, ""
for i, r in Rules.Rungs do
	if i > 1 and r.weeks <= Rules.Rungs[i - 1].weeks then
		ascending = false
	end
	if r.piece then
		local item = Wardrobe.get(r.piece)
		if not item then
			piecesOk = false
			why ..= r.piece .. " missing; "
		elseif item.source ~= "regulars" or item.weeks ~= r.weeks then
			piecesOk = false
			why ..= r.piece .. " not tied to its rung; "
		elseif item.robux ~= nil or item.gilt ~= nil then
			piecesOk = false
			why ..= r.piece .. " has a price; "
		end
	end
end
check("the ladder climbs: seven rungs, each further than the last (1 to 52 weeks)", ascending and #Rules.Rungs == 7 and Rules.Rungs[1].weeks == 1 and Rules.Rungs[7].weeks == 52)
check("each rung's piece is a Wardrobe piece won only on the ladder, never priced", piecesOk, why)
local listed = 0
for _, item in Wardrobe.all do
	if item.source == "regulars" then
		listed += 1
		check("...and says how to get it: " .. item.name, string.find(Wardrobe.howToGet(item), tostring(item.weeks) .. " weeks", 1, true) ~= nil)
	end
end
check("five ladder pieces in the Wardrobe, none in the Boutique's pools", listed == 5 and (function()
	for _, pool in { Wardrobe.boutiquePool(), Wardrobe.giltPool(), Wardrobe.alwaysPool() } do
		for _, item in pool do
			if item.source == "regulars" then
				return false
			end
		end
	end
	return true
end)())
check("titles: none before the first regular week, then the rung's name", Rules.title(0) == "" and Rules.title(1) == "Regular" and Rules.title(3) == "Familiar Face" and Rules.title(13) == "Part of the Furniture" and Rules.title(400) == "Heart of the House")

---------------------------------------------------------------------------------------------------
-- 2. Days and weeks
---------------------------------------------------------------------------------------------------
-- A Monday at noon (UTC): weeks run Monday to Monday.
local MON = 20440
while (MON + 3) % 7 ~= 0 do
	MON += 1
end
local T = MON * 86400 + 12 * 3600
Regulars.now = function()
	return T
end
StreakS.now = function()
	return T
end
LivingS.now = function()
	return T
end
local function at(day, hour)
	T = day * 86400 + (hour or 12) * 3600
end
-- As Main wires them: the streak asks the Regulars for rest days, counting today first.
StreakS.rest = function(player, data, missed)
	Regulars.visit(player, data)
	return Regulars.useRest(player, data, missed)
end
run(Regulars.start)
advance(0.1)
check("the week starts on a Monday, as the week's card does", Rules.weekOfDay(MON) == Rules.week(T) and Rules.weekOfDay(MON - 1) == Rules.week(T) - 1 and Rules.firstDay(Rules.week(T)) == MON)

local ada = H.guest("Ada", 801)
local function D(p)
	return profiles[p].Data
end
local function last(p, op)
	for k = #p.inbox, 1, -1 do
		if p.inbox[k].op == op then
			return p.inbox[k]
		end
	end
	return nil
end
local function countOp(p, op)
	local n = 0
	for _, m in p.inbox do
		if m.op == op then
			n += 1
		end
	end
	return n
end
local function events(name, player)
	local out = {}
	for _, e in H.customEvents do
		if e.name == name and (player == nil or e.player == player) then
			table.insert(out, e)
		end
	end
	return out
end
local function visit(p)
	run(function()
		Regulars.visit(p, D(p))
	end)
end

local r = D(ada).regulars
check("arriving counts the day (the guest's record is made)", type(r) == "table" and #r.days == 1 and r.days[1] == MON and r.weeks == 0)
visit(ada)
visit(ada)
check("...once: coming back the same day counts nothing more", #D(ada).regulars.days == 1)
check("...and the screen hears the days so far, not a regular week", last(ada, "regularDay") ~= nil and last(ada, "regularDay").days == 1 and last(ada, "regularDay").need == 4 and countOp(ada, "regularWeek") == 0)
at(MON + 1)
visit(ada)
at(MON + 2, 23)
visit(ada)
check("three days: not yet a regular week", D(ada).regulars.weeks == 0 and #events("Regular week", ada) == 0)
local giltBefore = D(ada).gilt
local expectRung1 = IncomeS.hours(D(ada), Rules.Rungs[1].hours, Rules.Rungs[1].floor)
at(MON + 3, 1)
visit(ada)
r = D(ada).regulars
check("the fourth day makes it a regular week: counted, the week remembered, a rest day banked", r.weeks == 1 and r.last == Rules.week(T) and r.rest == 1)
local ev = events("Regular week", ada)
check("...and the owner's analytics hear it (value: the guest's regular weeks)", #ev == 1 and ev[1].value == 1)
local wk = last(ada, "regularWeek")
check("...and the guest's screen: a regular week, a rest day banked, a title", wk ~= nil and wk.weeks == 1 and wk.banked == true and wk.rest == 1 and wk.title == "Regular")
local rung = last(ada, "rung")
check("the first rung is paid: Regular, its Gilt (two hours of her own earning, at least 1,500)", rung ~= nil and rung.name == "Regular" and rung.weeks == 1 and rung.gilt > 0 and D(ada).gilt - giltBefore == rung.gilt and rung.piece == nil, rung and rung.gilt)
check("...the Gilt is the hours the ladder says", expectRung1 >= 1500 and rung ~= nil and rung.gilt >= expectRung1)
check("...and logged once (\"Regulars rung\", its weeks)", #events("Regulars rung", ada) == 1 and events("Regulars rung", ada)[1].value == 1)
check("everyone can see it: RegularWeeks 1, and her own rest days", ada:GetAttribute("RegularWeeks") == 1 and ada:GetAttribute("RestDays") == 1)
at(MON + 4)
visit(ada)
at(MON + 6, 22)
visit(ada)
check("more days the same week: still one regular week, no second rung", D(ada).regulars.weeks == 1 and countOp(ada, "rung") == 1 and #D(ada).regulars.days == 6)

-- The next week: the first day back is "came back".
at(MON + 7, 9)
visit(ada)
ev = events("Regular came back", ada)
check("the first day of the next week: a regular came back (logged once, value: her regular weeks)", #ev == 1 and ev[1].value == 1)
at(MON + 7, 20)
visit(ada)
check("...once a week, not once a visit", #events("Regular came back", ada) == 1)
for d = MON + 8, MON + 10 do
	at(d)
	visit(ada)
end
r = D(ada).regulars
check("a second regular week: two on the ladder, two rest days, Familiar Face", r.weeks == 2 and r.rest == 2 and last(ada, "rung").name == "Familiar Face" and countOp(ada, "rung") == 2)
-- The third week: the bank is full.
for d = MON + 14, MON + 17 do
	at(d)
	visit(ada)
end
r = D(ada).regulars
check("a third regular week: three on the ladder, the bank stays at two (none banked)", r.weeks == 3 and r.rest == 2 and last(ada, "regularWeek").banked == false)
check("...and no rung at three weeks (the next is four)", countOp(ada, "rung") == 2)
-- A week away: nothing is taken back.
at(MON + 28)
visit(ada)
check("a week away takes nothing back, and the first day after isn't \"came back\"", D(ada).regulars.weeks == 3 and #events("Regular came back", ada) == 2)
for d = MON + 29, MON + 31 do
	at(d)
	visit(ada)
end
r = D(ada).regulars
rung = last(ada, "rung")
check("weeks needn't be in a row: the fourth regular week reaches Fixture", r.weeks == 4 and rung.name == "Fixture")
check("...with its piece, The Brass Key: hers, and drawn on her screen", D(ada).owned.aura_regular_key == true and type(rung.piece) == "table" and rung.piece.id == "aura_regular_key" and rung.piece.rarity == "Rare")
check("the record keeps five weeks of days at most", #D(ada).regulars.days <= Rules.KEEP)

---------------------------------------------------------------------------------------------------
-- 3. Rest days keep the streak
---------------------------------------------------------------------------------------------------
local bea = H.guest("Bea", 802)
at(MON + 35)
D(bea).streak = { day = MON + 35, count = 5, best = 5 }
D(bea).regulars = { days = {}, weeks = 1, last = -1, rest = 2, rung = 1 }
-- A day missed (Tuesday): back on Wednesday.
at(MON + 37)
run(function()
	StreakS.arrive(bea, D(bea))
end)
local m = last(bea, "streak")
check("a day away with rest days banked: the streak holds (six days), one rest day spent", D(bea).streak.count == 6 and D(bea).regulars.rest == 1 and D(bea).streak.lost == nil)
check("...her screen is told a rest day kept it (and nothing broke)", m ~= nil and m.rested == 1 and m.broke == false and m.restore == nil)
check("...and the owner's analytics hear it", #events("Rest day used", bea) == 1 and events("Rest day used", bea)[1].value == 1)
-- Two days missed with one banked: it breaks as before, and nothing is spent.
at(MON + 40)
run(function()
	StreakS.arrive(bea, D(bea))
end)
m = last(bea, "streak")
check("two days away with one rest day: the streak breaks as before, the rest day kept", D(bea).streak.count == 1 and D(bea).regulars.rest == 1 and m.broke == true and m.rested == nil)
check("...and keeping it for Gems is offered as before", m.lost == 6 and m.restore == StreakS.restorePrice(6))
-- A one-day streak isn't worth a rest day.
D(bea).streak = { day = MON + 40, count = 1, best = 6 }
at(MON + 42)
run(function()
	StreakS.arrive(bea, D(bea))
end)
check("a streak of one doesn't spend a rest day", D(bea).regulars.rest == 1 and D(bea).streak.count == 1)
-- Today's own regular week banks today's rest day before the streak looks.
local cal = H.guest("Cal", 803)
local wkStart = MON + 49 -- a Monday
D(cal).regulars = { days = { wkStart, wkStart + 1, wkStart + 2 }, weeks = 0, last = -1, rest = 0, rung = 0 }
D(cal).streak = { day = wkStart + 2, count = 3, best = 3 }
at(wkStart + 4) -- Thursday missed, back on Friday: the fourth day of the week
run(function()
	StreakS.arrive(cal, D(cal))
end)
check("the day that makes a regular week banks its rest day first: it covers the day just missed", D(cal).streak.count == 4 and D(cal).regulars.weeks == 1 and D(cal).regulars.rest == 0 and last(cal, "streak").rested == 1)

---------------------------------------------------------------------------------------------------
-- 4. What the Regulars tab is told
---------------------------------------------------------------------------------------------------
at(MON + 30, 15)
local s = Regulars.state(ada, D(ada))
check("the tab: her regular weeks, title, and this week's days (Monday to Sunday)", s.weeks == 4 and s.title == "Fixture" and s.thisWeek == 4 and s.regularNow == true and #s.played == 7 and s.played[1] == true and s.played[3] == true and s.played[5] == false)
check("...today ringed (Wednesday), and what makes a week", s.todayIndex == 3 and s.need == 4)
check("...the next rung and how far", s.next ~= nil and s.next.name == "Pillar of the House" and s.next.toGo == 4)
check("...every rung, the reached ones marked", #s.rungs == 7 and s.rungs[3].reached == true and s.rungs[4].reached == false and s.rungs[3].piece.owned == true)
check("...and each rung's Gilt is what the ladder pays (hours of her earning, or its floor)", s.rungs[4].gilt == IncomeS.hours(D(ada), Rules.Rungs[4].hours, Rules.Rungs[4].floor))
check("...the rest days, and when the week really ends (next Monday, 00:00 UTC)", s.rest == 2 and s.restMost == 2 and s.endsIn == Rules.firstDay(Rules.week(T) + 1) * 86400 - T and s.endsIn > 0 and s.endsIn <= 7 * 86400)
local ls = LivingS.state(ada, D(ada))
check("the Today panel's state carries it", type(ls.regulars) == "table" and ls.regulars.weeks == 4)

---------------------------------------------------------------------------------------------------
-- 5. A damaged record, a rung skipped, and the switch
---------------------------------------------------------------------------------------------------
local dee = H.guest("Dee", 804)
D(dee).regulars = { days = { "x", -4, 3.5, MON, MON, MON + 1 }, weeks = "lots", last = {}, rest = 99, rung = 50 }
local p = Regulars.page(D(dee))
check("a damaged record is mended: only whole days, once each; counts made sane; rest and rung clamped", #p.days == 2 and p.weeks == 0 and p.last == -1 and p.rest == 2 and p.rung == 7)
local eve = H.guest("Eve", 805)
local eWeek = MON + 56
D(eve).regulars = { days = { eWeek, eWeek + 1, eWeek + 2 }, weeks = 12, last = -1, rest = 0, rung = 4 }
at(eWeek + 3)
visit(eve)
check("the thirteenth regular week pays its rung once: Part of the Furniture and the top hat", D(eve).regulars.rung == 5 and countOp(eve, "rung") == 1 and last(eve, "rung").name == "Part of the Furniture" and D(eve).owned.look_regular_tophat == true)
at(eWeek + 4)
visit(eve)
check("...and never again that week", countOp(eve, "rung") == 1)
-- The days for a week changed live.
local fay = H.guest("Fay", 806)
local fWeek = MON + 63
D(fay).regulars = { days = { fWeek, fWeek + 1 }, weeks = 0, last = -1, rest = 0, rung = 0 }
Config.set("Regulars.daysForWeek", 2)
at(fWeek + 2)
visit(fay)
check("the owner sets two days a week: the next visit counts the week (it already had two)", D(fay).regulars.weeks == 1)
Config.set("Regulars.daysForWeek", 4)
-- The switch.
local gus = H.guest("Gus", 807)
Config.set("Regulars.enabled", false)
at(MON + 70)
local before = #(D(gus).regulars and D(gus).regulars.days or {})
visit(gus)
check("turned off (Config.Regulars.enabled): no day counted", #(D(gus).regulars and D(gus).regulars.days or {}) == before)
check("...and rest days don't keep a streak", Regulars.useRest(gus, D(gus), 1) == false)
Config.set("Regulars.enabled", true)

H.finish()
