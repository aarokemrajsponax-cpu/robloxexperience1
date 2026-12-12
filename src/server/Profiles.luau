--!strict
-- Saved profiles: session-locked with ProfileStore, schema-versioned with migrations,
-- autosaved, saved on leave and on shutdown. In Studio without API access ProfileStore
-- falls back to a mock store, so everything still works (it just isn't kept).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Settings = require(ReplicatedStorage.Shared.Settings)
local ProfileStore = require(script.Parent.Vendor.ProfileStore)

local Profiles = {}

export type RegisterEntry = { first: number, count: number, best: string }
export type NightlyRecord = { day: number, key: string, score: number, grade: string, rounds: { string }, room: string, finished: boolean }
export type Opponent = { userId: number, name: string, at: number }
export type DuelRecord = { r: number, rd: number, vol: number, matches: number, wins: number, losses: number, termMatches: number, term: string, best: number, recent: { Opponent } }

export type Data = {
	schema: number,
	visits: number,
	firstVisit: number,
	nights: { count: number, lastDay: number },
	settings: { [string]: any },
	flags: { [string]: boolean },
	register: { [string]: RegisterEntry },
	stats: { runs: number, rounds: number, filings: number, correct: number, flawless: number, nightlies: number },
	nightly: NightlyRecord,
	duel: DuelRecord,
	rival: { week: number, userId: number, name: string, source: string },
	ballroom: { evenings: number, lastLamps: number, topFive: number, keys: number, bestKeys: number, week: number, weekPoints: number },
	best: { [string]: number },
	bestRound: { [string]: number },
	gilt: number,
	giltDay: { day: number, earned: number },
	codes: { [string]: number }, -- (Build 107) each code redeemed, and when (os.time)
	purchases: { [string]: number },
	-- The Boutique (Delivery 5)
	owned: { [string]: boolean },
	equipped: { [string]: string },
	credits: { [string]: number }, -- Boutique credit by price tier, from a purchase with no choice on file
	receipts: { string }, -- the last purchase ids granted (idempotent receipts)
	pending: { product: string, item: string, giftTo: number, at: number },
	goldKey: boolean,
	doubleGilt: boolean,
	introduction: boolean,
	ledger: { term: string, points: number, freeClaimed: number, leatherClaimed: number, leather: { [string]: boolean } },
	gifts: { { from: string, item: string, at: number } },
	-- The Register and the Vault (Delivery 6)
	badges: { [string]: boolean },
	mythics: { { id: string, serial: number, at: number, room: string } },
	commissions: { evening: { key: string, progress: number, done: boolean }, week: { key: string, progress: number, done: boolean } },
	standing: string,
	-- The Black Card: held now (re-checked with Roblox every visit), and the months claimed.
	blackCard: { active: boolean, months: { [string]: boolean } },
	-- The Suite: the piece in each spot (Suite.Spots); a missing spot shows the house's own piece.
	suite: { [string]: string },
	-- Circles: the one you're in ("" for none), and your points this week.
	circle: { id: string, week: number, points: number },
	-- What the house remembers about you: the last visit, the last thing worth mentioning, the
	-- tables you sit at most, admiration, and the day you last signed the Livre d'Or.
	memory: { lastSeen: number, highlight: string, highlightAt: number, tables: { [string]: number }, admired: number, admiredSince: number, signedDay: number },
	-- Purchases (server/Purchases): what's bought and waiting to be used (credits: revives,
	-- decrees, rains, salutes...), God-Mode Luck's time left (it only runs while you're here), VIP
	-- Velocity Elite (velocityPass: verified as a game pass), and the rains already received.
	perks: { credits: { [string]: number }, luck: { remaining: number }, velocity: boolean, velocityPass: boolean, rains: { string }, piano: { seconds: number, tasteDay: number? }, bar: { pourDay: number, served: number }, shows: { memes: { string } }?, garage: boolean? },
	-- The purchase risk check: countries seen, recent receipts and failures, and the state.
	risk: { regions: { { code: string, at: number } }, purchases: { number }, failures: { number }, state: string, restrictedUntil: number },
	-- Granted receipts whose ledger record is still to be marked Granted (retried until it is).
	ledgerOutbox: { { id: string, productId: number, key: string, spent: number, at: number } },
	-- Gems (bought with Robux, or earned by achievements) and the curios a guest holds: how many
	-- of each, the ones they starred, the latest found, and the achievements already given.
	gems: number,
	curios: { items: { [string]: number }, favs: { [string]: boolean }, recent: { string }, found: number, given: { [string]: boolean } },
	-- Trades: the last few, for the history on the trading screen.
	trades: { { with: string, gave: { string }, got: { string }, at: number } },
	-- Friend invitations (server/Referral): who invited this guest (0: nobody), and the thanks
	-- for friends they invited: today's count (on `day`), the total, and the friends already thanked.
	referral: { by: number, day: number, today: number, total: number, friends: { number } },
	-- Levels: all the XP earned, the highest level reached (its rewards are paid once), and the
	-- day of the last daily visit's XP.
	level: { xp: number, best: number, day: number },
	-- The Badge Book: when each badge came, and counts the badges climb that nothing else keeps.
	badgeAt: { [string]: number },
	tally: { [string]: number },
	tallyOnce: { [string]: string },
	-- The Gem Shop: what's owned, the aura and title worn, and when each Surge runs out.
	gemShop: { owned: { [string]: boolean }, aura: string, title: string, giltUntil: number, xpUntil: number },
	-- The Evening Calendar (server/Calendar): the day the last present was opened, how many this
	-- week (0 to 6), the weeks finished, and every present ever opened.
	calendar: { day: number, step: number, weeks: number, total: number },
	-- The Grand Prix: races run and won, the best three-lap time, and today's Gems from wins.
	racing: { day: number, gems: number, races: number, wins: number, best: number },
	-- The last build whose news the guest was shown (Welcome back: New in the house).
	seenBuild: number,
	-- A new guest's welcome bonus (server/Newcomer): seconds of double Gilt left to play (-1: never
	-- had one: a guest from before it began).
	welcomeBonus: { left: number },
}

local TEMPLATE: Data = {
	schema = Config.data.Profiles.schemaVersion,
	visits = 0,
	firstVisit = 0,
	nights = { count = 0, lastDay = -1 },
	settings = {},
	flags = {},
	register = {},
	stats = { runs = 0, rounds = 0, filings = 0, correct = 0, flawless = 0, nightlies = 0 },
	nightly = { day = -1, key = "", score = 0, grade = "", rounds = {}, room = "", finished = false },
	rival = { week = -1, userId = 0, name = "", source = "" },
	ballroom = { evenings = 0, lastLamps = 0, topFive = 0, keys = 0, bestKeys = 0, week = -1, weekPoints = 0 },
	duel = { r = 1500, rd = 350, vol = 0.06, matches = 0, wins = 0, losses = 0, termMatches = 0, term = "", best = 0, recent = {} },
	best = { salon = 0, velvet = 0, obsidian = 0, midnight = 0 },
	bestRound = { salon = 0, velvet = 0, obsidian = 0, midnight = 0 },
	gilt = 0,
	giltDay = { day = -1, earned = 0 },
	codes = {},
	purchases = {},
	owned = {},
	equipped = { look = "", aura = "", table = "", lamp = "", chime = "", trail = "", nameplate = "", card = "", flourish = "", gesture = "" },
	credits = {},
	receipts = {},
	pending = { product = "", item = "", giftTo = 0, at = 0 },
	goldKey = false,
	doubleGilt = false,
	introduction = false,
	ledger = { term = "", points = 0, freeClaimed = 0, leatherClaimed = 0, leather = {} },
	gifts = {},
	badges = {},
	mythics = {},
	commissions = { evening = { key = "", progress = 0, done = false }, week = { key = "", progress = 0, done = false } },
	standing = "Guest",
	blackCard = { active = false, months = {} },
	suite = {},
	circle = { id = "", week = -1, points = 0, goalWeek = -1 },
	memory = { lastSeen = 0, highlight = "", highlightAt = 0, tables = {}, admired = 0, admiredSince = 0, signedDay = -1 },
	perks = { credits = {}, luck = { remaining = 0 }, velocity = false, velocityPass = false, rains = {}, piano = { seconds = 0 }, bar = { pourDay = -1, served = 0 }, shows = { memes = {} } },
	risk = { regions = {}, purchases = {}, failures = {}, state = "Normal", restrictedUntil = 0 },
	ledgerOutbox = {},
	gems = 0,
	curios = { items = {}, favs = {}, recent = {}, found = 0, given = {} },
	trades = {},
	referral = { by = 0, day = -1, today = 0, total = 0, friends = {} },
	level = { xp = 0, best = 1, day = -1 },
	badgeAt = {},
	tally = {},
	tallyOnce = {},
	gemShop = { owned = {}, aura = "", title = "", giltUntil = 0, xpUntil = 0 },
	calendar = { day = -1, step = 0, weeks = 0, total = 0 },
	racing = { day = -1, gems = 0, races = 0, wins = 0, best = 0 },
	seenBuild = 0,
	welcomeBonus = { left = -1 },
	regulars = { days = {}, weeks = 0, last = -1, rest = 0, rung = 0 },
	friendMail = { day = -1, sent = {}, opened = 0, given = 0, got = 0 },
}

-- Each migration moves data from schema n to n + 1. Add new ones at the end.
local MIGRATIONS: { [number]: (data: any) -> () } = {
	-- [1] = function(data) ... end, -- 1 -> 2
}

local function migrate(data: any)
	local target = Config.data.Profiles.schemaVersion
	local version = if type(data.schema) == "number" then data.schema else 1
	while version < target do
		local step = MIGRATIONS[version]
		if step then
			step(data)
		end
		version += 1
	end
	data.schema = target
	data.settings = Settings.sanitize(data.settings)
end

local store = ProfileStore.New(Config.data.Profiles.storeName, TEMPLATE)
local active: { [Player]: any } = {}
local loadedEvent = Instance.new("BindableEvent")

Profiles.Loaded = loadedEvent.Event -- (player, data)

function Profiles.get(player: Player): Data?
	local profile = active[player]
	if profile and profile:IsActive() then
		return profile.Data :: Data
	end
	return nil
end

-- The live ProfileStore profile (for receipts, which must wait for a save).
function Profiles.profile(player: Player): any
	local profile = active[player]
	if profile and profile:IsActive() then
		return profile
	end
	return nil
end

function Profiles.isMock(): boolean
	return ProfileStore.DataStoreState ~= "Access"
end

-- Yields until the guest's profile is ready (or they leave / it times out).
function Profiles.wait(player: Player, timeout: number?): Data?
	local limit = os.clock() + (timeout or 30)
	while player.Parent == Players and os.clock() < limit do
		local data = Profiles.get(player)
		if data then
			return data
		end
		task.wait(0.1)
	end
	return Profiles.get(player)
end

local function load(player: Player)
	local profile = store:StartSessionAsync(tostring(player.UserId), {
		Cancel = function()
			return player.Parent ~= Players
		end,
	} :: any)
	if profile == nil then
		player:Kick("The house couldn't open your ledger just now. Please join again.")
		return
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	migrate(profile.Data)
	profile.OnSessionEnd:Connect(function()
		active[player] = nil
		if player.Parent == Players then
			player:Kick("You've been seated in another room of the house.")
		end
	end)
	if player.Parent == Players then
		active[player] = profile
		loadedEvent:Fire(player, profile.Data)
	else
		profile:EndSession()
	end
end

function Profiles.start()
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(function(player)
		local profile = active[player]
		if profile then
			active[player] = nil
			profile:EndSession()
		end
	end)
end

return Profiles
