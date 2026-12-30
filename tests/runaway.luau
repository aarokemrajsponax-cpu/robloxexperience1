-- The runaway cocoon, through the real server and a real screen: when it gets loose, that every screen works out
-- the same run, that it can be caught by somebody on foot, that a tag's the server's word alone, and that it's
-- never anywhere it shouldn't be.
-- lune run tests/runaway.luau [touch]
local Play = require("./play")
local Load = Play.Load
local check, Vector3 = Load.check, Load.Vector3
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local Config = Load.module("src/shared/Config")
local Plot = Load.module("src/shared/Plot")
local Shared = Load.module("src/shared/Runaway")
local Runaway = Load.module("src/server/Services/Runaway")
local Bases = Load.module("src/server/Services/Bases")
local View = Load.module("src/client/Views/RunawayView")
local ava, tick, find = Play.ava, Play.tick, Play.find
local R = Config.Runaway
local root = ava.Character.HumanoidRootPart

local function server(f)
	Load.server = true
	local a, b = f()
	Load.server = false
	return a, b
end
local function now()
	return Workspace:GetServerTimeNow()
end
local function state()
	return Shared.on(now())
end
local function shown(text)
	for _, d in ava.PlayerGui:GetDescendants() do
		if d:IsA("TextLabel") and string.find(d.Text, text, 1, true) then
			return true
		end
	end
	return false
end

-- The run itself.
do
	local off, back, fastest = 0, -1, 0
	for _, way in { 1, -1 } do
		local s = { from = 40, way = way, since = 0, left = 3, of = 3, ends = 60, rarity = "Rare" }
		local was = nil
		for k = 0, 600 do
			local at = Shared.at(Shared.turn(s, k / 10), way)
			local far = ((at.Position - Plot.CENTRE) * Vector3.new(1, 0, 1)).Magnitude
			off = math.max(off, math.abs(far - Plot.ROAD))
			if was then
				local step = at.Position - was
				fastest = math.max(fastest, if k > R.dash.time * 10 + 1 then step.Magnitude * 10 else 0)
				back = math.max(back, -step.Unit:Dot(at.LookVector))
			end
			was = at.Position
		end
	end
	check("it keeps to the road", off < 5, off)
	check("...looking where it's going", back < 0, back)
	check("...and nobody's too slow to catch it", fastest < Config.Economy.homeRun[1] - 1, fastest)
end

Play.stand(Plot.Arrive)
tick(9)
check("nobody still learning is ever sent after one", server(function()
	return Runaway.loose("Common")
end) == false and state() == nil)
Play.snatch()
local save = server(function()
	return Bases.saveOf(ava)
end)
save.step, save.opened, save.rides = 0, 3, 5
save.hatching, save.queue = {}, {}
save.presents.day, save.goals.day = 1e6, 1e6
tick(3)

-- By the clock: hardly ever.
check("one time in a thousand, and never anything plainer than a Celestial", R.chance == 0.1 and (function()
	for _, k in R.kinds do
		if Config.Rarities[k[1]].order < Config.Rarities.Celestial.order then
			return false
		end
	end
	return true
end)())
R.chance = 0
local idle = true
for _ = 1, R.every * 10 + 50 do
	tick(0.1)
	idle = idle and state() == nil
end
check("...so as good as every time, there's none", idle)
R.chance = 100 -- (and this is the one in a thousand)
local begun = nil
for _ = 1, R.every * 10 + 50 do
	tick(0.1)
	if state() then
		begun = now()
		break
	end
end
check("one gets loose by the clock, by itself", begun ~= nil and math.abs((begun - R.at) % R.every) < 1.5, begun and (begun - R.at) % R.every)
tick(0.8)
local s = state()
check("...everybody on the island's told", shown("cocoon got loose!") and string.find(find("Home/Goal/Text").Text, "Tag the runaway cocoon!", 1, true) ~= nil, find("Home/Goal/Text").Text)
check("...one tagger: three tags", s.of == R.tags.first and s.left == s.of)
check("...and it's drawn where the server has it", View.where ~= nil and (View.where - Shared.at(Shared.turn(s, now()), s.way).Position).Magnitude < 2.5 and Workspace:FindFirstChild("RunawayCocoon") ~= nil)

-- Chased, on foot, at the pace of somebody who's never trained.
local plot = Play.plot
local pace = Config.Economy.homeRun[1]
local at = Plot.CENTRE + Plot.out(Shared.turn(s, now()) + 40 * s.way) * Plot.ROAD + Vector3.new(0, 3, 0)
local cash, ticks, tags, words = save.money, 0, 0, false
local eggs = #save.hatching -- (the season may have brought them one)
local left = s.left
while state() and ticks < 600 do
	ticks += 1
	local st = state()
	local to = Shared.at(Shared.turn(st, now()), st.way).Position
	local gap = (to - at) * Vector3.new(1, 0, 1)
	at += if gap.Magnitude > 0.1 then gap.Unit * math.min(gap.Magnitude, pace * 0.1) else Vector3.zero
	root.CFrame = Load.CFrame.new(at)
	root.Position = at
	tick(0.1)
	words = words or shown("more to catch it")
	local after = state()
	if after and after.left < left then
		tags += left - after.left
		left = after.left
		check("...tagged: off like a rocket, and can't be again at once", Shared.dashing(after, now()) and after.left == R.tags.first - tags)
	end
end
check("somebody on foot can catch it, with time to spare", ticks < 450 and tags == R.tags.first - 1, ticks / 10 .. " s, " .. tags)
check("...every tag said and paid", words and save.money >= cash + R.tags.first * R.coin.least, save.money - cash)
check("...the last one keeps the cocoon", #save.hatching == eggs + 1 and save.runaway.got == 1, #save.hatching)
tick(0.4)
check("...they're told, and it's gone from the island", shown("You caught it!") and Workspace:FindFirstChild("RunawayCocoon") == nil and View.where == nil)

-- One that gets away; and one while they're indoors on their phone, or up in the arena.
Play.stand(Plot.Arrive)
tick(8)
server(function()
	return Runaway.loose("Epic")
end)
tick(R.lasts + 1)
check("nobody after it: it gets away, and that's said", state() == nil and shown("It got away!") and #save.hatching == eggs + 1 and Workspace:FindFirstChild("RunawayCocoon") == nil)
tick(5)
save.runaway.got = R.day
server(function()
	return Runaway.loose("Epic")
end)
do
	local st = state()
	Storage.Runaway:SetAttribute("Left", 1)
	local had = #save.hatching + #save.queue
	local before = save.money
	for _ = 1, 12 do
		root.CFrame = Load.CFrame.new(Shared.at(Shared.turn(st, now()), st.way).Position + Vector3.new(0, 3, 0))
		tick(0.1)
	end
	tick(0.3)
	check("so many a day are theirs; after that it's money", #save.hatching + #save.queue == had and save.money > before + R.instead.least - 1 and shown("today's five cocoons"), save.money - before)
end
check("two people: more tags, and never too many", Shared.tags(2) == R.tags.first + R.tags.each and Shared.tags(8) == R.tags.most)
do
	local all = 0
	for _, k in R.kinds do
		all += k[2]
	end
	check("what it is adds up to a hundred", math.abs(all - 100) < 1e-6)
end
local n, which = Play.cut()
check("no words cut off anywhere on the way", n == 0, which)
check("nothing broke, on any frame", next(Play.broken) == nil)
Load.done()
