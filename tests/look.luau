-- Not a test: sets something out to be drawn. lune run tests/look.luau <what> <out.json>
-- then: node tools/view/shoot.js <out.json> <textures> <three> <shots.json> <folder>
local Load = require("./load")
local process = require("@lune/process")
local V, CF = Load.Vector3, Load.CFrame
local W = Load.dm:GetService("Workspace")
local Kit = Load.module("src/shared/Kit")
local Palette = Load.module("src/shared/Palette")
local what, out = process.args[1], process.args[2]
local rgb = Load.roblox.Color3.fromRGB
local SHOW = {}
function SHOW.floor(w, d)
	for x = -w, w, 8 do
		for z = -d, d, 8 do
			Kit.block(W, "Floor", V.new(8, 1, 8), CF.new(x, -0.5, z), if (x + z) / 8 % 2 == 0 then Palette.Grass else Palette.GrassLight, { studs = "T", solid = true })
		end
	end
end
function SHOW.cocoons()
	SHOW.floor(32, 16)
	local Cocoon = Load.module("src/shared/Models/Cocoon")
	for k, r in { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" } do
		Cocoon.build(r, CF.new((k - 3.5) * 7, 3.6, 0) * CF.Angles(0, 0.25, 0), W)
	end
end
function SHOW.pets()
	SHOW.floor(40, 24)
	local Pet = Load.module("src/shared/Models/Pet")
	local Pets = Load.module("src/shared/Pets")
	for k, p in Pets.list do
		local row = (k - 1) // 7
		Pet.build(p.id, CF.new(((k - 1) % 7 - 3) * 6.2, 0.05, row * 9 - 3) * CF.Angles(0, 0.3, 0), W)
	end
end
function SHOW.weapons()
	SHOW.floor(24, 16)
	local Weapon = Load.module("src/shared/Models/Weapon")
	for k, w in { "Bat", "Squeaker", "Slap", "Glove", "Pan" } do
		Weapon.build(w, CF.new((k - 3) * 5.4, 1.6, 0) * CF.Angles(0, 0.35, 0), W)
	end
end
function SHOW.icons()
	local Icon = Load.module("src/shared/Models/Icon")
	local names = {}
	for n in Icon.names do table.insert(names, n) end
	table.sort(names)
	Kit.block(W, "Back", V.new(60, 30, 1), CF.new(0, 0, 4), Palette.Deep)
	for k, n in names do
		local f = Load.Instance.new("Folder")
		f.Parent = W
		Icon.build(n, f)
		for _, p in f:GetChildren() do
			p.CFrame = CF.new(((k - 1) % 9 - 4) * -3, 3.6 - (k - 1) // 9 * 3.2, 0) * p.CFrame
		end
	end
end
function SHOW.bots()
	SHOW.floor(24, 16)
	local Bodies = Load.module("src/server/Services/Bodies")
	local Weapon = Load.module("src/shared/Models/Weapon")
	for k = 1, 5 do
		local b = Bodies.bot("b" .. k, "Bot", W, Palette.Team[k])
		Bodies.place(b.model, V.new((k - 3) * 6, 0, 0), V.new(0.4, 0, -1))
		local arm = b.model:FindFirstChild("Right Arm")
		Weapon.build(({ "Bat", "Squeaker", "Slap", "Glove", "Pan" })[k], arm.CFrame * CF.new(0, -1, 0) * CF.Angles(math.rad(-90), 0, 0), W)
	end
end
function SHOW.arena()
	local Room = Load.module("src/shared/Room")
	Load.module("src/server/World/Arena").build(W)
	local Cocoon = Load.module("src/shared/Models/Cocoon")
	for k, at in Room.Spots do
		if k <= 9 then
			Cocoon.build(({ "Mythic", "Epic", "Rare", "Legendary", "Common", "Uncommon", "Common", "Rare", "Common" })[k], CF.new(at + V.new(0, 3.6, 0)), W)
		end
	end
end
function SHOW.base()
	Load.module("src/server/World/Base").build(W, CF.new(), 1)
	Kit.block(W, "Grass", V.new(200, 1, 200), CF.new(0, -0.55, -20), Palette.Grass, { studs = "T" })
	local Plot = Load.module("src/shared/Plot")
	local Pet, Pets = Load.module("src/shared/Models/Pet"), Load.module("src/shared/Pets")
	local Cocoon = Load.module("src/shared/Models/Cocoon")
	for k, at in Plot.Spots do
		if k <= 13 then
			Pet.build(Pets.list[15 - k].id, CF.new(at) * CF.Angles(0, math.pi, 0), W)
		end
	end
	for k, at in Plot.Nests do
		Cocoon.build(({ "Epic", "Mythic", "Rare", "Legendary" })[k], CF.new(at + V.new(0, 5.4, 0)) * CF.Angles(0, math.pi / 2, 0), W)
	end
end
-- The same, a moment after the first nest's cocoon has burst.
function SHOW.reveal()
	SHOW.base()
	local Plot, Pet = Load.module("src/shared/Plot"), Load.module("src/shared/Models/Pet")
	for _, m in W:GetChildren() do
		if m.Name == "Cocoon" and (m.PrimaryPart.CFrame.Position - Plot.Nests[1]).Magnitude < 8 then
			m:Destroy()
		end
	end
	Pet.build("lion", CF.new(Plot.Nests[1] + V.new(0, 2.9, 0)) * CF.Angles(0, math.pi / 2, 0), W)
end
-- A workout on each machine, as Poses moves it.
function SHOW.train()
	SHOW.base()
	local Plot = Load.module("src/shared/Plot")
	local Bodies = Load.module("src/server/Services/Bodies")
	local Poses = Load.module("src/client/Controllers/Poses")
	for k, s in Plot.Stations do
		local b = Bodies.bot("b" .. k, "Bot", W, Palette.Team[k])
		local at, into = Plot.stand(s.kind)
		Bodies.place(b.model, at, into)
		local list = {}
		for _, d in b.model:GetDescendants() do
			if d:IsA("Motor6D") then
				d.Transform = CF.new()
				table.insert(list, d)
			end
		end
		Poses.train(b.model, s.kind, ({ 0.1, 0.45, 0.17, 0.4 })[k])
		-- (The trunk first, then what hangs from it.)
		table.sort(list, function(x, y)
			return x.Part0.Name == "HumanoidRootPart" and y.Part0.Name ~= "HumanoidRootPart"
		end)
		for _, j in list do
			local new = j.Part0.CFrame * j.C0 * j.Transform * j.C1:Inverse()
			local from = j.Part1.CFrame
			for _, d in b.model:GetDescendants() do
				if d:IsA("BasePart") and d ~= j.Part1 and d:FindFirstChildOfClass("Weld") and d:FindFirstChildOfClass("Weld").Part0 == j.Part1 then
					d.CFrame = new * from:Inverse() * d.CFrame
				end
			end
			j.Part1.CFrame = new
		end
	end
end
function SHOW.lobby()
	Load.module("src/server/World/Lobby").build(W)
end
-- The helper robot, and what's in the style shop.
function SHOW.extras()
	SHOW.floor(44, 16)
	local Helper = Load.module("src/shared/Models/Helper")
	local Style = Load.module("src/shared/Models/Style")
	Helper.build(CF.new(-16, 3.2, 0), W)
	local k = 0
	for _, name in { "Skyline", "Ember", "Frost", "Orbit", "Crowned" } do
		local m = Style.build(name, W)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame = CF.new(-9 + k * 6, 3.2, 0) * p.CFrame
			end
		end
		k += 1
	end
end
SHOW[what]()
require("../tools/view/export")(W, { ClockTime = 14, Brightness = 2, Ambient = rgb(92, 86, 120), OutdoorAmbient = rgb(110, 104, 140), ExposureCompensation = 0 }, out)
