--!nocheck
-- (Build 115) The new guest's tour on the server (server/FirstSteps, shared/FirstSteps), under Lune in
-- the house's test harness: who gets it by itself (a guest's very first visit only: an existing
-- guest whose record simply has no tour in it is never made new), each step finished by doing it
-- (in order), a little Gilt for each the first time only, the bow at the end, the House Tour key's
-- replay (nothing paid twice), carrying on where it was left next visit, the Boutique step's one-time
-- allowance at the Market (through the Shop itself), and nothing at all for a guest whose record
-- didn't load.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/firststeps.luau

local H = require("./harness")
local check, run, advance = H.check, H.run, H.advance
local module, profiles, askAs = H.module, H.profiles, H.askAs
local Boutique, Config = H.Boutique, H.Config
local Vector3, CFrame = H.Vector3, H.CFrame

local Plan = module("ReplicatedStorage", "Shared", "FirstSteps")
local Layout = module("ReplicatedStorage", "Shared", "Layout")
local FortuneShared = module("ReplicatedStorage", "Shared", "Fortune")
local FirstSteps = module("ServerScriptService", "Server", "FirstSteps")
local Shop = module("ServerScriptService", "Server", "Shop")
local Profiles = module("ServerScriptService", "Server", "Profiles")

-- (As Main wires it.)
Shop.firstBrainrot = FirstSteps.allowance
Shop.brainrotBought = function(player)
	FirstSteps.note(player, "brainrot")
end
FirstSteps.places = function()
	return {
		foyer = { name = "The Foyer", at = CFrame.new(0, 4, 0) },
		velvet = { name = "The Luxe Lounge", at = CFrame.new(-20, 4, 30) },
	}
end
local insideNow = {}
FirstSteps.inside = function(player)
	return insideNow[player]
end
run(FirstSteps.start)

local function data(g)
	return profiles[g].Data
end
local function last(g, op)
	for i = #g.inbox, 1, -1 do
		if g.inbox[i].op == op then
			return g.inbox[i]
		end
	end
	return nil
end
local function stand(g, zone)
	g.Character = g.body
	local z = Layout[zone]
	local box = z and z.zone
	if box then
		g.root.CFrame = CFrame.new((box.min + box.max) / 2)
	end
end
local STEP = FortuneShared.scaled(Plan.STEP_GILT)
local BOW = FortuneShared.scaled(Plan.FINISH_GILT)

---------------------------------------------------------------------------------------------------
-- Who gets it by itself
---------------------------------------------------------------------------------------------------
local old = H.guest("Regular", 8801)
data(old).visits = 40
check("an existing guest (their record from before the tour): never made new, never shown it by itself", (function()
	local p = FirstSteps.page(data(old))
	return p ~= nil and p.done == true and last(old, "state") ~= nil and last(old, "state").active == false
end)())
-- A brand-new guest: their very first visit, begun just now.
local new = H.guest("Newcomer", 8802)
local d = data(new)
d.firstSteps = nil
d.visits = 1
d.firstVisit = H.fakeOs.time()
d.gilt = 0
run(function()
	FirstSteps.arrive(new, d)
end)
check("a brand-new guest: the tour, from its first step", FirstSteps.page(d).step == 1 and FirstSteps.page(d).done == false and last(new, "state").active == true and last(new, "state").id == "welcome")
check("...its step told with where it happens", last(new, "state").place == "foyer" and last(new, "state").target ~= nil and last(new, "state").of == 11)
-- A guest on their first visit but who began it long ago (a record that's just old): not new.
local back = H.guest("Returning", 8803)
data(back).firstSteps = nil
data(back).visits = 1
data(back).firstVisit = H.fakeOs.time() - 7200
run(function()
	FirstSteps.arrive(back, data(back))
end)
check("a guest whose only visit began hours ago: not new either", FirstSteps.page(data(back)).done == true)

---------------------------------------------------------------------------------------------------
-- (Build 117) The walk: talk stops finished when heard, play stops by playing
---------------------------------------------------------------------------------------------------
local ev = H.Remotes.event("FirstSteps")
local function say(g, message)
	run(function()
		ev.OnServerEvent:Fire(g, message)
	end)
	advance(0.2)
end
check("the stops: eleven, the Executive Suite, the Grand Prix and the Grand Ballroom only talked about", #Plan.Steps == 11 and Plan.Steps[Plan.byId.executive].kind == "talk" and Plan.Steps[Plan.byId.ballroom].kind == "talk" and Plan.Steps[Plan.byId.luxe].kind == "play" and Plan.Steps[Plan.byId.basement].kind == "play")
check("...the state tells the screen the stop, its kind and where", last(new, "state").stop == "lectern" and last(new, "state").kind == "talk" and last(new, "state").of == 11)
say(new, { op = "read", id = "welcome" })
check("before Play (the Home Screen), a stop heard counts for nothing", FirstSteps.page(d).step == 1)
say(new, { op = "ready" })
say(new, { op = "read", id = "salon" })
check("a stop that isn't the one they're on: nothing", FirstSteps.page(d).step == 1)
say(new, { op = "read", id = "welcome" })
check("the welcome heard: on to the Salon, a little Gilt", FirstSteps.page(d).step == 2 and d.gilt == STEP and last(new, "stepDone").id == "welcome" and last(new, "stepDone").gilt == STEP)
say(new, { op = "read", id = "welcome" })
check("...heard again: nothing twice", FirstSteps.page(d).step == 2 and d.gilt == STEP)
say(new, { op = "read", id = "salon" })
check("the Salon heard: on to Steal a Luxe (a play stop)", FirstSteps.page(d).step == 3 and last(new, "state").kind == "play" and last(new, "state").attraction == "luxe")
say(new, { op = "read", id = "luxe" })
check("a play stop isn't finished by being heard", FirstSteps.page(d).step == 3)
insideNow[new] = "luxe"
FirstSteps.tick()
check("in Steal a Luxe: the server sees them in it", FirstSteps.page(d).entered == "luxe" and last(new, "state").entered == true)
FirstSteps.note(new, "luxeBank")
check("a haul banked: Steal a Luxe done", FirstSteps.page(d).step == 4 and FirstSteps.page(d).entered == nil)
insideNow[new] = nil
say(new, { op = "played", id = "luxe" })
check("...coming back out afterwards changes nothing more", FirstSteps.page(d).step == 4)
say(new, { op = "end" })
say(new, { op = "replay" })
check("no skipping and no replay: an end or a replay from the screen changes nothing", FirstSteps.page(d).step == 4 and FirstSteps.page(d).done == false)
-- Carrying on next visit: the record keeps the stop.
run(function()
	FirstSteps.arrive(new, d)
end)
check("next visit, it carries on where it was left (never reset)", FirstSteps.page(d).step == 4 and last(new, "state").id == "vault")
say(new, { op = "read", id = "vault" })
check("the Vault heard: on to the Boutique", FirstSteps.page(d).step == 5)

---------------------------------------------------------------------------------------------------
-- The Boutique stop: a first brainrot, the allowance once
---------------------------------------------------------------------------------------------------
local four = Boutique.market()
local cheapest = math.huge
local pick
for _, m in four do
	if m.gilt < cheapest then
		cheapest = m.gilt
		pick = m
	end
end
local dearest = four[#four]
local held = d.gilt
d.gilt = 100
local r = askAs(new, { op = "market", id = dearest.id })
check("short for a dear brainrot: no allowance (only the cheapest is covered)", r.ok == false and d.gilt == 100 and FirstSteps.page(d).allowance ~= true)
r = askAs(new, { op = "market", id = pick.id })
check("short for the cheapest: the house covers the difference, once, and it's theirs", r.ok == true and d.gilt == 0 and FirstSteps.page(d).allowance == true, d.gilt)
check("the allowance is once ever", FirstSteps.allowance(new, d, cheapest, cheapest) == 0)
check("...and never for a guest not on that stop", FirstSteps.allowance(old, data(old), cheapest, cheapest) == 0)
d.gilt = held
say(new, { op = "read", id = "boutique" })
check("the Boutique heard: on to the Basement (a play stop)", FirstSteps.page(d).step == 6 and last(new, "state").attraction == "basement")
-- Played and come back out, without reaching a checkpoint: on all the same.
insideNow[new] = "basement"
FirstSteps.tick()
insideNow[new] = nil
say(new, { op = "played", id = "basement" })
check("the Basement played and left: on to the Executive Suite (talked about, never played)", FirstSteps.page(d).step == 7 and last(new, "state").id == "executive" and last(new, "state").kind == "talk")

---------------------------------------------------------------------------------------------------
-- The rest, and the bow
---------------------------------------------------------------------------------------------------
for _, id in { "executive", "library", "ballroom", "terrace" } do
	say(new, { op = "read", id = id })
end
check("the Executive Suite, the Auction, the Ballroom and the Terrace heard", FirstSteps.page(d).step == 11)
local before = d.gilt
say(new, { op = "read", id = "suite" })
check("the Suite: the tour done, with its bow", FirstSteps.page(d).done == true and d.gilt == before + STEP + BOW and last(new, "finished").gilt == BOW)
check("...and it isn't shown again", last(new, "state").active == false)
local paid = d.gilt
FirstSteps.tick()
run(function()
	FirstSteps.arrive(new, d)
end)
say(new, { op = "resume" })
say(new, { op = "read", id = "welcome" })
check("done is done: never again, not even asked for (nothing paid twice)", FirstSteps.page(d).done == true and d.gilt == paid and last(new, "state").active == false)
check("the Concierge offers it only to a guest still on it", FirstSteps.touring(new) == false and FirstSteps.touring(old) == false)

-- A tour begun under the earlier plan (Build 115-116): from the first stop of this one.
local mid = H.guest("Midway", 8805)
data(mid).firstSteps = { v = 1, step = 7, done = false, rewarded = { welcome = true } }
run(function()
	FirstSteps.arrive(mid, data(mid))
end)
check("a tour begun under the earlier plan carries on from the start of the new walk (nothing paid twice)", FirstSteps.page(data(mid)).step == 1 and FirstSteps.page(data(mid)).v == Plan.VERSION and FirstSteps.touring(mid) == true)
local doneOld = H.guest("Finished", 8806)
data(doneOld).firstSteps = { v = 1, step = 12, done = true, rewarded = {} }
check("...and one finished under it stays finished", FirstSteps.page(data(doneOld)).done == true and FirstSteps.touring(doneOld) == false)

---------------------------------------------------------------------------------------------------
-- A guest whose record didn't load
---------------------------------------------------------------------------------------------------
local ghost = H.guest("Unloaded", 8804)
local saved = profiles[ghost]
profiles[ghost] = nil
local okNote = pcall(function()
	FirstSteps.note(ghost, "luxeBank")
	FirstSteps.tick()
end)
check("no record loaded: nothing happens, nothing is marked (and nothing breaks)", okNote and Profiles.get(ghost) == nil and saved.Data.firstSteps ~= nil and FirstSteps.page(saved.Data).step == FirstSteps.page(saved.Data).step)
profiles[ghost] = saved
local _ = Config
local _v = Vector3

H.finish()
