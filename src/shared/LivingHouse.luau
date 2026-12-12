--!strict
-- (Build 139) The living house: what's different today and this week, worked out from the clock
-- alone (UTC), so every server and every screen agrees without being told. The content itself (the
-- weeks' names, hunts, spotlights, prizes and House Rules) lives in shared/WeeklyContent; this
-- module only says which of it is on.
--
--   LivingHouse.theme(t)        this week's row of WeeklyContent
--   LivingHouse.rule(t)         today's House Rule (a HouseEvents id) and ruleWindow(t), when it runs
--   LivingHouse.huntRooms(day)  where today's hunt pieces are (a room for each), the same everywhere
--   LivingHouse.Stamps          the week's card: what earns a stamp, and need() stamps win the prize
--   LivingHouse.fundTarget(n)   a server's House Fund, for n guests
--   LivingHouse.*Gilt(hourly)   what each part pays: hours of the guest's own earning, never less
--                               than its floor at the house's scale (shared/Income, shared/Fortune)
--
-- Config.Living has every number; Config.Living.enabled = false turns the whole thing off.

local Config = require(script.Parent.Config)
local Fortune = require(script.Parent.Fortune)
local Rules = require(script.Parent.Income)
local Seed = require(script.Parent.Seed)
local WeeklyContent = require(script.Parent.WeeklyContent)

local LivingHouse = {}

LivingHouse.DAY = 86400
LivingHouse.HOUR = 3600

local function cfg(): { [string]: any }
	local c = (Config.data :: any).Living
	return if type(c) == "table" then c else {}
end
local function num(key: string, default: number): number
	local v = tonumber(cfg()[key])
	return if v and v == v then v else default
end

function LivingHouse.enabled(): boolean
	return cfg().enabled ~= false
end

---------------------------------------------------------------------------------------------------
-- The clock
---------------------------------------------------------------------------------------------------
function LivingHouse.day(t: number): number
	return t // LivingHouse.DAY
end

-- Weeks run Monday 00:00 UTC to Monday (as the Week's Commission's: shared/Commissions.week).
function LivingHouse.week(t: number): number
	return (LivingHouse.day(t) + 3) // 7
end

function LivingHouse.weekStart(week: number): number
	return (week * 7 - 3) * LivingHouse.DAY
end

-- When this week ends (unix seconds): a real time, the same for everyone.
function LivingHouse.weekEnds(t: number): number
	return LivingHouse.weekStart(LivingHouse.week(t) + 1)
end

function LivingHouse.dayEnds(t: number): number
	return (LivingHouse.day(t) + 1) * LivingHouse.DAY
end

---------------------------------------------------------------------------------------------------
-- The week
---------------------------------------------------------------------------------------------------
-- This week's row: the rows in turn, or the one Config.Living.pin names (to show an event early).
function LivingHouse.theme(t: number): WeeklyContent.Week
	local pin = cfg().pin
	if type(pin) == "string" and WeeklyContent.byId[pin] then
		return WeeklyContent.byId[pin]
	end
	local n = #WeeklyContent.Weeks
	return WeeklyContent.Weeks[LivingHouse.week(t) % n + 1]
end

-- This week's spotlight brainrot, and how many times as much it earns in a squad.
function LivingHouse.spotlight(t: number): string
	return LivingHouse.theme(t).spotlight
end

function LivingHouse.spotlightBoost(): number
	return math.max(1, num("spotlightBoost", 1.25))
end

---------------------------------------------------------------------------------------------------
-- Today's House Rule
---------------------------------------------------------------------------------------------------
-- One of the week's rules a day: the week's list in order, from a start the week chooses, so the
-- seven days of a week are seven different rules when the list has seven.
function LivingHouse.rule(t: number): string
	local w = LivingHouse.theme(t)
	local list = w.rules
	local week = LivingHouse.week(t)
	local into = LivingHouse.day(t) - (week * 7 - 3)
	local start = Seed.hash("rules-" .. tostring(week)) % #list
	return list[(start + into) % #list + 1]
end

function LivingHouse.ruleInfo(id: string): { name: string, line: string, glyph: string }
	return WeeklyContent.Rules[id] or { name = "A House Rule", line = "Something different in the house.", glyph = "✨" }
end

-- The rule runs every hour from minute Config.Living.ruleMinute for ruleMinutes minutes (UTC: the
-- same moment in every server). Returns whether it's on at `t`, and the start and end of the run
-- that's on now, or else of the next one.
function LivingHouse.ruleWindow(t: number): (boolean, number, number)
	local hourStart = t - t % LivingHouse.HOUR
	local s = hourStart + math.clamp(math.floor(num("ruleMinute", 30)), 0, 59) * 60
	local e = s + math.clamp(math.floor(num("ruleMinutes", 8)), 1, 30) * 60
	if t < s then
		return false, s, e
	elseif t < e then
		return true, s, e
	end
	return false, s + LivingHouse.HOUR, e + LivingHouse.HOUR
end

---------------------------------------------------------------------------------------------------
-- The daily hunt
---------------------------------------------------------------------------------------------------
function LivingHouse.huntCount(): number
	return math.clamp(math.floor(num("huntPieces", 6)), 1, 12)
end

-- The room each of day `day`'s pieces is hidden in (WeeklyContent.HuntRooms ids), the same in
-- every server and on every screen: never more than two in one room.
function LivingHouse.huntRooms(day: number): { string }
	local rng = Random.new(Seed.hash("hunt-rooms-" .. tostring(day)))
	local rooms = WeeklyContent.HuntRooms
	local count: { [string]: number } = {}
	local out = {}
	for _ = 1, LivingHouse.huntCount() do
		local pick = rooms[rng:NextInteger(1, #rooms)].id
		for _ = 1, 20 do
			if (count[pick] or 0) < 2 then
				break
			end
			pick = rooms[rng:NextInteger(1, #rooms)].id
		end
		count[pick] = (count[pick] or 0) + 1
		table.insert(out, pick)
	end
	return out
end

-- The seed the server hides day `day`'s pieces with (within their rooms).
function LivingHouse.huntSeed(day: number): number
	return Seed.hash("hunt-spots-" .. tostring(day))
end

function LivingHouse.roomName(id: string): string
	for _, r in WeeklyContent.HuntRooms do
		if r.id == id then
			return r.name
		end
	end
	return "the house"
end

-- "2 in the Library, 1 in the Foyer": where the pieces not yet found are, by room (most first).
function LivingHouse.whereLeft(day: number, found: { [number]: boolean }): string
	local rooms = LivingHouse.huntRooms(day)
	local n: { [string]: number } = {}
	local order: { string } = {}
	for i, room in rooms do
		if not found[i] then
			if not n[room] then
				table.insert(order, room)
			end
			n[room] = (n[room] or 0) + 1
		end
	end
	table.sort(order, function(a, b)
		if n[a] ~= n[b] then
			return n[a] > n[b]
		end
		return a < b
	end)
	local parts = {}
	for _, room in order do
		table.insert(parts, string.format("%d in %s", n[room], LivingHouse.roomName(room)))
	end
	return table.concat(parts, ", ")
end

---------------------------------------------------------------------------------------------------
-- The week's card
---------------------------------------------------------------------------------------------------
export type Stamp = { kind: string, name: string, line: string, daily: boolean }
LivingHouse.Stamps = {
	{ kind = "hunt", name = "The daily hunt", line = "Find all of today's hidden pieces", daily = true },
	{ kind = "trio", name = "Three commissions", line = "Finish all three Evening Commissions", daily = true },
	{ kind = "together", name = "Found together", line = "Share three hunt finds with a friend", daily = true },
	{ kind = "fund", name = "The House Fund", line = "Help this server fill a House Fund", daily = true },
	{ kind = "week", name = "The Week's Commission", line = "Finish the Week's Commission", daily = false },
} :: { Stamp }

LivingHouse.stampByKind = {} :: { [string]: Stamp }
for _, s in LivingHouse.Stamps do
	LivingHouse.stampByKind[s.kind] = s
end

-- The key a stamp is kept under on the week's card: once a day for a daily one, once a week else.
function LivingHouse.stampKey(kind: string, t: number): string?
	local s = LivingHouse.stampByKind[kind]
	if not s then
		return nil
	end
	return if s.daily then kind .. ":" .. tostring(LivingHouse.day(t)) else kind
end

function LivingHouse.need(): number
	return math.clamp(math.floor(num("stampsNeeded", 6)), 1, 30)
end

---------------------------------------------------------------------------------------------------
-- A server's House Fund: everyone in a server fills it together, once an hour
---------------------------------------------------------------------------------------------------
function LivingHouse.hour(t: number): number
	return t // LivingHouse.HOUR
end

function LivingHouse.fundTarget(guests: number): number
	return math.floor(num("fundBase", 24) + num("fundPerGuest", 12) * math.max(0, guests - 1))
end

function LivingHouse.fundPoints(kind: string): number
	local t = cfg().fundPoints
	return if type(t) == "table" then math.max(0, tonumber(t[kind]) or 0) else 0
end

---------------------------------------------------------------------------------------------------
-- What each part pays (the screen shows the same figure the server pays)
---------------------------------------------------------------------------------------------------
function LivingHouse.pieceGilt(hourly: number): number
	return Rules.hours(hourly, num("pieceHours", 0.08), Fortune.scaled(num("pieceFloor", 60)))
end

function LivingHouse.huntGilt(hourly: number): number
	return Rules.hours(hourly, num("huntHours", 1), Fortune.scaled(num("huntFloor", 800)))
end

function LivingHouse.prizeGilt(hourly: number): number
	return Rules.hours(hourly, num("prizeHours", 3), Fortune.scaled(num("prizeFloor", 3000)))
end

function LivingHouse.fundGilt(hourly: number): number
	return Rules.hours(hourly, num("fundHours", 0.5), Fortune.scaled(num("fundFloor", 400)))
end

-- "2d 4h", "5h 12m", "12m": a real time left, for the card (never a made-up countdown).
function LivingHouse.left(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local d, h, m = s // 86400, (s // 3600) % 24, (s // 60) % 60
	if d > 0 then
		return string.format("%dd %dh", d, h)
	elseif h > 0 then
		return string.format("%dh %dm", h, m)
	end
	return string.format("%dm", math.max(1, m))
end

return LivingHouse
