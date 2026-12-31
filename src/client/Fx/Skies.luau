--!strict
-- Every sky the owner's shows can bring, by its kind (Config.Shows.Acts). Each is a file in Fx/Sky; whatever's in
-- it is handed on from here to what draws that part of it.

local First = require(script.Parent.Sky.First)
local SkyKit = require(script.Parent.SkyKit)
local Strikes = require(script.Parent.Strikes)
local Mood = require(script.Parent.Parent.Views.Mood)
local AuraView = require(script.Parent.Parent.Views.AuraView)
local TitanView = require(script.Parent.Parent.Views.TitanView)

local Skies: { [string]: SkyKit.Sky } = {
	Volcano = require(script.Parent.Sky.Volcano),
	Tornado = require(script.Parent.Sky.Tornado),
	BlackHole = require(script.Parent.Sky.BlackHole),
	Aliens = require(script.Parent.Sky.Aliens),
	Ocean = require(script.Parent.Sky.Ocean),
	Candy = require(script.Parent.Sky.Candy),
	Blossom = require(script.Parent.Sky.Blossom),
	Disco = require(script.Parent.Sky.Disco),
	Spooky = require(script.Parent.Sky.Spooky),
	Fireworks = require(script.Parent.Sky.Fireworks),
	Raid = require(script.Parent.Sky.Raid),
	Harvest = require(script.Parent.Sky.Harvest),
	Snowfall = require(script.Parent.Sky.Snowfall),
	Love = require(script.Parent.Sky.Love),
	Clovers = require(script.Parent.Sky.Clovers),
	NewYear = require(script.Parent.Sky.NewYear),
}
for kind, sky in First do
	Skies[kind] = sky
end
for kind, sky in Skies do
	Mood.LIGHTS[kind] = sky.light
	if kind ~= "Chaos" then
		AuraView.OF[kind] = sky.aura
	end
	if sky.strike then
		Strikes.KINDS[kind] = sky.strike
	end
	if sky.giant then
		TitanView.GIANTS[kind] = sky.giant
		TitanView.NAMES[kind] = sky.giantName or ""
	end
end

return Skies
