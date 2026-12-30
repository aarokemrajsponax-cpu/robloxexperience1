-- What the world is made of: real materials on everything, and nothing about where you can stand changed by it.
local Load = require("./load")
local check = Load.check
local W = Load.dm:GetService("Workspace")
local Lighting = Load.dm:GetService("Lighting")
local Room, Finish = Load.module("src/shared/Room"), Load.module("src/shared/Finish")
local M = Load.roblox.Enum.Material
local Instance, Vector3 = Load.Instance, Load.Vector3

-- How much of what's drawn there is still plain plastic (by how big its biggest side is; things afloat don't count).
local AFLOAT = { Cloud = true, Sea = true, Foam = true, Petal = true, Water = true, Mist = true, WorldRing = true, World = true, WorldBand = true, Cell = true, Vein = true }
local function plain(place)
	local plastic, all, studs, thin = 0, 0, 0, 0
	for _, p in place:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.6 and not AFLOAT[p.Name] then
			local a, b, c = p.Size.X, p.Size.Y, p.Size.Z
			local side = math.max(a * b, b * c, a * c)
			all += side
			if p.Material == M.SmoothPlastic and p.Reflectance < 0.15 then
				plastic += side
			elseif p.Material ~= M.SmoothPlastic and p:FindFirstChild("Studs") then
				studs += 1
			end
			if p.Color.R ~= p.Color.R or p.Color.R > 1 or p.Color.G > 1 or p.Color.B > 1 then
				thin += 1
			end
		end
	end
	return plastic / all, studs, thin
end
-- Everything about a place that matters to somebody walking in it.
local function shape(place)
	local list = {}
	for _, p in place:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(list, string.format("%s %s %.2f %.2f %.2f %.2f %.2f %.2f", p.Name, tostring(p.CanCollide), p.Size.X, p.Size.Y, p.Size.Z, p.CFrame.X, p.CFrame.Y, p.CFrame.Z))
		end
	end
	table.sort(list)
	return table.concat(list, "\n"), #list
end

local Arena, Lobby, Realm = Load.module("src/server/World/Arena"), Load.module("src/server/World/Lobby"), Load.module("src/server/World/Realm")
local on = Finish.on
Finish.on = function() return 0 end
local bare = {}
for _, name in Room.ORDER do
	Room.use(name)
	local f = Instance.new("Folder")
	Load.module("src/server/World/Maps/" .. name).build(f)
	bare[name] = shape(f)
end
Finish.on = on
for _, name in Room.ORDER do
	Room.use(name)
	local f = Instance.new("Folder")
	Load.module("src/server/World/Maps/" .. name).build(f)
	local count = Finish.on(f, name)
	local after = shape(f)
	check(name .. ": the same place to walk in, whatever it's made of", after == bare[name] and count > 300, count)
	local much, studs, wrong = plain(f)
	check("...most of it isn't plastic any more", much < 0.2, string.format("%.0f%% is", much * 100))
	check("...no plastic studs on stone, and every colour a real one", studs == 0 and wrong == 0, studs .. ", " .. wrong)
end
Room.use("Garden")
local lobby, realm = Lobby.build(W), Realm.build(W)
for name, place in { island = lobby, Domain = realm } do
	local much, studs, wrong = plain(place)
	check("the " .. name .. ": most of it isn't plastic either", much < 0.25 and studs == 0 and wrong == 0, string.format("%.0f%% is", much * 100))
end
local floor, dark = nil, nil
for _, p in lobby:GetDescendants() do
	if p:IsA("BasePart") and p.Name == "Plaza" then
		floor = p
	elseif p:IsA("BasePart") and p.Name == "Lining" then
		dark = p
	end
end
check("the square is polished marble, and shows the sky", floor.Material == M.Marble and floor.Reflectance >= 0.15)
check("a base is dark inside, so what's in it stands out", dark.Color.R * 0.3 + dark.Color.G * 0.59 + dark.Color.B * 0.11 < 0.34)
local goods = 0
for _, m in lobby:GetDescendants() do
	if string.sub(m.Name, 1, 5) == "Goods" then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Material ~= M.SmoothPlastic and p.Material ~= M.Neon and p.Material ~= M.Glass then
				goods += 1
			end
		end
	end
end
check("what's on the counters is left as it's sold", goods == 0, goods)

-- A season paints the island. The square stays dark marble, snow is snow, and it all goes back.
do
	local Seasons, Festival = Load.module("src/shared/Seasons"), Load.module("src/server/World/Festival")
	local grass, tree, way = nil, nil, nil
	for _, p in lobby:GetDescendants() do
		if p:IsA("BasePart") then
			if p.Name == "Grass" and p.Material == M.Grass then grass = grass or p end
			if p.Name == "LeavesTop" then tree = tree or p end
			if p.Name == "Way" or p.Name == "Road" then way = way or p end
		end
	end
	local was = { floor.Color, grass.Color, tree.Color, way.Color }
	Festival.set(lobby, Seasons.byId.winter)
	check("in winter: the square's the same dark marble", floor.Color == was[1] and floor.Material == M.Marble)
	check("...and there's snow on the ground and on the trees", grass.Material == M.Snow and tree.Material == M.Snow and grass.Color.R > 0.85)
	local much, studs = plain(lobby.Festival)
	check("...and what the season brings isn't plastic", much < 0.35 and studs == 0, string.format("%.0f%% is", much * 100))
	Festival.set(lobby, Seasons.byId.summer or { id = "none", colour = was[1], glow = was[1], name = "None", pet = "bunny", cocoon = "Common", style = "Crown", top = "Star" })
	check("...and it all goes again", grass.Material == M.Grass and tree.Material == M.LeafyGrass and grass.Color == was[2] and tree.Color == was[3] and way.Color == was[4])
end

-- A nest that can be opened stands in a pillar of light; one that can't, doesn't.
do
	local RS = Load.dm:GetService("ReplicatedStorage")
	local HomeView, Plot = Load.module("src/client/Views/HomeView"), Load.module("src/shared/Plot")
	local shelf = RS:FindFirstChild("Homes") or Instance.new("Folder")
	shelf.Name, shelf.Parent = "Homes", RS
	local data = Instance.new("Folder")
	data.Name = "Home1"
	data:SetAttribute("Owner", 1)
	data:SetAttribute("Nests", "1:Rare:100:60,2:Epic:500:400")
	data.Parent = shelf
	local eye = Plot.frame(1) * Vector3.new(0, 6, -40)
	local function pillars()
		local n, at = 0, nil
		for _, p in W.HomeModels:GetChildren() do
			if p.Name == "Shaft" then
				n, at = n + 1, p.CFrame.Position
			end
		end
		return n, at
	end
	HomeView.step(1, 90, eye, 1, 0, nil)
	check("a nest still closed has no pillar of light", pillars() == 0)
	HomeView.step(2, 101, eye, 1, 0, nil)
	local n, at = pillars()
	check("...the moment it can be opened, it has, on that nest", n == 1 and (at - Plot.frame(1) * Plot.Nests[1]).Magnitude < 4, n)
	data:SetAttribute("Nests", "2:Epic:500:400")
	HomeView.step(3, 102, eye, 1, 0, nil)
	check("...and it goes with the cocoon", pillars() == 0)
end

-- Vespera's wings fill with light while something's coming, and it goes out of them once it has landed.
do
	local MonarchView = Load.module("src/client/Views/MonarchView")
	local court, mark = Instance.new("Folder"), Instance.new("Part")
	court.Name, mark.Name, mark.Parent, court.Parent = "Court", "Vespera", court, W
	local now = Load.clock
	local function wings()
		local lit, all = 0, 0
		for _, p in MonarchView.model():GetDescendants() do
			if p.Name == "Cell" then
				all += 1
				lit += if p.Material == M.Neon then 1 else 0
			end
		end
		return lit / all
	end
	local function moon()
		return MonarchView.model().Shaft.Light1.Enabled
	end
	MonarchView.step(now, 0.03)
	check("her wings are dark while she's only watching", wings() == 0 and not moon())
	MonarchView.act("Petals", 1)
	MonarchView.step(now + 0.3, 0.03)
	local early = wings()
	MonarchView.step(now + 0.97, 0.03)
	check("...they light up as an attack is about to land, not before", early == 0 and wings() == 1, early .. " " .. wings())
	MonarchView.step(now + 1.8, 0.03)
	check("...and they're dark again after", wings() == 0)
	MonarchView.act("Transform", 2)
	MonarchView.step(Load.clock + 0.5, 0.03)
	check("the moon's on her while she changes", moon())
	MonarchView.clear()
end

-- The light: asked for in a way that can't stop the game starting where there's no such thing.
local Sky = Load.module("src/server/World/Sky")
Sky.set()
Sky.sea(Vector3.zero, 100)
check("the light's set, bloom and sun and all", Lighting:FindFirstChildOfClass("BloomEffect") ~= nil and Lighting:FindFirstChildOfClass("SunRaysEffect") ~= nil and Lighting.EnvironmentSpecularScale == 1)
Load.done()
