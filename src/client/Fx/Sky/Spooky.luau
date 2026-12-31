--!strict
-- Fog, and a big orange moon. What's in it makes pets Haunted.

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Strikes = require(script.Parent.Parent.Strikes)

local rgb = Color3.fromRGB

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(70, 60, 90) }, 12, 176, 58, 0, 0.04)
	end,
	light = Mood.LIGHTS.Chaos,
	air = "spirits",
	strike = Strikes.KINDS.Meteors,
	aura = "Cosmic",
	tune = "tempest",
}

return Sky
