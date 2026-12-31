--!strict
-- What each pet sounds like when it has something to say: the same few recordings, higher for a small one and
-- lower for a great one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Sounds = require(script.Parent.Sounds)

local Voices = {}

-- (A squeak, a roar, a rush of wings, or a bell for the ones too fine to shout.)
local SQUEAKS: { [string]: number } = {
	pup = 0.9, bunny = 1.2, tabby = 1.05, piglet = 0.82, hamster = 1.35, duck = 0.78, fox = 1.1, penguin = 0.86, raccoon = 1, axolotl = 1.15,
	panda = 0.72, koala = 0.76, redpanda = 1.08, hare = 1.2, squirrel = 1.35, bat = 1.4, turtle = 0.7, lamb = 0.95, lovebird = 1.3, toucan = 0.9, owl = 0.8,
}
local BELLS = { unicorn = true, pegasus = true, stag = true, fawn = true, reindeer = true, qilin = true, swan = true, lamb = true, jelly = true, manta = true, duskmoth = true, lunamoth = true, monarch = true, peacock = true }

-- `big`: it's as tall as a house just now.
function Voices.call(id: string, big: boolean)
	local pet = Pets.byId[id]
	if not pet then
		return
	end
	local order = Config.Rarities[pet.rarity].order
	local squeak = SQUEAKS[id]
	if not big then
		Sounds.play("hit_Squeaker", { pitch = squeak or 1, volume = 0.6 })
		return
	end
	if squeak then
		Sounds.play("hit_Squeaker", { pitch = squeak * 0.62 })
		Sounds.play("titanRoar", { pitch = 1.5 + squeak * 0.4, volume = 0.4 })
	else
		Sounds.play("titanRoar", { pitch = math.max(0.5, 1.25 - math.min(order, 10) * 0.07), volume = if BELLS[id] then 0.45 else 0.9 })
	end
	if BELLS[id] then
		Sounds.play("bloomLit", { pitch = 0.8, volume = 0.9 })
	end
end

return Voices
