--!strict
-- (Build 121) A gift for finishing the house tour: Gilt and the Gilded Tour aura, worn at once.
--   * Once a guest, ever (flags.tourGift in their own record).
--   * Only for a tour that reached its last card and took at least Config.Tour.giftMinSeconds
--     since the server saw it start: a screen can't claim it by saying so straight away.
--   * The server decides and pays; the screen is only told what came.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GiltScale = require(ReplicatedStorage.Shared.Fortune)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Analytics = require(script.Parent.Analytics)
local Dressing = require(script.Parent.Dressing)
local Gilt = require(script.Parent.Gilt)
local Profiles = require(script.Parent.Profiles)

local TourGift = {}

TourGift.ITEM = "aura_tour_gilded"

local function cfg(): { [string]: any }
	return (Config.data :: any).Tour or {}
end

local function flags(data: Profiles.Data): { [string]: any }
	local d = data :: any
	if type(d.flags) ~= "table" then
		d.flags = {}
	end
	return d.flags
end

-- The Gilt the gift pays (at the house's scale).
function TourGift.gilt(): number
	return GiltScale.scaled(tonumber(cfg().giftGilt) or 2500)
end

function TourGift.minSeconds(): number
	return tonumber(cfg().giftMinSeconds) or 40
end

function TourGift.had(data: Profiles.Data): boolean
	return flags(data).tourGift ~= nil
end

-- A tour has ended: `complete` (its last card reached, as the screen says) after `seconds` the
-- server counted. Pays the gift if it's due. Returns whether it was paid.
function TourGift.finished(player: Player, complete: boolean, seconds: number): boolean
	local data = Profiles.get(player)
	if not data or not complete or TourGift.had(data) then
		return false
	end
	if seconds < TourGift.minSeconds() then
		return false
	end
	flags(data).tourGift = os.time()
	local paid = Gilt.give(player, data, TourGift.gilt(), "House tour gift")
	local item = Wardrobe.get(TourGift.ITEM)
	local worn = false
	if item then
		worn = Dressing.equip(player, item.kind, item.id)
	end
	pcall(Analytics.custom, player, "Tour gift", 1, {})
	Remotes.event("Tour"):FireClient(player, { op = "gift", gilt = paid, item = item and item.name or nil, worn = worn })
	return true
end

-- For the screen's HOUSE TOUR key: whether the gift is still to be had.
function TourGift.waiting(player: Player): boolean
	local data = Profiles.get(player)
	return data ~= nil and not TourGift.had(data)
end

local _ = Players
return TourGift
