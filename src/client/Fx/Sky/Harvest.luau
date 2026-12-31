--!strict
-- A gold evening, leaves coming down, and something running about in them.

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)

local rgb = Color3.fromRGB

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(214, 160, 96) }, 12, 176, 58, 0, 0.04)
	end,
	light = Mood.LIGHTS.Oasis,
	air = "leaves",
	aura = "Royal",
	tune = "base",
}

return Sky
