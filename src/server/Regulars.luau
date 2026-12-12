--!strict
-- (Build 143) The House Regulars on the server (shared/Regulars has the rules).
--
-- Each guest's record (`regulars`) keeps the days they played (the last five weeks), how many
-- regular weeks they've had (four or more days in a week: counted for good, never in a row), the
-- last of them, the rest days banked and the highest rung paid. A day counts on arrival, and again
-- when the day turns while they're here.
--
-- What the owner reads (Creator Hub → Analytics → Custom events), so the regulars' real figure
-- replaces the model's:
--   "Regular week"        a guest's week becomes a regular one (value: their regular weeks)
--   "Regular came back"   a guest whose last week was regular plays in this one (value: the same)
--   "Regulars rung"       a rung of the ladder reached (value: its weeks)
--   "Rest day used"       a rest day kept a streak (value: the days it covered)
-- Regulars kept, week to week = "Regular came back" in a week ÷ "Regular week" the week before.
--
-- Nothing a screen sends can count a day, a week or a rung: it can only ask what's on.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rules = require(ReplicatedStorage.Shared.Regulars)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)

local Analytics = require(script.Parent.Analytics)
local Gilt = require(script.Parent.Gilt)
local Income = require(script.Parent.Income)
local Profiles = require(script.Parent.Profiles)

local Regulars = {}

-- The clock (a test can set it).
Regulars.now = function(): number
	return os.time()
end

-- (Build 144) A guest's first visit of a day (set by Main: points for their Circle).
Regulars.visited = function(_player: Player) end

local event: RemoteEvent? = nil
local function send(player: Player, message: { [string]: any })
	local ev = event
	if ev then
		pcall(function()
			ev:FireClient(player, message)
		end)
	end
end

export type Page = { days: { number }, weeks: number, last: number, rest: number, rung: number }

function Regulars.page(data: Profiles.Data): Page
	local d = data :: any
	if type(d.regulars) ~= "table" then
		d.regulars = {}
	end
	local r = d.regulars
	local days: { number } = {}
	if type(r.days) == "table" then
		local seen: { [number]: boolean } = {}
		for _, v in r.days do
			if type(v) == "number" and v == math.floor(v) and v >= 0 and not seen[v] then
				seen[v] = true
				table.insert(days, v)
			end
		end
	end
	table.sort(days)
	while #days > Rules.KEEP do
		table.remove(days, 1)
	end
	r.days = days
	r.weeks = math.max(0, math.floor(tonumber(r.weeks) or 0))
	r.last = math.floor(tonumber(r.last) or -1)
	r.rest = math.clamp(math.floor(tonumber(r.rest) or 0), 0, Rules.restMost())
	r.rung = math.clamp(math.floor(tonumber(r.rung) or 0), 0, #Rules.Rungs)
	return r :: Page
end

local function publish(player: Player, p: Page)
	pcall(function()
		player:SetAttribute("RegularWeeks", if p.weeks > 0 then p.weeks else nil)
		player:SetAttribute("RestDays", if p.rest > 0 then p.rest else nil)
	end)
end

-- Pays every rung reached and not yet paid (once each, in order).
local function climb(player: Player, data: Profiles.Data, p: Page)
	local at = Rules.rungFor(p.weeks)
	while p.rung < at do
		p.rung += 1
		local rung = Rules.Rungs[p.rung]
		local gilt = Income.hours(data, rung.hours, rung.floor)
		local piece: { [string]: any }? = nil
		local item = if rung.piece then Wardrobe.get(rung.piece) else nil
		if item and not data.owned[item.id] then
			data.owned[item.id] = true
			piece = { id = item.id, name = item.name, kind = item.kind, kindName = Wardrobe.KindNames[item.kind], rarity = item.rarity, style = item.style, line = item.line }
		end
		local paid = Gilt.give(player, data, gilt, "The House Regulars")
		Analytics.custom(player, "Regulars rung", rung.weeks, { rung = rung.name })
		send(player, { op = "rung", name = rung.name, line = rung.line, weeks = rung.weeks, gilt = paid, piece = piece })
	end
end

-- A guest is here today: the day is counted once, and with it the week.
function Regulars.visit(player: Player, data: Profiles.Data)
	if not Rules.enabled() then
		return
	end
	local p = Regulars.page(data)
	local t = Regulars.now()
	local today = Rules.day(t)
	for _, d in p.days do
		if d == today then
			publish(player, p)
			return
		end
	end
	local week = Rules.week(t)
	local before = Rules.daysIn(p.days, week)
	table.insert(p.days, today)
	task.spawn(Regulars.visited, player)
	while #p.days > Rules.KEEP do
		table.remove(p.days, 1)
	end
	-- The first day of a week, after a regular one: a regular came back.
	if before == 0 and p.last == week - 1 then
		Analytics.custom(player, "Regular came back", p.weeks)
	end
	local n = before + 1
	local need = Rules.daysForWeek()
	if n >= need and p.last ~= week then
		p.weeks += 1
		p.last = week
		local banked = p.rest < Rules.restMost()
		if banked then
			p.rest += 1
		end
		Analytics.custom(player, "Regular week", p.weeks, { days = n })
		send(player, { op = "regularWeek", weeks = p.weeks, rest = p.rest, banked = banked, title = Rules.title(p.weeks) })
		climb(player, data, p)
	elseif n < need then
		send(player, { op = "regularDay", days = n, need = need })
	end
	publish(player, p)
end

-- (Called by Streak when a guest comes back after `missed` days away.) Spends that many rest days
-- if they're banked, and says so; otherwise spends none and the streak breaks as before.
function Regulars.useRest(player: Player, data: Profiles.Data, missed: number): boolean
	if not Rules.enabled() or missed < 1 then
		return false
	end
	local p = Regulars.page(data)
	if p.rest < missed then
		return false
	end
	p.rest -= missed
	Analytics.custom(player, "Rest day used", missed, { left = p.rest })
	publish(player, p)
	return true
end

-- What the Regulars tab shows: this week's days, the ladder, the rest days.
function Regulars.state(_player: Player, data: Profiles.Data): { [string]: any }
	local p = Regulars.page(data)
	local t = Regulars.now()
	local week = Rules.week(t)
	local first = Rules.firstDay(week)
	local today = Rules.day(t)
	local played: { boolean } = {}
	local have: { [number]: boolean } = {}
	for _, d in p.days do
		have[d] = true
	end
	for i = 0, 6 do
		played[i + 1] = have[first + i] == true
	end
	local at, nextRung = Rules.rungFor(p.weeks)
	local hourly = Income.hourly(data)
	local rungs = {}
	for i, r in Rules.Rungs do
		local item = if r.piece then Wardrobe.get(r.piece) else nil
		table.insert(rungs, {
			weeks = r.weeks,
			name = r.name,
			line = r.line,
			gilt = math.max(r.floor, math.floor(hourly * r.hours)),
			piece = if item then { id = item.id, name = item.name, kind = item.kind, kindName = Wardrobe.KindNames[item.kind], rarity = item.rarity, style = item.style, owned = data.owned[item.id] == true } else nil,
			reached = i <= at,
		})
	end
	return {
		enabled = Rules.enabled(),
		weeks = p.weeks,
		title = Rules.title(p.weeks),
		thisWeek = Rules.daysIn(p.days, week),
		need = Rules.daysForWeek(),
		regularNow = p.last == week,
		played = played,
		todayIndex = today - first + 1,
		rest = p.rest,
		restMost = Rules.restMost(),
		next = if nextRung then { weeks = nextRung.weeks, name = nextRung.name, toGo = nextRung.weeks - p.weeks } else nil,
		rungs = rungs,
		endsIn = Rules.firstDay(week + 1) * 86400 - t,
	}
end

function Regulars.start()
	event = Remotes.event("Living")
	Profiles.Loaded:Connect(function(player: Player, data: Profiles.Data)
		Regulars.visit(player, data)
	end)
	for _, player in Players:GetPlayers() do
		local data = Profiles.get(player)
		if data then
			Regulars.visit(player, data)
		end
	end
	-- The day turning while a guest is here counts the new day too.
	task.spawn(function()
		while true do
			task.wait(30)
			for _, player in Players:GetPlayers() do
				local data = Profiles.get(player)
				if data then
					pcall(Regulars.visit, player, data)
				end
			end
		end
	end)
end

return Regulars
