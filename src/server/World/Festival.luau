--!strict
-- Dresses the island for a season: the event stand with a giant of the season's cocoon on its roof,
-- its sign on a ring of posts round the plaza, and the ground, trees and bushes in the season's
-- colours. Done again if the season changes while the server's running.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Finish = require(ReplicatedStorage.Shared.Finish)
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
-- the leaves go to one of the colours, `top` what lies on the tops of the trees, and `path` the paving.
type Dress = { ground: { Color3 }?, leaves: { Color3 }?, most: number, top: Color3?, path: Color3?, snow: boolean? }
local SNOW: Dress = {
	ground = { rgb(236, 242, 250), rgb(224, 233, 245) },
	leaves = { rgb(62, 118, 88), rgb(84, 138, 104), rgb(176, 206, 214) },
	most = 0.86,
	top = rgb(244, 248, 253),
	-- (Swept, and darker than the snow either side, so you can see where to go.)
	path = rgb(142, 148, 164),
	snow = true,
}
local DRESS: { [string]: Dress } = {
	winter = SNOW,
	freeze = SNOW,
	hearts = { leaves = { rgb(226, 132, 150), rgb(96, 158, 88), rgb(96, 158, 88) }, most = 0.75 },
	bloom = { leaves = { rgb(244, 180, 198), rgb(250, 212, 220), rgb(108, 172, 92) }, most = 0.8 },
	harvest = { ground = { rgb(142, 166, 82), rgb(156, 178, 92) }, leaves = { rgb(214, 166, 66), rgb(134, 156, 70), rgb(196, 128, 52) }, most = 0.75 },
	haunted = { ground = { rgb(92, 112, 74), rgb(102, 122, 82) }, leaves = { rgb(196, 104, 44), rgb(98, 78, 116), rgb(148, 82, 44) }, most = 0.8 },
	autumn = { ground = { rgb(150, 158, 82), rgb(164, 170, 92) }, leaves = { rgb(218, 116, 44), rgb(196, 72, 40), rgb(232, 172, 70) }, most = 0.85 },
}
-- What each part is, by name.
local KIND: { [string]: "ground" | "leaves" | "path" } = {
	Grass = "ground",
	Rim = "ground",
	Leaves = "leaves",
	LeavesTop = "leaves",
	Bush = "leaves",
	Hedge = "leaves",
	Way = "path",
	Road = "path",
	Path = "path",
	Paving = "path",
	Bridge = "path",
}

local function paint(lobby: Instance, id: string)
	local d = DRESS[id]
	for _, p in lobby:GetDescendants() do
		local kind = if p:IsA("BasePart") then KIND[p.Name] else nil
		if kind and p:IsA("BasePart") then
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
			if kind == "path" then
				-- (Only part of the way: the paving keeps its pattern.)
				p.Color = if d and d.path then was:Lerp(d.path, 0.6) else was
				continue
			end
			-- (Snow is snow: on the ground, and lying on the trees.)
			local snowy = d ~= nil and d.snow == true
			if (kind == "ground" or p.Name == "LeavesTop") and p.Material ~= Enum.Material.SmoothPlastic then
				p.Material = if snowy then Enum.Material.Snow elseif kind == "ground" then Enum.Material.Grass else Enum.Material.LeafyGrass
			end
			local list = if d then (d :: any)[kind] :: { Color3 }? else nil
			if d and d.top and p.Name == "LeavesTop" then
				p.Color = d.top
			elseif not list then
				p.Color = was
			elseif kind == "leaves" then
				-- (One tree, one colour. A hedge goes by where it stands.)
				local spot = p.CFrame.Position
				local tree = p:GetAttribute("Tree")
				if type(tree) ~= "number" then
					tree = math.floor(spot.X / 12 + 0.5) * 7 + math.floor(spot.Z / 12 + 0.5) * 3
				end
				p.Color = was:Lerp(list[(tree :: number) % #list + 1], (d :: Dress).most)
			else
				-- (Light stays light and dark stays dark: the lawn keeps its stripes.)
				p.Color = list[if was == Palette.GrassLight then 2 else 1]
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

-- Strings of lights over every path into the plaza, from lamp to lamp.
local function strings(parent: Instance, season: Seasons.Season)
	for k = 0, Plot.COUNT do
		local c = Plot.around(k * 40, 52)
		for _, s in { -1, 1 } do
			local from, to = c * Vector3.new(s * 8, 11, 0), c * Vector3.new(0, 9.3, 0)
			Kit.block(parent, "Wire", Vector3.new(0.1, 0.1, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), Palette.Slate, { shadow = false })
		end
		for n = -2, 2 do
			local x = n * 2.9
			Kit.ball(parent, "Light", 0.75, c * CF(x, 9 + math.abs(x) * 0.21, 0), if n % 2 == 0 then Palette.Warm else season.glow, { material = Neon, shadow = false })
		end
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
	strings(folder, season)
	Finish.on(folder, "Lobby")
	folder.Parent = lobby
	paint(lobby, season.id)
end

return Festival
