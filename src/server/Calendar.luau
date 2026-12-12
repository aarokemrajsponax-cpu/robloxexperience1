--!strict
-- The Evening Calendar (shared/Evenings), kept by the server: each guest's page of it (the day
-- they last opened a present, how many they've opened this week, the weeks they've finished), and
-- the one thing a screen may ask of it: open today's present. What a present is, whether it's been
-- opened today, and what it pays are all decided here, from the server's own clock and the guest's
-- saved page; the screen only shows them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Advent = require(ReplicatedStorage.Shared.Advent)
local Evenings = require(ReplicatedStorage.Shared.Evenings)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Analytics = require(script.Parent.Analytics)
local Curios = require(script.Parent.Curios)
local Gilt = require(script.Parent.Gilt)
local Income = require(script.Parent.Income)
local Profiles = require(script.Parent.Profiles)
local RemoteGuard = require(script.Parent.RemoteGuard)

local Calendar = {}

-- Set by Main: XP for an evening's present (Progress.add), and each present opened (the Badge
-- Book's count of them).
Calendar.xp = function(_player: Player, _amount: number) end
Calendar.opened = function(_player: Player, _total: number, _weeks: number) end

type Page = { day: number, step: number, weeks: number, total: number }

-- The guest's page of the calendar (made, or mended, if it's missing or damaged).
local function page(data: Profiles.Data): Page
	local d = data :: any
	if type(d.calendar) ~= "table" then
		d.calendar = { day = -1, step = 0, weeks = 0, total = 0 }
	end
	local c = d.calendar
	c.day = if type(c.day) == "number" and c.day == c.day then math.floor(c.day) else -1
	c.step = if type(c.step) == "number" and c.step == c.step then math.clamp(math.floor(c.step), 0, 6) else 0
	c.weeks = if type(c.weeks) == "number" and c.weeks == c.weeks then math.max(0, math.floor(c.weeks)) else 0
	c.total = if type(c.total) == "number" and c.total == c.total then math.max(0, math.floor(c.total)) else 0
	-- (Build 141) The figure the screen was last shown today (what the guest earned an hour then).
	local q = c.quote
	if type(q) ~= "table" or type(q.day) ~= "number" or type(q.hourly) ~= "number" or q.hourly ~= q.hourly or q.hourly < 0 or q.hourly == math.huge then
		c.quote = nil
	end
	return c :: Page
end

-- (Build 141) What the guest earns an hour, as the screen was shown it today: a present pays
-- exactly what its tile said, even if the guest's earning moved between looking and opening. (A
-- day with nothing shown yet: their earning now.)
local function quoted(c: any, today: number, data: Profiles.Data): number
	local q = c.quote
	if type(q) == "table" and q.day == today then
		return q.hourly
	end
	return Income.hourly(data)
end

local function quote(c: any, today: number, hourly: number)
	c.quote = { day = today, hourly = hourly }
end

-- (Build 111) The guest's page of this Christmas's calendar (shared/Advent), while it's up and
-- not yet all unwrapped; nil otherwise (the evenings, as the rest of the year).
type Xmas = { season: number, opened: number, day: number }
local function xmas(data: Profiles.Data, t: number): Xmas?
	if not Advent.active(t) then
		return nil
	end
	local c = page(data) :: any
	local season = Advent.season(t)
	if type(c.xmas) ~= "table" or c.xmas.season ~= season then
		c.xmas = { season = season, opened = 0, day = -1 }
	end
	local x = c.xmas
	x.opened = if type(x.opened) == "number" and x.opened == x.opened then math.clamp(math.floor(x.opened), 0, Advent.DAYS) else 0
	x.day = if type(x.day) == "number" and x.day == x.day then math.floor(x.day) else -1
	if x.opened >= Advent.DAYS and x.day ~= Evenings.today(t) then
		return nil -- (all twenty-five unwrapped: the evenings again, from the next day)
	end
	return x :: Xmas
end

-- What the guest's screen is told: the evenings opened this week, whether today's present is
-- waiting, and how long until the next day's. (At Christmas: the gifts unwrapped so far.)
function Calendar.state(data: Profiles.Data, now: number?): { [string]: any }
	local c = page(data)
	local t = now or os.time()
	local today = Evenings.today(t)
	local x = xmas(data, t)
	local hourly = Income.hourly(data)
	quote(c, today, hourly)
	if x then
		return {
			op = "calendar",
			advent = true,
			opened = x.opened,
			days = Advent.DAYS,
			step = c.step,
			weeks = c.weeks,
			total = c.total,
			ready = c.day ~= today and x.opened < Advent.DAYS,
			nextIn = (today + 1) * 86400 - t,
			hourly = hourly,
		}
	end
	-- (Build 141) The seven evenings' Gilt, worked out here: what the tiles show is what opening pays.
	local gilts = {}
	for step = 1, 7 do
		gilts[step] = Evenings.present(step, c.weeks, hourly).gilt
	end
	return {
		op = "calendar",
		step = c.step,
		weeks = c.weeks,
		total = c.total,
		ready = c.day ~= today,
		nextIn = (today + 1) * 86400 - t,
		-- (Build 138) What the guest earns an hour: the presents are at least so many hours of it.
		hourly = hourly,
		gilts = gilts,
	}
end

-- Opens today's present: the next evening's, once a day. (The day is set before anything is
-- paid, so a second ask in the same moment finds it opened.)
function Calendar.open(player: Player, data: Profiles.Data): { [string]: any }
	local c = page(data)
	local today = Evenings.today()
	local x = xmas(data, os.time())
	if x and c.day ~= today and x.opened < Advent.DAYS then
		-- (Build 111) The next Christmas gift: the day is set before anything is given.
		local n = x.opened + 1
		local gift = Advent.Gifts[n]
		c.day = today
		x.day = today
		x.opened = n
		c.total += 1
		local extra = 0
		local piece: { [string]: any }? = nil
		if gift.item then
			local item = Wardrobe.get(gift.item)
			if item and not data.owned[item.id] then
				data.owned[item.id] = true
				piece = { id = item.id, name = item.name, kind = item.kind, kindName = Wardrobe.KindNames[item.kind], rarity = item.rarity, style = item.style }
			else
				extra = Advent.OWNED_INSTEAD
			end
		end
		local gilt = Gilt.give(player, data, Advent.giltFor(gift, quoted(c, today, data)) + extra, "Christmas Calendar")
		if gift.xp > 0 then
			pcall(Calendar.xp, player, gift.xp)
		end
		pcall(Calendar.opened, player, c.total, c.weeks)
		Analytics.custom(player, "Christmas Calendar", n, { season = x.season })
		local s = Calendar.state(data)
		s.ok = true
		s.gift = n
		s.gilt = gilt
		s.xp = gift.xp
		s.piece = piece
		return s
	end
	if c.day == today then
		local s = Calendar.state(data)
		s.ok = false
		s.why = "Today's present is open. The next evening's is ready tomorrow."
		return s
	end
	local step = c.step + 1
	local present = Evenings.present(step, c.weeks, quoted(c, today, data))
	c.day = today
	c.total += 1
	if step >= 7 then
		c.step = 0
		c.weeks += 1
	else
		c.step = step
	end
	local gilt = if present.gilt > 0 then Gilt.give(player, data, present.gilt, "Evening Calendar") else 0
	local curio: string? = nil
	if present.curio and Curios.count(data, present.curio) == 0 and Curios.give(player, data, present.curio, 1, "calendar") then
		curio = present.curio
	end
	if present.xp > 0 then
		pcall(Calendar.xp, player, present.xp)
	end
	pcall(Calendar.opened, player, c.total, c.weeks)
	Analytics.custom(player, "Evening Calendar", step, { week = c.weeks })
	local s = Calendar.state(data)
	s.ok = true
	s.opened = step
	s.gilt = gilt
	s.xp = present.xp
	s.curio = curio
	return s
end

local function onAsk(player: Player, request: unknown): { [string]: any }
	local r = RemoteGuard.message(request, 1, 0)
	if not r or (r.op ~= "state" and r.op ~= "open") then
		RemoteGuard.reject(player, "calendarAsk", "malformed")
		return { ok = false }
	end
	local data = Profiles.get(player)
	if not data then
		return { ok = false, why = "One moment." }
	end
	if r.op == "open" then
		return Calendar.open(player, data)
	end
	local s = Calendar.state(data)
	s.ok = true
	return s
end

function Calendar.start()
	RemoteGuard.invoke(Remotes.func("CalendarAsk"), "calendarAsk", onAsk)
end

return Calendar
