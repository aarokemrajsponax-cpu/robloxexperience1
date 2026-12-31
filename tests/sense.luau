-- Orin's sense for when somebody has run out of things to do, on the real client against the real server:
-- that he speaks up when they're standing about, wandering or finished, and not otherwise; that every single
-- thing he can suggest is true, fits in his slip, and that its button really does take them to it.
-- lune run tests/sense.luau [touch]
local Load = require("./load")
-- (Ten in the morning in New York on Wednesday the 14th of October 2026: Vespera's gate is open.)
Load.clock = Load.module("src/shared/Seasons").utc(2026, 10, 14) + 14 * 3600 - 5000
-- (No cocoon running off round the island in the middle of it: he'd wait for that to be over.)
Load.module("src/shared/Config").Runaway.on = false
-- (Roblox's own box for asking a friend.)
local asked = 0
Load.services.SocialService = { CanSendGameInviteAsync = function() return true end, PromptGameInvite = function() asked += 1 end, GameInvitePromptClosed = Load.signal() }
local Play = require("./play")
local check = Load.check
local Vector3, CFrame = Load.Vector3, Load.CFrame
local Workspace, Storage = Load.dm:GetService("Workspace"), Load.dm:GetService("ReplicatedStorage")
local Bases = Load.module("src/server/Services/Bases")
local Config = Load.module("src/shared/Config")
local Economy = Load.module("src/shared/Economy")
local Domain = Load.module("src/shared/Domain")
local First = Load.module("src/shared/First")
local Herald = Load.module("src/client/UI/Herald")
local Handset = Load.module("src/client/Phone/Handset")
local Ideas = Load.module("src/shared/Ideas")
local Mind = Load.module("src/shared/Mind")
local Motion = Load.module("src/server/Motion")
local Orin = Load.module("src/client/Controllers/Orin")
local Panel = Load.module("src/client/UI/Panel")
local Plot = Load.module("src/shared/Plot")
local Sense = Load.module("src/client/Controllers/Sense")
local Tour = Load.module("src/client/Controllers/Tour")
local process, Draw = require("@lune/process"), require("./draw")
local ava, touch = Play.ava, Play.touch
local tick, find, save, stand = Play.tick, Play.find, Play.save, Play.stand
local frame = Plot.frame(Play.base)

local function slip()
	local s = find("Talk/Slip")
	return if s and s.Visible and Orin.peek().word then Load.plain(s.Words.Text) else ""
end
local function changed()
	local home = Bases.peek().homes[ava]
	home.dirty, home.only, home.seen = true, false, true
end
local function island(at)
	ava.Character:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	Motion.placed(Bases.peek().homes[ava].track, at)
end
local function has(text, part)
	return string.find(text, part, 1, true) ~= nil
end
-- Time goes by, with nobody doing anything. (Most of it between looks.) How long it took him to say something.
local function idle(seconds, each)
	local began = Load.clock
	while Load.clock - began < seconds do
		Load.clock += 0.45
		tick(0.05)
		if each then
			each(Load.clock - began)
		end
		if slip() ~= "" then
			return Load.clock - began
		end
	end
	return nil
end
-- (Straight past anything he has to say, and any news at the top of the screen.)
local function past()
	for _ = 1, 60 do
		if not Orin.peek().word and #Orin.peek().queue == 0 and not Herald.busy() then
			return
		end
		Orin.hush()
		tick(1)
	end
end

---------------------------------------------------------------------------------------------------
-- When he speaks up
---------------------------------------------------------------------------------------------------
stand(Plot.Arrive)
tick(8)
past()
check("somebody in their first minutes is never told of anything else", First.fresh(save()) and idle(60, function() Orin.hush() end) == nil or Sense.peek().last == "")
-- Somebody who has had their first few battles, and has everything Orin says to newcomers behind them.
local s = save()
local kept = {}
for _, name in { "hello", "ready", "pad", "train", "prize", "done", "tour", "arena", "backWon", "ability", "queue", "gate", "old", "snatched", "woke", "soon", "who" } do
	s.orin[name] = true
end
for _, p in Load.module("src/shared/OrinBook").PROUD do
	s.orin[p.id] = true
end
for _, name in { "call_happened", "call_true", "call_was", "call_why" } do
	s.orin[name] = true
end
s.step, s.rides, s.won, s.opened = 0, 6, 2, 4
s.hatching, s.queue, s.money = {}, {}, 40
s.pets = { { uid = 9001, id = "pup", level = 2 }, { uid = 9002, id = "bunny", level = 2 } }
changed()
tick(2)
past()
Sense.reset()
local function settle()
	past()
	if Panel.current() then
		Panel.close()
	end
	if Handset.on() then
		Handset.close(true)
	end
	Tour.away()
	Load.clock += 62 -- (whatever they were being shown the way to is over)
	tick(1)
	stand(Plot.Arrive)
	tick(0.3)
	past()
	Sense.reset()
end
settle()
-- (With hardly any money: the awards for all that have just paid out, and he'd say what they could buy.)
s.money = 40
changed()
Sense.reset()
local took = idle(40)
check("standing on one spot at home: he says something, after a little while and not at once", took ~= nil and took >= 9 and took <= 20, took)
check("...one thing, with a button that goes to it", Orin.suggesting() and find("Talk/Slip/Go").Visible, slip())
check("...it's something they've never tried", Sense.peek().last ~= "" and Sense.peek().why == "still", Sense.peek().last .. ", " .. Sense.peek().why .. ", with $" .. s.money)
local first = Sense.peek().last
Orin.hush()
tick(1)
check("still there an hour later: he doesn't go on about it to nobody", idle(300) == nil, slip())
-- (Back at the keyboard.)
stand(Plot.Arrive + Vector3.new(6, 0, -4))
took = idle(200)
check("back again: the next thing, and not the same one", took ~= nil and Sense.peek().last ~= first, Sense.peek().last)
past()
Sense.reset()
do
	-- Round and round their own hall, never doing a thing: anybody could see they're bored (tests/body.luau).
	local k = 0
	took = idle(90, function()
		k += 1
		stand(Plot.Arrive + Vector3.new(math.sin(k * 1.1) * 7, 0, math.cos(k * 1.1) * 7 - 8))
	end)
	check("round and round in circles with nothing coming of it: he sees how bored they are, and soon", took ~= nil and took > 9 and took < 30 and Sense.peek().why == "bored", tostring(took) .. " " .. Sense.peek().why)
	settle()
	-- Wandering: a stroll along the road outside, on and on. No hurry about that.
	k = 0
	took = idle(120, function(t)
		local at = Plot.CENTRE + Plot.out(Plot.turnOf(Play.base) + t * 5) * 100
		island(at)
	end)
	check("strolling about out there with nothing coming of it: he notices that too, in a good while", took ~= nil and took > 38 and Sense.peek().why == "wander", tostring(took) .. " " .. Sense.peek().why)
end
settle()
do
	-- A battle, a cocoon and a workout, one after another; then what?
	local home = 0
	idle(12, function() end)
	past()
	Sense.reset()
	local k = 0
	local function about()
		k += 1
		stand(Plot.Arrive + Vector3.new(math.sin(k / 3) * 12, 0, math.cos(k / 3) * 8 - 8))
	end
	idle(11, about)
	s.rides += 1
	s.opened += 1
	s.levels.speed += 1
	changed()
	took = idle(60, about)
	check("been up, opened it, trained: he has the next thing ready within seconds", took ~= nil and took < 12 and Sense.peek().why == "done", tostring(took) .. " " .. Sense.peek().why)
end
settle()
s.settings.tips = false
changed()
check("told to keep his tips to himself, he does", idle(80) == nil, slip())
s.settings.tips = true
changed()
settle()
Play.press("Home/Menus/Pets")
tick(0.5)
check("in the middle of a menu, he waits", Panel.current() == "Pets" and idle(60) == nil, slip())
settle()
do
	-- Waved away, again and again.
	local gaps = {}
	for n = 1, 3 do
		local at = 0
		took = idle(700, function()
			at += 1
			stand(Plot.Arrive + Vector3.new((at % 40) / 10, 0, 0))
		end)
		table.insert(gaps, took or -1)
		if took then
			Play.press("Talk/Slip/Close")
			tick(1)
		end
	end
	check("waved away: he leaves it a lot longer, and then he as good as stops", gaps[1] > 0 and gaps[2] > gaps[1] * 2 and gaps[3] == -1, table.concat(gaps, " "))
	check("...and it's remembered: he'll say less from now on", Mind.read(s.mind, "listen") < 0.4 and Mind.gap(s.mind, s.rides) > 1.1, Mind.gap(s.mind, s.rides))
end

---------------------------------------------------------------------------------------------------
-- Every one of them
---------------------------------------------------------------------------------------------------
local bare = {}
for k, v in s do
	bare[k] = if type(v) == "table" then table.clone(v) else v
end
local function pets(n, id)
	local list = {}
	for k = 1, n do
		list[k] = { uid = 9000 + k, id = id or ({ "pup", "bunny", "tabby", "piglet", "hamster", "bear" })[(k - 1) % 6 + 1], level = 1 }
	end
	return list
end
local vespera = Storage.Vespera
local weaponPrice, trickPrice = math.huge, math.huge
for _, w in Config.Weapons do
	weaponPrice = if not w.premium and w.price > 0 then math.min(weaponPrice, w.price) else weaponPrice
end
for _, a in Config.Abilities do
	trickPrice = if not a.premium then math.min(trickPrice, a.price) else trickPrice
end
local bea = Load.Instance.new("Player")
bea.Name, bea.DisplayName, bea.UserId = "bea", "Bea", 77
local stats = Load.Instance.new("Folder")
stats.Name, stats.Parent = "leaderstats", bea
local other = Load.Instance.new("IntValue")
other.Name, other.Parent, other.Value = "Won", stats, 20
-- (What has to be so for each of them to be the one he thinks of.)
local WHEN = {
	nest = function() s.hatching = { { nest = 1, rarity = "Rare", opens = 0, of = 30 } } end,
	boss = function() s.money = Config.Vespera.cost end,
	explore = function() s.orin.explore = nil end,
	bossSoon = function() s.money, s.orin.gate = Config.Vespera.cost * 0.5, nil end,
	weapon = function() s.money = weaponPrice end,
	trick = function() s.money = trickPrice end,
	star = function()
		s.stars = 0
		for name in s.levels do s.levels[name] = Config.Stars.every end
		s.money = Economy.starPrice(0)
	end,
	fuse = function() s.pets, s.spaces = pets(9, "pup"), 6 end,
	trade = function() s.pets, s.spaces = pets(14), 6 end,
	stand = function() s.pets, s.spaces, s.money = pets(9), 6, Economy.spacePrice(6) end,
	train = function() s.money = 5000 end,
	level = function() s.money = 5000 end,
	pad = function() s.pets, s.pad = pets(6), 40000 end,
	storm = function() Storage.Party:SetAttribute("StormTo", Load.clock + 5000 + 600) end,
	goals = function() end,
	road = function()
		local now = Load.clock + 5000
		for _, stop in Config.Road.stops do
			if stop.cocoon then
				s.walk = { day = Load.module("src/shared/Goals").day(now), steps = stop.at - 1 }
				break
			end
		end
	end,
	cuddle = function() end,
	phone = function() end,
	style = function() s.money = 100000 end,
	friend = function() end,
	book = function() end,
	again = function() end,
	-- (Somebody else about, who's been at it for ages; and somebody who has only just come.)
	mentor = function() s.won, other.Value = 2, 60; table.insert(Load.players, bea) end,
	young = function() s.won, s.rides, other.Value = 60, 50, 1; table.insert(Load.players, bea) end,
}
local Home = Load.module("src/client/Controllers/Home")
local quiet, wrong, long, odd = {}, {}, {}, {}
local shown = {}
for _, kind in Ideas.LIST do
	settle()
	for k, v in bare do
		s[k] = if type(v) == "table" then table.clone(v) else v
	end
	s.rides, s.orin.goals, s.orin.phone, s.orin.cuddle, s.orin.friend, s.orin.book = 8, nil, nil, nil, nil, nil
	s.vespera.tries, s.vespera.wins, s.styles, s.mind, other.Value = 0, 0, {}, Mind.new(), 20
	WHEN[kind.id]()
	changed()
	-- (A storm's in the news first, once the server has seen it; and he waits for that to have gone.)
	tick(if kind.id == "storm" then 3 else 0.4)
	past()
	Sense.reset()
	local told = Sense.peek().told
	for _, other in Ideas.LIST do
		told[other.id] = if other ~= kind then true else nil
	end
	local got = idle(30)
	local there = table.find(Load.players, bea)
	if there then
		table.remove(Load.players, there)
	end
	if not got or Sense.peek().last ~= kind.id then
		table.insert(quiet, kind.id .. " (" .. Sense.peek().last .. ")")
		continue
	end
	local say, go = slip(), nil
	shown[kind.id] = say
	if process.env.SNAP then
		-- (SNAP=<folder>: what it looks like, for tools/ui/render.py to draw.)
		tick(3)
		Draw.screen(Play.gui, if touch then { 844, 390 } else { 1280, 720 }, process.env.SNAP .. "/" .. (if touch then "phone-" else "desktop-") .. kind.id .. ".json")
	end
	if #say > 92 then
		table.insert(long, kind.id .. " (" .. #say .. ")")
	end
	if has(say, "{") or has(say, "nil") or has(say, "  ") then
		table.insert(odd, say)
	end
	do
		local found = kind.find(s, { now = Load.clock + 5000, me = ava.UserId, income = 10, pad = 40000, day = Load.module("src/client/Controllers/Court").today(s), storm = true, friends = 0, invite = true, old = { name = "Bea", won = 60 }, young = "Bea", near = true, sight = "Weapons" })
		go = found and found.go
	end
	local spot = ava.Character.HumanoidRootPart.CFrame.Position
	for _ = 1, 40 do
		-- (Vespera takes him a line or two to get to: the buttons come with the last.)
		if find("Talk/Slip/Go").Visible then
			break
		end
		tick(0.5)
	end
	if kind.id == "boss" and not find("Talk/Slip/No").Visible then
		table.insert(wrong, "boss: no way to say no")
	end
	Play.press("Talk/Slip/Go")
	tick(1.6)
	local good, what = false, ""
	if not go then
		what = "nothing to go to"
	elseif go.menu then
		good, what = Panel.current() == go.menu, tostring(Panel.current())
		if good and go.at then
			local there = Panel.find(go.at)
			good, what = there ~= nil and there.Visible and Tour.on(), "at " .. go.at
		end
		if good and go.tab then
			local tabs = Panel.find("Tabs") or Panel.find("Head/Tabs")
			what = "tab " .. go.tab
			good = tabs == nil or tabs:FindFirstChild(go.tab, true) ~= nil
		end
	elseif go.walk then
		local n = 0
		for _, d in (Workspace:FindFirstChild("Guide") or Workspace):GetChildren() do
			n += if d.Name == "Arrow" and d.CFrame.Position.Y > -50 then 1 else 0
		end
		local line = find("Home/Goal")
		good, what = n >= 2 and line.Visible, n .. " arrows, " .. (if line.Visible then line.Text.Text else "no line")
	elseif go.phone then
		good, what = Handset.on() and Handset.peek().current ~= nil and Handset.peek().current.app.name == go.phone, tostring(Handset.peek().current and Handset.peek().current.app.name)
	elseif go.play then
		tick(3)
		good, what = ava:GetAttribute("Place") == "arena", tostring(ava:GetAttribute("Place"))
		if good then
			Play.press("Fight/Leave")
			tick(0.3)
			if ava:GetAttribute("Place") ~= "home" then
				Play.press("Fight/Leave")
			end
			tick(4)
		end
	elseif go.invite then
		good, what = s.orin.friend == true and asked == 1, asked .. " asked"
	end
	if not good then
		table.insert(wrong, kind.id .. ": " .. what)
	end
end
for id, say in shown do
	print("  " .. id .. ": " .. say)
end
check("each of the " .. #Ideas.LIST .. " he can think of comes up when it's true", #quiet == 0, table.concat(quiet, ", "))
check("...fits in his slip", #long == 0, table.concat(long, ", "))
check("...and reads right", #odd == 0, table.concat(odd, " / "))
check("...and its button really does take them there", #wrong == 0, table.concat(wrong, " | "))
---------------------------------------------------------------------------------------------------
-- Out of the house
---------------------------------------------------------------------------------------------------
do
	-- (Where the arrows on the ground go.)
	local Trail = Load.module("src/client/Views/Trail")
	local stops, step = {}, Trail.step
	Trail.step = function(now, at, all, ...)
		stops = all
		return step(now, at, all, ...)
	end
	for k, v in bare do
		s[k] = if type(v) == "table" then table.clone(v) else v
	end
	-- Somebody new, who's told to go and train and doesn't. (They've never been up to a battle, either.)
	local function newcomer(step)
		settle()
		s.step, s.rides, s.won, s.opened, s.mind = step, 0, 0, 1, Mind.new()
		s.orin.explore, s.orin.done, s.orin.phone, s.orin.cuddle = nil, nil, nil, nil
		changed()
		tick(0.3)
		past()
		Sense.reset()
		local n = 0
		return idle(150, function()
			n += 1
			stand(Plot.Arrive + Vector3.new(math.sin(n / 5) * 9, 0, math.cos(n / 7) * 6 - 8))
			if Sense.peek().last == "" then
				Orin.hush() -- (whatever else he'd be telling them)
			end
		end)
	end
	local took_ = newcomer(First.TRAIN)
	check("somebody new who isn't doing what the line at the top says: before long, there's more to it than that", took_ ~= nil and took_ > 45 and took_ < 90 and has(slip(), "more than your base"), tostring(took_) .. " " .. slip())
	Play.press("Talk/Slip/Go")
	tick(0.2)
	check("...and the way there is lit, though there's still a machine to go to", has(find("Home/Goal").Text.Text, "This way to"), find("Home/Goal").Text.Text)
	newcomer(First.OPEN)
	check("...but not with a cocoon still to open", Sense.peek().last == "", Sense.peek().last)
	s.orin.done, s.step, s.opened, s.won = true, 0, 4, 2
	s.rides, s.mind, s.orin.explore, s.hatching = 8, Mind.new(), nil, {}
	local seen, lost, clipped, names = {}, {}, {}, {}
	for n = 1, #Plot.Sights + 1 do
		settle()
		s.mind, s.money = Mind.new(), 0
		changed()
		tick(0.3)
		past()
		Sense.reset()
		local told = Sense.peek().told
		for _, other_ in Ideas.LIST do
			told[other_.id] = if other_.id ~= "explore" then true else nil
		end
		if not idle(40) then
			break
		end
		local say = slip()
		table.insert(names, say)
		if n == 1 then
			check("somebody who's never left their base is told there's more", has(say, "more than your base") and s.orin.explore ~= true, say)
		elseif n == 2 then
			check("...and once they've been out he remembers they have", s.orin.explore == true and not has(say, "more than your base"), say)
		end
		if seen[say] then
			table.insert(lost, "twice: " .. say)
		end
		seen[say] = true
		Play.press("Talk/Slip/Go")
		tick(0.2)
		local line = find("Home/Goal").Text.Text
		if not has(line, "This way to") then
			table.insert(lost, "no line: " .. line)
		end
		-- (On foot, by the arrows.)
		local there = false
		for _ = 1, 60 * 20 do
			local to = stops[1]
			if not to then
				there = true
				break
			end
			local at = ava.Character.HumanoidRootPart.CFrame.Position
			local gap = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
			local new = at + (if gap.Magnitude > 0.01 then gap.Unit * math.min(gap.Magnitude, 1.6) else Vector3.zero)
			local mine = Play.plot:PointToObjectSpace(new)
			ava.Character:PivotTo(CFrame.new(new.X, Plot.CENTRE.Y + 3 + (if math.abs(mine.X) < 38 and mine.Z < -20 and mine.Z > -84 then Plot.FLOOR else 0), new.Z))
			Motion.placed(Bases.peek().homes[ava].track, new - Vector3.new(0, 3, 0))
			for _, shop in Plot.Shops do
				local p = Plot.around(shop.turn, shop.far):PointToObjectSpace(new)
				if math.abs(p.X) < 11 and math.abs(p.Z) < 7.5 then
					clipped[line .. " through " .. shop.name] = true
				end
			end
			for b = 1, Plot.COUNT do
				local p = Plot.frame(b):PointToObjectSpace(new)
				if math.abs(p.X) < Plot.WIDE / 2 and p.Z < Plot.HALL.front - 1 and (b ~= Play.base or math.abs(p.X) > Plot.HALL.right) then
					clipped[line .. " through base " .. b] = true
				end
			end
			tick(0.05)
		end
		if not there or has(find("Home/Goal").Text.Text, "This way to") then
			table.insert(lost, "never got there: " .. line)
		end
	end
	Trail.step = step
	local through = {}
	for what in clipped do
		table.insert(through, what)
	end
	check("...a different thing to see every time, and the arrows get them to it", #lost == 0 and #names >= #Plot.Sights - 1, #names .. " " .. table.concat(lost, " | "))
	check("...round the stands, not through them", #through == 0, table.concat(through, " | "))
	print("  out and about: " .. table.concat(names, " / "))
end

---------------------------------------------------------------------------------------------------
-- Vespera, and no thank you
---------------------------------------------------------------------------------------------------
do
	local function reads(name)
		return find("Talk/Slip/" .. name):FindFirstChildWhichIsA("TextLabel", true).Text
	end
	-- What he says about her, the whole of it, up to the question; nil if he doesn't bring her up.
	local function brings()
		settle()
		s.money, s.hatching = Config.Vespera.cost * 2, {}
		changed()
		tick(0.4)
		past()
		Sense.reset()
		local told = Sense.peek().told
		for _, other_ in Ideas.LIST do
			told[other_.id] = if other_.id ~= "boss" then true else nil
		end
		if not idle(60) then
			return nil
		end
		local lines = { slip() }
		for _ = 1, 40 do
			if find("Talk/Slip/No").Visible then
				break
			end
			tick(0.5)
			if slip() ~= lines[#lines] then
				table.insert(lines, slip())
			end
		end
		return table.concat(lines, " ")
	end
	for k, v in bare do
		s[k] = if type(v) == "table" then table.clone(v) else v
	end
	s.rides, s.mind, s.vespera.tries, s.vespera.wins = 8, Mind.new(), 0, 0
	local first = brings()
	check("he tells them who she is, and asks", first ~= nil and has(first, "Vespera") and has(first, "?") and has(first, "cocoon") and reads("Go") == "Yes" and reads("No") == "No", first)
	local had, where = s.money, ava.Character.HumanoidRootPart.CFrame.Position
	Play.press("Talk/Slip/No")
	tick(1.5)
	check("no: that's fine, and that's the end of it", has(slip(), "Perhaps another time") and s.money == had and (ava.Character.HumanoidRootPart.CFrame.Position - where).Magnitude < 1 and find("Home/Play").Visible, slip())
	check("...he's told, and it's kept", s.mind.her.no == 1 and s.mind.her.at == 8, s.mind.her.no)
	s.rides = 10
	check("a battle or two later he doesn't bring her up", brings() == nil, slip())
	s.rides = 20
	local second = brings()
	check("...a good while later he may, and not in the same words", second ~= nil and second ~= first and find("Talk/Slip/No").Visible, second)
	Play.press("Talk/Slip/No")
	s.rides = 60
	tick(1)
	local third = brings()
	check("...and once more, differently again", third ~= nil and third ~= second and third ~= first, third)
	Play.press("Talk/Slip/No")
	s.rides = 5000
	tick(1)
	check("...and after that, never by himself", brings() == nil, slip())
	s.mind = Mind.new()
	brings()
	Play.press("Talk/Slip/Go")
	tick(1.5)
	check("yes: he's glad, and they're shown the way to her gate, on foot", has(slip(), "Brave") and has(find("Home/Goal").Text.Text, "boss") and s.mind.her.no == 0, slip() .. " / " .. find("Home/Goal").Text.Text)
end
local n = 0
for _ in Play.broken do
	n += 1
end
check("nothing broke, on any frame", n == 0, n)
do
	local cut, which = Play.cut()
	check("no words cut off anywhere on the way", cut == 0, which)
end
Load.done()
