--!strict
-- A storm of petals: it makes pets Blooming.

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Strikes = require(script.Parent.Parent.Strikes)

local rgb = Color3.fromRGB

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(248, 200, 214) }, 12, 176, 58, 0, 0.04)
	end,
	light = Mood.LIGHTS.Gold,
	air = "petals",
	strike = Strikes.KINDS.Galaxy,
	aura = "Royal",
	tune = "base",
}

return Sky
