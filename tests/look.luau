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
			Kit.block(W, "Floor", V.new(8, 1, 8), CF.new(x, -0.5, z), Palette.shade(Palette.wheel((x + z) / 90), 0.5 + ((x + z) / 8 % 2) * 0.08), { studs = "T", solid = true })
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
		local b = Bodies.bot("b" .. k, "Bot", W, Palette.Rainbow[k * 2 - 1])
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
SHOW[what]()
require("../tools/view/export")(W, { ClockTime = 14, Brightness = 2, Ambient = rgb(92, 86, 120), OutdoorAmbient = rgb(110, 104, 140), ExposureCompensation = 0 }, out)
