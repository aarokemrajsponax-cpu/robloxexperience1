--!strict
-- Everything on the server starts here.

local Workspace = game:GetService("Workspace")
local Arena = require(script.Parent.World.Arena)
local Sky = require(script.Parent.World.Sky)
local RoundService = require(script.Parent.Services.RoundService)

-- (A new Studio place comes with a baseplate and a spawn of its own: out of the way.)
for _, name in { "Baseplate", "SpawnLocation" } do
	local extra = Workspace:FindFirstChild(name)
	if extra then
		extra:Destroy()
	end
end

Sky.set()
Arena.build(Workspace)
RoundService.start()
print("The arena is ready. One player is enough: computer players fill every round to six.")
