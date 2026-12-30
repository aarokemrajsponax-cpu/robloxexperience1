--!strict
-- A cocoon gets loose on the island (Shared/Runaway says where it is): when, what it is, who's touched it
-- and who keeps it. A tag is the server seeing somebody close enough: nobody's screen asks for one.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local First = require(ReplicatedStorage.Shared.First)
local Goals = require(ReplicatedStorage.Shared.Goals)
local Shared = require(ReplicatedStorage.Shared.Runaway)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Bases = require(script.Parent.Bases)

local R = Config.Runaway
local Runaway = {}

local folder = Instance.new("Folder")
folder.Name = "Runaway"
folder.Parent = ReplicatedStorage

local random = Random.new()
local last: number? = nil -- which of the clock's fives it is: each of them, it might
local tagged: { [Player]: number } = {}
local running = false
local wait_ = 0

-- Everybody who's on the island and knows their way about, and where they are.
local function about(): { { player: Player, at: Vector3 } }
	local list = {}
	for _, player in Players:GetPlayers() do
		local save = Bases.saveOf(player)
		local root = if player.Character then player.Character:FindFirstChild("HumanoidRootPart") else nil
		if save and not First.fresh(save) and First.shows(save, "Runaway") and player:GetAttribute("Place") == "home" and root and root:IsA("BasePart") then
			table.insert(list, { player = player, at = root.CFrame.Position })
		end
	end
	return list
end

local function kind(): string
	local all = 0
	for _, k in R.kinds do
		all += k[2]
	end
	local at = random:NextNumber(0, all)
	for _, k in R.kinds do
		at -= k[2]
		if at <= 0 then
			return k[1]
		end
	end
	return R.kinds[1][1]
end

local function set(from: number, way: number, since: number, left: number)
	folder:SetAttribute("From", from % 360)
	folder:SetAttribute("Way", way)
	folder:SetAttribute("Since", since)
	folder:SetAttribute("Left", left)
end

-- Off it goes, a little way down the road from somebody's front door. (`rarity`: that one; for the owner, and
-- for tests.) False: there's nobody to chase it.
function Runaway.loose(rarity: string?): boolean
	local people = about()
	if #people == 0 or Shared.on(Workspace:GetServerTimeNow()) then
		return false
	end
	local now = Workspace:GetServerTimeNow()
	local by = (people[random:NextInteger(1, #people)].at - Plot.CENTRE) * Vector3.new(1, 0, 1)
	local side = if random:NextInteger(0, 1) == 0 then -1 else 1
	local tags = Shared.tags(#people)
	table.clear(tagged)
	running = true
	folder:SetAttribute("Rarity", rarity or kind())
	folder:SetAttribute("Of", tags)
	-- (Towards them: the first they see of it is it coming.)
	set(math.deg(math.atan2(by.X, by.Z)) + side * random:NextNumber(30, 48), -side, now - R.dash.time, tags)
	folder:SetAttribute("Ends", now + R.lasts)
	Bases.news({ kind = "runaway", rarity = folder:GetAttribute("Rarity") })
	return true
end

local function caught(player: Player, rarity: string)
	running = false
	folder:SetAttribute("Left", 0)
	folder:SetAttribute("Ends", 0)
	local save = Bases.saveOf(player)
	if not save then
		return
	end
	local day = Goals.day(Workspace:GetServerTimeNow())
	if save.runaway.day ~= day then
		save.runaway = { day = day, got = 0 }
	end
	-- (So many a day: it's for fun between rounds, and not instead of them.)
	local money: number? = nil
	if save.runaway.got < R.day then
		save.runaway.got += 1
		Bases.give(player, rarity)
	else
		money = math.ceil(math.max(R.instead.least, Bases.earns(player) * R.instead.minutes * 60))
		Bases.pay(player, money :: number)
	end
	Bases.touch(player)
	Bases.news({ kind = "caught", who = player.UserId, name = player.DisplayName, rarity = rarity, money = money })
end

local function tag(player: Player, state: Shared.State, now: number)
	local n = (tagged[player] or 0) + 1
	tagged[player] = n
	local pay: number? = nil
	if n <= R.coin.most then
		pay = math.ceil(math.max(R.coin.least, Bases.earns(player) * R.coin.seconds))
		Bases.pay(player, pay :: number)
		Bases.touch(player)
	end
	Bases.show(player, "tag", { amount = pay, left = state.left - 1 })
	if state.left <= 1 then
		caught(player, state.rarity)
		return
	end
	set(Shared.turn(state, now), if random:NextInteger(1, 3) == 1 then state.way else -state.way, now, state.left - 1)
end

function Runaway.step(dt: number)
	wait_ += dt
	if not R.on or wait_ < 0.1 then
		return
	end
	wait_ = 0
	local now = Workspace:GetServerTimeNow()
	local state = Shared.on(now)
	if not state then
		if running then
			running = false
			Bases.news({ kind = "gone", rarity = folder:GetAttribute("Rarity") })
		end
		local turn = math.floor((now - R.at) / R.every)
		-- (A server that's only just started waits for the next one.)
		if last ~= turn then
			local first = last == nil
			last = turn
			if not first and random:NextNumber(0, 100) < R.chance then
				Runaway.loose()
			end
		end
		return
	end
	if Shared.dashing(state, now) then
		return
	end
	local at = Shared.at(Shared.turn(state, now), state.way).Position
	local best: Player?, near = nil, R.reach
	for _, x in about() do
		local gap = x.at - at
		local far = (gap * Vector3.new(1, 0, 1)).Magnitude
		if far < near and math.abs(gap.Y) < 12 then
			best, near = x.player, far
		end
	end
	if best then
		tag(best, state, now)
	end
end

Players.PlayerRemoving:Connect(function(player: Player)
	tagged[player] = nil
end)

return Runaway
