--!strict
-- A volcano comes up out of the sea, and what it throws makes pets Molten.

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Strikes = require(script.Parent.Parent.Strikes)

local rgb = Color3.fromRGB

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(150, 74, 70) }, 12, 176, 58, 0, 0.04)
	end,
	light = Mood.LIGHTS.Meteors,
	air = "cinders",
	strike = Strikes.KINDS.Meteors,
	aura = "Fire",
	tune = "tempest",
}

return Sky
