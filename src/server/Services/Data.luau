--!strict
-- What the game remembers about each player, kept with ProfileStore: one server holds a player's
-- save at a time, and it's written on its own, when they leave and when the server closes. In Studio
-- without access to saving, it keeps a pretend copy, so everything still works.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local First = require(ReplicatedStorage.Shared.First)
local Goals = require(ReplicatedStorage.Shared.Goals)
local Mind = require(ReplicatedStorage.Shared.Mind)
local Presents = require(ReplicatedStorage.Shared.Presents)
local Products = require(ReplicatedStorage.Shared.Products)
local Road = require(ReplicatedStorage.Shared.Road)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Steady = require(ReplicatedStorage.Shared.Steady)
local Try = require(ReplicatedStorage.Shared.Try)
local ProfileStore = require(script.Parent.Parent.Vendor.ProfileStore)

local Data = {}
-- How long to go on trying to open a save before saying so. (Another server that crashed with it open
-- lets go of it after about fifty seconds.)
Data.WAIT = 100

export type Save = {
	money: number,
	earned: number, -- all time
	pad: number, -- waiting to be collected
	seen: number, -- when they were last here
	pets: { Economy.Owned },
	nextPet: number,
	hatching: { Economy.Hatching },
	queue: { string }, -- cocoons waiting for a nest
	buddy: number, -- which pet walks with them (its uid; 0: their finest, -1: none)
	levels: { speed: number, strength: number, power: number, grip: number },
	road: number, -- which training their levels are counted in: 1, the one that goes to 100
	spaces: number,
	weapons: { [string]: boolean },
	weapon: string,
	abilities: { [string]: boolean },
	slots: { string }, -- the abilities in use, one to a button ("" for none)
	extra: number, -- Extra Times they have
	rush: number, -- Hatch Nows paid for and not used yet
	luck: { [string]: number }, -- Luck Boosters paid for and not used yet: how many of each (Shared/Products)
	fresh: boolean, -- (the owner's) the next time they join, they're somebody new: Data.asNew
	remind: boolean, -- they've asked for a message once they've been gone a while (Services/Remind)
	remindAt: number, -- when the last one was set for
	auto: boolean, -- the pad's money comes to them by itself (Auto Collect)
	pack: boolean, -- they've had the Starter Pack
	wanted: string, -- the season's style they were last shown the price of ("" for none)
	styles: { [string]: boolean },
	trail: string,
	aura: string,
	found: { [string]: number }, -- how many of each pet have hatched
	biggest: { [string]: string }, -- ...and the biggest each has ever come out (Config.Sizes); not in it: the usual size
	shine: { [string]: { [string]: boolean } }, -- the ones they've ever had golden, and starlit
	mastery: { [string]: number }, -- how much they've done with each weapon (Shared/Mastery)
	more: Goals.More, -- the goal after the day's three
	seasons: { [string]: { won: number, got: number, day: boolean, told: boolean } }, -- by season and year
	codes: { [string]: number }, -- codes used, and when
	receipts: { string }, -- Robux purchases already handed over
	risk: { places: { { code: string, at: number } }, bought: { number }, pausedTo: number }, -- (Services/Risk)
	wings: string, -- worn on the back, and on the head ("" for none)
	crown: string,
	sidekick: string, -- who's running along beside them ("" for nobody)
	vespera: { paid: number, dust: number, wins: number, best: number, day: number, extra: number, flawless: number, seen: number, tries: number }, -- (Services/Court)
	won: number,
	opened: number,
	rides: number,
	skill: number, -- how good they are at rounds, from 0 to 1 (Shared/Skill)
	reached: number, -- how much of the first visit has been counted (Services/Track)
	funnel: number, -- ...and by which list of things
	stars: number, -- how many times they've evolved
	goals: Goals.Kept, -- the day's three goals
	presents: Presents.Kept, -- the days' presents
	walk: Road.Kept, -- how far along today's Cocoon Road they are
	runaway: { day: number, got: number }, -- runaway cocoons caught that day
	tries: { [string]: boolean }, -- what's sold for Robux that they've had their one round with (Shared/Try)
	trying: string, -- the one that's theirs for the next round; "": none
	triedAt: number, -- how many rides they'd had when they last did
	counts: { [string]: number }, -- things done, ever (Shared/Awards)
	awards: { [string]: boolean }, -- the ones they've had
	phone: { flaps: number, dunks: number, cuddles: number }, -- their best on the While You Wait phone, and how many times a pet has loved it
	step: number, -- how far through the first few minutes (0: done)
	orin: { [string]: boolean }, -- what Orin has told them already (Shared/OrinBook)
	mind: Mind.Kept, -- how they like to play, as far as anybody can tell (Shared/Mind)
	settings: { music: number, sounds: number, calm: boolean, tips: boolean },
}

local TEMPLATE: Save = {
	money = 0,
	earned = 0,
	pad = 0,
	seen = 0,
	pets = {},
	nextPet = 1,
	hatching = {},
	queue = {},
	buddy = 0,
	levels = { speed = 0, strength = 0, power = 0, grip = 0 },
	road = 0,
	spaces = Config.Economy.spaces,
	weapons = { Bat = true },
	weapon = "Bat",
	abilities = {},
	slots = { "", "", "", "" },
	extra = 0,
	rush = 0,
	luck = {},
	auto = false,
	pack = false,
	fresh = false,
	remind = false,
	remindAt = 0,
	wanted = "",
	styles = {},
	trail = "",
	aura = "",
	found = {},
	biggest = {},
	shine = { Gold = {}, Starlit = {} },
	mastery = {},
	more = { n = 0, did = 0, done = 0, swap = 0 },
	seasons = {},
	codes = {},
	receipts = {},
	risk = { places = {}, bought = {}, pausedTo = 0 },
	wings = "",
	crown = "",
	sidekick = "",
	-- `paid`: for a battle that hasn't begun, theirs again if it never does. `dust`: moondust. `best`:
	-- their quickest win, in seconds. `day`: the last of her days they were rewarded for, and how many
	-- more times they've won that same day.
	vespera = { paid = 0, dust = 0, wins = 0, best = 0, day = 0, extra = 0, flawless = 0, seen = 0, tries = 0 },
	won = 0,
	opened = 0,
	rides = 0,
	skill = Config.Skill.start,
	reached = 0,
	funnel = 0,
	stars = 0,
	goals = { day = 0, did = {}, paid = {}, gift = false },
	presents = { day = 0, got = 0 },
	walk = { day = 0, steps = 0 },
	runaway = { day = 0, got = 0 },
	tries = {},
	trying = "",
	triedAt = 0,
	counts = {},
	awards = {},
	phone = { flaps = 0, dunks = 0, cuddles = 0 },
	step = 1,
	orin = {},
	mind = Mind.new(),
	settings = { music = 0.6, sounds = 1, calm = false, tips = true },
}
Data.TEMPLATE = TEMPLATE
-- Never sent to a screen, not even its owner's.
Data.PRIVATE = { "codes", "receipts", "risk", "wanted", "skill", "reached", "funnel", "fresh" }

local store = ProfileStore.New("Players1", TEMPLATE)
local active: { [Player]: any } = {}
-- The owner trying the start of the game out: their own save, open but left alone, while they play on a
-- pretend one that's never written down.
local aside: { [Player]: any } = {}

-- Set by Bases: a player's save has just been opened, or is about to be put away.
Data.onOpen = function(_player: Player, _save: Save) end
Data.onClose = function(_player: Player, _save: Save) end

function Data.of(player: Player): Save?
	local profile = active[player]
	return if profile and profile:IsActive() then profile.Data else nil
end

-- Are they playing on a pretend save? (Nothing they do then may count anywhere else.)
function Data.trying(player: Player): boolean
	return aside[player] ~= nil
end

-- The save that what's paid for is kept in: their own, even while they play on a pretend one.
function Data.kept(player: Player): Save?
	local own = aside[player] or active[player]
	return if own and own:IsActive() then own.Data else nil
end

-- Start as somebody new the next time they join (once), with their own save kept for the time after.
function Data.asNew(player: Player, on: boolean): boolean
	local own = aside[player] or active[player]
	if not own or not own:IsActive() then
		return false
	end
	own.Data.fresh = on
	own:Save() -- (there and then: Studio is often stopped a moment later)
	return true
end
function Data.isNext(player: Player): boolean
	local own = aside[player] or active[player]
	return own ~= nil and own.Data.fresh == true
end

-- Waits until a purchase's number is in what has really been written down, not just in memory: true
-- once it is. (In Studio without access to saving, nothing's ever written down, so there's no wait.)
function Data.landed(player: Player, receipt: string, seconds: number): boolean
	local profile = aside[player] or active[player]
	if not profile then
		return false
	elseif ProfileStore.DataStoreState ~= "Access" then
		return game:GetService("RunService"):IsStudio()
	end
	local function there(): boolean
		local last = profile.LastSavedData
		return type(last) == "table" and type(last.receipts) == "table" and table.find(last.receipts, receipt) ~= nil
	end
	if there() then
		return true
	end
	if profile:IsActive() then
		profile:Save()
	end
	local waited = 0
	while waited < seconds do
		task.wait(0.2)
		waited += 0.2
		if there() then
			return true
		end
	end
	return false
end

local function here(player: Player): boolean
	return table.find(Players:GetPlayers(), player) ~= nil
end

-- A real number from `least` to `most`, whatever was there.
local function sound(value: unknown, least: number, most: number, otherwise: number): number
	return if type(value) == "number" and value == value then math.clamp(value, least, most) else otherwise
end
local function whole(value: unknown, least: number, most: number, otherwise: number): number
	return math.floor(sound(value, least, most, otherwise))
end

-- (Anything a save holds that the game no longer has is dropped quietly, never an error; and no
-- number in it is one the game couldn't have written.)
local function tidy(save: Save)
	local E = Config.Economy
	save.money = sound(save.money, 0, E.moneyMost, 0)
	save.earned = sound(save.earned, 0, 1e18, 0)
	save.pad = sound(save.pad, 0, E.moneyMost, 0)
	save.seen = sound(save.seen, 0, 1e12, 0)
	save.won, save.opened, save.rides = whole(save.won, 0, 1e9, 0), whole(save.opened, 0, 1e9, 0), whole(save.rides, 0, 1e9, 0)
	save.skill = sound(save.skill, 0, 1, Config.Skill.start)
	save.reached = whole(save.reached, 0, 100, 0)
	save.spaces = whole(save.spaces, E.spaces, E.spaces + #E.spacePrices, E.spaces)
	-- (Saved when training stopped at 10: what they paid for ten of those buys about thirty of these. And
	-- nobody who has evolved is left short of the training their stars ask for.)
	if save.road ~= 1 then
		for name in TEMPLATE.levels do
			local had = whole((save.levels :: any)[name], 0, 10, 0)
			;(save.levels :: any)[name] = math.max(had * 3, whole(save.stars, 0, Config.Stars.most, 0) * Config.Stars.every)
		end
		save.road = 1
	end
	local trained = false
	for name in TEMPLATE.levels do
		(save.levels :: any)[name] = whole((save.levels :: any)[name], 0, Config.TopLevel, 0)
		trained = trained or (save.levels :: any)[name] > 0
	end
	-- (There used to be a ride before the first training: whichever's still to be done, of what there is now.)
	save.step = whole(save.step, 0, First.FIGHT, 0)
	if save.step >= First.TRAIN then
		save.step = if trained then First.FIGHT else First.TRAIN
	end
	-- (And two fewer things were counted on the way: Services/Track.)
	if save.funnel ~= 1 then
		save.reached += if save.reached >= 5 then 2 else 0
		save.funnel = 1
	end
	for _, name in { "music", "sounds" } do
		(save.settings :: any)[name] = sound((save.settings :: any)[name], 0, 1, (TEMPLATE.settings :: any)[name])
	end
	-- (For a while there was a cocoon to be spun by just turning up. What was left of one is let go.)
	;(save :: any).silk = nil
	save.extra = whole(save.extra, 0, Config.Extra.most, 0)
	save.rush = whole(save.rush, 0, Config.Rush.most, 0)
	-- (Never cut to what somebody can buy up to: every one of these was paid for.)
	for id, count in save.luck do
		local item = Products.byId[id]
		if item and item.kind == "luck" then
			save.luck[id] = whole(count, 0, 1e6, 0)
		else
			save.luck[id] = nil
		end
	end
	save.auto = save.auto == true
	save.pack = save.pack == true
	save.remind = save.remind == true
	save.fresh = save.fresh == true
	save.remindAt = whole(save.remindAt, 0, 1e11, 0)
	local wanted = Config.Styles[save.wanted]
	save.wanted = if wanted and wanted.premium and wanted.season then save.wanted else ""
	save.stars = whole(save.stars, 0, Config.Stars.most, 0)
	local goals = save.goals
	goals.day, goals.gift = whole(goals.day, 0, 1e6, 0), goals.gift == true
	for name in goals.did do
		local about = Config.Goals.list[name]
		if about then
			goals.did[name] = sound(goals.did[name], 0, about.most, 0)
		else
			goals.did[name] = nil
		end
	end
	for name in goals.paid do
		if not Config.Goals.list[name] or goals.paid[name] ~= true then
			goals.paid[name] = nil
		end
	end
	local more = save.more
	more.n, more.done = whole(more.n, 0, 1e9, 0), whole(more.done, 0, 1e9, 0)
	more.did = sound(more.did, 0, 1e4, 0)
	more.swap = whole(more.swap, 0, 1e6, 0)
	for name, points in save.mastery do
		if Config.Weapons[name] then
			save.mastery[name] = whole(points, 0, 1e9, 0)
		else
			save.mastery[name] = nil
		end
	end
	local Pets = require(ReplicatedStorage.Shared.Pets)
	-- (And the ones they had before the book kept count.)
	for finish in TEMPLATE.shine do
		save.shine[finish] = if type(save.shine[finish]) == "table" then save.shine[finish] else {}
		for id, had in save.shine[finish] do
			if had ~= true or not Pets.byId[id] then
				save.shine[finish][id] = nil
			end
		end
	end
	for _, pet in save.pets do
		if pet.finish and save.shine[pet.finish] then
			save.shine[pet.finish][pet.id] = true
		end
	end
	for id, size in save.biggest do
		if not Pets.byId[id] or type(size) ~= "string" or not Config.Sizes[size] then
			save.biggest[id] = nil
		end
	end
	save.presents.day, save.presents.got = whole(save.presents.day, 0, 1e6, 0), whole(save.presents.got, 0, 1e6, 0)
	save.walk.day, save.walk.steps = whole(save.walk.day, 0, 1e6, 0), whole(save.walk.steps, 0, Road.LONG, 0)
	save.runaway.day, save.runaway.got = whole(save.runaway.day, 0, 1e6, 0), whole(save.runaway.got, 0, 1e3, 0)
	local Awards = require(ReplicatedStorage.Shared.Awards)
	for name, count in save.counts do
		if Awards.COUNTS[name] then
			save.counts[name] = whole(count, 0, 1e9, 0)
		else
			save.counts[name] = nil
		end
	end
	for name in TEMPLATE.phone do
		(save.phone :: any)[name] = whole((save.phone :: any)[name], 0, Config.Phone.most, 0)
	end
	for name, had in save.awards do
		if had ~= true or not Awards.byId[name] then
			save.awards[name] = nil
		end
	end
	save.settings.calm = save.settings.calm == true
	save.settings.tips = save.settings.tips ~= false
	;(save.settings :: any).voices = nil -- (he used to say it out loud: nobody does now)
	local OrinBook = require(ReplicatedStorage.Shared.OrinBook)
	for name, heard in save.orin do
		if not OrinBook.NOTES[name] or heard ~= true then
			save.orin[name] = nil
		end
	end
	local used: { [number]: boolean } = {}
	local last = 0
	for k = #save.pets, 1, -1 do
		local pet = save.pets[k]
		if type(pet) ~= "table" or not Pets.byId[pet.id] or type(pet.uid) ~= "number" or used[pet.uid] then
			table.remove(save.pets, k)
		else
			used[pet.uid] = true
			last = math.max(last, pet.uid)
			pet.level = whole(pet.level, 1, E.petLevels, 1)
			pet.finish = if type(pet.finish) == "string" and Config.Finishes[pet.finish] then pet.finish else nil
			pet.no = if type(pet.no) == "number" and pet.no >= 1 and pet.no % 1 == 0 and Pets.numbered(Pets.byId[pet.id].rarity) then pet.no else nil
			pet.mutation = if type(pet.mutation) == "string" and Config.Mutations[pet.mutation] then pet.mutation else nil
			pet.size = if type(pet.size) == "string" and Config.Sizes[pet.size] then pet.size else nil
		end
	end
	save.buddy = whole(save.buddy, -1, 1e9, 0)
	save.nextPet = math.max(last + 1, whole(save.nextPet, 1, 1e9, 1))
	local nests: { [number]: boolean } = {}
	for k = #save.hatching, 1, -1 do
		local h = save.hatching[k]
		local about = if type(h) == "table" then Config.Rarities[h.rarity] else nil
		if not about or type(h.nest) ~= "number" or h.nest < 1 or h.nest > E.nests or h.nest % 1 ~= 0 or nests[h.nest] then
			table.remove(save.hatching, k)
		else
			nests[h.nest] = true
			h.of = sound(h.of, 1, 1e5, about.open)
			h.opens = sound(h.opens, 0, 1e12, 0)
		end
	end
	for k = #save.queue, 1, -1 do
		if not Config.Rarities[save.queue[k]] then
			table.remove(save.queue, k)
		end
	end
	for k = 1, Config.Slots do
		local name = save.slots[k]
		if not name or not Config.Abilities[name] or not save.abilities[name] then
			save.slots[k] = ""
		end
	end
	for key, r in save.seasons do
		local id = if type(key) == "string" then string.match(key, "^(%a+)%d%d%d%d$") else nil
		if not id or not Seasons.byId[id] or type(r) ~= "table" then
			save.seasons[key] = nil
		else
			r.won, r.got = whole(r.won, 0, 1e9, 0), whole(r.got, 0, #Config.Season.goals, 0)
			r.day, r.told = r.day == true, r.told == true
		end
	end
	for code, at in save.codes do
		if type(code) ~= "string" or type(at) ~= "number" then
			save.codes[code] = nil
		end
	end
	for k = #save.receipts, 1, -1 do
		if type(save.receipts[k]) ~= "string" then
			table.remove(save.receipts, k)
		end
	end
	local risk = save.risk
	for k = #risk.places, 1, -1 do
		local p = risk.places[k]
		if type(p) ~= "table" or type(p.code) ~= "string" or type(p.at) ~= "number" then
			table.remove(risk.places, k)
		end
	end
	for k = #risk.bought, 1, -1 do
		if type(risk.bought[k]) ~= "number" then
			table.remove(risk.bought, k)
		end
	end
	risk.pausedTo = sound(risk.pausedTo, 0, 1e12, 0)
	for _, kind in { "trail", "aura", "wings", "crown", "sidekick" } do
		local name = (save :: any)[kind]
		local style = Config.Styles[name]
		if not style or style.kind ~= kind or not save.styles[name] then
			(save :: any)[kind] = ""
		end
	end
	local hers = save.vespera
	hers.paid = sound(hers.paid, 0, 1e7, 0)
	hers.best = sound(hers.best, 0, 1e5, 0)
	for _, name in { "dust", "wins", "day", "extra", "flawless", "seen", "tries" } do
		(hers :: any)[name] = whole((hers :: any)[name], 0, 1e9, 0)
	end
	save.mind = Mind.tidy(save.mind)
	save.triedAt = whole(save.triedAt, 0, 1e9, 0)
	if not Try.kind(save.trying) or Try.owns(save, save.trying) then
		save.trying = ""
	end
	save.weapons.Bat = true
	if not Config.Weapons[save.weapon] or not save.weapons[save.weapon] then
		save.weapon = "Bat"
	end
end

local function close(player: Player)
	local profile = active[player]
	if profile then
		active[player] = nil
		Steady.run("Leaving", Data.onClose, player, profile.Data)
		profile:EndSession()
	end
	local own = aside[player]
	if own then
		aside[player] = nil
		own:EndSession()
	end
end

local tries = 0
local function open(player: Player)
	local began = os.clock()
	local profile: any = nil
	Steady.run("Save", function()
		profile = store:StartSessionAsync(tostring(player.UserId), {
			Cancel = function()
				return not here(player) or os.clock() - began > Data.WAIT
			end,
		} :: any)
	end)
	if profile == nil then
		player:Kick("Your save couldn't be opened just now, so nothing would have been kept. Please join again.")
		return
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	local own = profile
	own.OnSessionEnd:Connect(function()
		-- (Lost to another server: their base here is free again.)
		local playing = active[player]
		if playing and (playing == own or aside[player] == own) then
			active[player], aside[player] = nil, nil
			Steady.run("Leaving", Data.onClose, player, playing.Data)
		end
		-- (Not when it's this server closing: Roblox tells them that itself.)
		if here(player) and not ProfileStore.IsClosing then
			player:Kick("Your save was opened on another server. Please join again.")
		end
	end)
	if not here(player) then
		profile:EndSession()
		return
	end
	if own.Data.fresh == true then
		-- (Asked for once, so it's for once.)
		own.Data.fresh = false
		own:Save()
		tries += 1
		Steady.run("Save", function()
			local pretend = (store :: any).Mock:StartSessionAsync("try" .. tries .. "-" .. player.UserId, {
				Cancel = function()
					return not here(player)
				end,
			})
			if pretend then
				pretend:Reconcile()
				aside[player], profile = own, pretend
			end
		end)
		if not here(player) then
			close(player)
			own:EndSession()
			return
		end
	end
	player:SetAttribute("Trying", if aside[player] then true else nil)
	local fine = Steady.run("Save", function()
		tidy(profile.Data)
		active[player] = profile
		Data.onOpen(player, profile.Data)
	end)
	if not fine then
		-- (Better told than left standing outside for ever.)
		active[player] = profile
		close(player)
		player:Kick("Something went wrong opening your save. Please join again.")
	end
end

function Data.start()
	Players.PlayerAdded:Connect(open)
	Players.PlayerRemoving:Connect(close)
	for _, player in Players:GetPlayers() do
		task.spawn(open, player)
	end
end

return Data
