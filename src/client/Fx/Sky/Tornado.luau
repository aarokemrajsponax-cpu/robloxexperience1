--!strict
-- A twister goes round the place, with money in it.

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)

local rgb = Color3.fromRGB

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(96, 104, 120) }, 12, 176, 58, 0, 0.04)
	end,
	light = Mood.LIGHTS.Thunder,
	air = "downpour",
	aura = "Storm",
	tune = "tempest",
}

return Sky
