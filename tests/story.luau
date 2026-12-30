-- Not a test: somebody brand new, who does what the screen says and nothing else, and a line for everything
-- that turns up on their screen with how long they've been in. For reading through: does it make sense, is it
-- too much at once, is there always a next thing?
-- lune run tests/story.luau [minutes] [touch] [stubborn: never takes Orin up on anything]
local process = require("@lune/process")
local Load = require("./load")
Load.clock = Load.module("src/shared/Seasons").utc(2026, 10, 14) + 14 * 3600 + 700 - 5000
local Play = require("./play")
local Vector3, CFrame = Load.Vector3, Load.CFrame
local Bases = Load.module("src/server/Services/Bases")
local Coach = Load.module("src/client/Controllers/Coach")
local HomeHud = Load.module("src/client/UI/HomeHud")
local Handset = Load.module("src/client/Phone/Handset")
local Motion = Load.module("src/server/Motion")
local Orin = Load.module("src/client/Controllers/Orin")
local Panel = Load.module("src/client/UI/Panel")
local Plot = Load.module("src/shared/Plot")
local Practice = Load.module("src/client/Controllers/Practice")
local Reveal = Load.module("src/client/Controllers/Reveal")
local RunawayView = Load.module("src/client/Views/RunawayView")
local Trail = Load.module("src/client/Views/Trail")
local ava, tick, find, save = Play.ava, Play.tick, Play.find, Play.save
local minutes = tonumber(process.args[1]) or 8
local stubborn = table.find(process.args, "stubborn") ~= nil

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
local function say(kind, text)
	local t = Load.clock - began
	print(string.format("%2d:%02d  %-8s %s", t // 60, t % 60, kind, text))
end
local function words(path)
	local at = find(path)
	return if at and at:IsA("TextLabel") then at.Text else ""
end
-- Everything there is to read, by where it is.
local was = {}
local function look(kind, text)
	-- (Numbers going up and down aren't news.)
	local about = string.gsub(text, "[%d:%.,%$KM]+", "#")
	if about ~= was[kind] then
		was[kind] = about
		if text ~= "" then
			say(kind, text)
		end
	end
end
local function lines(path, only)
	local at = find(path)
	if not at or not at.Visible then
		return ""
	end
	local out = {}
	for _, d in at:GetDescendants() do
		if d:IsA("TextLabel") and d.Visible and d.Text ~= "" and (not only or table.find(only, d.Name)) then
			table.insert(out, d.Text)
		end
	end
	return table.concat(out, " / ")
end
local function buttons()
	local there = {}
	for _, name in { "Pets", "Goals", "Weapons", "Abilities", "Style", "Shop", "Codes", "Phone" } do
		local b = find("Home/Menus/" .. name)
		if b and b.Visible then
			table.insert(there, name)
		end
	end
	for _, name in { "Play", "Friends", "Vespera", "Season", "Ready" } do
		if find("Home/" .. name).Visible then
			table.insert(there, name)
		end
	end
	return table.concat(there, " ")
end
local pets, wins = 0, 0
local function at_x()
	return Play.plot:PointToObjectSpace(ava.Character.HumanoidRootPart.CFrame.Position)
end
local function record()
	local s = save()
	if process.env.WHERE and Load.clock % 5 < 0.1 then
		print("   at", at_x(), "stops", #stops, stops[#stops], "prompt", view and view.prompt and view.prompt.title, view and view.prompt and view.prompt.price, view and view.money, "press", view and view.press)
	end
	local up = ava:GetAttribute("Place") ~= "home"
	local home = find("Home")
	if home.Enabled then
		look("goal", if find("Home/Goal").Visible then words("Home/Goal/Text") else "")
		look("buttons", buttons())
	end
	local slip = find("Talk/Slip")
	look("Orin", if slip and slip.Visible and Orin.peek().word then Load.plain(slip.Words.Text) .. (if slip.Go.Visible then "  [" .. slip.Go.Face.Does.Text .. "]" else "") else "")
	local card = find("Pointer") and find("Pointer").Enabled and find("Pointer/Card")
	look("shows", if card then card.Words.Text else "")
	local news = find("Herald/Notice")
	look("banner", if news and news.Visible then lines("Herald/Notice") else "")
	local toasts = find("Toasts")
	if toasts then
		local all = {}
		for _, d in toasts:GetDescendants() do
			if d:IsA("TextLabel") and d.Text ~= "" and d.Visible then
				table.insert(all, d.Text)
			end
		end
		look("toast", table.concat(all, " / "))
	end
	look("menu", Panel.current() or "")
	look("phone", if Handset.on() then "out" else "")
	if up and not find("Home").Enabled then
		local line = find("Fight"):FindFirstChild("Line", true)
		look("fight", if line and line.Visible then line.Text else "")
		look("round", tostring(Play.phase()))
	end
	if #s.pets ~= pets then
		pets = #s.pets
		say("HAS", pets .. " pets, $" .. math.floor(s.money))
	end
	if s.won ~= wins then
		wins = s.won
		say("HAS", "won " .. wins .. " of " .. s.rides)
	end
end

local function island(at)
	ava.Character:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	Motion.placed(Bases.peek().homes[ava].track, at)
end
local waited, idle, wasOpen, revealAt, slipAt, resultsAt = 0, 0, 0, 0, 0, 0
local function at_()
	return ava.Character.HumanoidRootPart.CFrame.Position
end
local acted = 0
-- (The next place on the way they're shown that they haven't got to yet.)
local function ahead()
	local at = at_()
	for k, to in stops do
		if Vector3.new(to.X - at.X, 0, to.Z - at.Z).Magnitude > (if k == #stops then 4 else 2.5) then
			return to
		end
	end
	return nil
end
local function home()
	local v = view
	local next_ = ahead()
	if Reveal.running() then
		revealAt += 0.1
		if revealAt > 3.5 then
			local b = find("Reveal/Next")
			if b and b.Visible then
				Play.press("Reveal/Next")
				revealAt = 0
			end
		end
		return
	end
	revealAt = 0
	if Handset.on() then
		wasOpen += 0.1
		if wasOpen > 12 then
			Handset.close()
			wasOpen = 0
		end
		return
	end
	if Panel.current() then
		-- (Whatever's being pointed at, if there's the money for it; and out.)
		wasOpen += 0.1
		if wasOpen > 2.5 and wasOpen < 2.65 then
			local there = Load.module("src/client/Controllers/Tour").peek()
			local pointed = if there and there.stops[there.k] then there.stops[there.k].at else nil
			for _, path in { pointed or "Stage/Get", "Stage/Get", "Picked/Upgrade", "Gift" } do
				local b = Panel.find(path)
				if b and b.Visible and b:IsA("TextButton") then
					say("presses", path .. " in " .. Panel.current())
					Load.signalOf(b, "Activated"):Fire()
					break
				end
			end
		elseif wasOpen > 5 then
			Panel.close()
			wasOpen = 0
		end
		return
	end
	wasOpen = 0
	if Practice.on() or not v or not find("Home").Enabled then
		return
	end
	local slip = find("Talk/Slip")
	if slip and slip.Visible and slip.Go.Visible and Orin.suggesting() then
		slipAt += 0.1
		if slipAt > 2.5 and not stubborn then
			say("presses", "Show me")
			Play.press("Talk/Slip/Go")
			slipAt, idle = 0, 0
		end
		return
	end
	slipAt = 0
	acted = math.max(0, acted - 0.1)
	if acted > 0 then
		return
	end
	if v.press == "Use" or (v.prompt and v.prompt.ready and (string.find(v.prompt.title, "Open ", 1, true) or v.prompt.title == "SNATCH IT BACK!" or string.find(string.upper(v.prompt.title), "TAG", 1, true))) then
		say("presses", "E: " .. (if v.prompt then v.prompt.title else "?"))
		Play.use()
		acted, idle = (if v.prompt and v.prompt.price then 4 else 1.5), 0
	elseif v.press == "Play" or (v.goal and string.find(v.goal, "PLAY", 1, true)) then
		idle += 0.1
		if idle > 1.5 and find("Home/Play").Visible then
			say("presses", "PLAY")
			Play.press("Home/Play")
			acted, idle = 3, 0
		end
	elseif v.goal and string.find(v.goal, "runaway", 1, true) and RunawayView.where then
		-- (After it, as fast as they can run.)
		local at, to = at_(), RunawayView.where
		local gap = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
		if gap.Magnitude > 3 then
			island(Vector3.new(at.X, Plot.frame(Play.base).Y, at.Z) + gap.Unit * math.min(gap.Magnitude - 2, 2.2))
		end
	elseif next_ then
		local at, to = at_(), next_
		local gap = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
		if gap.Magnitude > 0.5 then
			island(Vector3.new(at.X, at.Y - 3, at.Z) + gap.Unit * math.min(gap.Magnitude, 2))
		end
		idle = 0
	elseif v.prompt and v.prompt.ready and v.prompt.price and v.goal == v.prompt.title .. "!" then
		say("presses", "E: " .. v.prompt.title)
		Play.use()
		acted, idle = 4, 0
	elseif v.canGo then
		idle += 0.1
		if idle > 2 then
			say("presses", "GO")
			Play.press("Home/Goal/Go")
			acted, idle = 1.5, 0
		end
	elseif v.prompt and v.prompt.ready and v.prompt.price and v.prompt.price <= v.money then
		say("presses", "E: " .. v.prompt.title)
		Play.use()
		acted, idle = 5, 0
	else
		idle += 0.1
		if idle > 25 then
			say("presses", "PLAY (nothing else to do for 25 seconds)")
			Play.press("Home/Play")
			acted, idle = 3, 0
		end
	end
end
local n = 0
local function arena()
	n += 1
	local phase = Play.phase()
	local s = Coach.peek()
	local mine = ava.Character:GetAttribute("Holding")
	if (phase == "Look" or phase == "Fight") and s.target and not mine then
		for _ = 1, 2 do
			Play.walkTo(s.target.CFrame.Position, 16)
		end
	end
	if s.id == "grab" and n % 3 == 0 then
		Play.key("E")
	elseif (s.id == "shove" or s.id == "hit") and n % 4 == 0 then
		Play.key("F")
	elseif s.id == "boost" and n % 6 == 0 then
		Play.key("Q")
	end
	if phase == "Results" then
		resultsAt += 0.1
		if resultsAt > 5 and resultsAt < 5.15 then
			say("sees", lines("Fight/Results"))
			for _, name in { "Fight/Leave", "Fight/Home" } do
				local b = find(name)
				if b and b.Visible then
					say("presses", name)
					Play.press(name)
					break
				end
			end
		end
	else
		resultsAt = 0
	end
end
Play.stand(Plot.Arrive)
while Load.clock - began < minutes * 60 do
	tick(0.1)
	record()
	if Practice.on() then
		Play.practice(40, record)
	elseif ava:GetAttribute("Place") == "home" then
		home()
	else
		arena()
	end
end
say("END", string.format("$%d, %d pets, won %d of %d", save().money, #save().pets, save().won, save().rides))
for what in Play.broken do
	print("BROKEN " .. what)
end
process.exit(0)
