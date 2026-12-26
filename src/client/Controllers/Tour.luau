--!strict
-- Orin showing you round the screen. For a new player, the six buttons down the left, one at a time:
-- he flies to it, there's a purple border round it, they press it, and in the menu he points at the
-- one thing in there that matters. After that only now and then, when there's something they could do
-- and haven't noticed. Never in the way: it can be sent off at any moment, and then he stays away.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Book = require(ReplicatedStorage.Shared.OrinBook)
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Goals = require(ReplicatedStorage.Shared.Goals)
local HomeHud = require(script.Parent.Parent.UI.HomeHud)
local Look = require(script.Parent.Parent.UI.Look)
local Menus = require(script.Parent.Parent.UI.Menus)
local Panel = require(script.Parent.Parent.UI.Panel)
local Pointer = require(script.Parent.Parent.UI.Pointer)

local Tour = {}

local PATIENCE = 45 -- seconds a button waits to be pressed before he leaves them to it
local SETTLE = 40 -- at home this long before he has anything to point out,
local BETWEEN = 240 -- and this long between one thing and the next
local BRIEF = 9 -- how long he stays for one of those

export type View = {
	now: number,
	dt: number,
	save: any,
	me: number, -- this player's UserId
	busy: boolean, -- something else has the screen: a cocoon opening, the doors, a talk
	quiet: boolean, -- he isn't saying anything, or about to
	from: Vector2?, -- where he's standing, on the screen
}
type Stop = { menu: string, press: string, inside: string?, at: string?, pick: string? }
type On = { stops: { Stop }, k: number, part: string, since: number, tour: boolean, shown: string } -- `part`: "press", "inside" or "bye"

local on: On? = nil
local waved = false -- sent off once: that's enough for this visit
local asked = false -- a tour's wanted
local homeAt, lastAt = 0, -math.huge
local been: { [string]: boolean } = {} -- pointed out already, this visit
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
function Tour.wanted(): boolean
	return asked
end

local function over()
	local o = on
	on = nil
	lastAt = os.clock()
	Pointer.hide()
	if o and o.tour then
		note("tour")
	end
end
-- Sent off.
function Tour.away()
	if on and not on.tour then
		waved = true
	end
	over()
end
local function to(o: On, k: number)
	-- (Straight past any that aren't on the screen: the shop, with nothing in it.)
	while o.stops[k] and not HomeHud.button(o.stops[k].menu) do
		k += 1
	end
	o.k, o.since, o.shown = k, os.clock(), ""
	if o.stops[k] then
		o.part = "press"
	elseif o.tour then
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

-- Something they could do now and may not have noticed. (Never the shop: nobody's hurried into that.)
function Tour.idea(save: any, me: number, now: number): (Stop?, string?)
	-- The best weapon they've the money for, if it's better than the one in their hand.
	local held = Config.Weapons[save.weapon]
	local best, price = nil :: string?, if held then held.price else 0
	for name, w in Config.Weapons do
		if not w.premium and not save.weapons[name] and w.price <= save.money and w.price > price then
			best, price = name, w.price
		end
	end
	if best and not been[best] and not (held and held.premium) then
		local stop: Stop = { menu = "Weapons", press = "You can get the " .. Config.Weapons[best].name .. "!", inside = "This one! What do you think?", at = "Stage/Get", pick = best }
		return stop, best
	end
	-- The next trick for the arena, cheapest first.
	best, price = nil, save.money + 1
	for name, x in Config.Abilities do
		if not x.premium and not save.abilities[name] and x.price < price then
			best, price = name, x.price
		end
	end
	if best and not been[best] then
		local stop: Stop = { menu = "Abilities", press = "You can get " .. Config.Abilities[best].name .. "!", inside = "This one! What do you think?", at = "Stage/Get", pick = best }
		return stop, best
	end
	-- Somewhere for another pet to stand.
	local space = Economy.spacePrice(save.spaces)
	if space and space <= save.money and #save.pets >= save.spaces and not been.Space then
		return { menu = "Pets", press = "Your stands are full! You can get another." }, "Space"
	end
	if not been.Goals then
		local left, list = 0, Goals.list(save.goals, me, now)
		for _, g in list do
			left += if g.did < g.most then 1 else 0
		end
		if left == 1 and #list > 1 then
			return { menu = "Goals", press = "Just one goal left today!" }, "Goals"
		end
	end
	return nil, nil
end

-- Where the buttons down the left end: he stands past them all, not in front of any.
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
	if homeAt == 0 then
		homeAt = now
	end
	local o = on
	if not o then
		if v.busy or open or not v.quiet or v.save.step ~= 0 then
			-- (Not now.)
		elseif asked then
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
		elseif not waved and v.save.settings.tips ~= false and v.save.orin.tour and now - homeAt > SETTLE and now - lastAt > BETWEEN then
			local stop, key = Tour.idea(v.save, v.me, v.now)
			lastAt = now - BETWEEN + 10 -- (nothing to say: another look in a while)
			if stop and key and HomeHud.button(stop.menu) then
				been[key] = true
				on = { stops = { stop }, k = 1, part = "press", since = now, tour = false, shown = "" }
			end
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
		if open == stop.menu then
			if stop.inside or o.tour then
				o.part, o.since, o.shown = "inside", now, ""
				if stop.pick then
					Menus.choose(stop.pick)
				end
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
			show(o, { at = at, size = size, clear = edge(), say = stop.press, away = if o.tour then "Skip" else "Later", count = if o.tour then o.k .. " of " .. #o.stops else nil }, "press" .. o.k, v.from)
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
	homeAt = 0
	Pointer.hide(true)
	if on then
		if on.tour and on.part ~= "bye" then
			on.shown, on.since, on.part = "", os.clock(), "press"
		else
			over()
			Pointer.hide(true)
		end
	end
end

-- (For tests.)
function Tour.reset()
	on, waved, asked, homeAt, lastAt = nil, false, false, 0, -math.huge
	table.clear(been)
end
function Tour.peek(): On?
	return on
end

return Tour
