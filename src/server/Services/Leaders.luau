--!strict
-- The TOP PLAYERS board on the island: who has won the most cocoons, everywhere. If the saved list
-- can't be reached (it can't in Studio unless API access is on), it shows this server's players.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Bases = require(script.Parent.Bases)
local Data = require(script.Parent.Data)

local Leaders = {}

local STORE, ROWS, EVERY = "Wins1", 8, 90
local names: { [number]: string } = {}

export type Row = { name: string, won: number }

local function nameOf(id: number): string
	local here = Players:GetPlayerByUserId(id)
	if here then
		return here.DisplayName
	end
	if not names[id] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		if not ok then
			return "Someone"
		end
		names[id] = name
	end
	return names[id]
end

-- This server's own players, best first.
function Leaders.here(): { Row }
	local list: { Row } = {}
	for _, player in Players:GetPlayers() do
		local save = Bases.saveOf(player)
		if save and save.won > 0 then
			table.insert(list, { name = player.DisplayName, won = save.won })
		end
	end
	table.sort(list, function(a, b)
		return a.won > b.won
	end)
	return list
end

function Leaders.write(board: Instance?, rows: { Row })
	for k = 1, ROWS do
		local label = board and board:FindFirstChild("Row" .. k, true)
		if label and label:IsA("TextLabel") then
			local r = rows[k]
			label.Text = if r then string.format("%d.  %s   %d", k, r.name, r.won) elseif k == 1 and #rows == 0 then "Win a cocoon to be first!" else ""
		end
	end
end

-- (What was last written down for whoever is here: only what's new is written again.)
local wrote: { [Player]: number } = {}

local function everywhere(): { Row }?
	local ok, rows = pcall(function()
		local store = DataStoreService:GetOrderedDataStore(STORE)
		for _, player in Players:GetPlayers() do
			local save = Bases.saveOf(player)
			local won = if save then save.won else 0
			-- (Each on its own: Roblox being too busy for one of them doesn't cost everyone the board.)
			if won > 0 and wrote[player] ~= won and not Data.trying(player) and pcall(function()
				store:SetAsync(tostring(player.UserId), won)
			end) and Players:GetPlayerByUserId(player.UserId) == player then
				wrote[player] = won
			end
		end
		local list: { Row } = {}
		for _, entry in store:GetSortedAsync(false, ROWS):GetCurrentPage() do
			table.insert(list, { name = nameOf(tonumber(entry.key) or 0), won = entry.value })
		end
		return list
	end)
	return if ok then rows else nil
end

function Leaders.start(lobby: Instance)
	local shop = lobby:FindFirstChild("ShopLeaders")
	local board = shop and shop:FindFirstChild("Board")
	Leaders.write(board, {})
	local function again()
		Leaders.write(board, everywhere() or Leaders.here())
		task.delay(EVERY, again)
	end
	task.delay(5, again)
	Players.PlayerRemoving:Connect(function(player: Player)
		wrote[player] = nil
	end)
end

return Leaders
