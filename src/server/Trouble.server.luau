--!strict
-- (A script of its own, so it still works when the game itself doesn't start.)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Trouble = require(Shared:WaitForChild("Trouble")) :: any
Trouble.server()
