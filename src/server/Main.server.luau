--!strict
-- Everything on the server starts here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Steady = require(ReplicatedStorage.Shared.Steady)
local Arena = require(script.Parent.World.Arena)
local Festival = require(script.Parent.World.Festival)
local Gate = require(script.Parent.World.Gate)
local Lobby = require(script.Parent.World.Lobby)
local Realm = require(script.Parent.World.Realm)
local Sky = require(script.Parent.World.Sky)
local Badges = require(script.Parent.Services.Badges)
local Bases = require(script.Parent.Services.Bases)
local Leaders = require(script.Parent.Services.Leaders)
local Codes = require(script.Parent.Services.Codes)
local Court = require(script.Parent.Services.Court)
local Daily = require(script.Parent.Services.Daily)
local Friends = require(script.Parent.Services.Friends)
local Lift = require(script.Parent.Services.Lift)
local Owner = require(script.Parent.Services.Owner)
local Party = require(script.Parent.Services.Party)
local Presents = require(script.Parent.Services.Presents)
local RoundService = require(script.Parent.Services.RoundService)
local Season = require(script.Parent.Services.Season)
local Shop = require(script.Parent.Services.Shop)
local Track = require(script.Parent.Services.Track)

-- (A new Studio place comes with a baseplate and a spawn of its own: out of the way.)
for _, name in { "Baseplate", "SpawnLocation" } do
	local extra = Workspace:FindFirstChild(name)
	if extra then
		extra:Destroy()
	end
end

Sky.set()
Arena.build(Workspace)
local lobby = Lobby.build(Workspace)
RoundService.setMap = Arena.show
Season.onChange = function(season)
	Festival.set(lobby, season)
end
Season.start()
Daily.start()
Lift.start()
RoundService.start()
if Config.Vespera.on then
	-- Vespera: her gate on the island, her Domain a long way off, and the battle itself.
	Steady.run("Vespera", function()
		Gate.build(lobby)
		Realm.build(Workspace)
		Court.onFloor = Realm.reach
		Court.start()
	end)
end
-- (Whatever goes wrong in one of these, players still get their base.)
Steady.run("Codes", Codes.start)
Steady.run("Party", Party.start)
Steady.run("Owner", Owner.start)
Steady.run("Shop", Shop.start)
Steady.run("Friends", Friends.start)
Bases.start(lobby)
Steady.run("Leaders", Leaders.start, lobby)
-- (Each on its own: one going wrong doesn't stop the rest.)
RunService.Heartbeat:Connect(function(dt: number)
	Steady.run("Bases", Bases.step, os.clock(), dt)
	Steady.run("Season", Season.step, dt)
	Steady.run("Presents", Presents.step, dt)
	Steady.run("Friends", Friends.step, dt)
	Steady.run("Codes", Codes.step, dt)
	Steady.run("Party", Party.step, dt)
	Steady.run("Owner", Owner.step, dt)
	Steady.run("Track", Track.step, dt)
	Steady.run("Badges", Badges.step, dt)
end)
print("Ready. You appear in your own base: PLAY, or the elevator in the middle of the island, takes you to the arena.")
