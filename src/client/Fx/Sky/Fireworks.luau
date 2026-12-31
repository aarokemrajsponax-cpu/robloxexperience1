--!strict
-- Fireworks from one side of the sky to the other, and money coming down.

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)

local rgb = Color3.fromRGB

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(50, 52, 96) }, 12, 176, 58, 0, 0.04)
	end,
	light = Mood.LIGHTS.Galaxy,
	air = "sparks",
	aura = "Royal",
	tune = "rush",
}

return Sky
