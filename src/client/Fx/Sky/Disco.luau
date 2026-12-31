--!strict
-- The night's a dance floor, with money coming down on it.

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)

local rgb = Color3.fromRGB

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(90, 70, 150) }, 12, 176, 58, 0, 0.04)
	end,
	light = Mood.LIGHTS.Galaxy,
	air = "sparks",
	aura = "Royal",
	tune = "rush",
}

return Sky
