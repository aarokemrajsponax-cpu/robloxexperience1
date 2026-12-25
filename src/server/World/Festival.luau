--!strict
-- Dresses the island for a season: the event stand with a giant of the season's cocoon on its roof,
-- its sign on a ring of posts round the plaza, and the ground, trees and bushes in the season's
-- colours. Done again if the season changes while the server's running.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Cocoon = require(ReplicatedStorage.Shared.Models.Cocoon)
local Pet = require(ReplicatedStorage.Shared.Models.Pet)
local Style = require(ReplicatedStorage.Shared.Models.Style)
local Lobby = require(script.Parent.Lobby)
local Scenery = require(script.Parent.Scenery)

local Festival = {}

local CF, A = CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local shade = Palette.shade
local Neon = Enum.Material.Neon

-- What the ground and the leaves turn to. (No entry: green, as ever.) `most` is how much of the way
-- the leaves go to one of the colours.
type Dress = { ground: { Color3 }?, leaves: { Color3 }?, most: number }
local SNOW: Dress = { ground = { rgb(226, 234, 244), rgb(212, 222, 236) }, leaves = { rgb(222, 234, 244), rgb(150, 190, 176) }, most = 0.7 }
local DRESS: { [string]: Dress } = {
	winter = SNOW,
	freeze = SNOW,
	hearts = { leaves = { rgb(226, 132, 150), rgb(96, 158, 88), rgb(96, 158, 88) }, most = 0.75 },
	bloom = { leaves = { rgb(244, 180, 198), rgb(250, 212, 220), rgb(108, 172, 92) }, most = 0.8 },
	harvest = { ground = { rgb(142, 166, 82), rgb(156, 178, 92) }, leaves = { rgb(214, 166, 66), rgb(134, 156, 70), rgb(196, 128, 52) }, most = 0.75 },
	haunted = { ground = { rgb(92, 112, 74), rgb(102, 122, 82) }, leaves = { rgb(196, 104, 44), rgb(98, 78, 116), rgb(148, 82, 44) }, most = 0.8 },
	autumn = { ground = { rgb(150, 158, 82), rgb(164, 170, 92) }, leaves = { rgb(218, 116, 44), rgb(196, 72, 40), rgb(232, 172, 70) }, most = 0.85 },
}
local GROUND = { Grass = true, Rim = true }
local LEAVES = { Leaves = true, Bush = true }

local function paint(lobby: Instance, id: string)
	local d = DRESS[id]
	local n = 0
	for _, p in lobby:GetDescendants() do
		if p:IsA("BasePart") and (GROUND[p.Name] or LEAVES[p.Name]) then
			n += 1
			-- (Its everyday colour is kept on it, to go back to.)
			local plain = p:GetAttribute("Plain")
			if typeof(plain) ~= "Color3" then
				if not d then
					continue
				end
				plain = p.Color
				p:SetAttribute("Plain", plain)
			end
			local was = plain :: Color3
			local list = if d then (if GROUND[p.Name] then d.ground else d.leaves) else nil
			if not list then
				p.Color = was
			elseif GROUND[p.Name] then
				p.Color = list[if p.Name == "Rim" then 1 else n % #list + 1]
			else
				-- (One tree, one colour: its slabs stand close together.)
				local spot = p.CFrame.Position
				local tree = math.floor(spot.X / 12 + 0.5) * 7 + math.floor(spot.Z / 12 + 0.5) * 3
				p.Color = was:Lerp(list[tree % #list + 1], (d :: Dress).most)
			end
		end
	end
end

local function stand(parent: Instance, season: Seasons.Season)
	local s: Plot.Shop? = nil
	for _, x in Plot.Shops do
		if x.name == "Event" then
			s = x
		end
	end
	if not s then
		return
	end
	local c = Plot.around(s.turn, s.far)
	local m = Lobby.stand(parent, s, season.colour, string.upper(season.name))
	-- On the counter: its pet, its cocoon, and what you can wear.
	for n, what in { "Pet", "Cocoon", "Style" } do
		local g = Kit.model(m, "Goods" .. what)
		if what == "Pet" then
			Pet.build(season.pet, CF(), g)
		elseif what == "Cocoon" then
			Cocoon.build(season.cocoon, CF(), g)
		else
			Style.build(season.style, g)
		end
		Scenery.fit(g, c * CF(-11.2 + n * 5.6, 4.75, 3) * A(0, math.pi, 0), 4.4)
	end
	-- The giant, behind the sign.
	Kit.cylinder(m, "Plinth", 9, 7, c * CF(0, 18, -2.6), Palette.Slate, { shadow = false })
	Kit.cylinder(m, "PlinthTop", 10, 0.8, c * CF(0, 21.4, -2.6), Palette.Trim, { shadow = false })
	Kit.cylinder(m, "PlinthGlow", 10.4, 0.4, c * CF(0, 20.8, -2.6), season.glow, { material = Neon, shadow = false })
	local giant = Kit.model(m, "Giant")
	Cocoon.build(season.cocoon, CF(), giant)
	Scenery.fit(giant, c * CF(0, 21.8, -2.6), 15)
end

local function posts(parent: Instance, season: Seasons.Season)
	for k = 0, Plot.COUNT do
		if k * 40 + 20 == 300 then
			continue -- (that's where you stand to look at the stand)
		end
		local c = Plot.around(k * 40 + 20, 42.6)
		Kit.cylinder(parent, "PostFoot", 2.4, 0.7, c * CF(0, 0.6, 0), Palette.Slate, { solid = true, shadow = false })
		Kit.cylinder(parent, "Post", 1.1, 4.6, c * CF(0, 2.9, 0), Palette.Trim, { solid = true, shadow = false })
		Kit.cylinder(parent, "PostBand", 1.4, 0.5, c * CF(0, 4.4, 0), season.colour, { shadow = false })
		Kit.cylinder(parent, "PostTop", 2, 0.4, c * CF(0, 5.3, 0), shade(season.glow, 0.1), { material = Neon, shadow = false })
		local m = Kit.model(parent, "Sign")
		Cocoon.sign(season.top, m, CF(), season.glow)
		Scenery.fit(m, c * CF(0, 5.7, 0), 3.4)
	end
end

function Festival.set(lobby: Instance, season: Seasons.Season)
	local old = lobby:FindFirstChild("Festival")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Festival"
	stand(folder, season)
	posts(folder, season)
	folder.Parent = lobby
	paint(lobby, season.id)
end

return Festival
