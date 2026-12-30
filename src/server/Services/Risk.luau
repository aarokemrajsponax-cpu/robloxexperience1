--!strict
-- Keeps Robux prices honest. Roblox sets each player's price by where they are, and shows anyone on
-- a VPN the full one. This is a second look at the same thing: the country Roblox's own servers see a
-- player in each time they join (never one their screen claims). An account that jumps between
-- countries has new purchases paused for a day, and the owner's panel says so. A real traveller loses
-- nothing: whatever has been paid for always arrives.

local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Bases = require(script.Parent.Bases)
local Data = require(script.Parent.Data)

local R = Config.Risk
local Risk = {}

-- Asks Roblox which country somebody is in. (Replaced in tests.)
Risk.country = function(player: Player): string
	return (LocalizationService :: any):GetCountryRegionForPlayerAsync(player)
end

-- 0: nothing odd. 1: worth a look. 2: paused.
function Risk.level(save: Data.Save, now: number): number
	local risk = save.risk
	if risk.pausedTo > now then
		return 2
	end
	local places, count, hop = {}, 0, false
	for k, p in risk.places do
		if now - p.at <= R.window * 3600 and not places[p.code] then
			places[p.code] = true
			count += 1
		end
		local before = risk.places[k - 1]
		if before and before.code ~= p.code and p.at - before.at <= R.hop * 3600 and now - p.at <= R.window * 3600 then
			hop = true
		end
	end
	local quick = 0
	for _, at in risk.bought do
		if now - at <= 600 then
			quick += 1
		end
	end
	-- (Buying a lot at once is only something for the owner to see. It's never held against anybody.)
	return if count >= R.countries then 2 elseif hop or quick >= R.quick then 1 else 0
end

local function weigh(save: Data.Save, now: number): number
	local level = Risk.level(save, now)
	if level == 2 and save.risk.pausedTo <= now then
		save.risk.pausedTo = now + R.pause * 3600
	end
	return level
end

function Risk.of(player: Player): number
	local save = Bases.saveOf(player)
	return if save then weigh(save, Workspace:GetServerTimeNow()) else 0
end

function Risk.arrived(player: Player)
	local ok, code = pcall(Risk.country, player)
	local save = Bases.saveOf(player)
	if not ok or type(code) ~= "string" or not string.find(code, "^%a%a%a?$") or not save then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local places = save.risk.places
	-- (Only what's needed, and not for long.)
	while #places > 0 and (now - places[1].at > R.window * 3600 or #places >= 8) do
		table.remove(places, 1)
	end
	local last = places[#places]
	if last and last.code == string.upper(code) then
		last.at = now
	else
		table.insert(places, { code = string.upper(code), at = now })
	end
	weigh(save, now)
end

function Risk.bought(save: Data.Save)
	local now = Workspace:GetServerTimeNow()
	table.insert(save.risk.bought, now)
	while #save.risk.bought > 20 do
		table.remove(save.risk.bought, 1)
	end
	weigh(save, now)
end

return Risk
