--!strict
-- Who on this server is a friend of whom on Roblox, and what it's worth: friends playing at the same
-- time each earn more from their pets. The server asks Roblox itself, once a pair; a screen can't say
-- it has friends. Each player carries how many are here as the attribute "Friends".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Economy = require(ReplicatedStorage.Shared.Economy)
local Bases = require(script.Parent.Bases)

local Friends = {}

-- The question put to Roblox: yes, no, or nil if it couldn't say. (Replaced in tests.)
Friends.ask = function(a: Player, b: Player): boolean?
	local ok, yes = pcall(function()
		return (a :: any):IsFriendsWithAsync(b.UserId)
	end)
	return if ok then yes == true else nil
end

local known: { [string]: boolean } = {}
local asking: { [string]: boolean } = {}
local wait_ = 0

local function pair(a: Player, b: Player): string
	return math.min(a.UserId, b.UserId) .. ":" .. math.max(a.UserId, b.UserId)
end

local function count(player: Player)
	local n = 0
	for _, other in Players:GetPlayers() do
		if other ~= player and known[pair(player, other)] then
			n += 1
		end
	end
	if player:GetAttribute("Friends") ~= n then
		player:SetAttribute("Friends", n)
		Bases.boost(player, Economy.friendBoost(n))
	end
end

local function meet(a: Player, b: Player)
	local key = pair(a, b)
	if known[key] ~= nil or asking[key] then
		return
	end
	asking[key] = true
	task.spawn(function()
		-- (Studio's pretend players are everyone's friends, so this can be tried there.)
		local yes = if RunService:IsStudio() and (a.UserId < 0 or b.UserId < 0) then true else Friends.ask(a, b)
		asking[key] = nil
		if yes == nil then
			return -- (asked again in a while)
		end
		if Players:GetPlayerByUserId(a.UserId) ~= a or Players:GetPlayerByUserId(b.UserId) ~= b then
			return -- (one of them has gone meanwhile)
		end
		known[key] = yes
		if yes and Bases.saveOf(a) and Bases.saveOf(b) then
			count(a)
			count(b)
			for _, two in { { a, b }, { b, a } } do
				local n = two[1]:GetAttribute("Friends")
				Bases.show(two[1], "friend", { name = two[2].DisplayName, boost = Economy.friendBoost(if type(n) == "number" then n else 1) })
			end
		end
	end)
end

function Friends.step(dt: number)
	wait_ += dt
	if wait_ < 3 then
		return
	end
	wait_ = 0
	local here = Bases.players()
	for i, a in here do
		for j = i + 1, #here do
			meet(a, here[j])
		end
	end
	for _, a in here do
		count(a)
	end
end

function Friends.start()
	Players.PlayerRemoving:Connect(function(player: Player)
		-- (Friends made since are noticed the next time they meet.)
		local id = tostring(player.UserId)
		for key in known do
			local a, b = string.match(key, "^(%-?%d+):(%-?%d+)$")
			if a == id or b == id then
				known[key] = nil
			end
		end
	end)
end

return Friends
