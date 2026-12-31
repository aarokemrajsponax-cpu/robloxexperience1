--!strict
-- World numbers: "#3" on a pet is the third of its kind there has ever been, on any server. Roblox keeps one count
-- for each pet and adds to it in one go, so no two can be given the same. When the count can't be reached (it
-- can't in Studio unless API access is on) there's no number, and none is made up.
--
-- Everyone's screen can read how far each has got, from the attributes of ReplicatedStorage.Counts: the Pet Book
-- says what the next one's number will be.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Pets = require(ReplicatedStorage.Shared.Pets)

local Numbers = {}

local STORE = "Hatched1"
local counts = Instance.new("Folder")
counts.Name = "Counts"
counts.Parent = ReplicatedStorage

-- (It only ever goes up: a slow answer never takes one back.)
local function heard(id: string, n: number)
	local was = counts:GetAttribute(id)
	if type(was) ~= "number" or n > was then
		counts:SetAttribute(id, n)
	end
end

-- The next number for this pet, for good. It takes a moment. nil: it can't be had just now.
function Numbers.take(id: string): number?
	local ok, n = pcall(function(): any
		return DataStoreService:GetOrderedDataStore(STORE):IncrementAsync(id, 1)
	end)
	if ok and type(n) == "number" and n >= 1 then
		heard(id, n)
		return n
	end
	return nil
end

local function read()
	local ok, rows = pcall(function(): any
		return DataStoreService:GetOrderedDataStore(STORE):GetSortedAsync(false, 100):GetCurrentPage()
	end)
	if not ok or type(rows) ~= "table" then
		return
	end
	local seen: { [string]: boolean } = {}
	for _, row in rows do
		local pet = Pets.byId[row.key]
		if pet and Pets.numbered(pet.rarity) and type(row.value) == "number" then
			seen[row.key] = true
			heard(row.key, row.value)
		end
	end
	-- (Not on the list, now that it's been read: there hasn't been one.)
	for _, pet in Pets.list do
		if Pets.numbered(pet.rarity) and not seen[pet.id] then
			heard(pet.id, 0)
		end
	end
end

function Numbers.start()
	local function again()
		read()
		task.delay(Config.Numbers.every, again)
	end
	task.delay(3, again)
end

return Numbers
