--!strict
-- Everything's at the bottom of the sea. Bubbles make pets Bubbly.

local Mood = require(script.Parent.Parent.Parent.Views.Mood)
local SkyKit = require(script.Parent.Parent.SkyKit)
local Strikes = require(script.Parent.Parent.Strikes)

local rgb = Color3.fromRGB

local Sky: SkyKit.Sky = {
	build = function(add)
		SkyKit.clouds(add, { rgb(70, 150, 200) }, 12, 176, 58, 0, 0.04)
	end,
	light = Mood.LIGHTS.Blizzard,
	air = "bubbles",
	strike = Strikes.KINDS.Blizzard,
	aura = "Ice",
	tune = "cosmos",
}

return Sky
