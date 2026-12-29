--!strict
-- Events the owner puts on: more money from pets, more luck with golden and starlit ones, and a rare
-- cocoon in the next round. They end by themselves, when the clock on everyone's screen says so.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Shared = require(ReplicatedStorage.Shared.Party)
local Bases = require(script.Parent.Bases)
local RoundService = require(script.Parent.RoundService)
local Storm = require(ReplicatedStorage.Shared.Storm)

local Party = {}
Party.TIMES = { money = { 2, 3 }, luck = { 2, 5 } }
Party.LONGEST = 3600

local folder = Instance.new("Folder")
folder.Name = "Party"
folder.Parent = ReplicatedStorage

local drops: { string } = {} -- cocoons waiting to be put in a round
local wait_ = 0
local storm: boolean? = nil -- was there one when we last looked?

local function apply()
	local now = Workspace:GetServerTimeNow()
	local money, luck = Shared.running("money", now), Shared.running("luck", now)
	Bases.luck = luck
	if Bases.times ~= money then
		Bases.times = money
		for _, player in Bases.players() do
			Bases.touch(player)
		end
	end
end

-- `times` as much `kind` until `to` (1: off). `quiet`: it's been said already.
function Party.set(kind: unknown, times: unknown, to: unknown, quiet: boolean?): boolean
	local now = Workspace:GetServerTimeNow()
	local list = if kind == "money" or kind == "luck" then (Party.TIMES :: any)[kind] else nil
	if not list or type(times) ~= "number" or type(to) ~= "number" or to ~= to then
		return false
	elseif times ~= 1 and (not table.find(list, times) or to <= now or to > now + Party.LONGEST + 60) then
		return false
	end
	folder:SetAttribute(kind :: string, times)
	folder:SetAttribute(kind :: string .. "To", if times == 1 then 0 else to)
	apply()
	if times > 1 and not quiet then
		Bases.news({ kind = "party", what = kind, times = times, to = to })
	end
	return true
end

-- A cocoon of this rarity in the next round.
function Party.drop(rarity: unknown): boolean
	if type(rarity) ~= "string" or not Config.Rarities[rarity] or #drops >= 5 then
		return false
	end
	table.insert(drops, rarity)
	Bases.news({ kind = "drop", rarity = rarity })
	return true
end
function Party.waiting(): number
	return #drops
end

function Party.step(dt: number)
	wait_ += dt
	if wait_ >= 0.5 then
		wait_ = 0
		apply()
		-- (A server that starts in the middle of one has nobody to tell: it's on their screens as they join.)
		-- (A few seconds in: Vespera's gate opens on the hour as well, and she goes first.)
		local ends = Storm.ends(Workspace:GetServerTimeNow() - 8)
		if ends and storm == false then
			Bases.news({ kind = "storm", to = ends })
		end
		storm = ends ~= nil
	end
end

-- Somebody has paid for a Cocoon Storm: it's for everyone, from now, or on top of the one that's on.
function Party.call(player: Player)
	local now = Workspace:GetServerTimeNow()
	local to = (Storm.ends(now) or now) + Config.Storm.lasts
	folder:SetAttribute("StormTo", to)
	storm = true
	Bases.news({ kind = "called", who = player.UserId, name = player.DisplayName, to = to })
end

function Party.start()
	Bases.onStorm = Party.call
	RoundService.special = function(): string?
		return table.remove(drops, 1)
	end
end

return Party
