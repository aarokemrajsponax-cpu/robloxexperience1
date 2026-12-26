--!strict
-- Gives out the badges in BadgeList. Roblox keeps who has which and shows its own message; this only
-- asks, once for each badge each visit (and a few times more if Roblox is too busy to answer).

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local Bases = require(script.Parent.Bases)
local BadgeList = require(script.Parent.Parent.BadgeList)

local Badges = {}
Badges.TRIES = 4
Badges.AGAIN = 20 -- seconds before asking again, and longer each time

type Asked = { done: boolean, tries: number, at: number }
local asked: { [Player]: { [string]: Asked } } = {}

-- True once they have it: Roblox says so, or has just given it.
local function give(player: Player, badge: number): boolean
	local ok, has = pcall(function()
		return BadgeService:UserHasBadgeAsync(player.UserId, badge)
	end)
	if ok and has then
		return true
	end
	local fine, given = pcall(function()
		return BadgeService:AwardBadgeAsync(player.UserId, badge)
	end)
	return fine and given == true
end

local wait_ = 0
function Badges.step(dt: number)
	wait_ -= dt
	if wait_ > 0 then
		return
	end
	wait_ = 1
	local now, here = os.clock(), Players:GetPlayers()
	for player in asked do
		if not table.find(here, player) then
			asked[player] = nil
		end
	end
	for _, player in here do
		local save = Bases.saveOf(player)
		if not save then
			continue
		end
		local mine = asked[player] or {}
		asked[player] = mine
		for _, b in BadgeList do
			local a = mine[b.id]
			if b.badge <= 0 or (a and (a.done or a.tries >= Badges.TRIES or now < a.at)) or not b.done(save) then
				continue
			end
			local this: Asked = a or { done = false, tries = 0, at = 0 }
			mine[b.id] = this
			this.tries += 1
			this.at = now + Badges.AGAIN * this.tries
			task.spawn(function()
				if give(player, b.badge) then
					this.done = true
				end
			end)
		end
	end
end

return Badges
