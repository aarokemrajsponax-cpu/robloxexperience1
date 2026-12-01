-- (Build 113) Tonight in the house: the Hot Spot (shared/HotSpot: one game at a time pays half
-- again, on the clock, the same everywhere) and the Grand Tour (server/GrandTour: a stamp a day
-- for each game played, the card paying as it fills, each step once a day).
local H = require("./harness")
local check, run = H.check, H.run
local module, profiles, guest = H.module, H.profiles, H.guest
local Config = H.Config
Config.set("HotSpot.enabled", true) -- (off in the other suites: see tests/harness.luau)
local HotSpot = module("ReplicatedStorage", "Shared", "HotSpot")
local Rules = module("ReplicatedStorage", "Shared", "GrandTour")
local GrandTour = module("ServerScriptService", "Server", "GrandTour")
local Gilt = module("ServerScriptService", "Server", "Gilt")

-- The Hot Spot.
local period = HotSpot.period()
check("the Hot Spot turns every twenty minutes, half again in Gilt", period == 20 * 60 and HotSpot.bonus() == 1.5)
check("...and is never the same game twice running, over a week of turns", (function()
	for slot = 1, 7 * 24 * 3 do
		if HotSpot.indexAt(slot) == HotSpot.indexAt(slot - 1) then
			return false
		end
	end
	return true
end)())
check("...and every game gets its turn", (function()
	local seen = {}
	for slot = 0, 200 do
		seen[HotSpot.indexAt(slot)] = true
	end
	return #HotSpot.Spots == 3 and seen[1] and seen[2] and seen[3]
end)())
local t0 = 1800000000
local spot, ends, nextSpot = HotSpot.at(t0)
check("what's hot now, when its turn ends and what's next", spot ~= nil and ends > t0 and ends - t0 <= period and nextSpot.id ~= spot.id)
check("half again only inside the game that's hot", HotSpot.bonusIn(spot.id, t0) == 1.5 and HotSpot.bonusIn(nextSpot.id, t0) == 1 and HotSpot.bonusIn(nil, t0) == 1)
Config.set("HotSpot.enabled", false)
check("...nothing with it off", HotSpot.bonusIn(spot.id, t0) == 1)
Config.set("HotSpot.enabled", true)

-- In the house's own Gilt: a guest in the hot game earns half again, quoted exactly as paid.
local ada = guest("Ada", 9201)
local aData = profiles[ada].Data
local hot = HotSpot.at().id
ada:SetAttribute("Attraction", nil)
local plain = Gilt.quote(ada, aData, 1000)
ada:SetAttribute("Attraction", hot)
local inHot = Gilt.quote(ada, aData, 1000)
check("a guest in the Hot Spot is quoted half again (shown = paid)", math.abs(inHot - plain * 1.5) <= 1, tostring(plain) .. " -> " .. tostring(inHot))
local before = aData.gilt
local paid = Gilt.pay(ada, aData, 1000, "test")
check("...and paid exactly what was quoted", paid == inHot and aData.gilt == before + paid)
local other
for _, s in HotSpot.Spots do
	if s.id ~= hot then
		other = s.id
	end
end
ada:SetAttribute("Attraction", other)
check("...in another game, no Hot Spot bonus", Gilt.quote(ada, aData, 1000) == plain)
ada:SetAttribute("Attraction", nil)

-- The Grand Tour.
local day = 20000
GrandTour.today = function()
	return day
end
local bo = guest("Bo", 9202)
local data = profiles[bo].Data
check("every stop names what stamps it", #Rules.Stops == 5 and (function()
	for _, s in Rules.Stops do
		if type(s.how) ~= "string" or s.how == "" then
			return false
		end
	end
	return true
end)())
check("the card pays at two, three, four and five stamps, more each time", Rules.giltAt(1) == 0 and Rules.giltAt(2) < Rules.giltAt(3) and Rules.giltAt(3) < Rules.giltAt(4) and Rules.giltAt(4) < Rules.giltAt(5))
local g0 = data.gilt
local stop, p = GrandTour.note(bo, "luxeBank")
check("a haul banked: Steal a Luxe stamped, nothing paid yet (one stamp)", stop == "luxe" and p == 0 and data.gilt == g0 and bo:GetAttribute("TourStamps") == "luxe")
stop, p = GrandTour.note(bo, "luxeBank")
check("...the same game again today: no second stamp", stop == nil and p == 0)
stop, p = GrandTour.note(bo, "lap")
check("...something that isn't on the Tour stamps nothing", stop == nil)
stop, p = GrandTour.note(bo, "trivia")
check("a second game: the card pays its first step, exactly", stop == "ballroom" and p == Rules.giltAt(2) and data.gilt == g0 + Rules.giltAt(2))
H.advance(0.2)
check("...and the guest's screen is told (the stamp, the count, the Gilt, what's next)", (function()
	for _, m in bo.inbox do
		if m.op == "tour" and m.stop == "ballroom" and m.count == 2 and m.gilt == Rules.giltAt(2) and m.nextAt == 3 then
			return true
		end
	end
	return false
end)())
GrandTour.note(bo, "basementPart")
GrandTour.note(bo, "race")
local g4 = data.gilt
stop, p = GrandTour.note(bo, "executiveWin")
check("all five: the whole card paid, each step once", stop == "executive" and p == Rules.giltAt(5) and data.gilt == g4 + Rules.giltAt(5) and bo:GetAttribute("TourStamps") == "luxe;basement;ballroom;grandprix;executive")
check("...in all, exactly the four steps", data.gilt - g0 == Rules.giltAt(2) + Rules.giltAt(3) + Rules.giltAt(4) + Rules.giltAt(5))
day += 1
GrandTour.publish(bo)
check("a new day: a fresh card", bo:GetAttribute("TourStamps") == "" and GrandTour.card(data).day == day)
stop = GrandTour.note(bo, "runway")
check("...and the games stamp again", stop == "ballroom")
Config.set("GrandTour.enabled", false)
check("with the Tour off, nothing is stamped", GrandTour.note(bo, "race") == nil)
Config.set("GrandTour.enabled", true)

H.finish()
