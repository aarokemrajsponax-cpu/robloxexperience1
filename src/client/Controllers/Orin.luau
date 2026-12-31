--!strict
-- Orin, for this player: where he waits, when he speaks up, and what's said when you talk to him.
-- Everybody has their own, on their own screen, so nobody's talk gets in the way of anybody else's.
-- The words are in Shared/OrinBook; the server only remembers which ones have been heard.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Book = require(ReplicatedStorage.Shared.OrinBook)
local Config = require(ReplicatedStorage.Shared.Config)
local Domain = require(ReplicatedStorage.Shared.Domain)
local Eastern = require(ReplicatedStorage.Shared.Eastern)
local First = require(ReplicatedStorage.Shared.First)
local Mind = require(ReplicatedStorage.Shared.Mind)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Short = require(ReplicatedStorage.Shared.Short)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Body = require(script.Parent.Body)
local Herald = require(script.Parent.Parent.UI.Herald)
local Talk = require(script.Parent.Parent.UI.Talk)
local OrinView = require(script.Parent.Parent.Views.OrinView)
local Court = require(script.Parent.Court)

local Orin = {}

local V = Vector3.new
local GATE = Plot.around(Domain.GATE.turn, Domain.GATE.far)

local NEAR = 9 -- close enough to talk
local LEAVE = 24 -- walk this far off in the middle of a talk and it's over

-- Something he means to say by himself. `sure`: it's a lesson, or her: said even with tips turned off.
type Word = { lines: { Book.Line }, note: string?, sure: boolean, wait: number, till: number, fill: { [string]: string }?, step: number?, again: boolean?, go: Go?, calm: boolean? } -- `step`: only while they're on it; `calm`: not to somebody who's cross
-- A button with it, that takes them there. `no`: it's a question, and this is what comes of saying no.
type Go = { word: string, act: () -> (), no: (() -> ())? }
-- A conversation: a list of answers, or some lines to go through one by one.
type Menu = "new" | "main" | "help" | "her"

local save: any = nil
local ask = function(_what: string, _about: any) end
local queue: { Word } = {}
local word: Word? = nil -- being said
local line, held = 0, 0 -- which line of it, and how long it has been up
local tucked = false -- something else has the screen
local chat: { menu: Menu, lines: { Book.Line }?, at: number, after: (() -> ())?, does: { () -> () } }? = nil
local post: string? = nil -- where he's waiting
local pad = 0 -- waiting to be picked up
local spokeAt = -math.huge
local told: { [string]: boolean } = {} -- this visit
local tipped: { [string]: boolean } = {}
local wonAt: number? = nil -- cocoons won when they left home
local hadOne = false -- ...and whether they've held one since
local row = 0 -- battles won one after another; below nothing, lost
local skipped = false
local turns: { [string]: number } = {}
local lastArena = false

local home_: Instance? = nil

-- (Set by Controllers/Home: shows them round the buttons on the screen.)
Orin.tour = function() end

-- `asks`: sends something to the server.
function Orin.start(parent: Instance, touch: boolean, screen: Vector2, asks: (what: string, about: any) -> ())
	ask, home_ = asks, parent
	Talk.mount(parent, touch, screen)
	Talk.onAnswer = function(k)
		Orin.answer(k)
	end
	Talk.onBack = function()
		Orin.menu("main", Book.MORE)
	end
	Talk.onClose = function()
		Orin.close()
	end
	Talk.onSlip = function()
		Orin.next()
	end
	Talk.onHush = function()
		-- (Waved away. If it was an idea of his, he takes the hint: Controllers/Sense.)
		if word and word.go then
			Orin.waved()
		end
		Orin.hush()
	end
	Talk.onGo = function()
		Orin.go()
	end
	Talk.onNo = function()
		Orin.no()
	end
end
Orin.waved = function() end -- (set by Controllers/Sense)
-- The button on what he's saying, if it has one: they'd like to be shown.
function Orin.go()
	local w = word
	local go = w and w.go
	if go then
		Orin.hush()
		Sounds.play("press")
		go.act()
	end
end
-- They'd sooner not. That's fine: he says so, and that's the end of it.
function Orin.no()
	local w = word
	local go = w and w.go
	local no = go and go.no
	if no then
		Orin.hush()
		Sounds.play("press")
		no()
	end
end

-- One of a list, a different one each time.
local function one<T>(name: string, list: { T }): T
	turns[name] = (turns[name] or math.random(0, #list - 1)) % #list + 1
	return list[turns[name]]
end

local function heard(name: string): boolean
	return save ~= nil and save.orin[name] == true
end
local function note(name: string)
	if save and not heard(name) then
		save.orin[name] = true
		ask("orin", name)
	end
end

-- What goes in the gaps in a line.
local function words(say: string, more: { [string]: string }?): string
	if not string.find(say, "{", 1, true) then
		return say
	end
	local now = Workspace:GetServerTimeNow()
	local day = save and Court.today(save)
	local fill: { [string]: string } = {
		opens = Eastern.clock(Config.Vespera.opens) .. " Eastern",
		["in"] = if day then Short.time(math.max(1, day.opens - now)) else "a while",
		left = if day then Short.time(math.max(1, day.closes - now)) else "while",
		cost = Short.money(if day then day.cost else Config.Vespera.cost),
	}
	return (string.gsub(say, "{(%a+)}", function(name: string): string
		return (more and more[name]) or fill[name] or ""
	end))
end

local function express(l: Book.Line)
	OrinView.mood(l.mood or "Happy")
	if l.act then
		OrinView.act(l.act)
	end
end

---------------------------------------------------------------------------------------------------
-- Speaking up
---------------------------------------------------------------------------------------------------
-- `wait`: seconds before it's said; `life`: after this long unsaid, it's no use any more.
type How = { note: string?, sure: boolean?, wait: number?, life: number?, fill: { [string]: string }?, step: number?, go: Go?, calm: boolean? }
local function say(lines: { Book.Line }, how: How?)
	local h: How = how or {}
	local now = os.clock()
	for _, w in queue do
		if w.lines == lines then
			return
		end
	end
	if word and word.lines == lines then
		return
	end
	table.insert(queue, { lines = lines, note = h.note, sure = h.sure == true, wait = now + (h.wait or 0), till = now + (h.wait or 0) + (h.life or 40), fill = h.fill, step = h.step, go = h.go, calm = h.calm })
end

-- Something they could do next, with a button that takes them to it (Controllers/Sense).
-- (The last of the lines is the one with the button.)
function Orin.suggest(lines: { Book.Line }, go: Go)
	say(lines, { life = 6, go = go })
end
-- What he says to their answer, there and then.
function Orin.answered(yes: boolean)
	spokeAt = -math.huge
	say(if yes then Book.HER_YES else Book.HER_NO, { sure = true, life = 8 })
end
-- Is it being said now?
function Orin.suggesting(): boolean
	return word ~= nil and word.go ~= nil
end

-- (What's no use once they've done it, and which part of the first minutes it belongs to.)
local WHILE: { [string]: number } = { hello = First.OPEN, ready = First.PAD, backWon = First.PAD, pad = First.PAD, train = First.TRAIN, prize = First.FIGHT, done = 0 }
-- (And what waits for something to finish: they aren't stronger until the workout's over.)
local AFTER: { [string]: number } = { prize = Config.Economy.trainTime + 0.4, done = 2.4 }

-- A lesson: once, ever. True if it's (still) to be said.
local function lesson(name: string, as: string?): boolean
	if heard(as or name) or told[as or name] then
		return false
	end
	told[name], told[as or name] = true, true
	say(Book.LESSONS[name], { note = as or name, sure = true, life = 90, wait = AFTER[name], step = WHILE[name] })
	return true
end

-- The raccoon's prize is out of its nest.
local function prizeOpen(): boolean
	for _, h in if save then save.hatching else {} do
		if h.rarity == Config.Economy.firstPrize then
			return false
		end
	end
	return save ~= nil
end

local function put()
	local w = word
	local l = w and w.lines[line]
	if w and l then
		held = 0
		local go = if line == #w.lines then w.go else nil
		Talk.slip(words(l.say, w.fill), l.mood, if go then go.word else nil, if go and go.no then "No" else nil)
		express(l)
	end
end

-- (The window has another size: whatever he was saying in passing, he says again.)
function Orin.fit(screen: Vector2, touch: boolean)
	local parent = home_
	if parent then
		Talk.unmount()
		Talk.mount(parent, touch, screen)
		if word then
			put()
		end
	end
end

-- On to the next line of what he's saying (or straight to the end of this one).
function Orin.next()
	if chat then
		Orin.answer(Talk.picked() or 1)
		return
	end
	local w = word
	if not w then
		return
	elseif not Talk.said() then
		Talk.finish()
	elseif line < #w.lines then
		line += 1
		put()
	else
		Orin.hush()
	end
end
function Orin.hush()
	word, tucked = nil, false
	spokeAt = os.clock()
	Talk.unslip()
end

-- They've got their cocoon back off the raccoon: there's no more shouting about it.
function Orin.snatched()
	note("hello")
	for k = #queue, 1, -1 do
		if queue[k].note == "hello" then
			table.remove(queue, k)
		end
	end
	if word and word.note == "hello" then
		Orin.hush()
	end
end

-- They've had PLAY in front of them a while now, and they'd sooner not (Controllers/Home). `passed`: they've been
-- shown something else to do, so he isn't waiting by the elevator any more.
Orin.passed = false
function Orin.nudge(n: number)
	if save and save.rides == 0 and word == nil then
		lesson("nudge" .. n)
	end
end

-- (Cut off in the middle of a sentence: the raccoon's back. He won't be starting that one again.)
function Orin.robbed()
	note("prize")
	told.prize = true
	Orin.hush()
	table.clear(queue)
end

-- The next thing waiting to be said, when there's room for it.
local roomAt = math.huge
local function speak(dt: number, free: boolean)
	local now = os.clock()
	-- (Room for a moment, not just for a frame: a menu closing often has something coming after it.)
	roomAt = if not free then math.huge else math.min(roomAt, now)
	local room = now - roomAt >= 0.3
	local w = word
	if w and w.step and save and save.step ~= w.step then
		-- (They're ahead of him.)
		Orin.hush()
		return
	end
	if w and room and tucked then
		-- (Interrupted: again from the start, unless it had mostly been read. Then it isn't shown again.)
		tucked = false
		local need = 2.4 + #w.lines[line].say * 0.062
		if held <= math.min(2.2, need * 0.5) and not w.again then
			w.again = true
			put()
		elseif line < #w.lines then
			line += 1
			put()
		else
			Orin.hush()
			return
		end
	end
	Talk.tuck(w ~= nil and not room)
	if w then
		if not room then
			tucked = true
		else
			local l = w.lines[line]
			-- (Long enough to read twice over at an easy pace. With something to press on it, longer still.)
			local need = 2.4 + #l.say * 0.062 + (if w.go and line == #w.lines then (if w.go.no then 9 else 4) else 0)
			held += dt
			if held > need then
				if line < #w.lines then
					line += 1
					put()
				else
					Orin.hush()
				end
			end
		end
		return
	end
	for k = #queue, 1, -1 do
		local step = queue[k].step
		if queue[k].note == "done" and queue[k].lines == Book.LESSONS.done and prizeOpen() then
			-- (They were quicker than he was: it's open already.)
			note("done")
			table.remove(queue, k)
			continue
		end
		if now > queue[k].till or (step and save and save.step ~= step) or (not queue[k].sure and save and save.settings.tips == false) or (queue[k].calm and Body.how.cross >= Body.SURE) then
			table.remove(queue, k)
		end
	end
	if not room or now - spokeAt < 0.8 or Herald.busy() then
		return
	end
	for k, q in queue do
		if now >= q.wait then
			table.remove(queue, k)
			word, line = q, 1
			if q.note then
				note(q.note)
			end
			put()
			return
		end
	end
end

---------------------------------------------------------------------------------------------------
-- A conversation
---------------------------------------------------------------------------------------------------
local function run(lines: { Book.Line }, after: () -> ())
	chat = { menu = "main", lines = lines, at = 1, after = after, does = {} }
	local l = lines[1]
	Talk.show(words(l.say), l.mood, { { text = l.reply or (if #lines > 1 then "Next" else "Okay!") } })
	express(l)
end

function Orin.menu(which: Menu, first: Book.Line)
	local choices: { Talk.Choice } = {}
	local does: { () -> () } = {}
	local function add(c: Talk.Choice, act: () -> ())
		table.insert(choices, c)
		table.insert(does, act)
	end
	local function back(to: Menu)
		return function()
			Orin.menu(to, Book.MORE)
		end
	end
	if which == "new" then
		local now = Book.NEXT[if save.step == 0 or (First.set(save) and not Orin.passed) then #Book.NEXT else save.step]
		if now then
			add({ text = "What do I do now?" }, function()
				run(now, back("new"))
			end)
		end
		for _, t in Book.ASKED do
			add({ text = t.ask }, function()
				run(t.lines, back("new"))
			end)
		end
		add({ text = "Bye!", colour = Palette.Lime }, function()
			run({ one("bye", Book.BYE) }, Orin.close)
		end)
	elseif which == "main" then
		add({ text = "How do I play?" }, function()
			Orin.menu("help", Book.HELP)
		end)
		add({ text = "Show me the buttons" }, function()
			Orin.close()
			Orin.tour()
		end)
		add({ text = "Got a tip?" }, function()
			run({ Orin.tip() }, back("main"))
		end)
		if Config.Vespera.on then
			local fresh = false
			for _, c in Book.chapters(save) do
				fresh = fresh or (c.open and not c.heard)
			end
			add({ text = "About Vespera", new = fresh }, function()
				Orin.menu("her", Book.ABOUT_HER)
			end)
		end
		add({ text = "Bye!", colour = Palette.Lime }, function()
			run({ one("bye", Book.BYE) }, Orin.close)
		end)
	elseif which == "help" then
		for _, t in Book.TOPICS do
			add({ text = t.ask }, function()
				run(t.lines, back("help"))
			end)
		end
	else
		for _, c in Book.chapters(save) do
			local it = c.chapter
			add({ text = if c.open then it.ask else it.hint, shut = not c.open, new = c.open and not c.heard }, function()
				if c.open then
					run(it.lines, function()
						note(it.id)
						Orin.menu("her", Book.MORE)
					end)
				else
					Sounds.play("nope")
				end
			end)
		end
		local day = Court.today(save)
		add({ text = "Can we beat her?" }, function()
			local lines = table.clone(Book.BEAT)
			if day then
				table.insert(lines, if day.open then Book.BEAT_OPEN else Book.BEAT_SHUT)
			end
			run(lines, back("her"))
		end)
	end
	chat = { menu = which, at = 1, does = does }
	Talk.show(words(first.say), first.mood, choices, which ~= "main" and which ~= "new")
	express(first)
end

-- The answer the player gave.
function Orin.answer(k: number)
	local c = chat
	if not c then
		return
	end
	local lines = c.lines
	if not lines then
		local act = c.does[k]
		if act then
			act()
		end
	elseif not Talk.said() then
		Talk.finish()
	elseif c.at < #lines then
		c.at += 1
		local l = lines[c.at]
		Talk.show(words(l.say), l.mood, { { text = l.reply or (if c.at < #lines then "Next" else "Okay!") } })
		express(l)
	elseif c.after then
		c.after()
	end
end

function Orin.talk()
	if not save then
		return
	end
	-- (Whatever he was in the middle of saying, this is better.)
	Orin.hush()
	table.clear(queue)
	-- (Still learning: no small talk and nothing about Vespera. He asks what they want to know.)
	if First.fresh(save) then
		Orin.menu("new", Book.NEW)
		return
	end
	local day = Court.today(save)
	local mind = save.mind
	local hard = mind and Mind.read(mind, "form") < 0.36
	local way = if mind and math.random() < 0.5 then Mind.way(mind) else nil
	Orin.menu("main", if day and day.open then (if day.beaten then Book.GREET_WON else Book.GREET_OPEN)
		elseif hard then one("greetHard", Book.GREET_HARD)
		elseif way then one("greet" .. way, Book.GREET_WAY[way])
		elseif save.rides >= 40 then one("greetOld", Book.GREET_OLD)
		else one("greet", Book.GREET))
end
function Orin.close()
	if chat then
		chat = nil
		spokeAt = os.clock()
		Talk.hide()
		OrinView.mood("Happy")
	end
end
-- Nothing being said, and nothing about to be.
function Orin.quiet(): boolean
	return chat == nil and word == nil and #queue == 0
end
function Orin.chatting(): boolean
	return chat ~= nil
end
-- A key, while he's talking to you. True: it was for him.
function Orin.key(key: Enum.KeyCode): boolean
	local c = chat
	if not c then
		return false
	end
	local list = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six }
	local n = table.find(list, key)
	if n then
		if not c.lines or n == 1 then
			Orin.answer(n)
		end
	elseif key == Enum.KeyCode.E or key == Enum.KeyCode.Return or key == Enum.KeyCode.ButtonX then
		-- (On a list, a press means the one you're on; with nothing picked yet, it picks.)
		if c.lines or Talk.picked() then
			Orin.answer(if c.lines then 1 else Talk.picked() :: number)
		else
			Talk.move(1)
		end
	elseif key == Enum.KeyCode.DPadRight or key == Enum.KeyCode.Right then
		Talk.move(1)
	elseif key == Enum.KeyCode.DPadLeft or key == Enum.KeyCode.Left then
		Talk.move(-1)
	elseif key == Enum.KeyCode.DPadDown or key == Enum.KeyCode.Down then
		Talk.move(3)
	elseif key == Enum.KeyCode.DPadUp or key == Enum.KeyCode.Up then
		Talk.move(-3)
	elseif key == Enum.KeyCode.ButtonB or key == Enum.KeyCode.Backspace then
		if c.menu ~= "main" and c.menu ~= "new" and not c.lines then
			Orin.menu("main", Book.MORE)
		else
			Orin.close()
		end
	else
		return false
	end
	return true
end

-- A tip: one that fits the moment if there is one, and none twice until they've all been round.
function Orin.tip(): Book.Line
	local day = Court.today(save)
	local c: Book.Now = { pad = pad, open = day ~= nil and day.open, beaten = day ~= nil and day.beaten }
	for _ = 1, 2 do
		local any: { Book.Tip } = {}
		for _, t in Book.TIPS do
			if not tipped[t.id] and (day or (t.id ~= "shut" and t.id ~= "openNow")) then
				local when = t.when
				if when and when(save, c) then
					any = { t }
					break
				elseif not when then
					table.insert(any, t)
				end
			end
		end
		if #any > 0 then
			local t = any[math.random(1, #any)]
			tipped[t.id] = true
			return { say = words(t.line.say, { pad = Short.money(math.floor(pad)) }), mood = t.line.mood, act = t.line.act }
		end
		table.clear(tipped)
	end
	return Book.TIPS[#Book.TIPS].line
end

---------------------------------------------------------------------------------------------------
-- What he notices
---------------------------------------------------------------------------------------------------
-- They pressed Skip on the first few minutes.
function Orin.skip()
	skipped = true
	table.clear(queue)
	Orin.hush()
end

-- A pet has just hatched, and its film is over. (`grand`: rare enough to shout about.)
function Orin.hatched(title: string, grand: boolean)
	if word and (word.note == "done" or word.note == "backWon") then
		-- (He was telling them to open it. They have.)
		note(word.note)
		Orin.hush()
	end
	if grand and save and save.step == 0 then
		say({ one("rare", Book.RARE) }, { fill = { pet = (if string.find(title, "^[AEIOU]") then "An " else "A ") .. title }, life = 12 })
	end
end

-- News of Vespera, for everyone.
function Orin.news(e: any)
	if not save or First.fresh(save) or not Court.today(save) then
		return
	end
	if e.what == "open" then
		if not heard("woke") then
			say(Book.EVENT.first, { note = "woke", sure = true, wait = 1, life = 60 })
		else
			say({ one("open", Book.EVENT.open) }, { sure = true, wait = 1 })
		end
	elseif e.what == "soon" and (tonumber(e.at) or 0) - Workspace:GetServerTimeNow() < 3600 then
		say(Book.EVENT.soon, { sure = true, wait = 1, life = 30 })
	end
end

-- Where he waits: by whatever a new player does next; otherwise in the hall when they're in it,
-- outside the front door, on the plaza, or by her gate, whichever they're at.
local POSTS: { [string]: (frame: CFrame, base: number) -> (Vector3, Vector3) } = {
	hall = function(f)
		return f * V(9, Plot.FLOOR, -33), f * V(0, Plot.FLOOR, -26)
	end,
	prize = function(f)
		return f * V(15, Plot.FLOOR, -32), f * V(0, Plot.FLOOR, -36)
	end,
	nest = function(f)
		return f * V(18.5, Plot.FLOOR, -36), f * V(14, Plot.FLOOR, -28)
	end,
	pad = function(f)
		return f * V(8.5, 0, -3), f * V(0, 0, -12)
	end,
	door = function(f)
		return f * V(-10.5, 0, -1), f * V(0, 0, -12)
	end,
	road = function(f)
		return f * V(-8, 0, 30), f * V(0, 0, 8)
	end,
	lift = function(_, base)
		return Plot.around(Plot.turnOf(base) + 14, 38).Position, Plot.around(Plot.turnOf(base), 60).Position
	end,
	bag = function(f)
		return f * V(-19, Plot.FLOOR, -57.5), f * V(-8, Plot.FLOOR, -42)
	end,
	gate = function()
		return GATE * V(-13, 0, 31), GATE * V(0, 0, 44)
	end,
}
local function wait_(at: Vector3, frame: CFrame): string
	local p = frame:PointToObjectSpace(at)
	local inside = p.Z < Plot.HALL.front + 1 and p.Z > Plot.HALL.back - 2 and math.abs(p.X) < Plot.HALL.right + 3
	local step = save.step
	if First.set(save) and not Orin.passed then
		-- (He leads the way, always a little ahead.)
		return if p.Z < 0 then "door" elseif p.Z < 20 then "road" else "lift"
	elseif step == First.OPEN then
		-- (He says hello first, then goes to show them.)
		local greeting = word ~= nil and word.note == "hello" and line == 1
		return if heard("hello") and not greeting then "nest" else "hall"
	elseif step == First.PAD then
		return "pad"
	elseif step == First.TRAIN then
		return "bag"
	elseif step == First.FIGHT then
		return "prize"
	elseif (at - GATE.Position).Magnitude < 90 then
		return "gate"
	elseif (at - Plot.CENTRE).Magnitude < Plot.PLAZA then
		return "lift"
	elseif inside then
		return "hall"
	elseif math.abs(p.X) < 40 and p.Z < 24 and p.Z > -24 then
		return "door"
	end
	return post or "door"
end

local function notice(at: Vector3, ready: boolean)
	local s = save
	-- The first few minutes.
	if s.step == First.OPEN then
		lesson("hello")
		return
	elseif s.step == First.PAD then
		if s.rides == 0 and not Orin.passed then
			if ready and word == nil then
				lesson("ready")
			end
			return
		end
		-- (Home from their first battle.)
		if wonAt and not heard("backWon") then
			lesson(if s.won > (wonAt :: number) then "backWon" elseif hadOne then "backLost" else "backNone", "backWon")
		end
		wonAt = nil
		if #s.hatching == 0 then
			lesson("pad")
		end
		return
	elseif s.step == First.TRAIN then
		lesson("train")
		return
	elseif s.step == First.FIGHT then
		lesson("prize")
		return
	elseif not heard("done") then
		if skipped then
			lesson("skipped", "done")
		elseif heard("hello") then
			if heard("prize") then
				lesson("done")
			else
				note("done")
			end
		else
			-- (Here before he was: what they've already done isn't news.)
			for _, p in Book.PROUD do
				if p.have(s) >= p.need then
					note(p.id)
				end
			end
			if lesson("old", "done") then
				note("hello")
			end
		end
	end
	if s.rides == 0 then
		return
	end
	-- Back from her garden.
	local last = Court.last
	if last then
		Court.last = nil
		if last.won and not heard("beaten") then
			say(Book.EVENT.firstBeat, { note = "beaten", sure = true, wait = 1.5, life = 60 })
		else
			say({ if last.won then one("beat", Book.EVENT.beat) else one("lost", Book.EVENT.lost) }, { sure = true, wait = 1.5, life = 60 })
		end
	elseif wonAt and s.rides >= Config.Economy.learning and s.rides <= Config.Economy.learning + 3 and heard("done") and not heard("free") then
		lesson("free")
	elseif wonAt then
		-- Back from the arena. (Not every time.)
		local n = s.won - (wonAt :: number)
		row = if n > 0 then math.max(0, row) + 1 else math.min(0, row) - 1
		local mind = s.mind
		-- (Somebody who gets on by themselves hears less from him; somebody having a hard time, a bit more.)
		local often = 0.45 / (if mind then Mind.gap(mind, s.rides) else 1)
		if n >= 2 then
			say({ Book.WON_MANY }, { wait = 1.5, life = 15 })
		elseif row == 3 or row == 6 then
			say({ one("wonRow", Book.WON_ROW) }, { wait = 1.5, life = 15 })
		elseif row == -2 or row == -4 then
			-- (Two gone wrong: something that would help with just what went wrong.)
			-- (Unless they're in no mood for it: then there's something kinder to say. Controllers/Sense.)
			say({ if hadOne then one("lostHeld", Book.LOST_HELD) else one("lostNone", Book.LOST_NONE) }, { wait = 2.5, life = 15, calm = true })
		elseif math.random() < often then
			local way = if mind then Mind.way(mind) else nil
			say({ if n <= 0 then one("lose", Book.LOST) elseif way and math.random() < 0.6 then one("won" .. way, Book.WON_WAY[way]) else one("won", Book.WON) }, { wait = if n > 0 then 1.5 else 2.5, life = 15, calm = n <= 0 })
		end
	end
	wonAt = nil
	if #s.queue > 0 then
		lesson("queue")
	end
	for _, p in Book.PROUD do
		if not heard(p.id) and not told[p.id] and p.have(s) >= p.need and heard("done") then
			told[p.id] = true
			say({ p.line }, { note = p.id, life = 60 })
		end
	end
	-- Her gate, and the next part of the story.
	local day = Court.today(s)
	if day then
		if (at - GATE.Position).Magnitude < 70 then
			if not heard("gate") then
				lesson("gate")
			elseif not told.near then
				told.near = true
				if not day.beaten then
					say(if day.open then Book.EVENT.gateOpen else Book.EVENT.gateShut, { life = 10 })
				end
			end
		end
		for _, c in Book.chapters(s) do
			local call = "call_" .. c.chapter.id
			if c.open and not c.heard and c.chapter.need > 0 and not heard(call) and not told[call] then
				told[call] = true
				say({ Book.CALL }, { note = call, wait = 6, life = 120 })
			end
		end
	end
end

-- Standing by him: what that offers.
function Orin.prompt(at: Vector3): { title: string, note: string }?
	local his = OrinView.at()
	if not his or chat or OrinView.moving() then
		return nil
	end
	return if V(his.X - at.X, 0, his.Z - at.Z).Magnitude < NEAR and math.abs(his.Y - at.Y) < 8 then { title = "Talk to Orin", note = "" } else nil
end

export type View = {
	now: number,
	dt: number,
	save: any,
	base: number,
	at: Vector3?, -- this player
	eye: Vector3, -- the camera
	pad: number, -- waiting on the pad
	ready: boolean, -- a cocoon is
	busy: boolean, -- a menu, a cocoon opening or the elevator's doors have the screen
	away: boolean, -- he's on the screen itself, pointing something out (Controllers/Tour): not here too
}

-- At home, every frame.
function Orin.home(v: View)
	save, pad = v.save, v.pad
	if lastArena then
		-- (Whatever he was saying upstairs stays upstairs.)
		lastArena = false
		Talk.side(false)
		Orin.hush()
		table.clear(queue)
	end
	if v.busy and chat then
		Orin.close()
	end
	local at = v.at
	if v.away then
		OrinView.clear()
		post = nil
	elseif at then
		local frame = Plot.frame(v.base)
		local new = wait_(at, frame)
		if new ~= post or not OrinView.at() then
			post = new
			local spot, to = POSTS[new](frame, v.base)
			OrinView.put(CFrame.lookAt(spot, V(to.X, spot.Y, to.Z)))
		end
		local his = OrinView.at()
		if chat and his and (his - at).Magnitude > LEAVE then
			Orin.close()
		end
		if not v.busy then
			notice(at, v.ready)
		end
	end
	OrinView.talk(Talk.talking() and (chat ~= nil or word ~= nil))
	OrinView.step(v.now, v.dt, v.eye, at)
	speak(v.dt, not v.busy and not v.away and chat == nil and at ~= nil)
	Talk.step(v.dt)
end

-- Anywhere else: he's quiet. (`holding`: a cocoon.)
function Orin.away(_now: number, dt: number, s: any?, holding: boolean)
	save = s or save
	if not lastArena then
		lastArena = true
		Talk.side(true)
		Orin.close()
		Orin.hush()
		table.clear(queue)
		told.near = false
		wonAt = if save and not Court.inDomain() then save.won else nil
		hadOne = false
	end
	hadOne = hadOne or holding
	-- (He says nothing up there. What to do from one moment to the next is on the screen: Controllers/Coach.)
	speak(dt, true)
	Talk.step(dt)
end

-- (For tests.)
function Orin.peek(): { [string]: any }
	return { chat = chat, word = word, line = line, queue = queue, post = post }
end

return Orin
