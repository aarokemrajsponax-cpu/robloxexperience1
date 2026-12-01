--!strict
-- (Build 113) The Grand Tour on the server (shared/GrandTour has the stops and the pay): a stamp
-- for each game a guest plays to its end today, the card's pay as it fills (each step once a day,
-- in full: it's limited by design), and the guest's screen told (the "TourStamps" attribute for the
-- card, and a message for each stamp and each payment).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Evenings = require(ReplicatedStorage.Shared.Evenings)
local Rules = require(ReplicatedStorage.Shared.GrandTour)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gilt = require(script.Parent.Gilt)
local Profiles = require(script.Parent.Profiles)

local GrandTour = {}

-- The day, as the house counts it (a test can set it).
GrandTour.today = function(): number
	return Evenings.today()
end

type Card = { day: number, stamps: { [string]: boolean }, paid: { [string]: boolean } }

local function enabled(): boolean
	local cfg = (Config.data :: any).GrandTour
	return not (type(cfg) == "table" and cfg.enabled == false)
end

-- Today's card (a fresh one on a new day).
function GrandTour.card(data: Profiles.Data): Card
	local d = data :: any
	local today = GrandTour.today()
	if type(d.grandTour) ~= "table" or d.grandTour.day ~= today then
		d.grandTour = { day = today, stamps = {}, paid = {} }
	end
	local c = d.grandTour
	c.stamps = if type(c.stamps) == "table" then c.stamps else {}
	c.paid = if type(c.paid) == "table" then c.paid else {}
	return c :: Card
end

local function count(c: Card): number
	local n = 0
	for _, s in Rules.Stops do
		if c.stamps[s.id] then
			n += 1
		end
	end
	return n
end

-- Puts today's stamps on the guest (their screen draws the card from it).
function GrandTour.publish(player: Player, data: Profiles.Data?)
	local d = data or Profiles.get(player)
	if not d then
		return
	end
	local c = GrandTour.card(d)
	player:SetAttribute("TourStamps", Rules.encode(c.stamps))
	player:SetAttribute("TourDay", c.day)
end

-- One of the house's moments happened for this guest (`kind`, as the games report it): a stamp if
-- it's one of the Tour's and not yet stamped today, and the card's pay if that makes a step.
-- Returns the stop stamped and the Gilt paid (nil, 0 when nothing changed).
function GrandTour.note(player: Player, kind: string): (string?, number)
	if not enabled() then
		return nil, 0
	end
	local stop = Rules.KIND[kind]
	local data = Profiles.get(player)
	if not stop or not data then
		return nil, 0
	end
	local c = GrandTour.card(data)
	if c.stamps[stop] then
		return nil, 0
	end
	c.stamps[stop] = true
	local n = count(c)
	local paid = 0
	local key = tostring(n)
	if Rules.REWARDS[n] and not c.paid[key] then
		c.paid[key] = true
		paid = Gilt.give(player, data, Rules.giltAt(n), "The Grand Tour")
	end
	GrandTour.publish(player, data)
	pcall(function()
		Remotes.event("Empire"):FireClient(player, {
			op = "tour",
			stop = stop,
			count = n,
			of = #Rules.Stops,
			gilt = paid,
			nextAt = Rules.nextStep(n),
			nextGilt = if Rules.nextStep(n) then Rules.giltAt(Rules.nextStep(n) :: number) else 0,
		})
	end)
	return stop, paid
end

function GrandTour.start()
	local function hello(player: Player)
		task.spawn(function()
			local data = Profiles.wait(player, 30)
			if data and player.Parent then
				GrandTour.publish(player, data)
			end
		end)
	end
	Players.PlayerAdded:Connect(hello)
	for _, p in Players:GetPlayers() do
		hello(p)
	end
	-- (At midnight the card turns over for everyone here.)
	task.spawn(function()
		while true do
			task.wait(60)
			for _, p in Players:GetPlayers() do
				pcall(GrandTour.publish, p, nil)
			end
		end
	end)
end

return GrandTour
