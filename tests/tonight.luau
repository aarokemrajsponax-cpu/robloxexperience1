-- (Build 113) Tonight in the house: the Hot Spot (shared/HotSpot: one game at a time pays half
-- again, on the clock, the same everywhere). (The Grand Tour's stamps that came with it are gone:
-- Build 118.)
local H = require("./harness")
local check, run = H.check, H.run
local module, profiles, guest = H.module, H.profiles, H.guest
local Config = H.Config
Config.set("HotSpot.enabled", true) -- (off in the other suites: see tests/harness.luau)
local HotSpot = module("ReplicatedStorage", "Shared", "HotSpot")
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

H.finish()
