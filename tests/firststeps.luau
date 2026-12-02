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
-- Steps by doing them
---------------------------------------------------------------------------------------------------
stand(new, "Foyer")
FirstSteps.tick()
check("before Play (the Home Screen), standing in the Foyer finishes nothing", FirstSteps.page(d).step == 1)
local ev = H.Remotes.event("FirstSteps")
run(function()
	ev.OnServerEvent:Fire(new, { op = "ready" })
end)
advance(0.2)
FirstSteps.tick()
check("after Play, in the Foyer: step 1 done, paid a little Gilt", FirstSteps.page(d).step == 2 and d.gilt == STEP and last(new, "stepDone").n == 1 and last(new, "stepDone").gilt == STEP)
check("...the next step told", last(new, "state").id == "luxe" and last(new, "state").action == "Bank a haul at the getaway car")
FirstSteps.note(new, "tableRound")
check("a deed for a later step doesn't jump ahead", FirstSteps.page(d).step == 2)
FirstSteps.note(new, "luxeBank")
check("a haul banked: Steal a Luxe done", FirstSteps.page(d).step == 3)
FirstSteps.note(new, "basementCheckpoint")
check("a Basement checkpoint: done", FirstSteps.page(d).step == 4)
stand(new, "Midnight")
FirstSteps.tick()
check("in the Executive's Anteroom: done", FirstSteps.page(d).step == 5)
FirstSteps.note(new, "tableRound")
check("a round at a Salon table: done", FirstSteps.page(d).step == 6 and last(new, "state").id == "boutique")
-- Carrying on next visit: the record keeps the step.
run(function()
	FirstSteps.arrive(new, d)
end)
check("next visit, it carries on where it was left (never reset)", FirstSteps.page(d).step == 6 and last(new, "state").id == "boutique")
-- (Build 116) A new guest's own tour can't be skipped: an "end" from their screen changes nothing.
run(function()
	ev.OnServerEvent:Fire(new, { op = "end" })
end)
advance(0.2)
check("a new guest can't skip their own tour (an end is ignored)", FirstSteps.page(d).step == 6 and FirstSteps.page(d).done == false and last(new, "state").active == true)

---------------------------------------------------------------------------------------------------
-- The Boutique step: a first brainrot, the allowance once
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
d.gilt = 100
local r = askAs(new, { op = "market", id = dearest.id })
check("short for a dear brainrot: no allowance (only the cheapest is covered)", r.ok == false and d.gilt == 100 and FirstSteps.page(d).allowance ~= true)
r = askAs(new, { op = "market", id = pick.id })
check("short for the cheapest: the house covers the difference, once, and it's theirs (what's left: the step's own Gilt)", r.ok == true and d.gilt == STEP and FirstSteps.page(d).allowance == true, d.gilt)
check("...and the step is done by the purchase itself", FirstSteps.page(d).step == 7 and last(new, "stepDone").id == "boutique")
check("the allowance is once ever", FirstSteps.allowance(new, d, cheapest, cheapest) == 0)
check("...and never for a guest not on that step", FirstSteps.allowance(old, data(old), cheapest, cheapest) == 0)

---------------------------------------------------------------------------------------------------
-- The rest, the bow, the replay
---------------------------------------------------------------------------------------------------
stand(new, "Terrace")
FirstSteps.tick()
check("on the Terrace: done", FirstSteps.page(d).step == 8)
insideNow[new] = "gala"
FirstSteps.tick()
insideNow[new] = nil
check("into the Grand Ballroom: done", FirstSteps.page(d).step == 9)
FirstSteps.note(new, "zone", "suite")
FirstSteps.note(new, "zone", "vault")
check("the Suite and the Vault: done", FirstSteps.page(d).step == 11)
local before = d.gilt
FirstSteps.note(new, "zone", "street")
check("the Grand Prix: the tour done, with its bow", FirstSteps.page(d).done == true and d.gilt == before + STEP + BOW and last(new, "finished").gilt == BOW)
check("...and it isn't shown again", last(new, "state").active == false)
local paid = d.gilt
FirstSteps.tick()
run(function()
	FirstSteps.arrive(new, d)
end)
check("done is done: never started again by itself", FirstSteps.page(d).done == true)
run(function()
	ev.OnServerEvent:Fire(new, { op = "replay" })
end)
advance(0.2)
check("the House Tour key: the tour from the start", FirstSteps.page(d).step == 1 and FirstSteps.page(d).done == false and last(new, "state").active == true)
stand(new, "Foyer")
FirstSteps.tick()
FirstSteps.note(new, "luxeBank")
check("...steps done again pay nothing twice", FirstSteps.page(d).step == 3 and d.gilt == paid and last(new, "stepDone").gilt == 0)
run(function()
	ev.OnServerEvent:Fire(new, { op = "end" })
end)
advance(0.2)
check("ending it: put away", FirstSteps.page(d).done == true and last(new, "state").active == false)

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
