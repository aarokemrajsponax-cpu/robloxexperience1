--!strict
-- Every remote in the game, declared once. The server makes them; a client waits for them.
--   Press    client to server: "grab", "action", "boost", "drop", "ability1" or "ability2" (in a fight);
--            "start" (waiting for one: a vote to start now)
--   Fight    server to everyone: what just happened, for sounds and movement (Contest events)
--   Push     server to one player: a shove or a hit moved them
--   Fling    server to one player: a launch pad threw them
--   Results  server to everyone: who won what
--   You      server to one player: everything saved about them, whenever it changes
--   Ask      client to server: an action by name ("ride", "open", "train"...) and what it's about
--   News     server to everyone: something worth telling the whole server (a rare pet hatched)
--   Boss     server to whoever is in the Monarch's Domain: what Vespera does (Shared/Vespera events)
--   Show     server to one player: something to celebrate or explain (a pet hatched, not enough money)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

local NAMES = { "Press", "Fight", "Push", "Fling", "Results", "You", "Ask", "News", "Show", "Boss" }

if RunService:IsServer() then
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

function Net.event(name: string): RemoteEvent
	return (ReplicatedStorage:WaitForChild("Remotes") :: Folder):WaitForChild(name) :: RemoteEvent
end

return Net
