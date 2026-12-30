--!strict
-- The season that's on: which one, how often its cocoon turns up, and what winning while it's on earns.
-- All of it from the server's own clock. What screens need is kept in attributes on
-- ReplicatedStorage.Season (Id, Key, From, To, Chance, Day); each player's wins are in their save.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local First = require(ReplicatedStorage.Shared.First)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Bases = require(script.Parent.Bases)
local RoundService = require(script.Parent.RoundService)

local S = Config.Season
local Season = {}

local folder = Instance.new("Folder")
folder.Name = "Season"
folder.Parent = ReplicatedStorage

local random = Random.new()
local forced: { id: string, from: number }? = nil -- the owner has put on one of their choosing
local on: Seasons.Now? = nil
local wait_ = 0

-- Set by Main: the island is dressed for a season.
Season.onChange = function(_season: Seasons.Season) end

local function read(now: number): Seasons.Now
	local f = forced
	if f then
		local year = Seasons.date(now)
		return { season = Seasons.byId[f.id], year = year, key = f.id .. year, from = f.from, to = 0 }
	end
	return Seasons.at(now)
end

function Season.current(): Seasons.Now
	return on or read(Workspace:GetServerTimeNow())
end

-- How likely a round is to have the season's cocoon in it. Every one does on the season's big day.
local function chance(now: number): number
	if forced or Seasons.isDay(now) then
		return 1
	end
	return S.chance * (if Seasons.weekend(now) then 2 else 1)
end

local function publish(now: number)
	local new = read(now)
	local before = on
	on = new
	folder:SetAttribute("Id", new.season.id)
	folder:SetAttribute("Key", new.key)
	folder:SetAttribute("From", new.from)
	folder:SetAttribute("To", new.to)
	folder:SetAttribute("Chance", chance(now))
	folder:SetAttribute("Day", forced == nil and Seasons.isDay(now))
	if not before or before.season.id ~= new.season.id then
		Season.onChange(new.season)
	end
end

-- The owner's: puts a season on for this server (nil: back to the one the date says).
function Season.force(id: string?): boolean
	if id ~= nil and not Seasons.byId[id] then
		return false
	end
	local now = Workspace:GetServerTimeNow()
	forced = if id then { id = id, from = now } else nil
	publish(now)
	return true
end
function Season.isForced(): boolean
	return forced ~= nil
end

-- The cocoon to put in the next round, if this is one of the rounds that has one.
function Season.roll(): string?
	if random:NextNumber() < chance(Workspace:GetServerTimeNow()) then
		return Season.current().season.cocoon
	end
	return nil
end

type Record = { won: number, got: number, day: boolean, told: boolean }
local function record(save: any, key: string): Record
	local r = save.seasons[key]
	if not r then
		r = { won = 0, got = 0, day = false, told = false }
		save.seasons[key] = r
	end
	return r
end

local REWARD: { (player: Player, season: Seasons.Season) -> () } = {
	function(player, season)
		Bases.give(player, season.cocoon)
		Bases.show(player, "season", { what = "cocoon", id = season.id, won = S.goals[1] })
	end,
	function(player, season)
		Bases.award(player, season.style)
	end,
	function(player, season)
		Bases.addPet(player, season.pet, "Gold")
		Bases.show(player, "season", { what = "pet", id = season.id, won = S.goals[3] })
	end,
}

-- A cocoon won, of any kind, while the season's on.
function Season.won(player: Player)
	local save = Bases.saveOf(player)
	if not save then
		return
	end
	local current = Season.current()
	local r = record(save, current.key)
	r.won += 1
	while r.got < #S.goals and r.won >= S.goals[r.got + 1] do
		r.got += 1
		REWARD[r.got](player, current.season)
	end
	Bases.touch(player)
end

-- Whether it's a good moment to hand somebody something, or tell them about it: at home, and not in
-- their first few minutes. (They have enough to take in, and a gift is no comfort on top of a first defeat.)
local LATER = 26 -- after they're back from their first battle: there's a cocoon to open, and it's Orin's turn to talk
local learning: { [number]: number } = {} -- by UserId: when they were last seen at it
function Season.settled(player: Player): boolean
	local save = Bases.saveOf(player)
	-- (Until they're home from their first battle.)
	if save and (First.fresh(save) or (save.rides == 1 and player:GetAttribute("Place") ~= "home")) then
		learning[player.UserId] = os.clock()
	end
	return save ~= nil and not First.fresh(save) and os.clock() - (learning[player.UserId] or -math.huge) >= LATER and player:GetAttribute("Place") == "home"
end

-- What a player is owed or should hear about: the season being on, and its big day's cocoon.
local function greet(player: Player, current: Seasons.Now)
	local save = Bases.saveOf(player)
	if not save or not Season.settled(player) then
		return
	end
	local r = record(save, current.key)
	if folder:GetAttribute("Day") == true and not r.day then
		r.day, r.told = true, true
		Bases.give(player, current.season.cocoon)
		Bases.show(player, "season", { what = "day", id = current.season.id })
		Bases.touch(player)
	elseif not r.told and First.shows(save, "Season") then
		r.told = true
		Bases.show(player, "season", { what = "begin", id = current.season.id })
		Bases.touch(player)
	end
end

function Season.step(dt: number)
	wait_ += dt
	if wait_ < 2 then
		return
	end
	wait_ = 0
	publish(Workspace:GetServerTimeNow())
	for _, player in Bases.players() do
		greet(player, Season.current())
	end
end

function Season.start()
	RoundService.season = Season.roll
	publish(Workspace:GetServerTimeNow())
end

return Season
