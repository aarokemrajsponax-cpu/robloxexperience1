--!strict
-- Green fields, and a clover with four leaves.

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)

local rgb = Color3.fromRGB

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(170, 206, 150) }, 12, 176, 58, 0, 0.04)
	end,
	light = Mood.LIGHTS.Garden,
	air = "sparks",
	aura = "Royal",
	tune = "base",
}

return Sky
