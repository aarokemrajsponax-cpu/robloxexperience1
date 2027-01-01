-- How it all flows: one player's first half hour through the real client and server, with every
-- sound, effect, word, notice, screen and camera change written down against the clock. Then the
-- timing rules nothing should break: a sound waits for what it belongs to, one jingle at a time,
-- nothing snaps on or off.
-- lune run tests/flow.luau [touch] [print]
local process = require("@lune/process")
local Play = require("./play")
local Load = Play.Load
local check = Load.check
local Vector3 = Load.Vector3
local Workspace = Load.dm:GetService("Workspace")
local Round = Load.module("src/server/Services/RoundService")
local Config = Load.module("src/shared/Config")
local Plot = Load.module("src/shared/Plot")
local Bases = Load.module("src/server/Services/Bases")
local ava, camera = Play.ava, Play.camera
local find, press, key, use, save, stand_, walkTo = Play.find, Play.press, Play.key, Play.use, Play.save, Play.stand, Play.walkTo
local aloud = table.find(process.args, "print") ~= nil

---------------------------------------------------------------------------------------------------
-- Writing it down
---------------------------------------------------------------------------------------------------
local start = Load.clock
local log = {} -- { t, what, name, more }
local function note(what, name, more)
	table.insert(log, { t = Load.clock - start, what = what, name = name, more = more })
	if aloud then
		print(string.format("%7.2f  %-7s %s%s", Load.clock - start, what, name, if more then "  " .. more else ""))
	end
end
Load.onPlay = function(s)
	if s.Name == "orin" or s.Name == "Air" then
		return
	end
	local long = if s.PlaybackRegionsEnabled then (s.PlaybackRegion.Max - s.PlaybackRegion.Min) / s.PlaybackSpeed else 0
	local far = s.Parent and s.Parent:IsA("BasePart") and (s.Parent.CFrame.Position - ava.Character.HumanoidRootPart.CFrame.Position).Magnitude or nil
	note(if far then "far" else "sound", s.Name, string.format("%.1f s%s", long, if far then string.format(", %d studs off", far) else ""))
end
local function wrap(module, name, tell)
	local was = module[name]
	module[name] = function(...)
		tell(...)
		return was(...)
	end
end
local Effects = Load.module("src/client/Fx/Effects")
wrap(Effects, "word", function(text)
	note("word", text)
end)
wrap(Effects, "number", function(n)
	note("number", tostring(math.floor(n + 0.5)))
end)
wrap(Load.module("src/client/Fx/Tally"), "add", function(_, n)
	note("number", tostring(math.floor(n + 0.5)))
end)
wrap(Effects, "column", function()
	note("effect", "column of light")
end)
wrap(Effects, "shake", function(much)
	note("shake", string.format("%.2f", much))
end)
wrap(Load.module("src/client/UI/Toasts"), "show", function(text)
	note("toast", text)
end)
local Push = Load.module("src/shared/Push")
wrap(Push, "apply", function(root)
	if root:IsDescendantOf(ava.Character) then
		note("pushed", "you")
	end
end)
-- What's on the screen, looked at after every frame.
local was = {}
local function look(name, now)
	if was[name] ~= now then
		local before = was[name]
		was[name] = now
		if now then
			note("shows", name, if type(now) == "string" then now else nil)
		elseif before ~= nil then
			note("gone", name)
		end
	end
end
local function on(path)
	local o = find(path)
	while o and o.ClassName ~= "PlayerGui" do
		if o:IsA("GuiObject") and not o.Visible or o:IsA("ScreenGui") and not o.Enabled then
			return false
		end
		o = o.Parent
	end
	return o ~= nil
end
local function text(path)
	return if on(path) then find(path).Text else false
end
local wasAt = nil
local bare = {} -- jumps nobody covered
local standing = false -- (the test itself has just put them somewhere)
local function watch()
	look("home screen", on("Home"))
	look("fight screen", on("Fight"))
	look("reveal", on("Reveal/Next"))
	look("reveal card", text("Reveal/Card/Name"))
	look("menu", if find("Panel/Shade/Window/Head/Title") then find("Panel/Shade/Window/Head/Title").Text else false)
	look("doors", if on("Doors") then find("Doors/Title").Text else false)
	look("banner", text("Herald/Notice/Title"))
	look("round intro", text("Fight/Intro/Place"))
	look("count", text("Fight/Big"))
	look("line", text("Fight/Top/Line"))
	look("goal", text("Home/Goal/Text"))
	look("knocked out", text("Fight/Out/Soon"))
	look("results", on("Fight/Results"))
	look("Orin says", if on("Talk/Slip") then Load.plain(find("Talk/Slip").Words.Text) else false)
	look("camera", if camera.CameraType.Name == "Scriptable" then "set" else false)
	look("place", ava:GetAttribute("Place"))
	look("phase", Play.phase())
	look("blink", on("Blink/Dark"))
	local root = ava.Character:FindFirstChild("HumanoidRootPart")
	local at = root and root.CFrame.Position
	if at and wasAt and (at - wasAt).Magnitude > 12 then
		local far = (at - wasAt).Magnitude
		local hidden = on("Blink/Dark") or (on("Doors") and find("Doors/Left").Position.X.Scale > -0.03)
		note("moved", string.format("%d studs at once", far), if hidden then "(out of sight)" else "IN VIEW")
		if not hidden and far > 14 and not standing then
			table.insert(bare, string.format("%.1f", Load.clock - start))
		end
	end
	if at then
		-- (The camera follows, as the game's own does.)
		if camera.CameraType.Name == "Custom" then
			camera.CFrame = Load.CFrame.lookAt(at + Vector3.new(0, 9, 17), at + Vector3.new(0, 2, 0))
		end
	end
	wasAt = at
end
local function tick(seconds, each)
	for _ = 1, math.floor(seconds * 20 + 0.5) do
		Play.tick(0.05, each)
		watch()
		standing = false
	end
end
local place = stand_
local function stand(at)
	standing = true
	place(at)
end
local function untilPhase(want, most)
	for _ = 1, most * 20 do
		if Play.phase() == want then
			return true
		end
		tick(0.05)
	end
	return false
end
local function part(name)
	if aloud then
		print("\n== " .. name)
	end
	note("part", name)
end
local function changed()
	local home = Bases.peek().homes[ava]
	home.dirty, home.only, home.seen = true, false, true
end

---------------------------------------------------------------------------------------------------
-- The first half hour
---------------------------------------------------------------------------------------------------
part("joining")
stand(Plot.Arrive)
-- (Somebody about as quick as most: a second to see it, and press.)
local asked = nil
for _ = 1, 8 * 20 do
	tick(0.05)
	if on("Home/Use") and text("Home/Use/Face/Title") == "STEAL IT BACK!" then
		asked = asked or Load.clock - start
		if Load.clock - start > asked + 0.9 then
			break
		end
	end
end
part("the snatch")
Play.use()
local took = Load.clock - start
check(string.format("what the game's called, done %.1f seconds after joining", took), asked ~= nil and took < 6)
tick(2.4)
stand(Plot.Nests[1] + Vector3.new(-4, -0.6, 0))
tick(1.6)
part("the first cocoon")
use()
tick(6)
press("Reveal/Next")
tick(5)
part("the pad")
stand(Plot.Pad)
tick(8)
part("going up")
press("Home/Play")
tick(3)
part("a round")
untilPhase("Look", 30)
untilPhase("Fight", 10)
do
	local song = Load.module("src/client/Fx/Music").peek()
	local late = if song and song.track.drop then song.sound.PlayedTo - song.track.drop else 99
	check("the song comes in on GO", song ~= nil and song.list == "arena" and math.abs(late) < 0.12 and song.up == 1, late)
end
local match = Round.peek().match
local me = match.contest.fighters.p501
local function hurtBy(weapon, much, hard)
	Load.server = true
	me.bubbleUntil = -1
	match.contest:harm("bot1", "p501", much, hard or 10, Load.clock, weapon)
	match:settle()
	Load.server = false
end
local function chase(seconds, want)
	for _ = 1, seconds * 20 do
		local feet = match.bodies.p501.feet()
		if not feet then
			return
		end
		local best, far = nil, math.huge
		if want == "cocoon" then
			for id, o in match.contest.objects do
				local d = (match:objectAt(id) - feet).Magnitude
				if o.state ~= "held" and d < far then
					best, far = match:objectAt(id), d
				end
			end
		else
			for id, body in match.bodies do
				local at = body.feet()
				if id ~= "p501" and at and not match.contest.fighters[id].outUntil and (at - feet).Magnitude < far then
					best, far = at, (at - feet).Magnitude
				end
			end
		end
		tick(0.05, function()
			if best then
				walkTo(best, 16)
			end
		end)
		if far < (if want == "cocoon" then 7 else 5) then
			key(if want == "cocoon" then "E" else "F")
			if want == "cocoon" and me.holding then
				return
			end
		end
	end
end
chase(14, "fighter")
part("you hit somebody, and knock them out")
do
	local at = Plot.CENTRE * 0 -- (the middle of the arena)
	local function strike()
		Load.server = true
		for id, body in match.bodies do
			local f = match.contest.fighters[id]
			f.outUntil, f.safeUntil, f.bubbleUntil = nil, -1, -1
			body.still(id == "bot2") -- (so there's somebody to hit)
			match.falls[id] = nil
			match.contest:drop(id, Load.clock + 5000)
			if id ~= "p501" and id ~= "bot2" then
				body.place(at + Vector3.new(40, 0, 40), Vector3.new(0, 0, 1))
			end
		end
		match.bodies.p501.place(at, Vector3.new(0, 0, 1))
		match.bodies.bot2.place(at + Vector3.new(0, 0, 4), Vector3.new(0, 0, -1))
		match.contest.fighters.bot2.health = 4
		me.holding, me.health, me.hitAt = nil, 100, -1
		Load.server = false
		standing = true
		tick(1.2)
		match.contest.fighters.bot2.health = 4
		key("F")
		tick(3)
	end
	strike()
	part("the same, on a slow connection (a tenth of a second each way)")
	Load.lag = 0.1
	tick(1)
	strike()
	Load.lag = 0
	tick(0.5)
end
part("you're hit")
hurtBy("Bat", 14)
tick(1.5)
part("you're knocked out")
hurtBy("Pan", 200)
tick(5)
part("a cocoon, held to the end")
if Play.phase() == "Fight" then
	for _ = 1, 900 do
		if me.holding or Play.phase() ~= "Fight" then
			break
		end
		me.health = 100
		chase(1, "cocoon")
	end
	-- (Nobody may take it.)
	for _ = 1, 200 do
		if Play.phase() ~= "Fight" then
			break
		end
		Load.server = true
		me.health, me.grip = 100, 100
		me.safeUntil = Load.clock + 5
		Load.server = false
		tick(0.5)
	end
end
part("the results")
tick(9)
part("home again")
for _ = 1, 40 do
	if ava:GetAttribute("Place") == "home" then
		break
	end
	tick(0.5)
end
stand(Plot.Arrive)
tick(20)
part("training")
save().money = 5000
save().step = 0
changed()
stand(Plot.Stations[1].at + Vector3.new(3, 0, 0))
tick(1)
use()
tick(7)
part("menus")
press("Home/Menus/Weapons")
tick(1)
press("Home/Menus/Pets")
tick(1)
press("Panel/Shade/Window/Head/Close")
tick(1)
part("a rare, golden pet")
save().queue = {}
save().hatching = { { nest = 1, rarity = "Mythic", opens = Load.clock + 5000, of = 60 } }
changed()
stand(Plot.Nests[1] + Vector3.new(-4, -0.6, 0))
tick(1)
do
	-- (Its luck is the server's own: made certain here.)
	local Pets = Load.module("src/shared/Pets")
	local finish = Pets.finish
	Pets.finish = function()
		return "Gold"
	end
	use()
	tick(1)
	Pets.finish = finish
end
tick(9)
press("Reveal/Next")
tick(3)
part("three goals done, and a star")
do
	local Goals = Load.module("src/shared/Goals")
	local Daily = Load.module("src/server/Services/Daily")
	for _, kind in Goals.picks(ava.UserId, Goals.day(Load.clock + 5000)) do
		Load.server = true
		Daily.count(ava, kind, 1000)
		Load.server = false
	end
	tick(8)
	save().levels, save().money = { speed = 60, strength = 60, power = 60, grip = 60 }, Config.Stars.price
	changed()
	tick(1)
	press("Home/Menus/Goals")
	tick(0.5)
	press("Panel/Shade/Window/Head/TabStars")
	tick(0.5)
	press("Panel/Shade/Window/Body/Evolve")
	tick(9)
end
---------------------------------------------------------------------------------------------------
-- The rules
---------------------------------------------------------------------------------------------------
-- What's in the log after some part begins, until the next: the first with this name, and how many.
local function after(name)
	local on_, list = false, {}
	for _, e in log do
		if e.what == "part" then
			on_ = e.name == name
		elseif on_ then
			table.insert(list, e)
		end
	end
	return list
end
local function first(list, what, name)
	for _, e in list do
		if e.what == what and (name == nil or string.find(e.name, name) or (e.more and string.find(e.more, name))) then
			return e.t
		end
	end
	return math.huge
end
local function order(name, list, ...)
	local was_, good, said = 0, true, ""
	for _, step in { ... } do
		local t = first(list, step[1], step[2])
		good = good and t ~= math.huge and t >= was_ + (step[3] or 0) and t <= was_ + (step[4] or math.huge)
		said ..= string.format(" %s %s %.2f;", step[1], step[2] or "", t)
		was_ = t
	end
	check(name, good, said)
end
local LANDS = Config.Weapons.Bat.lands
for _, slow in { false, true } do
	local list = after(if slow then "the same, on a slow connection (a tenth of a second each way)" else "you hit somebody, and knock them out")
	order(if slow then "a slow connection: the hit is still felt as the swing lands, not when the answer comes" else "a swing, then the hit as it lands, then the knock-out", list,
		{ "sound", "^swing_Bat$" }, { "sound", "^hit_Bat$", LANDS - 0.06, LANDS + 0.06 }, { "sound", "^out$", 0.04, 0.25 }, { "sound", "^outSlide$", 0.1, 0.4 })
	local word_ = first(list, "word", "KO!")
	check("...with the words for it", math.abs(word_ - first(list, "sound", "^out$")) < 0.03, word_)
end
order("knocked out: the blow, then OOF, then off to the edge in a blink", after("you're knocked out"), { "sound", "^hit_Pan$" }, { "word", "OOF!", 0.05 }, { "moved", nil, 0.1 }, { "sound", "^back$", 1 })
order("hit: the shove comes with the blow, not before it", after("you're hit"), { "sound", "^hit_Bat$" })
local after_all = {}
do
	local on_ = false
	for _, e in log do
		on_ = on_ or e.name == "timeUp"
		if on_ then
			table.insert(after_all, e)
		end
	end
end
do
	local shown, gone_ = first(after_all, "shows", "^TIME!$"), math.huge
	for _, e in after_all do
		if e.t > shown and gone_ == math.huge and e.what == "gone" and e.name == "count" then
			gone_ = e.t
		end
	end
	check("TIME! is there long enough to read, or not at all", shown == math.huge or gone_ - shown > 0.4, shown .. " to " .. gone_)
end
order("the end: time's up, a look at whoever kept the finest, who won, and the doors shut before anything moves", after_all, { "sound", "^timeUp$" }, { "shows", "^camera$", 0, 0.3 }, { "shows", "^results$", 1, 2 }, { "shows", "^GOING HOME$", 4 }, { "shows", "^home$", 0.5, 1.2 }, { "gone", "^doors$", 0.4 })
do
	-- (The one that's asleep: a z now and then, not a z a frame.)
	local n, last, close = 0, -math.huge, math.huge
	for _, e in log do
		if e.what == "word" and e.name == "z" then
			n, close, last = n + 1, math.min(close, e.t - last), e.t
		end
	end
	check("somebody asleep snores now and then, not all the time", n == 0 or close > 1, n .. " times, " .. close .. " s apart")
end
check("nobody is ever seen to jump from one place to another", #bare == 0, table.concat(bare, " "))
do
	local jingles, twice, said = {}, {}, {}
	local last = {}
	for _, e in log do
		if e.what == "sound" then
			if e.name == "fanfare" or e.name == "win" or e.name == "winBig" then
				if #jingles > 0 and e.t - jingles[#jingles] < 1.7 then
					table.insert(twice, e.name .. " over another at " .. e.t)
				end
				table.insert(jingles, e.t)
			end
			if last[e.name] and e.t - last[e.name] < 0.04 then
				table.insert(twice, e.name .. " at " .. e.t)
			end
			last[e.name] = e.t
		elseif e.what == "shows" and e.name == "Orin says" then
			said[e.more] = (said[e.more] or 0) + 1
		end
	end
	check("no sound twice at once, and no jingle over another", #twice == 0, table.concat(twice, ", "))
	local most, which = 0, ""
	for text_, n in said do
		if n > most then
			most, which = n, text_
		end
	end
	check("he never says the same thing over and over", most <= 2, most .. " times: " .. which)
end
check("nothing broke, on any frame", next(Play.broken) == nil)
do
	local n, which = Play.cut()
	check("no words cut off anywhere on the way, and none that had to go tiny to fit", n == 0, which)
end
Load.done()
