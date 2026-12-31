-- The holidays: which show starts by itself, when, and nowhere else; New Year's countdown, to the second, whoever
-- walks in on it; and the hunts, from where everything is to what it pays. The real client against the real server.
-- lune run tests/holidays.luau
local Load = require("./load")
local Config = Load.module("src/shared/Config")
Config.Owner.userId = 501
do
	local save = Load.copy(Load.module("src/server/Services/Data").TEMPLATE)
	save.step, save.money, save.won, save.opened, save.rides, save.reached = 0, 9000, 5, 6, 5, 9
	save.pets = { { uid = 1, id = "lion", level = 3 }, { uid = 2, id = "lamb", level = 1 } }
	save.nextPet, save.seen = 3, 5000
	save.orin.snatched, save.orin.toured, save.orin.met = true, true, true
	Load.saves["501"] = save
end
local Seasons = Load.module("src/shared/Seasons")
local utc = Seasons.utc
local HOUR, DAY = 3600, 86400
local NIGHT = utc(2026, 12, 31)
-- (Ten to three in the afternoon in London: ten to midnight in Tokyo.)
Load.clock = NIGHT + 14 * HOUR + 50 * 60 - 5000
local Play = require("./play")
local check = Load.check
local Vector3, CFrame = Load.Vector3, Load.CFrame
local roblox = require("@lune/roblox")
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local Shows, Server = Load.module("src/shared/Shows"), Load.module("src/server/Services/Shows")
local Holidays, Hunts = Load.module("src/shared/Holidays"), Load.module("src/shared/Hunts")
local Auto = Load.module("src/server/Services/Holidays")
local ShowView, Numerals = Load.module("src/client/Views/ShowView"), Load.module("src/client/Fx/Numerals")
local Home, Plot = Load.module("src/client/Controllers/Home"), Load.module("src/shared/Plot")
local Motion, Bases, Room = Load.module("src/server/Motion"), Load.module("src/server/Services/Bases"), Load.module("src/shared/Room")
local ava, tick, find, save = Play.ava, Play.tick, Play.find, Play.save
local S = Config.Shows
local party = Storage.Party
local function clock()
	return Workspace:GetServerTimeNow()
end
local function to(when)
	Load.clock += when - clock()
end

---------------------------------------------------------------------------------------------------
-- Which, and when
---------------------------------------------------------------------------------------------------
local bad = nil
for year, day in { [2024] = { 3, 31 }, [2025] = { 4, 20 }, [2026] = { 4, 5 }, [2027] = { 3, 28 }, [2030] = { 4, 21 }, [2038] = { 4, 25 } } do
	local m, d = Holidays.easter(year)
	bad = if m == day[1] and d == day[2] then bad else year .. ": " .. m .. "/" .. d
end
check("Easter's on the right Sunday", bad == nil, bad)

bad = nil
for id, about in S.List do
	if about.season and id ~= "NewYear" then
		local day = Seasons.byId[about.season].day
		local m, d = day[1], day[2]
		if id == "Easter" then
			m, d = Holidays.easter(2027)
		end
		local noon = utc(2027, m, d) + DAY / 2
		local a, b = Holidays.due(noon), Holidays.due(noon + 21 * 60)
		if not a or a.id ~= id or a.at % HOUR ~= 20 * 60 or not b or b.at ~= a.at or b.seed ~= a.seed then
			bad = id .. " isn't on on its day"
		end
		for _, off in { -3, 4 } do
			local other = Holidays.due(noon + off * DAY)
			if other and other.id == id then
				bad = id .. " is on " .. off .. " days off"
			end
		end
		local seeds = {}
		for h = 0, 23 do
			local x = Holidays.due(utc(2027, m, d) + h * HOUR + 600)
			if not x or seeds[x.seed] then
				bad = id .. " at " .. h
			else
				seeds[x.seed] = true
			end
		end
	end
end
check("each holiday has its show on its own day, once an hour, the same one on every server, and not on other days", bad == nil, bad)
check("an ordinary day has nothing", Holidays.due(utc(2027, 1, 20)) == nil and Holidays.due(utc(2027, 9, 9)) == nil)

bad = nil
local hours, cities = 0, {}
local lead = Shows.zero(Shows.plan("NewYear", 1))
for h = 0, 60 do
	local top = NIGHT + h * HOUR
	-- (Asked at four moments in the hour before: four servers.)
	local a = Holidays.due(top - 3000)
	local due = h >= 10 and h <= 36
	if (a ~= nil and a.id == "NewYear") ~= due then
		bad = "at " .. h .. " hours: " .. tostring(a and a.id)
	elseif due then
		hours += 1
		for _, before in { 1800, 90, 20, 1 } do
			local b = Holidays.due(top - before)
			if not b or b.at ~= a.at or b.seed ~= a.seed then
				bad = "two servers differ at " .. h
			end
		end
		local zero = a.at + Shows.zero(Shows.plan("NewYear", a.seed))
		if math.abs(zero - top) > 1e-6 then
			bad = "zero's off by " .. zero - top .. " at " .. h
		end
		local city, year = Holidays.midnight(top)
		if not city or cities[city] or year ~= 2027 then
			bad = "at " .. h .. " it's " .. tostring(city) .. " " .. year
		else
			cities[city] = h
		end
	end
end
check("New Year: every hour from ten in the morning on the 31st to noon on the 1st, its zero on the hour to the second", bad == nil and hours == 27, bad or hours)
check("...and it's midnight where it says", cities.Kiritimati == 10 and cities.Sydney == 13 and cities.Tokyo == 15 and cities.Dubai == 20 and cities.Paris == 23 and cities.London == 24 and cities.Rio == 27 and cities["New York"] == 29 and cities["Los Angeles"] == 32 and cities.Hawaii == 34)
check("...next year too", (function()
	local a = Holidays.due(utc(2028, 1, 1) - 600)
	local _, year = Holidays.midnight(utc(2028, 1, 1))
	return a ~= nil and a.id == "NewYear" and math.abs(a.at + lead - utc(2028, 1, 1)) < 1e-6 and year == 2028
end)())

---------------------------------------------------------------------------------------------------
-- What there is to find
---------------------------------------------------------------------------------------------------
-- (The plaza, the road, or a path between them.)
local function paved(at)
	local gap = at - Plot.CENTRE
	local far = math.sqrt(gap.X ^ 2 + gap.Z ^ 2)
	if (far > 28 and far < 45) or (far > 93 and far < 107) then
		return true
	end
	for k = 1, Plot.COUNT do
		local way = Plot.out(Plot.turnOf(k))
		if far > 28 and far < 107 and gap:Dot(way) > 0 and math.abs(gap.X * way.Z - gap.Z * way.X) < 5 then
			return true
		end
	end
	return false
end
bad = nil
local count = 0
for id, about in S.List do
	for seed = 1, 6 do
		for _, place in { "home", "domain", "Garden", "Observatory", "Oasis" } do
			local plan = Shows.plan(id, seed * 977, place)
			for a, act in plan.acts do
				if not act.hunt then
					continue
				end
				local h, gold = S.Hunts[act.hunt], 0
				for n, f in act.finds do
					count += 1
					gold += if f.gold then 1 else 0
					if f.at < act.from or f.to > act.to + 0.01 or f.to - f.at < 5 then
						bad = id .. " " .. place .. ": " .. f.at .. " to " .. f.to .. " in " .. act.from .. " to " .. act.to
					end
					local was = nil
					for k = 0, math.floor((f.to - f.at) / 0.25) do
						local p = Hunts.place(act.hunt, f, f.at + k * 0.25).Position
						if was and (p - was).Magnitude > 26 * 0.25 then
							bad = id .. " " .. place .. " runs " .. (p - was).Magnitude * 4 .. " a second"
						end
						if place == "home" and (math.abs(p.Y - Plot.CENTRE.Y - 0.4) > 0.3 or not paved(p)) then
							bad = id .. " off the paths at " .. tostring(p - Plot.CENTRE)
						end
						was = p
						if not h.runs then
							break
						end
					end
				end
				if gold ~= 1 then
					bad = id .. " has " .. gold .. " golden ones"
				end
			end
		end
	end
end
check("everything there is to find is where people can walk, for long enough, with one golden one in each part", bad == nil and count > 1000, bad or count)

---------------------------------------------------------------------------------------------------
-- New Year, on a real server and screen
---------------------------------------------------------------------------------------------------
tick(8)
for _ = 1, 40 do
	if not Home.calm() then
		tick(0.5)
	end
end
local function put(at)
	ava.Character:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	Motion.placed(Bases.peek().homes[ava].track, at)
end
-- (Waiting, or in a nest: of this kind, or of any.)
local function cocoons(kind)
	local n = 0
	for _, rarity in save().queue do
		n += if not kind or rarity == kind then 1 else 0
	end
	for _, h in save().hatching do
		n += if not kind or h.rarity == kind then 1 else 0
	end
	return n
end
put(Plot.CENTRE + Vector3.new(0, 0.4, 62))
local tokyo = NIGHT + 15 * HOUR
to(tokyo - lead - 90)
tick(2)
check("ten to midnight in Tokyo: nothing yet", party:GetAttribute("Show") == nil)
to(tokyo - lead - 58)
tick(2)
check("a minute before, it's announced, with nobody having pressed anything", party:GetAttribute("Show") == "NewYear" and math.abs(party:GetAttribute("ShowAt") + lead - tokyo) < 1e-6, party:GetAttribute("ShowAt"))

-- What the sky says: the strokes of light that are up there, against what they'd be for this number.
local function strokes(text)
	local n = 0
	for k = 1, #text do
		local folder = roblox.Instance.new("Folder")
		local f = Numerals.make(folder, roblox.Color3.new(1, 1, 1), roblox.Color3.new(1, 1, 1))
		Numerals.set(f, string.sub(text, k, k), CFrame.new(), 60, function(p, cf)
			n += if cf.Position.Y > -500 and p then 1 else 0
		end)
	end
	return n
end
local function sky()
	local n, clockface, fires = 0, false, 0
	local show = Workspace:FindFirstChild("Show")
	local night = show and show:FindFirstChild("NewYear")
	for _, p in if night then night:GetDescendants() else {} do
		if p.Name == "Figure" and p.CFrame.Position.Y > -500 and p.Transparency < 1 then
			n += 1
		elseif p.Name == "Clock" then
			clockface = true
		elseif p.Name == "Fire" and p.CFrame.Position.Y > -500 then
			fires += 1
		end
	end
	return n, clockface, fires
end
local function words()
	local line = nil
	for _, d in find("Billing"):GetDescendants() do
		if d.Name == "Title" and d:IsA("Frame") then
			line = d:FindFirstChild("Name").Text .. " / " .. d.Tag.Line.Text
		end
	end
	return line or ""
end
to(tokyo - 26)
tick(3.6)
local n, face = sky()
check("twenty-odd seconds to go: a clock stands in the sky, and no numbers yet", ShowView.air() ~= nil and face and n == 0, n)
bad = nil
for _, left in { 19.5, 10.5, 9.5, 3.5, 0.5 } do
	to(tokyo - left - 0.2)
	tick(0.2)
	n = sky()
	local want = tostring(math.ceil(left))
	if n ~= strokes(want) then
		bad = want .. ": " .. n .. " strokes, not " .. strokes(want)
	end
end
check("the last twenty are counted down in the sky, each at its own second", bad == nil, bad)
local before = cocoons("Gala")
tick(2.2)
local fires
n, face, fires = sky()
check("midnight: 2027 in lights, and fireworks", n == strokes("2027") and fires >= 20, n .. " " .. fires)
check("...and it says whose midnight it is", words() == "HAPPY NEW YEAR! / Happy New Year, Tokyo!", words())
tick(1)
n, face = sky()
check("...the clock's gone", not face)
-- Somebody who walks in on it now, or did in the middle of the countdown.
ShowView.clear()
tick(3)
n, face, fires = sky()
check("somebody who joins after midnight has the year and the fireworks, and no clock", n == strokes("2027") and not face and fires > 0, n .. " " .. tostring(face) .. " " .. fires)
local plan = Shows.now(clock())
to(party:GetAttribute("ShowAt") + plan.ends + 1)
tick(1)
check("a cocoon for everybody at the end of it", cocoons("Gala") == before + 1, cocoons("Gala") - before)
to(party:GetAttribute("ShowAt") + plan.over + 5)
tick(3)
check("...and it's over", party:GetAttribute("Show") == nil and Workspace:FindFirstChild("Show") == nil or #Workspace.Show:GetChildren() == 0)

-- A server that starts, or wakes, in the middle of the next hour's countdown.
local next_ = tokyo + HOUR
to(next_ - 14.5)
tick(3)
n, face = sky()
check("a server that starts in the middle of a countdown is in step with all the others", party:GetAttribute("Show") == "NewYear" and math.abs(party:GetAttribute("ShowAt") + lead - next_) < 1e-6 and face and n == strokes(tostring(math.ceil(next_ - clock()))), n .. " at " .. next_ - clock())
Server.stop()
tick(3)

-- The owner's switch.
Auto.set(false)
to(next_ + HOUR - lead - 40)
tick(2)
check("switched off, a server leaves them out", party:GetAttribute("Show") == nil and not Auto.on())
Auto.set(true)
tick(2)
check("...and back on", party:GetAttribute("Show") == "NewYear")
Server.stop()
tick(2)
-- Something else is on when it should begin.
to(next_ + 2 * HOUR - lead - 70)
Server.begin("Gold", clock(), 3)
local over = clock() + Shows.now(clock()).over
to(over - 1)
tick(1)
local gold = party:GetAttribute("Show")
to(over + 1)
tick(3)
check("a show that's already on isn't cut off, and midnight's still kept if there's time for it", gold == "Gold" and party:GetAttribute("Show") == (if next_ + 2 * HOUR - clock() > 5 then "NewYear" else nil), tostring(party:GetAttribute("Show")) .. " " .. next_ + 2 * HOUR - clock())
Server.stop()
tick(2)
-- By hand, at any time at all.
to(utc(2027, 1, 20) + 1000)
tick(2)
local hand = clock() + 0.5
Server.begin("NewYear", hand, 6)
to(hand + lead - 4.3)
tick(0.8)
n = sky()
check("started by hand, it counts down just the same", n == strokes("4"), n)
tick(6)
check("...to a year, and no city", string.find(words(), "2027") ~= nil or sky() == strokes("2027"), words())
Server.stop()
tick(3)

---------------------------------------------------------------------------------------------------
-- Finding them
---------------------------------------------------------------------------------------------------
local function hunt(id, seed)
	Server.begin(id, clock() + 0.2, seed)
	tick(0.5)
	return Shows.now(clock())
end
plan = hunt("Turkey", 5)
local start = party:GetAttribute("ShowAt")
local act = plan.acts[1]
local plain, golden = nil, nil
for k, f in act.finds do
	if f.gold then
		golden = f
	elseif not plain and k > 1 then
		plain = f
	end
end
local function catch(f)
	-- (Where it is just then: it's running.)
	to(start + math.max(f.at + 0.4, clock() - start))
	put(Hunts.place(act.hunt, f, clock() - start).Position)
	tick(0.12)
end

put(Plot.CENTRE + Vector3.new(0, 0.4, 68))
to(start + plain.at + 0.2)
tick(0.1)
local money, had = save().money, 0
catch(plain)
local up = save().money - money
check("a turkey caught is money, at once", up >= S.foundLeast, up)
check("...and it's counted on the screen", find("Hunt"):FindFirstChild("Count", true).Text == "1 of " .. S.basket.many, find("Hunt"):FindFirstChild("Count", true).Text)
check("...with the rest of them still running about", #Workspace.Hunt:GetChildren() >= 1)
money = save().money
put(Hunts.place(act.hunt, plain, clock() - start).Position)
tick(0.3)
check("...and it isn't caught twice", save().money - money < S.foundLeast, save().money - money)
had = cocoons("Epic")
catch(golden)
check("the golden one's worth an Epic cocoon", cocoons("Epic") == had + 1, cocoons("Epic") - had)
local got = 2
had = cocoons()
for pass = 1, 3 do
	act = plan.acts[pass]
	for _, f in if act and act.hunt then act.finds else {} do
		if f ~= plain and f ~= golden and start + f.to - 0.6 > clock() then
			catch(f)
			got += 1
		end
	end
end
check("a full basket's a cocoon, once, and so is the golden one, however many there are", got > S.basket.many + 4 and cocoons() == had + 1, got .. " found, " .. cocoons() - had .. " cocoons")
check("...and it says how many", find("Hunt"):FindFirstChild("Count", true) ~= nil and find("Hunt"):FindFirstChild("Count", true).Text == got .. " found", got)
local nobody, all = Play.cut()
check("no words cut off anywhere", nobody == 0, all)
Server.stop()
tick(2)
check("and it's all put away", find("Hunt"):FindFirstChild("Basket", true) == nil and #Workspace.Hunt:GetChildren() == 0)
Load.done()
