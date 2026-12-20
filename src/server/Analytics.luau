--!strict
-- Roblox analytics: the first-evening onboarding funnel, economy events and custom events
-- (Appendix J). Every call is guarded so analytics can never break play.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Analytics = {}

-- The onboarding funnel: the first things a new guest does, in order. Roblox reads these as funnel
-- steps (Creator Hub → Analytics → Funnels). (Builds 141 to 148 logged an eight-step gift-first
-- funnel; Build 149's heist funnel is a new record version, so the two never mix.)
--
-- Each step is decided here, on the server, from what the server itself saw happen; a screen can
-- only say the introduction ended (and only once a visit, only after joining). Each is logged
-- once per guest ever, kept in their saved data (another server, another day: never again), and
-- in order: a step reached early (an area found before the first upgrade) waits, kept, until the
-- steps before it are logged, so the funnel reads the same however a guest plays. Guests who were
-- here before the funnel began never enter it (nothing is made up for them).
-- (Build 149) The heist funnel: the first session as the house now plays it, heist first. Each step
-- is where a new guest can stop, so the funnel says exactly where they do. A new record version
-- (v 3): guests already in the old gift-first funnel (v 2) stay out of this one, nothing made up.
Analytics.Onboarding = {
	"Player joined", -- 1  Guests: a first visit (the profile's own record)
	"Play Now pressed", -- 2  the Home Screen's PLAY NOW (the screen says so: Funnel remote)
	"Spawned in the lobby", -- 3  control given in the Foyer after the intro (the screen)
	"Greeted by the Concierge", -- 4  his one-line welcome (Staff/Concierge, through Main)
	"First heist marker reached", -- 5  the Luxe Lounge, where the heist's arch is (Guests' zones)
	"First heist entered", -- 6  into Steal a Luxe's residence (Attractions)
	"First treasure lifted", -- 7  a piece in the bag (Attractions/Luxe)
	"First heist completed", -- 8  a haul banked (Attractions/Luxe)
	"First reward claimed", -- 9  CLAIM on the results screen (the screen)
	"Second heist started", -- 10 a piece lifted after the first haul was banked (Attractions/Luxe)
	"Collection or Suite opened", -- 11 the Collection, the Vault's register or the Suite (the screen)
}
Analytics.FUNNEL_VERSION = 3
Analytics.FirstEvening = Analytics.Onboarding -- (the older name, kept for anything reading it)

-- (Build 149) Each heist a guest finishes, as a custom event (Creator Hub → Analytics → Custom
-- events): its value is the Gilt it paid; its fields say how it ended, how many pieces, and
-- whether it was the guest's first. With the funnel, it gives the repeat-heist rate.
Analytics.HeistCompleted = "Heist completed"

-- Whether a guest is new enough to enter the funnel (set by Main: in their first week).
Analytics.isNew = function(_player: Player): boolean
	return true
end
-- The guest's saved data, where their funnel is kept (set by Main: Profiles.get).
Analytics.data = function(_player: Player): any
	return nil
end

-- What a screen may say, by number, and the funnel step each is (nil: timed only). The intro shown is
-- timed only; Play pressed, control given, the reward claimed and the Collection or Suite opened are
-- the funnel's steps 2, 3, 9 and 11.
Analytics.ClientSteps = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true }
Analytics.ClientNames = { "Intro shown", "Play pressed", "Control given", "Reward claimed", "Collection opened" }
Analytics.ClientFunnel = { [2] = 2, [3] = 3, [4] = 9, [5] = 11 } :: { [number]: number }

local stamps: { [Player]: { [string]: number } } = {}
local pending: { [Player]: { [number]: boolean } } = {}

-- (Build 145) A new guest's first Gilt, timed. The funnel says how many reach it; these say how
-- long it took (from joining, and from the moment the screen gave them control) and where it came
-- from, and, for each first visit that ended before it, how long they stayed and the furthest
-- step they reached. Only a first visit in the funnel is timed, once (Creator Hub → Analytics →
-- Custom events; the value is whole seconds).
Analytics.FirstGiltSeconds = "Seconds to first Gilt"
Analytics.ControlToGiltSeconds = "Seconds from control to first Gilt"
Analytics.LeftBeforeGilt = "Left before first Gilt"
type Visit = { joined: number, gilt: boolean, furthest: number }
local visits: { [Player]: Visit } = {}

local function enabled(): boolean
	return Config.data.Analytics.enabled
end

local function note(player: Player, name: string)
	local s = stamps[player] or {}
	stamps[player] = s
	s[name] = s[name] or os.clock()
end

local function logStep(player: Player, step: number)
	local name = Analytics.Onboarding[step]
	if not name then
		return
	end
	note(player, name)
	local v = visits[player]
	if v then
		v.furthest = math.max(v.furthest, step)
	end
	if not enabled() then
		return
	end
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

-- The guest's funnel record (mended), or nil if they have none yet or no data.
type Funnel = { v: number, skip: boolean?, logged: number, reached: { [string]: boolean } }
local function funnelOf(player: Player): Funnel?
	local ok, data = pcall(Analytics.data, player)
	if not ok or type(data) ~= "table" then
		return nil
	end
	local f = data.funnel
	if type(f) ~= "table" or f.v ~= Analytics.FUNNEL_VERSION then
		return nil
	end
	if f.skip == true then
		return f :: Funnel
	end
	local logged = tonumber(f.logged)
	f.logged = if logged and logged == logged then math.clamp(math.floor(logged), 0, #Analytics.Onboarding) else 0
	f.reached = if type(f.reached) == "table" then f.reached else {}
	return f :: Funnel
end
Analytics.funnelOf = funnelOf

local function flush(player: Player, f: Funnel)
	while f.logged < #Analytics.Onboarding and f.reached[tostring(f.logged + 1)] == true do
		f.logged += 1
		logStep(player, f.logged)
	end
end

-- A guest's data is in: a first visit enters the funnel (step 1), anyone else is left out of it
-- for good. Steps reached while the data loaded are kept.
function Analytics.begin(player: Player, firstVisit: boolean)
	local ok, data = pcall(Analytics.data, player)
	if not ok or type(data) ~= "table" then
		return
	end
	if type(data.funnel) ~= "table" or data.funnel.v ~= Analytics.FUNNEL_VERSION then
		local okNew, isNew = pcall(Analytics.isNew, player)
		local v = Analytics.FUNNEL_VERSION
		data.funnel = if firstVisit and okNew and isNew == true then { v = v, logged = 0, reached = {} } else { v = v, skip = true }
	end
	local f = funnelOf(player)
	local early = pending[player]
	pending[player] = nil
	if not f or f.skip then
		return
	end
	f.reached["1"] = true
	if early then
		for step in early do
			f.reached[tostring(step)] = true
		end
	end
	if firstVisit then
		visits[player] = { joined = os.clock(), gilt = false, furthest = f.logged }
	end
	flush(player, f)
end

-- (Build 145) The first Gilt of a timed first visit: how long it took, and where it came from.
local function firstGilt(player: Player, sku: string?)
	local v = visits[player]
	if not v or v.gilt then
		return
	end
	v.gilt = true
	local now = os.clock()
	local source = if type(sku) == "string" and sku ~= "" then sku else "unnamed"
	Analytics.custom(player, Analytics.FirstGiltSeconds, math.floor(math.max(0, now - v.joined) + 0.5), { source })
	local control = Analytics.stamp(player, "Control given")
	if control then
		Analytics.custom(player, Analytics.ControlToGiltSeconds, math.floor(math.max(0, now - control) + 0.5), { source })
	end
end

-- Whether this session's first visit is still waiting for its first Gilt (nil: not timed).
function Analytics.waitingForGilt(player: Player): boolean?
	local v = visits[player]
	return if v then not v.gilt else nil
end

-- (Build 145) A timed first visit ended before its first Gilt: how long they stayed, and the
-- furthest funnel step they reached (where to look first).
function Analytics.left(player: Player)
	local v = visits[player]
	visits[player] = nil
	if not v or v.gilt then
		return
	end
	local step = v.furthest
	local name = Analytics.Onboarding[step]
	Analytics.custom(player, Analytics.LeftBeforeGilt, math.floor(math.max(0, os.clock() - v.joined) + 0.5), { if name then string.format("%d %s", step, name) else "0 before joining" })
end

-- The guest has reached step `step` (logged now, or as soon as the steps before it are).
function Analytics.reach(player: Player, step: number)
	if type(step) ~= "number" or step < 1 or step > #Analytics.Onboarding or step ~= math.floor(step) then
		return
	end
	local f = funnelOf(player)
	if not f then
		local p = pending[player] or {}
		pending[player] = p
		p[step] = true
		return
	end
	if f.skip or f.reached[tostring(step)] then
		return
	end
	f.reached[tostring(step)] = true
	flush(player, f)
end
Analytics.step = Analytics.reach

-- What a screen said (Analytics.ClientSteps): timed, and the funnel's step where it is one.
function Analytics.client(player: Player, step: number)
	local name = Analytics.ClientNames[step]
	if not name then
		return
	end
	note(player, name)
	local funnelStep = Analytics.ClientFunnel[step]
	if funnelStep then
		Analytics.reach(player, funnelStep)
	end
end

-- (Build 149) A heist finished: banked ("car", "van", "heli") or caught. `gilt`: what it paid.
function Analytics.heist(player: Player, ended: string, gilt: number, pieces: number, first: boolean)
	Analytics.custom(player, Analytics.HeistCompleted, math.max(0, math.floor(gilt)), { ended, string.format("%d pieces", pieces), if first then "first" else "repeat" })
end

-- When a funnel step or a screen's moment was first seen this session (os.clock), if it was.
function Analytics.stamp(player: Player, name: string): number?
	local s = stamps[player]
	return if s then s[name] else nil
end

-- Roblox only reads three breakdown fields per custom event, keyed by
-- Enum.AnalyticsCustomFieldKeys.CustomField01..03 (any other key is silently dropped). Fields come
-- either in order ({ "product", "reason", "segment" }) or by name (sorted, sent as "name=value").
local FIELD_KEYS = { "CustomField01", "CustomField02", "CustomField03" }
local function fieldKey(i: number): string
	local ok, name = pcall(function()
		return ((Enum :: any).AnalyticsCustomFieldKeys :: any)[FIELD_KEYS[i]].Name
	end)
	return if ok and type(name) == "string" then name else FIELD_KEYS[i]
end

function Analytics.fields(fields: { [any]: any }?): { [string]: string }?
	if fields == nil then
		return nil
	end
	local values: { string } = {}
	if fields[1] ~= nil then
		for i = 1, 3 do
			local v = fields[i]
			if v ~= nil and v ~= "" then
				values[i] = tostring(v)
			end
		end
	else
		local names = {}
		for k in fields do
			table.insert(names, tostring(k))
		end
		table.sort(names)
		for i = 1, math.min(3, #names) do
			values[i] = names[i] .. "=" .. tostring(fields[names[i]])
		end
	end
	local out: { [string]: string } = {}
	for i, v in values do
		out[fieldKey(i)] = string.sub(v, 1, 50)
	end
	return out
end

-- Something happened (set by Main: Trend Watch counts it, whether or not Roblox's analytics is on).
Analytics.observed = function(_name: string, _fields: { [any]: any }?) end

function Analytics.custom(player: Player, name: string, value: number?, fields: { [any]: any }?)
	pcall(Analytics.observed, name, fields)
	if not enabled() then
		return
	end
	pcall(function()
		AnalyticsService:LogCustomEvent(player, name, value, Analytics.fields(fields))
	end)
end

function Analytics.source(player: Player, currency: string, amount: number, balance: number, sku: string)
	if currency == "Gilt" and amount > 0 then
		firstGilt(player, sku)
	end
	if not enabled() or amount <= 0 then
		return
	end
	pcall(function()
		AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Source, currency, amount, balance, Enum.AnalyticsEconomyTransactionType.Gameplay.Name, sku)
	end)
end

function Analytics.sink(player: Player, currency: string, amount: number, balance: number, sku: string)
	if not enabled() or amount <= 0 then
		return
	end
	pcall(function()
		AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Sink, currency, amount, balance, Enum.AnalyticsEconomyTransactionType.Shop.Name, sku)
	end)
end

function Analytics.start()
	Players.PlayerRemoving:Connect(function(player)
		pcall(Analytics.left, player)
		pending[player] = nil
		stamps[player] = nil
	end)
end

return Analytics
