--!strict
-- Quiet snow, lights in it, and presents coming down on parachutes.

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)

local rgb = Color3.fromRGB

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(206, 222, 240) }, 12, 176, 58, 0, 0.04)
	end,
	light = Mood.LIGHTS.Blizzard,
	air = "snow",
	aura = "Ice",
	tune = "snowfall",
}

return Sky
