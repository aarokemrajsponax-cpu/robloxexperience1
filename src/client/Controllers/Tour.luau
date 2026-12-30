--!strict
-- Orin showing you round the screen, for whoever asks him to. The six buttons down the left, one at a time:
-- he flies to it, there's a purple border round it, they press it, and in the menu he points at the
-- one thing in there that matters. Somebody new gets the short way round without asking, as the buttons turn
-- up: a couple of seconds by each, nothing to press, and PLAY's there all the while. And when he has suggested something (Controllers/Sense) and they've
-- said "show me", just that one thing. Never in the way: it can be sent off at any moment.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Book = require(ReplicatedStorage.Shared.OrinBook)
local HomeHud = require(script.Parent.Parent.UI.HomeHud)
local Look = require(script.Parent.Parent.UI.Look)
local Panel = require(script.Parent.Parent.UI.Panel)
local Pointer = require(script.Parent.Parent.UI.Pointer)

local Tour = {}

local PATIENCE = 45 -- seconds a button waits to be pressed before he leaves them to it
local BRIEF = 9 -- how long he stays for just the one thing
local QUICK = 2.6 -- and by each of them on the short way round

export type View = {
	now: number,
	dt: number,
	busy: boolean, -- something else has the screen: a cocoon opening, the doors, a talk
	quiet: boolean, -- he isn't saying anything, or about to
	from: Vector2?, -- where he's standing, on the screen
	new: string?, -- somebody new is to be shown the buttons there are (Shared/First.buttons)
}
type Stop = { menu: string, press: string, inside: string?, at: string? }
type On = { stops: { Stop }, k: number, part: string, since: number, tour: boolean, shown: string, quick: string? } -- `part`: "press", "inside" or "bye". `quick`: the short way, and what's noted after it

local on: On? = nil
local asked = false -- a tour's wanted
local told: { [string]: boolean } = {} -- the buttons he has named, on the short way
local newFor = 0 -- seconds there's been nothing in the way of it
local dueFor = 0 -- and since he meant to begin
local SOON = 6 -- (after that long, whatever's in the way, they're not kept waiting for him)
local note = function(_name: string) end

-- `keeps`: tells the server he's shown them round.
function Tour.start(parent: Instance, touch: boolean, screen: Vector2, keeps: (name: string) -> ())
	note = keeps
	Pointer.mount(parent, touch, screen)
	Pointer.onKey = Tour.next
	Pointer.onAway = Tour.away
end
function Tour.fit(parent: Instance, touch: boolean, screen: Vector2)
	Pointer.mount(parent, touch, screen)
	if on then
		on.shown = ""
	end
end

-- Round the buttons, as soon as there's room for it.
function Tour.begin()
	asked = true
end
function Tour.on(): boolean
	return on ~= nil
end
-- He's telling somebody new what the buttons are, or he's just about to.
function Tour.naming(): boolean
	return if on then on.quick ~= nil else dueFor > 0 and dueFor < SOON
end
function Tour.wanted(): boolean
	return asked
end

local function over()
	local o = on
	on = nil
	Pointer.hide()
	if o and o.quick then
		note(o.quick)
	elseif o and o.tour then
		note("tour")
	end
end
-- Sent off.
function Tour.away()
	over()
end
-- One thing in a menu that's open: he points at it for a moment.
function Tour.point(menu: string, at: string?, say: string)
	if not on then
		on = { stops = { { menu = menu, press = "", inside = say, at = at } }, k = 1, part = "inside", since = os.clock(), tour = false, shown = "" }
	end
end
local function to(o: On, k: number)
	-- (Straight past any that aren't on the screen: the shop, with nothing in it.)
	while o.stops[k] and not HomeHud.button(o.stops[k].menu) do
		k += 1
	end
	o.k, o.since, o.shown = k, os.clock(), ""
	if o.stops[k] then
		o.part = "press"
		if o.quick then
			told[o.stops[k].menu] = true
		end
	elseif o.tour and not o.quick then
		o.part = "bye"
	else
		over()
	end
end
-- On to the next one.
function Tour.next()
	local o = on
	if not o then
		return
	elseif o.part == "bye" then
		over()
	else
		if Panel.current() then
			Panel.close()
		end
		to(o, o.k + 1)
	end
end

-- A key, while he's showing them something. True: it was for him.
function Tour.key(key: Enum.KeyCode): boolean
	local o = on
	if not o then
		return false
	elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.ButtonX then
		if o.part ~= "press" then
			Tour.next()
			return true
		end
	elseif key == Enum.KeyCode.ButtonB or key == Enum.KeyCode.Backspace then
		if not Panel.current() then
			Tour.away()
			return true
		end
	end
	return false
end

-- Where the buttons down the left end: he stands past them all, not in front of any.
local function play(): number?
	local b = HomeHud.button("Play")
	return if b then Look.place(b).X - 8 else nil
end
local function edge(): number
	local x = 0
	for _, stop in Book.TOUR do
		local b = HomeHud.button(stop.menu)
		if b then
			local at, size = Look.place(b)
			x = math.max(x, at.X + size.X)
		end
	end
	return x
end

local function show(o: On, a: Pointer.Ask, key: string, from: Vector2?)
	if o.shown ~= key then
		o.shown = key
		Pointer.show(a, from)
	end
end

-- At home, every frame.
function Tour.step(v: View)
	local now = os.clock()
	local open = Panel.current()
	local o = on
	if not o then
		if asked and not v.busy and not open and v.quiet then
			asked = false
			-- (Only the ones that are on the screen: there's no shop with nothing in it.)
			local stops: { Stop } = {}
			for _, stop in Book.TOUR do
				if HomeHud.button(stop.menu) then
					table.insert(stops, stop :: any)
				end
			end
			local new: On = { stops = stops, k = 0, part = "press", since = now, tour = true, shown = "" }
			on = new
			to(new, 1)
		elseif v.new then
			dueFor += if v.busy then 0 else v.dt
			newFor = if v.busy or open or not v.quiet then 0 else newFor + v.dt
			if newFor > 0.6 then
				newFor = 0
				local stops: { Stop } = {}
				for _, stop in Book.QUICK do
					-- (The shop's there from early on, and Codes from the very first; they're still the last he'd bring up.)
					if not told[stop.menu] and HomeHud.button(stop.menu) and not ((stop.menu == "Shop" or stop.menu == "Codes") and v.new == "buttons") then
						table.insert(stops, { menu = stop.menu :: string, press = stop.say })
					end
				end
				if #stops == 0 then
					note(v.new)
				else
					local new: On = { stops = stops, k = 0, part = "press", since = now, tour = true, shown = "", quick = v.new }
					on = new
					to(new, 1)
				end
			end
		else
			dueFor = 0
		end
		Pointer.step(v.now, v.dt)
		return
	end
	local stop = o.stops[o.k]
	if v.busy then
		-- (Out of the way, and back where he was after it.)
		Pointer.hide(true)
		o.shown, o.since = "", now
	elseif o.part == "press" then
		local b = HomeHud.button(stop.menu)
		if o.quick then
			-- (Pressed one? Then they've seen what they wanted to: he leaves them to it.)
			if open or not b then
				over()
			elseif now - o.since > QUICK then
				to(o, o.k + 1)
			else
				local at, size = Look.place(b)
				show(o, { at = at, size = size, clear = edge(), stop = play(), say = stop.press, away = "Skip", count = if #o.stops > 1 then o.k .. " of " .. #o.stops else nil }, "quick" .. o.k, v.from)
			end
		elseif open == stop.menu then
			if stop.inside or o.tour then
				o.part, o.since, o.shown = "inside", now, ""
			else
				over()
			end
		elseif open or not b then
			Pointer.hide(true)
			o.shown = ""
		elseif now - o.since > (if o.tour then PATIENCE else BRIEF) then
			over()
		else
			local at, size = Look.place(b)
			show(o, { at = at, size = size, clear = edge(), stop = play(), say = stop.press, away = if o.tour then "Skip" else "Later", count = if o.tour then o.k .. " of " .. #o.stops else nil }, "press" .. o.k, v.from)
		end
	elseif o.part == "inside" then
		if open ~= stop.menu then
			-- (Shut it themselves: on to the next.)
			if open then
				Pointer.hide(true)
				o.shown = ""
			else
				Tour.next()
			end
		elseif not o.tour and now - o.since > BRIEF then
			over()
		elseif now - o.since > 0.3 then
			local what = if stop.at then Panel.find(stop.at) else nil
			local at, size = nil :: Vector2?, nil :: Vector2?
			if what then
				at, size = Look.place(what)
			end
			show(o, { at = at, size = size, say = stop.inside or "", key = if o.tour then "Next" else "Okay!" }, "inside" .. o.k, v.from)
		else
			Pointer.hide(true)
		end
	else
		local b = HomeHud.button("Play")
		if open or not b then
			over()
		elseif now - o.since > 12 then
			over()
		else
			local at, size = Look.place(b)
			show(o, { at = at, size = size, say = Book.TOUR_END, key = "Okay!" }, "bye", v.from)
		end
	end
	Pointer.step(v.now, v.dt)
end

-- Gone from home: whatever he was showing them waits until they're back.
function Tour.left()
	Pointer.hide(true)
	if on then
		if on.quick then
			-- (Off to a battle, which is better than anything he had to say. The rest of them keep.)
			on = nil
		elseif on.tour and on.part ~= "bye" then
			on.shown, on.since, on.part = "", os.clock(), "press"
		else
			over()
			Pointer.hide(true)
		end
	end
end

-- (For tests.)
function Tour.reset()
	on, asked, newFor, dueFor = nil, false, 0, 0
	table.clear(told)
end
function Tour.peek(): On?
	return on
end

return Tour
