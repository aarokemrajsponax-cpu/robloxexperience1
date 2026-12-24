--!strict
-- Phase 0: the fight, in a plain grey room. Everything starts here.

local RoomBuilder = require(script.Parent.Services.RoomBuilder)
local RoundService = require(script.Parent.Services.RoundService)

RoomBuilder.build()
RoundService.start()
print("[Phase 0] The fight is ready. One player is enough: computer players fill every round to six.")
