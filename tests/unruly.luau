-- Not a test: people who do as they like. Somebody brand new, on the real client against the real server, who
-- doesn't read, wanders off, presses everything, stands about, says no to everything, fights without once picking
-- a cocoon up, or leaves half way. Written down: how long before they get the point of it (or whether they do),
-- how long they go with nothing good happening, how often the game says the same thing to them, and whatever they
-- manage to break, buy or lose by accident.
-- What happens to them is measured. Whether they'd enjoy it isn't: they're stand-ins, not people.
--   lune run tests/unruly.luau <who> [minutes] [seed] [touch] [log]
--   (SAVE=<file>: they come back with what they had, and it's put there again when they go.)
local process, fs, serde = require("@lune/process"), require("@lune/fs"), require("@lune/serde")
local args = process.args
-- (tests/play.luau takes the first word for "touch".)
local WHO, MINUTES, SEED = args[1] or "skims", tonumber(args[2]) or 8, tonumber(args[3]) or 1
local touch, loud = table.find(args, "touch") ~= nil, table.find(args, "log") ~= nil
local Load = require("./load")
Load.clock = Load.module("src/shared/Seasons").utc(2026, 10, 14) + 14 * 3600 + 700 - 5000 + SEED * 40
Load.touch = touch
local SAVE = process.env.SAVE
if SAVE and fs.isFile(SAVE) then
	Load.saves["501"] = serde.decode("json", fs.readFile(SAVE))
end
local Play = require("./play")
local Vector3, CFrame = Load.Vector3, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Bases = Load.module("src/server/Services/Bases")
local Round = Load.module("src/server/Services/RoundService")
local Config = Load.module("src/shared/Config")
local Handset = Load.module("src/client/Phone/Handset")
local HomeHud = Load.module("src/client/UI/HomeHud")
local Motion = Load.module("src/server/Motion")
local Orin = Load.module("src/client/Controllers/Orin")
local Panel = Load.module("src/client/UI/Panel")
local Plot = Load.module("src/shared/Plot")
local Practice = Load.module("src/client/Controllers/Practice")
local Reveal = Load.module("src/client/Controllers/Reveal")
local Room = Load.module("src/shared/Room")
local Trail = Load.module("src/client/Views/Trail")
local ava, tick, find, save = Play.ava, Play.tick, Play.find, Play.save
local random = Load.Random.new(SEED * 7919 + #WHO * 31)

---------------------------------------------------------------------------------------------------
-- Who. At home, every so often (`pace`, seconds) they pick something to do, by these weights:
--   follow  what the screen's pointing at (nobody else ever looks)   roam  off somewhere on the island
--   tap     some button or other that's on the screen                use   E, if there's anything to press it for
--   play    PLAY, whenever it's there                                stand  nothing, for a bit
--   menu    one of the buttons down the left, and have a poke round in it
-- `late`: seconds before they do anything. `no`: they shut whatever turns up. `fight`: how they carry on in a battle:
--   tries   goes for one, badly        hits  only hits people         away  stands there
--   runs    round and round            taps  any key, all the time    leaves  off home after a few seconds
---------------------------------------------------------------------------------------------------
local PEOPLE = {
	skims = { sort = "never reads a word; does whatever's shiny", pace = 1.6, follow = 3, use = 4, play = 1, tap = 1, roam = 2, fight = "tries" },
	wanders = { sort = "off exploring, and presses E at things", pace = 3, roam = 8, use = 3, play = 0.25, fight = "runs" },
	taps = { sort = "presses everything, all the time", pace = 0.35, tap = 10, roam = 2, use = 2, fight = "taps" },
	stands = { sort = "puts it down for three minutes, then has a look", pace = 6, late = 180, stand = 6, use = 2, play = 1, roam = 2, fight = "away" },
	no = { sort = "no to everything: shuts it, waves it away", pace = 2, no = true, roam = 4, use = 2, play = 1, fight = "tries" },
	fights = { sort = "only wants to battle; never opens or buys a thing", pace = 1, play = 10, roam = 1, fight = "tries" },
	home = { sort = "won't go up to a battle, whatever anybody says", pace = 2.5, use = 5, roam = 4, menu = 3, never = true, fight = "away" },
	hits = { sort = "hits people and never picks one up", pace = 2, play = 4, use = 2, roam = 2, tap = 1, fight = "hits" },
	shops = { sort = "in every menu, and wants all of it", pace = 2, menu = 8, use = 1, play = 0.6, roam = 1, fight = "tries" },
	quits = { sort = "leaves every battle after a few seconds", pace = 2, play = 4, use = 2, roam = 2, fight = "leaves" },
	dawdles = { sort = "four, on a tablet: slow, and forgets what they were doing", pace = 5, stand = 4, roam = 4, use = 2, tap = 2, play = 0.5, fight = "runs" },
	contrary = { sort = "does the opposite of what it says", pace = 2, contrary = true, roam = 6, tap = 1, menu = 2, use = 0.6, play = 0.3, fight = "hits" },
}
local me = assert(PEOPLE[WHO], "nobody called " .. WHO)

---------------------------------------------------------------------------------------------------
-- What's on the screen
---------------------------------------------------------------------------------------------------
local view, stops = nil, {}
local update, step = HomeHud.update, Trail.step
HomeHud.update = function(v, dt)
	view = v
	update(v, dt)
end
Trail.step = function(now, at, all, ...)
	stops = all
	return step(now, at, all, ...)
end
local began = Load.clock
local function now()
	return Load.clock - began
end
local function stamp(t)
	return string.format("%d:%02d", t // 60, math.floor(t % 60))
end
local function say(kind, text)
	if loud then
		print(string.format("%5s  %-8s %s", stamp(now()), kind, text))
	end
end
local function there(o)
	while o do
		if o:IsA("GuiObject") and not o.Visible then
			return false
		elseif o:IsA("ScreenGui") then
			return o.Enabled
		end
		o = o.Parent
	end
	return false
end
-- Every button they could press just now. (With a menu up it's in front of all the rest.)
local function buttons()
	local all, menu = {}, Panel.current()
	for _, screen in Play.gui:GetChildren() do
		if screen:IsA("ScreenGui") and screen.Enabled then
			for _, b in screen:GetDescendants() do
				if b:IsA("GuiButton") and there(b) and (not menu or string.find(b:GetFullName(), "Panel", 1, true) or string.find(b:GetFullName(), "Menu", 1, true) and screen.Name ~= "Home") then
					table.insert(all, b)
				end
			end
		end
	end
	return all
end

---------------------------------------------------------------------------------------------------
-- What comes of it
---------------------------------------------------------------------------------------------------
local firsts, order = {}, {}
local function first(what)
	if not firsts[what] then
		firsts[what] = now()
		table.insert(order, what)
		say("FIRST", what)
	end
end
-- (Something good: anything they'd notice and be glad of.)
local good, goodAt, dry, dryAt, goods = 0, 0, 0, 0, {}
local function nice(what)
	good += 1
	goods[what] = (goods[what] or 0) + 1
	if now() - goodAt > dry then
		dry, dryAt = now() - goodAt, goodAt
	end
	goodAt = now()
	say("nice", what)
end
-- A cocoon of their own, however they came by it: how many battles ended with one, and how long they went without.
local keeps = { n = 0, battles = 0, with = 0, at = 0, dry = 0, dryAt = 0, any = false }
local give = Bases.give
Bases.give = function(player, rarity, ...)
	if player == ava then
		keeps.n += 1
		keeps.any = true
		if now() - keeps.at > keeps.dry then
			keeps.dry, keeps.dryAt = now() - keeps.at, keeps.at
		end
		keeps.at = now()
		say("KEPT", "a " .. rarity .. " cocoon")
	end
	return give(player, rarity, ...)
end
local onReport = Round.onReport
Round.onReport = function(player, r)
	if player == ava then
		keeps.battles += 1
		keeps.with += if keeps.any then 1 else 0
		keeps.any = false
		local made = if Round.spun then Round.spun(player) else nil
		say("BATTLE", string.format("held %d s, %d hits, %d out, %d grabs, won %d%s", r.held, r.hits, r.outs, r.grabs, r.won, if made then ", silk " .. made.n else ""))
	end
	return onReport(player, r)
end
local bad = {}
local function wrong(what)
	bad[what] = (bad[what] or 0) + 1
	say("BAD", what)
end
-- What they've been told, and how often it's the same thing.
local told, last, saidAt = {}, {}, {}
local function heard(kind, text)
	local about = string.gsub(text, "[%d:%.,%$KM]+", "#")
	if about == last[kind] then
		return
	end
	last[kind] = about
	if about ~= "" then
		local k = kind .. ": " .. about
		told[k] = (told[k] or 0) + 1
		saidAt[kind] = now()
		say(kind, text)
	end
end
local function words(path)
	local at = find(path)
	return if at and there(at) and at:IsA("TextLabel") then at.Text else ""
end
local was, since = nil, { goal = 0, still = 0, stuck = 0 }
local lostFor, lostMost, lostAt, homeFor, upFor = 0, 0, 0, 0, 0
local shutFor, shutMost, shutAt = 0, 0, 0
local hurtAt, heldMost, heldFor, grabbed, landed, rounds, inRow, rowMost = 0, 0, 0, 0, 0, 0, 0, 0
local paid, gamed = 0, 0
local settings
local function look(dt)
	local s = save()
	local up = ava:GetAttribute("Place") ~= "home"
	if up then
		upFor += dt
	else
		homeFor += dt
	end
	local levels, owned = 0, s.spaces
	for _, l in s.levels do
		levels += l
	end
	for _, list in { s.weapons, s.abilities, s.styles } do
		for _ in list do
			owned += 1
		end
	end
	local n = { pets = #s.pets, opened = s.opened, won = s.won, rides = s.rides, levels = levels, owned = owned, money = s.money, stars = if s.step == 0 then 5 else s.step, snatched = s.orin.snatched == true }
	if was then
		if n.snatched and not was.snatched then
			first("has their cocoon back")
			nice("snatched")
		end
		if n.opened > was.opened then
			first("opens a cocoon")
			nice("opened")
		end
		if n.levels > was.levels then
			first("trains")
			nice("trained")
		end
		if n.owned > was.owned then
			first("buys something with money")
			nice("bought")
		end
		if n.money > was.money + math.max(20, was.money * 0.03) then
			nice("money")
		end
		if n.rides > was.rides then
			first(if n.rides == 1 then "in a battle" elseif n.rides == 2 then "goes up again" else "a third time")
			rounds += 1
		end
		if n.won > was.won then
			first("wins one")
			nice("won")
			inRow = 0
		end
		if n.stars == 5 and was.stars < 5 then
			first("all five stars")
			nice("stars")
		end
		if n.pets < was.pets then
			wrong("lost a pet (" .. was.pets .. " to " .. n.pets .. ")")
		end
	end
	was = n
	-- In the battle.
	local holding = ava.Character and ava.Character:GetAttribute("Holding")
	if up and holding then
		if heldFor == 0 then
			grabbed += 1
			first("has hold of one")
			nice("grabbed")
		end
		heldFor += dt
		heldMost = math.max(heldMost, heldFor)
	else
		heldFor = 0
	end
	local match = up and Round.peek().match
	local f = match and match.contest and match.contest.fighters.p501
	if f and match.report and match.report.did and match.report.did.p501 then
		local hits = match.report.did.p501.hits or 0
		if hits > hurtAt then
			landed += 1
			first("hits somebody")
			nice("hit")
		end
		hurtAt = hits
	end
	-- The words.
	heard("goal", if not up then words("Home/Goal/Text") else "")
	local slip = find("Talk/Slip")
	heard("Orin", if slip and slip.Visible and slip:FindFirstChild("Words") then Load.plain(slip.Words.Text) else "")
	heard("banner", words("Herald/Notice/Title"))
	heard("fight", if up then (function()
		local fight = find("Fight")
		local line = fight and fight:FindFirstChild("Line", true)
		return if line and there(line) then line.Text else ""
	end)() else "")
	-- At home with nothing on and nothing asked of them: that's lost.
	local v = view
	local idle = not up and v and not Panel.current() and not Reveal.running() and not Handset.on() and not Practice.on() and find("Home").Enabled
	if idle and words("Home/Goal/Text") == "" then
		lostFor += dt
		if lostFor > lostMost then
			lostMost, lostAt = lostFor, now()
		end
	else
		lostFor = 0
	end
	-- No PLAY, for longer than a film.
	if not up and not there(find("Home/Play")) and not Panel.current() and not Reveal.running() then
		shutFor += dt
		if shutFor > shutMost then
			shutMost, shutAt = shutFor, now()
		end
	else
		shutFor = 0
	end
	-- Can't move, at home, and nothing on the screen to say why.
	local root = ava.Character and ava.Character:FindFirstChild("HumanoidRootPart")
	if idle and root and root.Anchored and not Bases.peek().homes[ava].training then
		since.stuck += dt
		if since.stuck > 6 and since.stuck - dt <= 6 then
			wrong("held still for no reason they can see")
		end
	else
		since.stuck = 0
	end
	if #Load.prompts > paid then
		for k = paid + 1, #Load.prompts do
			local item = Load.module("src/shared/Products").byProduct
			wrong("a box for spending Robux came up (" .. tostring(item and item[Load.prompts[k].product] and item[Load.prompts[k].product].id or Load.prompts[k].product) .. "), after " .. tostring(Load.pressed))
		end
		paid = #Load.prompts
	end
	settings = settings or serde.encode("json", s.settings)
	-- (Games on the phone, and a pet to stroke: that's something to do as well.)
	gamed += if Handset.on() then dt else 0
end

---------------------------------------------------------------------------------------------------
-- At home
---------------------------------------------------------------------------------------------------
local function at_()
	return ava.Character.HumanoidRootPart.CFrame.Position
end
local function island(at, face)
	local up = at + Vector3.new(0, 3, 0)
	ava.Character:PivotTo(if face then CFrame.lookAt(up, up + face) else CFrame.new(up))
	Motion.placed(Bases.peek().homes[ava].track, at)
end
local PACE = 16
local going, doing, doAt, doneAt = nil, "", 0, 0
local function floorOf(at)
	-- (Up the steps, in a base.)
	local mine = Play.plot:PointToObjectSpace(at)
	return Plot.CENTRE.Y + (if math.abs(mine.X) < 38 and mine.Z < -20 and mine.Z > -84 then Plot.FLOOR else 0)
end
local function walk(dt, to)
	local at = at_()
	local gap = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
	if gap.Magnitude < 1.5 or ava.Character.HumanoidRootPart.Anchored then
		return gap.Magnitude < 1.5
	end
	local new = at + gap.Unit * math.min(gap.Magnitude, PACE * dt)
	island(Vector3.new(new.X, floorOf(new), new.Z), gap)
	return false
end
local function fire(b)
	Load.pressed = b:GetFullName()
	say("presses", string.gsub(b:GetFullName(), "^.-PlayerGui%.", ""))
	Load.signalOf(b, "Activated"):Fire()
end
local function pick()
	-- (By weight.)
	local all, sum = {}, 0
	for _, what in { "follow", "roam", "tap", "use", "play", "stand", "menu" } do
		local w = me[what] or 0
		if what == "play" and (me.never or not find("Home/Play").Visible) or what == "use" and not (view and view.prompt and view.prompt.ready and not (me.never and string.find(view.prompt.title, "Ride", 1, true))) then
			w = 0
		end
		-- (Whoever's contrary doesn't do what it says on the line.)
		if me.contrary and view and view.press and string.lower(view.press) == what then
			w = 0
		end
		sum += w
		table.insert(all, { what, w })
	end
	local r = random:NextNumber() * sum
	for _, a in all do
		r -= a[2]
		if r <= 0 and a[2] > 0 then
			return a[1]
		end
	end
	return "stand"
end
local open = 0
local function home(dt)
	if now() < (me.late or 0) or not ava.Character then
		return
	end
	-- (What's in the way: they tap it till it goes.)
	if Reveal.running() then
		open += dt
		if open > (if WHO == "taps" then 0.4 else 3) then
			local b = find("Reveal/Next")
			if b and there(b) then
				fire(b)
			end
			open = 0
		end
		return
	end
	if Panel.current() then
		open += dt
		if me.no and open > 0.4 then
			Panel.close()
			open = 0
		elseif open > (if WHO == "shops" then 14 elseif WHO == "taps" then 5 else 6) then
			Panel.close()
			open, doAt = 0, 0
		elseif now() >= doAt then
			doAt = now() + math.min(me.pace, 1.4)
			local all = buttons()
			if #all > 0 and (me.tap or me.menu) then
				fire(all[random:NextInteger(1, #all)])
			end
		end
		return
	elseif Handset.on() then
		open += dt
		if open > (if me.no then 0.5 else 15) then
			Handset.close()
			open = 0
		end
		return
	end
	open = 0
	if Practice.on() and Practice.peek() then
		-- (The raccoon's fight. Whoever follows, or fights, has a go; the rest do as they were.)
		local p = Practice.peek()
		heard("raccoon", p.stage .. (if p.stage == "chase" then ", hit " .. string.rep("x", p.hits) else ""))
		if p.stage ~= "film" and p.stage ~= "won" then
			first("the raccoon's back")
			local it = if p.stage == "loose" then p.drop else p.him
			local near = Vector3.new(it.X - at_().X, 0, it.Z - at_().Z).Magnitude
			if me.follow or me.fight == "tries" or me.fight == "hits" then
				walk(dt, it)
			elseif going then
				going = if walk(dt, going) then nil else going
			end
			if now() >= doAt then
				doAt = now() + math.min(me.pace, 1.5) * random:NextNumber(0.5, 1.2)
				if near < 9 or WHO == "taps" then
					Play.key(if p.stage == "loose" and me.fight ~= "hits" then "E" elseif random:NextNumber() < 0.7 then "F" else "E")
				end
			end
		end
		return
	end
	if not view or not find("Home").Enabled then
		return
	end
	local slip = find("Talk/Slip")
	if me.no and slip and slip.Visible and Orin.suggesting() then
		local b = slip:FindFirstChild("No", true) or slip:FindFirstChild("Close", true) or slip:FindFirstChild("X", true)
		if b and b:IsA("GuiButton") and there(b) then
			fire(b)
		else
			Orin.hush()
		end
	end
	if going and (doing == "roam" or doing == "follow") then
		if walk(dt, going) then
			going = nil
		elseif now() < doAt + 9 then
			-- (On the way somewhere, and there's something to press: they might.)
			if view.prompt and view.prompt.ready and not (me.never and string.find(view.prompt.title, "Ride", 1, true)) and (me.use or 0) > 0 and now() - doneAt > 4 and random:NextNumber() < 0.05 * me.use then
				doneAt = now()
				say("presses", "E: " .. view.prompt.title)
				Load.pressed = "E at " .. view.prompt.title
				Play.use()
			end
			return
		end
	end
	if now() < doAt then
		return
	end
	doAt = now() + me.pace * random:NextNumber(0.6, 1.5)
	doing = pick()
	going = nil
	if doing == "follow" then
		local to = stops[#stops]
		for _, stop in stops do
			if (Vector3.new(stop.X - at_().X, 0, stop.Z - at_().Z)).Magnitude > 3 then
				to = stop
				break
			end
		end
		if view.press == "Use" or view.prompt and view.prompt.ready and view.goal and string.find(view.goal, view.prompt.title, 1, true) then
			Load.pressed = "E at " .. (if view.prompt then view.prompt.title else "?")
			say("presses", Load.pressed)
			Play.use()
		elseif view.press == "Play" then
			fire(find("Home/Play"))
		elseif to then
			going = to
		elseif view.canGo and there(find("Home/Goal/Go")) then
			fire(find("Home/Goal/Go"))
		end
	elseif doing == "roam" then
		-- (As a rule not far: round their own place, the plaza, or right across.)
		local far = random:NextNumber()
		if far < 0.55 then
			going = Play.plot * Vector3.new(random:NextNumber(-30, 30), 0, random:NextNumber(-74, 10))
		else
			going = Plot.CENTRE + Plot.out(random:NextNumber(0, 360)) * random:NextNumber(20, 190)
		end
	elseif doing == "tap" then
		local all = buttons()
		if #all > 0 then
			fire(all[random:NextInteger(1, #all)])
		end
		if touch == false and random:NextNumber() < 0.4 then
			Play.key(({ "E", "F", "Q", "One", "Two" })[random:NextInteger(1, 5)])
		end
	elseif doing == "use" then
		Load.pressed = "E at " .. view.prompt.title
		say("presses", Load.pressed)
		Play.use()
	elseif doing == "play" then
		fire(find("Home/Play"))
	elseif doing == "menu" then
		local all = {}
		for _, b in find("Home/Menus"):GetChildren() do
			if b:IsA("GuiButton") and there(b) then
				table.insert(all, b)
			end
		end
		if #all > 0 then
			fire(all[random:NextInteger(1, #all)])
		end
	end
end

---------------------------------------------------------------------------------------------------
-- In a battle
---------------------------------------------------------------------------------------------------
local upAt, resultsAt, swingAt, idleTo, way = nil, 0, 0, 0, nil
local function stepTo(dt, to, speed)
	local at = at_()
	local gap = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
	if gap.Magnitude < 0.6 or ava.Character.HumanoidRootPart.Anchored then
		return true
	end
	local go = gap.Unit * math.min(gap.Magnitude, speed * dt)
	-- (Round whatever's in the way.)
	for _, turn in { 0, 0.7, -0.7, 1.4, -1.4, 2.4 } do
		local g = CFrame.Angles(0, turn, 0) * go
		local x, z = at.X + g.X, at.Z + g.Z
		local y, shut = Room.ground(x, z)
		if not shut and y < at.Y - 3 + 3 then
			local new = Vector3.new(x, y + 3, z)
			ava.Character:PivotTo(CFrame.lookAt(new, new + gap))
			return false
		end
	end
	return true
end
local function arena(dt)
	upAt = upAt or now()
	local phase = Play.phase()
	if phase == "Results" then
		resultsAt += dt
		if resultsAt > 4 then
			resultsAt = -6
			if was and was.won == (Load.wonBefore or 0) then
				inRow += 1
				rowMost = math.max(rowMost, inRow)
			end
			Load.wonBefore = save().won
			for _, name in { "Fight/Home", "Fight/Leave" } do
				local b = find(name)
				if b and there(b) then
					fire(b)
					break
				end
			end
		end
		return
	end
	resultsAt = 0
	if phase ~= "Look" and phase ~= "Fight" or not ava.Character then
		return
	end
	local how = me.fight
	if how == "away" then
		return
	elseif how == "leaves" and phase == "Fight" and now() - upAt > 14 then
		local b = find("Fight/Leave")
		-- (It asks whether they're sure. They are.)
		if b and there(b) then
			upAt = now() - 13
			fire(b)
		end
	elseif how == "taps" then
		if now() >= swingAt then
			swingAt = now() + 0.25
			Play.key(({ "E", "F", "Q", "One", "Two" })[random:NextInteger(1, 5)])
			if random:NextNumber() < 0.06 then
				local all = buttons()
				local b = all[random:NextInteger(1, math.max(1, #all))]
				if b then
					fire(b)
				end
			end
		end
	end
	if now() < idleTo then
		return
	elseif random:NextNumber() < 0.01 then
		idleTo = now() + random:NextNumber(0.4, 2)
	end
	local at = at_()
	local holding = ava.Character:GetAttribute("Holding")
	if how == "runs" or how == "taps" or holding then
		if not way or stepTo(dt, way, 16) or random:NextNumber() < 0.01 then
			way = Vector3.new(random:NextNumber(-70, 70), 0, random:NextNumber(-70, 70))
		end
		if how == "runs" and phase == "Fight" and not holding and random:NextNumber() < 0.03 then
			Play.key("E")
		end
		if holding and now() >= swingAt and random:NextNumber() < 0.05 then
			swingAt = now() + 1.5
			Play.key("F")
		end
		return
	end
	-- What they're after: the nearest one, or (only hits) the nearest person.
	local best, far, person = nil, math.huge, false
	if how ~= "hits" then
		for _, o in Workspace.Cocoons:GetChildren() do
			if o:IsA("BasePart") and o:GetAttribute("State") ~= "held" then
				local d = (Vector3.new(o.CFrame.Position.X - at.X, 0, o.CFrame.Position.Z - at.Z)).Magnitude
				if d < far then
					best, far, person = o.CFrame.Position, d, false
				end
			end
		end
	end
	for _, m in Workspace.ComputerPlayers:GetChildren() do
		local r = m:FindFirstChild("HumanoidRootPart")
		if r and m:GetAttribute("Out") ~= true and (how == "hits" or m:GetAttribute("Holding")) then
			local d = (Vector3.new(r.CFrame.Position.X - at.X, 0, r.CFrame.Position.Z - at.Z)).Magnitude + (if how == "hits" then 0 else 25)
			if d < far then
				best, far, person = r.CFrame.Position, d, true
			end
		end
	end
	if not best then
		return
	end
	local gap = Vector3.new(best.X - at.X, 0, best.Z - at.Z).Magnitude
	if gap > (if person then 3.5 else 1) then
		stepTo(dt, best, 16)
	else
		local new = Vector3.new(at.X, at.Y, at.Z)
		if gap > 0.1 then
			ava.Character:PivotTo(CFrame.lookAt(new, Vector3.new(best.X, at.Y, best.Z)))
		end
	end
	if phase == "Fight" and now() >= swingAt then
		if person and gap < 7 then
			swingAt = now() + random:NextNumber(0.7, 1.6)
			Play.key("F")
		elseif not person and gap < 5 then
			swingAt = now() + random:NextNumber(0.4, 1.3)
			Play.key("E")
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Off they go
---------------------------------------------------------------------------------------------------
if not (SAVE and Load.saves["501"]) then
	Play.stand(Plot.Arrive)
end
local DT = 0.1
while now() < MINUTES * 60 do
	tick(DT)
	look(DT)
	if now() < (me.late or 0) then
		goodAt = now()
	end
	local ok, why = pcall(if ava:GetAttribute("Place") == "home" then home else arena, DT)
	if ava:GetAttribute("Place") == "home" then
		upAt = nil
	end
	if not ok then
		wrong("the stand-in tripped: " .. string.sub(tostring(why), 1, 200))
	end
end
if now() - goodAt > dry then
	dry, dryAt = now() - goodAt, goodAt
end

local s = save()
print(string.format("=== %s%s (seed %d): %s", WHO, if touch then ", on a phone" else "", SEED, me.sort))
local line = {}
for _, what in order do
	table.insert(line, what .. " " .. stamp(firsts[what]))
end
print("  got to:   " .. table.concat(line, ", "))
print(string.format("  ends with $%d, %d pets, %d of %d won, %d stars; %d%% of it in battles", s.money, #s.pets, s.won, s.rides, if s.step == 0 then 5 else s.step - 1, upFor / math.max(1, upFor + homeFor) * 100))
print(string.format("  battles:  picked up %d, longest hold %.0f s, hits landed %d, most without a win %d", grabbed, heldMost, landed, rowMost))
if now() - keeps.at > keeps.dry then
	keeps.dry, keeps.dryAt = now() - keeps.at, keeps.at
end
print(string.format("  kept:     %d cocoons; %d of %d battles seen out ended with one; longest without %.0f s (from %s)", keeps.n, keeps.with, keeps.battles, keeps.dry, stamp(keeps.dryAt)))
print(string.format("  good:     %.1f a minute; longest without any %.0f s (from %s); nothing on the line for up to %.0f s (till %s); no PLAY for up to %.0f s (till %s)", good / MINUTES, dry, stamp(dryAt), lostMost, stamp(lostAt), shutMost, stamp(shutAt)))
if gamed > 0 then
	print(string.format("  phone:    out for %.0f s", gamed))
end
if settings ~= serde.encode("json", s.settings) then
	print("  their settings are now " .. serde.encode("json", s.settings))
end
local said = {}
for k, n in told do
	if n >= 4 and not string.find(k, "^fight") then
		table.insert(said, n .. "x " .. k)
	end
end
table.sort(said)
if #said > 0 then
	print("  told again and again: " .. table.concat(said, " | "))
end
for what, n in bad do
	print("  BAD " .. n .. "x " .. what)
end
local cut, which = Play.cut()
if cut > 0 then
	print("  WORDS CUT OFF " .. which)
end
for what in Play.broken do
	print("  BROKEN " .. string.sub(what, 1, 300))
end
if SAVE then
	Load.server = true
	Load.left:Fire(ava)
	pcall(Load.catchUp)
	Load.server = false
	if Load.saves["501"] then
		fs.writeFile(SAVE, serde.encode("json", Load.saves["501"]))
	end
end
process.exit(0)
