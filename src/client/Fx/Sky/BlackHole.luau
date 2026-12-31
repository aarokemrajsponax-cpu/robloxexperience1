--!strict
-- The sky's being swallowed. What gets out of it makes pets Cosmic.

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Strikes = require(script.Parent.Parent.Strikes)

local rgb = Color3.fromRGB

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(60, 40, 110) }, 12, 176, 58, 0, 0.04)
	end,
	light = Mood.LIGHTS.Galaxy,
	air = "stars",
	strike = Strikes.KINDS.Galaxy,
	aura = "Cosmic",
	tune = "cosmos",
}

return Sky
