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
	SHOW.floor(48, 16)
	local Cocoon = Load.module("src/shared/Models/Cocoon")
	for k, r in { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Celestial", "Secret", "Ethereal", "Blessed" } do
		Cocoon.build(r, CF.new((k - 5.5) * 7.4, 3.6, 0) * CF.Angles(0, 0.25, 0), W)
	end
end
function SHOW.limited()
	SHOW.floor(48, 32)
	local Cocoon = Load.module("src/shared/Models/Cocoon")
	for k, s in Load.module("src/shared/SeasonList") do
		local row = (k - 1) // 7
		Cocoon.build(s.cocoon, CF.new(((k - 1) % 7 - 3 + row * 0.5) * 7.4, 3.6 + row * 4.4, row * 8) * CF.Angles(0, 0.25, 0), W)
	end
end
function SHOW.pets()
	SHOW.floor(56, 40)
	local Pet = Load.module("src/shared/Models/Pet")
	local Pets = Load.module("src/shared/Pets")
	for k, p in Pets.list do
		local row = (k - 1) // 8
		Pet.build(p.id, CF.new(((k - 1) % 8 - 3.5) * 7.4, if p.look.float then 0.85 else 0.05, row * 10 - 12) * CF.Angles(0, 0.35, 0), W)
	end
end
-- The finer ones, far enough apart to look at one at a time.
function SHOW.rares()
	local Pet = Load.module("src/shared/Models/Pet")
	local Pets = Load.module("src/shared/Pets")
	local k = 0
	for _, p in Pets.list do
		if Pets.show(p.id) >= 1 then
			Kit.block(W, "Floor", V.new(18, 1, 18), CF.new(k * 20, -0.5, 0), Palette.SlateLight, { studs = "T" })
			Kit.block(W, "Back", V.new(18, 16, 1), CF.new(k * 20, 7, 9), Palette.Deep)
			Pet.build(p.id, CF.new(k * 20, if p.look.float then 0.85 else 0.05, 0) * CF.Angles(0, 0.4, 0), W)
			k += 1
		end
	end
end
-- Every pet, one at a time.
function SHOW.zoo()
	local Pet = Load.module("src/shared/Models/Pet")
	for k, p in Load.module("src/shared/Pets").list do
		Kit.block(W, "Floor", V.new(18, 1, 18), CF.new(k * 20, -0.5, 0), Palette.SlateLight, { studs = "T" })
		Kit.block(W, "Back", V.new(18, 20, 1), CF.new(k * 20, 9, 9), Palette.Slate)
		Pet.build(p.id, CF.new(k * 20, if p.look.float then 0.85 else 0.05, 0) * CF.Angles(0, 0.4, 0), W)
	end
end
-- Some pets, or all of them (LOOK_PETS="fox stag"), in a cell 20 wide each, by daylight. LOOK_FINISH: Gold or
-- Starlit. LOOK_BLACK: only their shapes, without what goes round them, to tell them apart by. LOOK_JOY
-- (0 at rest, 0.7 running, 1 delighted): each as PetView moves it, a twelfth of a second on from the one before.
function SHOW.menagerie()
	local Pet, Pets = Load.module("src/shared/Models/Pet"), Load.module("src/shared/Pets")
	local black, finish, joy = process.env.LOOK_BLACK, process.env.LOOK_FINISH, tonumber(process.env.LOOK_JOY or "")
	local ids = {}
	for id in string.gmatch(process.env.LOOK_PETS or "", "%a+") do
		table.insert(ids, id)
	end
	if #ids == 0 then
		for _, p in Pets.list do
			table.insert(ids, p.id)
		end
	end
	for k, id in ids do
		if black then
			Kit.block(W, "Back", V.new(19.9, 24, 1), CF.new(k * 20, 6, 9), Palette.White, { material = Load.roblox.Enum.Material.Neon })
		else
			Kit.cylinder(W, "Stand", 4.4, 0.6, CF.new(k * 20, -0.3, 0), Palette.SlateLight)
			Kit.block(W, "Floor", V.new(20, 1, 18), CF.new(k * 20, -1.1, 0), Palette.Floor)
			Kit.block(W, "Back", V.new(20, 24, 1), CF.new(k * 20, 6, 9), Palette.Lining)
			Kit.block(W, "Side", V.new(1, 24, 20), CF.new(k * 20 + 9, 6, 0), Palette.Lining)
		end
		if joy then
			local PetView = Load.module("src/client/Views/PetView")
			local view = PetView.make(id, W, finish)
			view.seed = 0
			for n = 0, 60 do
				PetView.pose(view, CF.new(k * 20, 0, 0), 2 + k / 12 + (n - 60) / 60, joy)
			end
			-- (Nothing here works the welds, so they're worked out by hand: the root's first.)
			for pass = 1, 2 do
				for _, w in view.model:GetDescendants() do
					if w:IsA("Weld") and (w.Part0 == view.rig.root) == (pass == 1) then
						w.Part1.CFrame = w.Part0.CFrame * w.C0 * w.C1:Inverse()
					end
				end
			end
			continue
		end
		local b = Pet.build(id, CF.new(k * 20, if Pets.byId[id].look.float then 0.85 else 0, 0), W, finish)
		if black then
			for name, j in b.joints do
				for _, limb in j.limbs do
					if name == "aura" or name == "ring" or name == "orbit" or name == "rays" or (name == "halo" and id ~= "lamb") then
						limb.part:Destroy()
					else
						limb.part.Color, limb.part.Material, limb.part.Transparency, limb.part.Reflectance = rgb(0, 0, 0), Load.roblox.Enum.Material.Slate, 0, 0
					end
				end
			end
		end
	end
end
-- Everything that's a thing of its own, each alone in a cell 40 wide, facing -Z, standing at the middle of it:
-- cocoons at z 0, pets at 100, weapons at 200. (For tools/art: the pictures the game is sold with.)
function SHOW.kit()
	local Cocoon, Pet, Weapon = Load.module("src/shared/Models/Cocoon"), Load.module("src/shared/Models/Pet"), Load.module("src/shared/Models/Weapon")
	local stdio = require("@lune/stdio")
	local list = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Celestial", "Dusk", "Secret", "Ethereal", "Blessed" }
	for _, s in Load.module("src/shared/SeasonList") do
		table.insert(list, s.cocoon)
	end
	for k, r in list do
		Cocoon.build(r, CF.new(k * 40, 0, 0), W)
		stdio.ewrite("cocoon " .. k .. " " .. r .. "\n")
	end
	for k, p in Load.module("src/shared/Pets").list do
		Pet.build(p.id, CF.new(k * 40, 0, 100), W)
		stdio.ewrite("pet " .. k .. " " .. p.id .. "\n")
	end
	for k, w in { "Bat", "Hammer", "Moon", "Storm" } do
		if Load.module("src/shared/Config").Weapons[w] then
			Weapon.build(w, CF.new(k * 40, 0, 200), W)
			stdio.ewrite("weapon " .. k .. " " .. w .. "\n")
		end
	end
	for k, name in { "Time", "Grab", "Star", "Crown" } do
		local f = Load.Instance.new("Folder")
		f.Parent = W
		Load.module("src/shared/Models/Icon").build(name, f)
		for _, p in f:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame = CF.new(k * 40, 0, 300) * p.CFrame
			end
		end
		stdio.ewrite("icon " .. k .. " " .. name .. "\n")
	end
	for k, id in { "fox", "lion" } do
		Pet.build(id, CF.new(k * 40, 0, 400), W, "Gold")
		stdio.ewrite("golden " .. k .. " " .. id .. "\n")
	end
end
-- What's in the thumbnails (tools/art/scenes), caught in the middle of moving: each alone in a cell 40 wide.
function SHOW.thumbs()
	local Pet, Bandit, Weapon = Load.module("src/shared/Models/Pet"), Load.module("src/shared/Models/Bandit"), Load.module("src/shared/Models/Weapon")
	local stdio = require("@lune/stdio")
	local A, n, ARM = CF.Angles, 0, 2.3
	local function cell(kind, name)
		n += 1
		stdio.ewrite(kind .. " " .. n .. " " .. name .. "\n")
		return CF.new(n * 40, 0, 0)
	end
	-- Bandit: flat out with something over his head; and with his arms down, as he stands about.
	for _, how in { "run", "stand" } do
		local at = cell("bandit", how)
		local b = Pet.build("raccoon", at, W)
		local _, _ = Bandit.wear(b.model, at, 1)
		if how == "run" then
			Pet.pose(b, at, { legBL = A(-1.25, 0, 0), legBR = A(1.1, 0, 0), armL = A(0, 0, ARM), armR = A(0, 0, -ARM), tail = A(0.25, 0.3, 0) })
			Bandit.streamer(b.model, at * CF.new(0.6, 1.82, 0.6) * A(0, -0.45, 0.30), 3.6, 0.95)
			Bandit.streamer(b.model, at * CF.new(0.5, 1.7, 0.6) * A(0, -0.7, -0.02), 2.7, 0.75)
		end
	end
	-- Pets running at you: corner to corner, or bounding, wings wide.
	for k, id in { "lion", "tiger", "dragon", "unicorn", "penguin", "pup", "panda", "axolotl", "fox", "kraken", "phoenix", "wolf", "bunny", "redpanda", "kitsune", "griffin", "piglet", "duck", "hamster", "koala" } do
		local at = cell("run", id)
		local b = Pet.build(id, at, W)
		local s = if k % 2 == 0 then 1 else -1
		Pet.pose(b, at, {
			legFL = A(-0.62 * s, 0, 0), legBR = A(-0.55 * s, 0, 0), legFR = A(0.62 * s, 0, 0), legBL = A(0.55 * s, 0, 0),
			armL = A(-0.9 * s, 0, 0.2), armR = A(0.9 * s, 0, -0.2), tail = A(0.2, 0.25 * s, 0),
			wingL = A(0, 0, -0.45), wingR = A(0, 0, 0.45), earL = A(0.15, 0, 0.12), earR = A(0.15, 0, -0.12),
		})
	end
	for _, w in { "Bat", "Pan", "Trout", "Squeaker", "Pillow", "Slap", "Lolly", "Glove", "Anchor", "Moon", "Storm", "Loot" } do
		Weapon.build(w, cell("weapon", w), W)
	end
	for _, id in { "lion", "dragon", "fox" } do
		Pet.build(id, cell("golden", id), W, "Gold")
	end
	for _, name in { "Coin", "Crown", "Star" } do
		local f = Load.Instance.new("Folder")
		f.Parent = W
		local at = cell("icon", name)
		Load.module("src/shared/Models/Icon").build(name, f)
		for _, p in f:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame = at * p.CFrame
			end
		end
	end
end
-- Everything on the picture sheets (Shared/Art), each alone in a cell 40 wide. (For tools/art/scenes/sheets.py.)
function SHOW.sheet()
	local Models = "src/shared/Models/"
	local Cocoon, Pet, Weapon, Icon, Style = Load.module(Models .. "Cocoon"), Load.module(Models .. "Pet"), Load.module(Models .. "Weapon"), Load.module(Models .. "Icon"), Load.module(Models .. "Style")
	local Wings, Config = Load.module(Models .. "Wings"), Load.module("src/shared/Config")
	local stdio = require("@lune/stdio")
	local k = 0
	for _, sheet in Load.module("src/shared/Art").sheets do
		for _, name in sheet.names do
			local kind, what_ = string.match(name, "(%a+) (%a+)")
			if not kind then
				continue
			end
			k += 1
			local at = CF.new(k * 40, 0, 0)
			local f = Load.Instance.new("Folder")
			f.Parent = W
			local s = Config.Styles[what_]
			if kind == "icon" then
				Icon.build(what_, f)
			elseif kind == "weapon" then
				Weapon.build(what_, CF.new(), f)
			elseif kind == "cocoon" then
				Cocoon.build(what_, CF.new(), f)
			elseif kind == "pet" then
				Pet.build(what_, CF.new(), f)
			elseif kind == "style" then
				continue -- (drawn by the script itself)
			elseif Style.pieces[what_] then
				Style.pieces[what_](f, CF.new(), s.colour, s.to)
			elseif what_ == "Orbit" then
				Kit.block(f, "Shard", V.new(0.5, 0.5, 0.5), CF.Angles(0.8, 0.6, 0.6), s.colour, { material = Load.roblox.Enum.Material.Neon })
				Kit.block(f, "Shard", V.new(0.3, 1.1, 0.3), CF.Angles(0.2, 0.4, 0.2), s.to, { shine = 0.1 })
			elseif what_ == "Motes" then
				Kit.block(f, "Mote", V.new(0.5, 0.5, 0.5), CF.Angles(0.6, 0.7, 0.3), Palette.White, { material = Load.roblox.Enum.Material.Neon })
			elseif what_ == "Halo" then
				Style.halo(f, CF.new(), s.colour)
			elseif what_ == "Crowned" then
				Style.crown(f, CF.new() * CF.Angles(-0.16, 0.3, 0), 1.7)
			elseif what_ == "VesperaCrown" then
				Style.monarch(f, CF.new() * CF.Angles(-0.1, 0.3, 0), 2.1)
			elseif what_ == "MonarchWings" then
				for _, x in { -1, 1 } do
					Wings.side(f, CF.new(x * 0.2, 0, 0) * CF.Angles(0, x * -0.12, 0), x, 3.3, Wings.Vespera, 2)
				end
			end
			for _, p in f:GetDescendants() do
				if p:IsA("BasePart") then
					p.CFrame = at * p.CFrame
				end
			end
			stdio.ewrite(k .. " " .. name .. "\n")
		end
	end
end
-- Every cocoon, one at a time.
function SHOW.gems()
	local Cocoon = Load.module("src/shared/Models/Cocoon")
	local list = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Celestial", "Secret", "Ethereal", "Blessed", "Dusk" }
	for _, s in Load.module("src/shared/SeasonList") do
		table.insert(list, s.cocoon)
	end
	for k, r in list do
		Kit.block(W, "Floor", V.new(18, 1, 18), CF.new(k * 20, -0.5, 0), Palette.SlateLight, { studs = "T" })
		Kit.block(W, "Back", V.new(18, 20, 1), CF.new(k * 20, 9, 9), Palette.Slate)
		Cocoon.build(r, CF.new(k * 20, 3.8, 0) * CF.Angles(0, 0.25, 0), W)
	end
end
-- The grandest six, two rows: from the front, and turned a third of the way round.
function SHOW.grand()
	SHOW.floor(48, 40)
	local Cocoon = Load.module("src/shared/Models/Cocoon")
	for k, r in { "Legendary", "Mythic", "Celestial", "Secret", "Ethereal", "Blessed" } do
		for row = 0, 1 do
			Cocoon.build(r, CF.new((3.5 - k) * 11, 3.6, row * 24) * CF.Angles(0, 0.3 + row * 2.1, 0), W)
		end
	end
end
-- What's sold for Robux, one to a picture (tools/art/products.py puts each on its background).
function SHOW.products()
	local Bodies = Load.module("src/server/Services/Bodies")
	local Weapon, Style = Load.module("src/shared/Models/Weapon"), Load.module("src/shared/Models/Style")
	local Cocoon, Config = Load.module("src/shared/Models/Cocoon"), Load.module("src/shared/Config")
	local NEON = Load.roblox.Enum.Material.Neon
	local rad, RGB = math.rad, Load.roblox.Color3.fromRGB
	local function at(k)
		return CF.new(k * 60, 0, 0)
	end
	local function person(k, colour, look, pose)
		local b = Bodies.bot("p" .. k, "Bot", W, colour)
		Bodies.place(b.model, V.new(k * 60, 0, 0), look or V.new(0.35, 0, -1))
		for name, turn in pose or {} do
			local p = b.model:FindFirstChild(name)
			-- (Turned about its top: a shoulder, a hip.)
			p.CFrame = p.CFrame * CF.new(0, 1, 0) * turn * CF.new(0, -1, 0)
		end
		return b.model
	end
	-- A path of thin plates through some points: a trail, an arc.
	local function ribbon(points, wide, thick, colour, look)
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local t = (i - 1) / (#points - 2)
			Kit.block(W, "Ribbon", V.new(thick, wide(t), (b - a).Magnitude * 1.12), CF.lookAt((a + b) / 2, b), colour(t), look(t))
		end
	end
	-- 1, 2: the weapons.
	Weapon.build("Moon", at(1) * CF.new(1.0, 1.1, 0) * CF.Angles(0, rad(74), 0) * CF.Angles(rad(-38), 0, 0), W)
	Weapon.build("Storm", at(2) * CF.new(1.0, 0.7, 0) * CF.Angles(0, rad(52), 0) * CF.Angles(rad(-32), 0, 0), W)
	-- 3: the bodyguard.
	Load.module("src/shared/Models/Guard").build(at(3) * CF.new(0, 3.4, 0) * CF.Angles(0, 0.4, 0), W)
	-- 4: somebody coming apart in squares.
	person(4, Palette.Team[1], V.new(0.4, 0, -1), { ["Right Arm"] = CF.Angles(rad(100), 0, rad(20)), ["Left Arm"] = CF.Angles(rad(-30), 0, rad(-24)) })
	for k = 0, 25 do
		local x, y, z = math.sin(k * 12.9) , math.sin(k * 7.7 + 1), math.sin(k * 4.3 + 2)
		local c = if k % 3 == 0 then Palette.White elseif k % 3 == 1 then Palette.Violet else RGB(110, 236, 226)
		Kit.block(W, "Bit", V.new(0.3 + math.abs(z) * 0.9, 0.24, 0.24), at(4) * CF.new(x * 2.6 + (if x > 0 then 0.7 else -0.7), 3 + y * 3, z * 1.2), c, { material = NEON })
	end
	-- 5: somebody in a block of ice.
	person(5, Palette.Team[4], V.new(0.3, 0, -1), { ["Right Arm"] = CF.Angles(rad(150), 0, rad(14)), ["Left Arm"] = CF.Angles(rad(40), 0, rad(-20)) })
	Load.server = false
	Load.module("src/client/Views/AbilityView").ice(at(5) * CF.new(0, 3.3, 0) * CF.Angles(0, 0.2, 0.03)).Parent = W
	Load.server = true
	-- 6, 7: a stopwatch, and five.
	local function watch(cf, size)
		local gold, pale = { shine = 0.18 }, RGB(255, 232, 170)
		local flat = CF.Angles(rad(90), 0, 0)
		local function disc(name, across, deep, z, colour, look)
			Kit.cylinder(W, name, across * size, deep * size, cf * CF.new(0, 0, z * size) * flat, colour, look)
		end
		disc("Case", 5.2, 1.0, 0, Palette.Gold, gold)
		disc("Case", 4.9, 1.16, 0, pale, gold)
		disc("Face", 4.3, 0.1, -0.6, RGB(250, 248, 242))
		-- (Half a minute of it, in green.)
		for i = 0, 29 do
			local a = rad(i * 6 + 3)
			Kit.block(W, "Green", V.new(0.2, 1.72, 0.06) * size, cf * CF.Angles(0, 0, a) * CF.new(0, 1.0 * size, -0.66 * size), if i % 2 == 0 then RGB(92, 206, 116) else RGB(80, 194, 104), { shadow = false })
		end
		for i = 0, 11 do
			Kit.block(W, "Tick", V.new(if i % 3 == 0 then 0.22 else 0.12, if i % 3 == 0 then 0.44 else 0.26, 0.08) * size, cf * CF.Angles(0, 0, rad(i * 30)) * CF.new(0, 1.8 * size, -0.7 * size), Palette.Slate, { shadow = false })
		end
		Kit.block(W, "Hand", V.new(0.2, 1.75, 0.1) * size, cf * CF.new(0, 0.7 * size, -0.76 * size), Palette.Ink, { shadow = false })
		Kit.block(W, "Hand", V.new(0.15, 2.05, 0.1) * size, cf * CF.Angles(0, 0, rad(180)) * CF.new(0, 0.75 * size, -0.82 * size), Palette.Red, { shadow = false })
		disc("Pin", 0.5, 0.2, -0.82, Palette.Gold, gold)
		Kit.cylinder(W, "Neck", 0.8 * size, 0.7 * size, cf * CF.new(0, 2.8 * size, 0), Palette.Gold, gold)
		Kit.cylinder(W, "Crown", 1.3 * size, 0.6 * size, cf * CF.new(0, 3.3 * size, 0), pale, gold)
		for _, s in { -1, 1 } do
			local side = cf * CF.Angles(0, 0, rad(s * 38))
			Kit.cylinder(W, "Stud", 0.55 * size, 0.6 * size, side * CF.new(0, 2.85 * size, 0), Palette.Gold, gold)
			Kit.cylinder(W, "Stud", 0.85 * size, 0.34 * size, side * CF.new(0, 3.2 * size, 0), Palette.Purple, gold)
		end
	end
	watch(at(6) * CF.new(0, 3, 0) * CF.Angles(0, 0.22, 0) * CF.Angles(0, 0, 0.1), 1.08)
	for i, p in { { -2.3, 4.5, 2.6, 0.3 }, { 2.3, 4.6, 2.6, -0.3 }, { -2.9, 1.6, 1.4, 0.16 }, { 2.9, 1.6, 1.4, -0.16 }, { 0, 2.7, -0.6, 0.06 } } do
		watch(at(7) * CF.new(p[1], p[2], p[3]) * CF.Angles(0, 0.16, 0) * CF.Angles(0, 0, p[4]), if i == 5 then 0.8 else 0.58)
	end
	-- 8: the four seasons round somebody.
	person(8, Palette.Team[2], V.new(0.25, 0, -1), { ["Right Arm"] = CF.Angles(rad(140), 0, rad(30)), ["Left Arm"] = CF.Angles(rad(140), 0, rad(-30)) })
	for i, s in { { "crystal", -3.0, 4.5, RGB(170, 226, 255) }, { "flower", 3.0, 4.5, RGB(255, 214, 226) }, { "sun", 3.1, 0.5, RGB(255, 226, 120) }, { "leaf", -3.1, 0.4, RGB(255, 206, 120) } } do
		Cocoon.sign(s[1], W, at(8) * CF.new(-s[2], s[3], -0.6) * CF.Angles(rad(-8), 0, rad(i % 2 * 12 - 6)) * CF.new(0, 0, 0), s[4])
	end
	for _, c in { { 4.6, 0.1, RGB(255, 214, 130) }, { 5.3, 0.07, Palette.White } } do
		Kit.ring(W, "Ring", c[1], 0.12, 0.08, at(8) * CF.new(0, c[2], 0), { c[3] }, 34, { material = NEON })
	end
	-- 9: running, with velvet streaming out behind.
	local velvet = Config.Styles.Velvet
	person(9, Palette.Team[3] , V.new(1, 0, -0.55), { ["Right Arm"] = CF.Angles(rad(-55), 0, 0), ["Left Arm"] = CF.Angles(rad(55), 0, 0), ["Right Leg"] = CF.Angles(rad(48), 0, 0), ["Left Leg"] = CF.Angles(rad(-48), 0, 0) })
	local way = V.new(1, 0, -0.55).Unit
	local points = {}
	for i = 0, 44 do
		local t = i / 44
		table.insert(points, V.new(9 * 60, 3.0 + math.sin(t * 6.4) * 1.1 * t + t * 1.3, 0) - way * (0.7 + t * 8.4) + V.new(0, 0, math.sin(t * 5) * 0.8 * t))
	end
	ribbon(points, function(t) return 3 * (1 - t * t) + 0.1 end, 0.1, function(t) return velvet.colour:Lerp(velvet.to, math.min(1, t * 1.7)) end, function(t) return { shine = 0.05 } end)
	for _, side in { -1, 1 } do
		local edge = {}
		for i, p in points do
			local t = (i - 1) / 44
			table.insert(edge, p + V.new(0, side * (1.5 * (1 - t * t) + 0.05), 0))
		end
		ribbon(edge, function() return 0.13 end, 0.16, function() return Palette.Gold end, function() return { shine = 0.2 } end)
	end
	-- 10: emeralds circling somebody.
	local green = Config.Styles.Emerald
	person(10, Palette.Team[2], V.new(0.3, 0, -1), { ["Right Arm"] = CF.Angles(rad(0), 0, rad(16)), ["Left Arm"] = CF.Angles(rad(0), 0, rad(-16)) })
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2 + 0.55
		local p = Load.Instance.new("Folder")
		p.Parent = W
		Style.pieces.Emerald(p, CF.new(), green.colour, green.to)
		local to = at(10) * CF.new(math.sin(a) * 3.0, 3.1 + math.sin(i * 2.2) * 1.5, -math.cos(a) * 2.6) * CF.Angles(0, math.sin(a) * -0.5, math.sin(i) * 0.3)
		for _, d in p:GetChildren() do
			d.Size *= 2.0
			d.CFrame = to * (d.CFrame + d.CFrame.Position)
		end
	end
	-- 11: a cocoon bursting open, struck by a bolt.
	Cocoon.build("Epic", at(11) * CF.new(0, 3.1, 0) * CF.Angles(0, 0.25, 0.08), W)
	do
		local slab = CF.Angles(0, rad(90), 0)
		for _, layer in { { 0.64, -4.4, Palette.Yellow } } do
			local s, bolt = layer[1], at(11) * CF.new(0.1, 2.9, layer[2]) * CF.Angles(0, 0.35, -0.12)
			local look = { shine = 0.1, shadow = false }
			Kit.wedge(W, "Bolt", V.new(0.7, 2.7, 1.8) * s, bolt * CF.new(0.2 * s, 1.24 * s, 0) * slab, layer[3], look)
			Kit.wedge(W, "Bolt", V.new(0.7, 2.7, 1.8) * s, bolt * CF.new(-0.2 * s, -1.24 * s, 0) * CF.Angles(0, 0, rad(180)) * slab, layer[3], look)
			Kit.block(W, "Bolt", V.new(2.2, 0.5, 0.7) * s, bolt, layer[3], look)
		end
	end
	-- 14: a storm cloud with a bolt through it, and two great cocoons coming down out of it.
	do
		local sky = at(14)
		for i, b in { { 0, 5.5, 0, 3.6 }, { -2.1, 5.1, 0.1, 2.7 }, { 2.1, 5.2, 0.1, 2.8 }, { -1.0, 6.3, 0.4, 2.6 }, { 1.2, 6.5, 0.4, 2.5 }, { -3.3, 4.8, 0.2, 1.7 }, { 3.3, 4.9, 0.2, 1.8 } } do
			Kit.ball(W, "Cloud", b[4], sky * CF.new(b[1], b[2], b[3]), if i % 2 == 0 then RGB(196, 212, 248) else RGB(224, 234, 255), { shine = 0.02 })
		end
		local slab, bolt = CF.Angles(0, rad(90), 0), sky * CF.new(0.05, 2.1, -1.9) * CF.Angles(0, 0.3, -0.1)
		local s, look = 0.8, { material = NEON, shadow = false }
		Kit.wedge(W, "Bolt", V.new(0.7, 2.7, 1.8) * s, bolt * CF.new(0.2 * s, 1.24 * s, 0) * slab, RGB(255, 208, 40), look)
		Kit.wedge(W, "Bolt", V.new(0.7, 2.7, 1.8) * s, bolt * CF.new(-0.2 * s, -1.24 * s, 0) * CF.Angles(0, 0, rad(180)) * slab, RGB(255, 208, 40), look)
		Kit.block(W, "Bolt", V.new(2.2, 0.5, 0.7) * s, bolt, RGB(255, 208, 40), look)
		for k, rarity in { "Legendary", "Epic" } do
			local side = if k == 1 then -1 else 1
			local f = Load.Instance.new("Folder")
			f.Parent = W
			Cocoon.build(rarity, CF.new(), f)
			for _, p in f:GetDescendants() do
				if p:IsA("BasePart") then
					local c = p.CFrame
					p.Size *= 0.74
					p.CFrame = sky * CF.new(side * 2.1, 1.75 - (k - 1) * 0.35, -0.5) * CF.Angles(0, side * -0.2, side * -0.2) * CF.new(c.Position * 0.74) * c.Rotation
				end
			end
		end
	end
	-- 13: the raccoon, his loot and his scarf.
	Load.module("src/shared/Models/Bandit").show(W, at(13) * CF.Angles(0, 0.12, 0), true)
	-- 12: a pup with its paws out, and the money coming to it by itself.
	do
		local Pet, Icon = Load.module("src/shared/Models/Pet"), Load.module("src/shared/Models/Icon")
		local pup = Load.Instance.new("Folder")
		pup.Parent = W
		Pet.build("pup", at(12) * CF.new(0, 0, 0) * CF.Angles(0, 0.12, 0), pup)
		for k = 0, 8 do
			local a = k / 9 * math.pi * 2 + 0.35
			local near = if k % 3 == 0 then 0.8 elseif k % 3 == 1 then 1 else 1.18
			local f = Load.Instance.new("Folder")
			f.Parent = W
			Icon.build("Coin", f)
			local size = 0.26 + near * 0.12
			for _, p in f:GetDescendants() do
				if p:IsA("BasePart") then
					local c = p.CFrame
					p.Size *= size
					p.CFrame = at(12) * CF.new(math.cos(a) * 2.25 * near, 2.0 + math.sin(a) * 2.0 * near, -0.6 - (k % 2) * 0.8) * CF.Angles(0.2 * math.sin(k), 0.55 * math.cos(k * 2.1), 0.3 * math.sin(k * 1.7)) * CF.new(c.Position * size) * c.Rotation
				end
			end
		end
	end
	for _, c in { { 6, 0.08, green.colour }, { 5, 0.08, green.to } } do
		Kit.ring(W, "Ring", c[1], 0.14, 0.08, at(10) * CF.new(0, c[2], 0), { c[3] }, 36, { material = NEON })
	end
end
-- The island with somebody in every base but one, seen as the owner of the fourth. (What's written on
-- the boards is put in a file of its own: they face whoever looks, so they're drawn on top.)
function SHOW.holo()
	SHOW.lobby()
	local storage = Load.dm:GetService("ReplicatedStorage")
	local homes = Load.Instance.new("Folder")
	homes.Name, homes.Parent = "Homes", storage
	for k, p in { { "Tyler", "wolf" }, { "MiloTheGreat", "pup" }, { "SunnyAlex", "eclipse", "Gold" }, { "Ann", "eclipse" }, nil, { "xX_Dragon_Xx", "pup", "Starlit" }, { "TheCocoonKing123", "pup" }, { "Bea" } } do
		local pets = Load.module("src/shared/Pets")
		local f = Load.Instance.new("Folder")
		f.Name = "Home" .. k
		f:SetAttribute("Owner", 100 + k)
		f:SetAttribute("OwnerName", p[1])
		f:SetAttribute("Pets", if p[2] then "1:" .. (if pets.byId[p[2]] then p[2] else pets.list[k * 3].id) .. ":1:" .. (p[3] or "") else "")
		f.Parent = homes
	end
	local Holo = Load.module("src/client/Views/Holo")
	Holo.step(1, V.new(0, 20, 1400), 4)
end
-- The big stand, with the rarest pet anybody has (LOOK_PET, or Holo's list).
function SHOW.rarest()
	SHOW.holo()
	local home = Load.dm:GetService("ReplicatedStorage").Homes.Home3
	home:SetAttribute("Pets", "1:" .. (process.env.LOOK_PET or "kraken") .. ":1::3")
	local Rarest = Load.module("src/client/Views/RarestView")
	local Spare = Load.module("src/client/Spare")
	for k = 1, 60 do
		Spare.frame()
		Rarest.step(1 + k / 60, V.new(0, 20, 1400), 4)
	end
	-- (Nothing here works the welds, so they're worked out by hand: the root's first.)
	for pass = 1, 2 do
		for _, w in W.BigStand:GetDescendants() do
			if w:IsA("Weld") and (w.Part0.Parent == nil or w.Part0.Anchored) == (pass == 1) then
				w.Part1.CFrame = w.Part0.CFrame * w.C0 * w.C1:Inverse()
			end
		end
	end
end
-- What the world is furnished with, in a row.
function SHOW.scenery()
	SHOW.floor(40, 24)
	local Scenery = Load.module("src/server/World/Scenery")
	Scenery.tree(W, CF.new(-24, 0, 6), 1.1)
	Scenery.tree(W, CF.new(-10, 0, 8), 1.1, Palette.Blossom)
	Scenery.pine(W, CF.new(3, 0, 8), 1.3)
	Scenery.sapling(W, CF.new(13, 0, 6), 1.1)
	Scenery.lamp(W, CF.new(20, 0, 2), true)
	Scenery.bush(W, CF.new(-17, 0, -5), 1.3)
	Scenery.bench(W, CF.new(-8, 0, -4))
	Scenery.plant(W, CF.new(1, 0, -5), 1.3)
	Scenery.boulder(W, CF.new(8, 0, -4), 1.2)
	Scenery.hedge(W, CF.new(26, 0, -6), 14, 2.6, 2.4, Palette.Blossom)
	for k = 1, 5 do
		Scenery.flower(W, CF.new(11 + k * 1.8, 0.7, -8) * CF.Angles(-0.5, k, 0), 1.4, if k % 2 == 0 then Palette.Blossom else Palette.White)
	end
	Scenery.crown(W, CF.new(30, 6, 6), 6)
end
-- Coming open.
function SHOW.cracked()
	local Cocoon = Load.module("src/shared/Models/Cocoon")
	for k, r in { "Epic", "Legendary", "Mythic", "Celestial" } do
		Kit.block(W, "Back", V.new(18, 20, 1), CF.new(k * 20, 9, 9), Palette.Slate)
		local b = Cocoon.build(r, CF.new(k * 20, 3.8, 0) * CF.Angles(0, 0.25, 0), W)
		for _, f in b.facets do
			for _, p in f.parts do
				p.CFrame += f.out * 0.55
			end
		end
	end
end
-- What's sold for Robux: the two weapons, held; the bodyguard; and somebody in ice.
function SHOW.premium()
	SHOW.floor(40, 16)
	local Bodies = Load.module("src/server/Services/Bodies")
	local Weapon = Load.module("src/shared/Models/Weapon")
	for k, w in { "Moon", "Storm" } do
		Weapon.build(w, CF.new((k - 1) * 5 - 15, 1.8, 0) * CF.Angles(0, 0.5, 0), W)
		local b = Bodies.bot("b" .. k, "Bot", W, Palette.Team[k])
		Bodies.place(b.model, V.new((k - 1) * 6 - 4, 0, 0), V.new(0.4, 0, -1))
		Weapon.build(w, b.model:FindFirstChild("Right Arm").CFrame * CF.new(0, -1, 0) * CF.Angles(math.rad(-90), 0, 0), W)
	end
	Load.module("src/shared/Models/Guard").build(CF.new(8.5, 3.6, 0) * CF.Angles(0, 0.35, 0), W)
	local b = Bodies.bot("cold", "Bot", W, Palette.Team[4])
	Bodies.place(b.model, V.new(15, 0, 0), V.new(0.2, 0, -1))
	Load.server = false
	Load.module("src/client/Views/AbilityView").ice(CF.new(15, 3.3, 0) * CF.Angles(0, 0.2, 0.03)).Parent = W
end
-- Each season's own for Robux, and the two that stay.
function SHOW.sold()
	local Style = Load.module("src/shared/Models/Style")
	SHOW.floor(64, 34)
	local names = { "Velvet", "Emerald" }
	for _, s in Load.module("src/shared/SeasonList") do
		table.insert(names, s.extra)
	end
	for k, name in names do
		local m = Style.build(name, nil)
		local at = CF.new(((k - 1) % 8 - 3.5) * 7.4, 3.2, (k - 1) // 8 * 12 - 4)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then d.CFrame = at * d.CFrame end
		end
		m.Parent = W
	end
end
-- Every trail and aura that's earned.
function SHOW.styles()
	local Style = Load.module("src/shared/Models/Style")
	local Config = Load.module("src/shared/Config")
	local names = {}
	for name, x in Config.Styles do
		if x.price == 0 and not x.premium then table.insert(names, name) end
	end
	table.sort(names)
	SHOW.floor(60, 30)
	for k, name in names do
		local m = Style.build(name, nil)
		local at = CF.new(((k - 1) % 8 - 3.5) * 7, 3.2, (k - 1) // 8 * 11 - 4)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then d.CFrame = at * d.CFrame end
		end
		m.Parent = W
	end
end
-- The finishes, on a plain pet and a grand one.
function SHOW.finishes()
	SHOW.floor(40, 24)
	local Pet = Load.module("src/shared/Models/Pet")
	for row, finish in { "none", "Gold", "Starlit" } do
		for k, id in { "pup", "fox", "panda", "lion", "dragon", "unicorn" } do
			Pet.build(id, CF.new((k - 3.5) * 7.4, 0.85, row * 9 - 16) * CF.Angles(0, 0.35, 0), W, if finish == "none" then nil else finish)
		end
	end
end
-- The sizes, as they stand at home, a stand apart; and behind them, as giants beside each other.
function SHOW.sizes()
	SHOW.floor(90, 60)
	local Pet, Pets = Load.module("src/shared/Models/Pet"), Load.module("src/shared/Pets")
	local apart = Load.module("src/shared/Plot").APART
	for _, home in { true, false } do
		for n, size in { "", "Big", "Huge", "Massive", "Colossal", "Titanic", "" } do
			local coat = if size ~= "" then "@" .. size else nil
			local id = if home then ({ "pup", "fox", "panda", "lion", "dragon", "unicorn", "swan" })[n] else "fox"
			local times = Pets.scale(coat, home)
			local at = CF.new((n - 4) * (if home then apart else 12), 0, if home then -16 else 8)
			for _, p in Pet.build(id, at, W, coat).model:GetDescendants() do
				if p:IsA("BasePart") then
					local from = at:ToObjectSpace(p.CFrame)
					p.Size *= times
					p.CFrame = at * CF.new(from.Position * times) * from.Rotation
				end
			end
		end
	end
end
-- The owner's crown.
function SHOW.crown()
	Load.module("src/shared/Models/Crown").build(CF.new(), W)
end
-- The mutations, on the same six; and over gold and starlight.
function SHOW.mutations()
	SHOW.floor(56, 60)
	local Pet = Load.module("src/shared/Models/Pet")
	for row, coat in string.split(process.env.LOOK_COATS or "+Shocked,+Frozen,+Molten,+Cosmic,+Alien,Gold+Molten,Starlit+Cosmic,+Bubbly,+Candied,+Blooming,+Haunted", ",") do
		for k, id in { "pup", "fox", "panda", "lion", "dragon", "unicorn" } do
			Pet.build(id, CF.new((k - 3.5) * 7.4, 0.85, row * 9 - 30) * CF.Angles(0, 0.35, 0), W, coat)
		end
	end
end
-- A new player's way out to the pad, lights over it; and the moment they get there.
function SHOW.way()
	SHOW.base()
	local Plot, Trail, Effects = Load.module("src/shared/Plot"), Load.module("src/client/Views/Trail"), Load.module("src/client/Fx/Effects")
	local Bodies, Pal = Load.module("src/server/Services/Bodies"), Load.module("src/shared/Palette")
	local b = Bodies.bot("you", "You", W, nil, Load.module("src/shared/Config").Bots.cast[2])
	local there = process.env.THERE ~= nil
	local at = if there then Plot.Pad else Plot.Arrive + V.new(0, 0, 4)
	b.body.place(at, V.new(0, 0, 1))
	if there then
		local up = at + V.new(0, 3, 0)
		Effects.ring(at + V.new(0, 0.4, 0), Pal.Gold, 22, 0.55)
		Effects.sparkle(up, Pal.Gold, 36, 18, 1)
		Effects.coins(up, 14)
		for _ = 1, 7 do
			Load.clock += 0.04
			Effects.step(nil, 0.04)
		end
	else
		local stops = { V.new(0, Plot.FLOOR, Plot.HALL.front - 3), V.new(0, 0, Plot.HALL.front + 9), Plot.Pad }
		for f = 1, 3 do
			Trail.step(2 + f * 0.05, at + V.new(0, 0.4, 0), stops, { lit = true })
		end
	end
	local out = Load.dm:GetService("Workspace")
	for _, name in { "Guide", "Effects" } do
		local f = out:FindFirstChild(name)
		if f then
			f.Parent = W
		end
	end
end
-- Somebody with the Starter Pack on, running (then standing about): his scarf round their neck, him beside them.
function SHOW.pals()
	SHOW.floor(60, 40)
	local Bodies = Load.module("src/server/Services/Bodies")
	local StyleView, SidekickView, WeaponView = Load.module("src/client/Views/StyleView"), Load.module("src/client/Views/SidekickView"), Load.module("src/client/Views/WeaponView")
	local cast = Load.module("src/shared/Config").Bots.cast
	local all = {}
	for k, x in { -7, 7 } do
		local b = Bodies.bot("pal" .. k, "Pal", W, nil, cast[k + 1])
		local p = Load.Instance.new("Player")
		p.Name, p.UserId, p.Character = "Pal" .. k, 900 + k, b.model
		p:SetAttribute("Sidekick", "Bandit")
		b.model:SetAttribute("Trail", "Scarf")
		b.model:SetAttribute("Weapon", "Loot")
		b.model:SetAttribute("Fighter", "pal" .. k)
		table.insert(Load.players, p)
		table.insert(all, { model = b.model, x = x, run = k == 1 })
	end
	for f = 1, 60 do
		Load.clock += 1 / 30
		for _, a in all do
			local z = if a.run then 24 - f / 30 * 24 * 0.9 * 0.55 else 0
			Bodies.place(a.model, V.new(a.x, 0, z), if a.run then V.new(0.35, 0, -1) else V.new(-0.3, 0, -1))
		end
		StyleView.step(f / 30, V.new(0, 5, -14))
		SidekickView.step(f / 30, 1 / 30, V.new(0, 5, -14), false)
	end
	for _, a in all do
		local h = WeaponView.watch(a.model)
		if h then
			WeaponView.pose(a.model, h, 0.5, 0)
		end
	end
	-- (Nothing holds welded things together here but this.)
	for _ = 1, 8 do
		for _, d in W.Parent:GetDescendants() do
			if d.ClassName == "Weld" and d.Part0 and d.Part1 then
				d.Part1.CFrame = d.Part0.CFrame * d.C0 * d.C1:Inverse()
			end
		end
	end
	local extra = W.Parent and W.Parent:FindFirstChild("Sidekicks") or Load.dm:GetService("Workspace"):FindFirstChild("Sidekicks")
	if extra and extra.Parent ~= W then
		extra.Parent = W
	end
end
-- Bandit, with his loot, and what else is in the Starter Pack.
function SHOW.pack()
	SHOW.floor(40, 24)
	local Bandit, Weapon = Load.module("src/shared/Models/Bandit"), Load.module("src/shared/Models/Weapon")
	Bandit.show(W, CF.new(-7, 0.85, 0) * CF.Angles(0, 0.12, 0), true)
	Bandit.show(W, CF.new(1, 0.85, 0) * CF.Angles(0, 0.5, 0))
	Weapon.build("Loot", CF.new(6, 2.4, 0) * CF.Angles(0, 0.4, 0) * CF.Angles(0, 0, -0.2), W)
	local f = Load.Instance.new("Folder")
	Bandit.scarf(f)
	for _, d in f:GetDescendants() do
		if d:IsA("BasePart") then d.CFrame = CF.new(11, 4, 0) * d.CFrame end
	end
	f.Parent = W
end
function SHOW.weapons()
	local Weapon = Load.module("src/shared/Models/Weapon")
	Kit.block(W, "Back", V.new(60, 40, 1), CF.new(0, 4, 5), Palette.Deep)
	local names = {}
	for name, w in Load.module("src/shared/Config").Weapons do
		names[w.order] = name
	end
	-- (Tipped a little, as they're shown in the shop.)
	for k, w in names do
		Weapon.build(w, CF.new(((k - 1) % 5 - 2) * -5.4, 7.4 - (k - 1) // 5 * 7.4, 0) * CF.Angles(0, 0.55, 0) * CF.Angles(0, 0, -0.12), W)
	end
end
-- (Every rank of mastery, bare to Master, on five that couldn't be less alike.)
function SHOW.mastered()
	local Weapon = Load.module("src/shared/Models/Weapon")
	Kit.block(W, "Back", V.new(60, 60, 1), CF.new(0, 0, 5), Palette.Deep)
	for k, name in { "Bat", "Pillow", "Glove", "Anchor", "Scepter" } do
		for rank = 0, 5 do
			Weapon.build(name, CF.new((rank - 2.5) * -4.2, (3 - k) * 6.6 - 2, 0) * CF.Angles(0, 0.55, 0) * CF.Angles(0, 0, -0.12), W, rank)
		end
	end
end
function SHOW.icons()
	local Icon = Load.module("src/shared/Models/Icon")
	local names = {}
	for n in Icon.names do table.insert(names, n) end
	table.sort(names)
	local only = process.args[3]
	if only then
		names = string.split(only, ",")
	end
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
	-- (Each as they come, and one from behind.)
	for k, who in Load.module("src/shared/Config").Bots.cast do
		local b = Bodies.bot("b" .. k, who.name, W, nil, who)
		Bodies.place(b.model, V.new((k - 4.5) * 5.4, 0, 0), V.new(0.35, 0, -1))
		local arm = b.model:FindFirstChild("Right Arm")
		Weapon.build(who.weapon or ({ "Bat", "Squeaker", "Slap", "Glove", "Pan", "Pillow", "Lolly" })[k], arm.CFrame * CF.new(0, -arm.Size.Y / 2, 0) * CF.Angles(math.rad(-90), 0, 0), W)
	end
end
-- The round's surprises: the moth, the crown on a cocoon somebody's carrying, both whirlwinds, and a star on its way down.
function SHOW.surprises()
	SHOW.floor(48, 24)
	local Models = Load.module("src/shared/Models/Surprises")
	local Style = Load.module("src/shared/Models/Style")
	local Cocoon = Load.module("src/shared/Models/Cocoon")
	local Bodies = Load.module("src/server/Services/Bodies")
	local function put(built, at)
		-- (Everything turns with its root in the game; here it's only moved there.)
		local by = at * built.root.CFrame:Inverse()
		for _, p in built.model:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame = by * p.CFrame
			end
		end
		built.model.Parent = W
	end
	-- (Her wings half way up.)
	local moth = Models.moth()
	for name, turn in { wingL = -0.7, wingR = 0.7 } do
		local j = moth.joints[name]
		for _, p in j.parts do
			p.CFrame = j.base * CF.Angles(0, 0, turn) * j.base:Inverse() * p.CFrame
		end
	end
	put(moth, CF.new(-26, 4.4, -4) * CF.Angles(0.12, 0.5, 0))
	local cast = Load.module("src/shared/Config").Bots.cast
	local b = Bodies.bot("b1", cast[2].name, W, nil, cast[2])
	Bodies.place(b.model, V.new(-13, 0, 0), V.new(0.3, 0, -1))
	Cocoon.build("Epic", CF.new(-13, 8.6, 0), W)
	Style.crown(W, CF.new(-13, 11.7, 0), 3)
	put(Models.whirl("Petals", 4.5), CF.new(1, 0, 0))
	put(Models.whirl("Dust", 4.5), CF.new(15, 0, 0))
	put(Models.star(), CF.new(31, 11, 0) * CF.Angles(0, 0, -0.3))
	Models.mark(W, V.new(29, 0, 0), 12)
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
function SHOW.observatory()
	local Room = Load.module("src/shared/Room")
	Room.use("Observatory")
	SHOW.arena()
end
function SHOW.oasis()
	Load.module("src/shared/Room").use("Oasis")
	SHOW.arena()
end
-- An arena in the middle of its own weather: LOOK_MAP says which. (Where it is is printed.)
function SHOW.weather()
	local map = process.env.LOOK_MAP or "Garden"
	Load.module("src/shared/Room").use(map)
	SHOW.arena()
	local Models, Surprise = Load.module("src/shared/Models/Surprises"), Load.module("src/shared/Surprise")
	local kind = Surprise.for_(map)[3]
	local Room = Load.module("src/shared/Room")
	if kind == "Stars" then
		for k, n in { 3, 6, 8 } do
			local at = Room.Spots[n]
			Models.mark(W, at, 12)
			local star = Models.star()
			local by = CF.new(at + V.new(6, 20 + k * 3, -4)) * CF.Angles(0, 0, -0.3) * star.root.CFrame:Inverse()
			for _, p in star.model:GetDescendants() do
				if p:IsA("BasePart") then
					p.CFrame = by * p.CFrame
				end
			end
			star.model.Parent = W
			print("star", at)
		end
	else
		local at = Surprise.at(kind, 5, 9)
		local built = Models.whirl(kind, 4.5)
		for _, p in built.model:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame = CF.new(at) * p.CFrame
			end
		end
		built.model.Parent = W
		print("whirl", at)
	end
end
function SHOW.dusk()
	SHOW.floor(32, 16)
	local Pet, Cocoon, Wings = Load.module("src/shared/Models/Pet"), Load.module("src/shared/Models/Cocoon"), Load.module("src/shared/Models/Wings")
	for k, id in { "duskmoth", "lunamoth", "monarch" } do
		Pet.build(id, CF.new((k - 2) * 9.5, 0.85, 0) * CF.Angles(0, 0.3, 0), W)
	end
	Cocoon.build("Dusk", CF.new(20, 3.8, 0) * CF.Angles(0, 0.25, 0), W)
	for _, side in { -1, 1 } do
		Wings.side(W, CF.new(-26 + side * 0.4, 5.5, 0), side, 6, Wings.Vespera, 3)
	end
end
-- For her badge: Vespera without her wings and feelers, and, 100 along, a pair of them on their own.
function SHOW.queen()
	local MonarchView, Monarch = Load.module("src/client/Views/MonarchView"), Load.module("src/shared/Models/Monarch")
	local Wings = Load.module("src/shared/Models/Wings")
	local b = Monarch.build(nil)
	for _, name in { "wingL", "wingR", "tailL", "tailR" } do
		for _, p in b.joints[name].parts do
			p.Parent = nil
		end
		b.joints[name] = nil
	end
	MonarchView.still(b, "Petals", 1.2, CF.new(0, 0, 0))
	for _, p in b.model:GetChildren() do
		if p.Name == "Feeler" or p.Name == "Lamp" then
			p.Parent = nil
		end
	end
	b.model.Parent = W
	for _, side in { -1, 1 } do
		Wings.side(W, CF.new(100 + side * 0.2, 0, 0) * CF.Angles(0, 0, side * 0.1), side, 6, Wings.Vespera, 3)
	end
end
function SHOW.vespera()
	for x = -40, 40, 8 do
		for z = -24, 24, 8 do
			Kit.block(W, "Floor", V.new(8, 1, 8), CF.new(x, -0.5, z), if (x + z) / 8 % 2 == 0 then rgb(74, 66, 112) else rgb(84, 76, 124), { solid = true })
		end
	end
	Kit.block(W, "Back", V.new(120, 60, 1), CF.new(0, 20, 26), rgb(52, 44, 88))
	local Monarch = Load.module("src/shared/Models/Monarch")
	local function put(b, at)
		for _, d in b.model:GetDescendants() do
			if d:IsA("BasePart") then d.CFrame = at * d.CFrame end
		end
		b.model.Parent = W
	end
	put(Monarch.build(nil), CF.new(-12, 0.9, 0))
	local risen = Monarch.build(nil)
	Monarch.rise(risen)
	put(risen, CF.new(14, 0.9, 0))
	put(Monarch.moth(nil), CF.new(1, 3, -6) * CF.Angles(0, 0.4, 0))
	Kit.block(W, "Player", V.new(2, 5, 1), CF.new(1, 2.5, -2), Palette.Blue)
end
-- Where welds have put everything (nothing moves by itself here).
local function settle(model)
	for _ = 1, 2 do
		for _, w in model:GetDescendants() do
			if w:IsA("Weld") then
				w.Part1.CFrame = w.Part0.CFrame * w.C0 * w.C1:Inverse()
			end
		end
	end
end
-- Everything Vespera does, each at the moment that matters.
function SHOW.poses()
	local MonarchView, Monarch = Load.module("src/client/Views/MonarchView"), Load.module("src/shared/Models/Monarch")
	local list = {
		{ nil, 0 }, { "Enter", 0.68 }, { "Slash", 0.85 }, { "Slash", 1 }, { "Petals", 0.6 }, { "Gust", 0.88 }, { "Gust", 1 }, { "Ring", 0.85 },
		{ "Ring", 1 }, { "Brood", 0.35 }, { "Beams", 0.5 }, { "Mark", 1 }, { "Thorns", 0.9 }, { "Dive", 1 }, { "Storm", 0.1 }, { "Guard", 1 },
		{ "Eclipse", 1 }, { "Rage", 0.6 }, { "Rage", 0.7 }, { "Fall", 0.35 }, { "Fall", 1 }, { "Triumph", 0.6 }, { "Tired", 1 }, { "Stunned", 1 },
		{ "Light", 0.14 }, { "Light", 0.34 }, { "Light", 0.42 }, { "Light", 1 }, { "Return", 0.1 }, { "Return", 0.22 }, { "Wake", 0.02 }, { "Wake", 0.4 },
	}
	for k, p in list do
		local x, y = ((k - 1) % 8 - 3.5) * 26, (2 - (k - 1) // 8) * 24
		local b = Monarch.build(nil)
		if k % 8 == 0 or p[1] == "Eclipse" then Monarch.rise(b) end
		MonarchView.still(b, p[1], p[2], CF.new(x, y, 0) * CF.Angles(0, 0.25, 0))
		b.root.CFrame = CF.new(x, y + b.root.CFrame.Position.Y - y - (if p[1] == "Triumph" then 6 else 0), 0) * b.root.CFrame.Rotation
		settle(b.model)
		b.model.Parent = W
		Kit.block(W, "Shelf", V.new(24, 0.6, 10), CF.new(x, y - 0.3, 0), rgb(74, 66, 112))
	end
	Kit.block(W, "Back", V.new(300, 140, 1), CF.new(0, 20, 30), rgb(96, 88, 140), { shadow = false })
end
-- Every warning on the floor at once, part way through; and her among them.
function SHOW.hazards()
	local Realm, Domain = Load.module("src/server/World/Realm"), Load.module("src/shared/Domain")
	local folder = Realm.build(W)
	local HazardView = Load.module("src/client/Views/HazardView")
	local late = tonumber(process.env.LOOK_T or "0.7")
	local function add(id, h)
		h.id, h.from, h.lands = id, 0, 1
		h.ends = h.ends or 1.5
		h.damage, h.look = 10, h.look or V.new(0, 0, 1)
		h.wide = h.wide or 0
		HazardView.add(h)
	end
	add(1, { kind = "Petals", shape = "circle", at = V.new(-30, 0, 30), reach = 6.5 })
	add(2, { kind = "Petals", shape = "circle", at = V.new(-18, 0, 40), reach = 6.5 })
	add(3, { kind = "Slash", shape = "circle", at = V.new(0, 0, -16), reach = 14 })
	add(4, { kind = "Mark", shape = "circle", at = V.new(22, 0, 34), reach = 9, share = true })
	add(5, { kind = "Gust", shape = "cone", at = V.new(-46, 0, -10), look = V.new(0.2, 0, 0.98), reach = 40, wide = 36 })
	add(6, { kind = "Dive", shape = "line", at = V.new(50, 0, -50), look = V.new(-0.2, 0, 0.98), reach = 70, wide = 12 })
	add(7, { kind = "Ring", shape = "ring", at = V.new(0, 0, -16), reach = 100, speed = 30, ends = 5 })
	for k = 1, 5 do
		add(10 + k, { kind = "Storm", shape = "circle", at = V.new(-60 + k * 3, 0, -20 - k * 10), reach = 5.6 })
	end
	if late > 1 then
		add(8, { kind = "Thorns", shape = "sector", at = V.new(0, 0, 0), look = V.new(-1, 0, 0), reach = 84, wide = 40, ends = 9 })
		add(9, { kind = "Beams", shape = "line", at = V.new(0, 0, 0), look = V.new(0.7, 0, 0.7), reach = 84, wide = 4, turn = 0.5, ends = 9 })
	end
	HazardView.step(late, function() return nil end)
	local MonarchView, Monarch = Load.module("src/client/Views/MonarchView"), Load.module("src/shared/Models/Monarch")
	local b = Monarch.build(nil)
	MonarchView.still(b, "Slash", 0.8, CF.new(Domain.CENTRE + V.new(0, 0, -16)) * CF.Angles(0, math.pi, 0))
	settle(b.model)
	b.model.Parent = W
	for k = 1, 3 do
		Kit.block(W, "Player", V.new(2, 5, 1), CF.new(Domain.CENTRE + V.new(k * 9 - 6, 2.5, 26)), Palette.Blue)
	end
	for _, d in W:GetDescendants() do
		if d:IsA("BasePart") then d.CFrame = d.CFrame - Domain.CENTRE end
	end
end
-- The Domain in the middle of the blooms: one asleep, one being lit, one lit.
function SHOW.blooms()
	local Realm, Domain = Load.module("src/server/World/Realm"), Load.module("src/shared/Domain")
	Realm.build(W)
	local DomainView, HazardView = Load.module("src/client/Views/DomainView"), Load.module("src/client/Views/HazardView")
	DomainView.still({ [1] = 55, [3] = 100, [2] = 0 })
	settle(W.DomainView)
	W.DomainView.PalaceWings.Core.CFrame = CF.new(Domain.CENTRE + V.new(0, 66, -166))
	settle(W.DomainView)
	HazardView.add({ id = 1, kind = "Petals", shape = "circle", at = V.new(4, 0, 12), look = V.new(0, 0, 1), reach = 6.5, wide = 0, from = 0, lands = 1, ends = 1.5, damage = 1 })
	HazardView.step(0.6, function() return nil end)
	local MonarchView, Monarch = Load.module("src/client/Views/MonarchView"), Load.module("src/shared/Models/Monarch")
	local b = Monarch.build(nil)
	Monarch.rise(b)
	MonarchView.still(b, "Eclipse", 0.8, CF.new(Domain.CENTRE + V.new(0, 13, 0)) * CF.Angles(0, math.pi, 0))
	settle(b.model)
	b.model.Parent = W
	Kit.block(W, "Player", V.new(2, 5, 1), CF.new(Domain.CENTRE + Domain.Blooms[1] + V.new(2, 2.5, 2)), Palette.Blue)
	for _, d in W:GetDescendants() do
		if d:IsA("BasePart") then d.CFrame = d.CFrame - Domain.CENTRE end
	end
end
-- A moment of the battle, from behind somebody in it.
function SHOW.battle()
	local Realm, Domain = Load.module("src/server/World/Realm"), Load.module("src/shared/Domain")
	Realm.build(W)
	local DomainView, HazardView = Load.module("src/client/Views/DomainView"), Load.module("src/client/Views/HazardView")
	DomainView.still({})
	settle(W.DomainView)
	W.DomainView.PalaceWings.Core.CFrame = CF.new(Domain.CENTRE + V.new(0, 66, -166))
	settle(W.DomainView)
	local function add(id, h)
		h.id, h.from, h.lands, h.ends, h.damage, h.look, h.wide = id, 0, 1, 1.5, 10, h.look or V.new(0, 0, 1), h.wide or 0
		HazardView.add(h)
	end
	add(1, { kind = "Petals", shape = "circle", at = V.new(-12, 0, 16), reach = 6.5 })
	add(2, { kind = "Petals", shape = "circle", at = V.new(15, 0, 9), reach = 6.5 })
	add(3, { kind = "Petals", shape = "circle", at = V.new(-24, 0, 1), reach = 6.5 })
	HazardView.step(0.75, function() return nil end)
	local MonarchView, Monarch = Load.module("src/client/Views/MonarchView"), Load.module("src/shared/Models/Monarch")
	local b = Monarch.build(nil)
	MonarchView.still(b, "Petals", 0.5, CF.new(Domain.CENTRE + V.new(0, 1.5, -4)) * CF.Angles(0, math.pi, 0))
	settle(b.model)
	b.model.Parent = W
	local Bodies, Weapon = Load.module("src/server/Services/Bodies"), Load.module("src/shared/Models/Weapon")
	for k, at in { V.new(-4, 0, 30), V.new(7, 0, 21), V.new(-15, 0, 24) } do
		local p = Bodies.bot("p" .. k, "Player", W, Palette.Team[k])
		Bodies.place(p.model, Domain.CENTRE + at, V.new(-at.X, 0, -at.Z - 4))
		Weapon.build(({ "Bat", "Pan", "Glove" })[k], p.model:FindFirstChild("Right Arm").CFrame * CF.new(0, -1, 0) * CF.Angles(math.rad(-90), 0, 0), W)
	end
	for _, d in W:GetDescendants() do
		if d:IsA("BasePart") then d.CFrame = d.CFrame - Domain.CENTRE end
	end
end
-- Vespera's stolen light on its way to somebody (LOOK_T: 0 as she takes it, 1 as it lands, more once it's been
-- sent back), and with LOOK_OPEN her guard down, and the gold round her. LOOK_FINAL: the last one, with every
-- moonbloom lit. LOOK_BOTH: two attacks at once.
function SHOW.light()
	local Realm, Domain = Load.module("src/server/World/Realm"), Load.module("src/shared/Domain")
	Realm.build(W)
	local DomainView, HazardView = Load.module("src/client/Views/DomainView"), Load.module("src/client/Views/HazardView")
	DomainView.still({})
	W.DomainView.PalaceWings.Core.CFrame = CF.new(Domain.CENTRE + V.new(0, 66, -166))
	settle(W.DomainView)
	local late, open = tonumber(process.env.LOOK_T or "0.6"), process.env.LOOK_OPEN ~= nil
	local final, both = process.env.LOOK_FINAL ~= nil, process.env.LOOK_BOTH ~= nil
	if final then
		DomainView.still({ 100, 100, 100, 100, 100, 100, 100, 100 })
		settle(W.DomainView)
	end
	local MonarchView, Monarch = Load.module("src/client/Views/MonarchView"), Load.module("src/shared/Models/Monarch")
	local b = Monarch.build(nil)
	local base = Domain.CENTRE + V.new(0, 1.5, -4)
	MonarchView.still(b, if open then "Stunned" else "Light", if open then 0.6 else math.min(1, late), CF.new(base) * CF.Angles(0, math.pi, 0))
	settle(b.model)
	b.model.Parent = W
	HazardView.source = function() return base + V.new(1.5, 12.5, 1) end
	if open then
		HazardView.invite(base, 0.4)
	elseif both then
		-- (Phase three's worst: a ring going out with petals coming down.)
		HazardView.add({ id = 1, kind = "Ring", shape = "ring", at = V.new(0, 0, -4), look = V.new(0, 0, 1), reach = 100, wide = 0, speed = 30, from = 0, lands = 1, ends = 5, damage = 10 })
		for k, at in { V.new(-3, 0, 26), V.new(13, 0, 20), V.new(-20, 0, 12) } do
			HazardView.add({ id = 1 + k, kind = "Petals", shape = "circle", at = at, look = V.new(0, 0, 1), reach = 6.5, wide = 0, from = 0.6, lands = 2, ends = 2.4, damage = 10 })
		end
		HazardView.step(late * 2, function() return nil end)
	else
		HazardView.add({ id = 1, kind = "Light", shape = "circle", at = V.new(-3, 0, 26), look = V.new(0, 0, 1), reach = 9, wide = 0, from = 0, lands = 2.4, ends = 2.65, damage = 10, answers = 1, n = 1 })
		HazardView.step(math.min(1, late) * 2.4, function() return nil end)
		if late > 1 then
			HazardView.answered(1, 2.4, 0.6)
			HazardView.step(2.4 + (late - 1) * 0.6, function() return nil end)
		end
	end
	local Bodies, Weapon = Load.module("src/server/Services/Bodies"), Load.module("src/shared/Models/Weapon")
	for k, at in if open then { V.new(-7, 0, 6), V.new(8, 0, 5) } else { V.new(-3, 0, 26), V.new(13, 0, 20) } do
		local p = Bodies.bot("p" .. k, "Player", W, Palette.Team[k])
		Bodies.place(p.model, Domain.CENTRE + at, V.new(-at.X, 0, -at.Z - 4))
		Weapon.build(({ "Bat", "Pan" })[k], p.model:FindFirstChild("Right Arm").CFrame * CF.new(0, -1, 0) * CF.Angles(math.rad(-90), 0, 0), W)
	end
	for _, d in W:GetDescendants() do
		if d:IsA("BasePart") then d.CFrame = d.CFrame - Domain.CENTRE end
	end
end
function SHOW.worn()
	SHOW.floor(32, 16)
	local Style = Load.module("src/shared/Models/Style")
	for k, name in { "MonarchWings", "VesperaCrown" } do
		local m = Style.build(name, W)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then d.CFrame = CF.new((k - 1.5) * 9, 3.4, 0) * d.CFrame end
		end
	end
end
function SHOW.domain()
	local Realm = Load.module("src/server/World/Realm")
	local Domain = Load.module("src/shared/Domain")
	local folder = Realm.build(W)
	local n = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then n += 1; d.CFrame = d.CFrame - Domain.CENTRE end
	end
	print("parts", n)
	local Wings = Load.module("src/shared/Models/Wings")
	for _, side in { -1, 1 } do
		Wings.side(W, CF.new(side * 8, 66, -166) * CF.Angles(0, side * 0.2, 0), side, 92, Wings.Vespera, 3)
	end
end
-- LOOK_OPEN: how far open it is, 0 to 1.
function SHOW.gate()
	local Lobby, Gate = Load.module("src/server/World/Lobby"), Load.module("src/server/World/Gate")
	local Plot, GateView = Load.module("src/shared/Plot"), Load.module("src/client/Views/GateView")
	local folder = Lobby.build(W)
	Gate.build(folder)
	GateView.still(tonumber(process.env.LOOK_OPEN or "1"))
	W.GateView.GateWings.Core.CFrame = GateView.FRAME
	settle(W.GateView)
	for _, d in W:GetDescendants() do
		if d:IsA("BasePart") then d.CFrame = d.CFrame - Plot.CENTRE end
	end
end
function SHOW.base()
	Load.module("src/server/World/Base").build(W, CF.new(), 1)
	Kit.block(W, "Grass", V.new(200, 1, 200), CF.new(0, -0.55, -20), Palette.Grass, { studs = "T" })
	local Plot = Load.module("src/shared/Plot")
	local Pet, Pets = Load.module("src/shared/Models/Pet"), Load.module("src/shared/Pets")
	local Cocoon = Load.module("src/shared/Models/Cocoon")
	local Shaft, Palette_ = Load.module("src/client/Views/Shaft"), Load.module("src/shared/Palette")
	local best = { "swan", "lamb", "manta", "unicorn", "lion", "dragon", "stag", "panther", "owl", "panda", "bear", "duck", "fox", "whale", "nova", "qilin", "glacier", "kraken", "raven", "jelly" }
	for k, at in Plot.Spots do
		local id = best[k]
		if id and Pets.byId[id] then
			local finish = if k == 5 then "Gold" elseif k == 7 then "Starlit" else nil
			Pet.build(id, CF.new(at + V.new(0, if Pets.byId[id].look.float then 0.85 else 0, 0)) * CF.Angles(0, math.pi, 0), W, finish)
			if Pets.show(id, finish) >= 2 then
				Shaft.move(Shaft.make(W, Palette_.Rarity[Pets.byId[id].rarity].glow, 2.2 + Pets.show(id, finish) * 0.3, if k > 13 then 11 else 5.5, true), at - V.new(0, 0, 1.7))
			end
		end
	end
	for k, at in Plot.Nests do
		Cocoon.build(({ "Epic", "Mythic", "Rare", "Legendary", "Common", "Celestial", "Uncommon", "Secret", "Rare", "Blessed" })[k], CF.new(at + V.new(0, 5.4, 0)) * CF.Angles(0, math.pi / 2, 0), W)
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
-- Moves a body's parts to where its joints have been turned to.
local function posed(model, does)
	local list = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			d.Transform = CF.new()
			table.insert(list, d)
		end
	end
	does()
	-- (The trunk first, then what hangs from it.)
	table.sort(list, function(x, y)
		return x.Part0.Name == "HumanoidRootPart" and y.Part0.Name ~= "HumanoidRootPart"
	end)
	for _, j in list do
		local new = j.Part0.CFrame * j.C0 * j.Transform * j.C1:Inverse()
		local from = j.Part1.CFrame
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d ~= j.Part1 and d:FindFirstChildOfClass("Weld") and d:FindFirstChildOfClass("Weld").Part0 == j.Part1 then
				d.CFrame = new * from:Inverse() * d.CFrame
			end
		end
		j.Part1.CFrame = new
	end
end
-- One of the cast asleep; one hit by a trout, a pillow and a pan; and one going down, moment by moment.
function SHOW.blows()
	SHOW.floor(60, 20)
	local Bodies = Load.module("src/server/Services/Bodies")
	local Poses = Load.module("src/client/Controllers/Poses")
	local Effects = Load.module("src/client/Fx/Effects")
	local cast = Load.module("src/shared/Config").Bots.cast
	local function stand(k, x, look)
		local b = Bodies.bot("b" .. x, cast[k].name, W, nil, cast[k])
		Bodies.place(b.model, V.new(x, 0, 0), look or V.new(0, 0, -1))
		b.model:SetAttribute("Fighter", "b" .. x)
		return b.model
	end
	local fig = stand(5, -34, V.new(-0.4, 0, -1))
	fig:SetAttribute("Asleep", true)
	posed(fig, function()
		Poses.step(fig, 0.05)
	end)
	for k, w in { "Trout", "Pillow", "Pan" } do
		local x = -30 + k * 10
		local m = stand(k, x)
		posed(m, function()
			Poses.knock("b" .. x, V.new(-1, 0, 0), 1, 0.1)
			Load.clock += 0.06
			Poses.step(m, 0.05)
		end)
		Effects.hit(w, V.new(x + 0.8, 3.4, 0), true)
	end
	for _ = 1, 5 do
		Effects.step(nil, 0.02)
	end
	for k, t in { 0.12, 0.3, 0.6 } do
		local x = 4 + k * 8
		local m = stand(8, x)
		m:SetAttribute("Out", true)
		posed(m, function()
			Poses.knock("b" .. x, V.new(-1, 0, 0), 1, 0)
			Poses.step(m, 0.05)
			Load.clock += t
			Poses.step(m, 0.05)
		end)
	end
end
-- HITS: how the fighting looks, moment by moment. LOOK_LIST is a row of them, each `kind/which/how/seconds`, each on
-- its own patch of grass from its own player's camera (written to LOOK_CAM):
--   swing/Bat/-/0.1   hit/Pan/more/0.08   loose/Epic/own/0.2   out/-/own/0.3   steal/Legendary/own/0.1 (or /me/)   cast/Repel/own/0.3
function SHOW.fighting()
	local Bodies, Weapon = Load.module("src/server/Services/Bodies"), Load.module("src/shared/Models/Weapon")
	local Poses, Effects = Load.module("src/client/Controllers/Poses"), Load.module("src/client/Fx/Effects")
	local Ink, Blows = Load.module("src/client/Fx/Ink"), Load.module("src/client/Fx/Blows")
	local Casts = if require("@lune/fs").isFile("src/client/Fx/Casts.luau") then Load.module("src/client/Fx/Casts") else nil
	local Cocoon, Config = Load.module("src/shared/Models/Cocoon"), Load.module("src/shared/Config")
	local cast = Config.Bots.cast
	for what in Ink.MOST do
		Ink.MOST[what] = { 4000, 4000 }
	end
	local list = string.split(process.env.LOOK_LIST, " ")
	local longest, scenes, shots, spare = 0, {}, {}, 12
	for k, word in list do
		local x = string.split(word, "/")
		local s = { kind = x[1], which = x[2], how = x[3], t = tonumber(x[4]), at = V.new((k - 1) * 260, 0, 0), begun = false }
		s.own, s.me = s.how ~= "me" and s.how ~= "far" and s.how ~= "near", s.how == "me"
		longest = math.max(longest, s.t)
		table.insert(scenes, s)
		local function put(name, size, at, colour)
			Kit.block(W, name, size, CF.new(s.at + at), colour, { studs = "T" })
		end
		put("Grass", V.new(150, 2, 110), V.new(0, -1, 10), Palette.Grass)
		put("Path", V.new(26, 0.2, 110), V.new(0, 0, 10), Palette.Sand)
		for n, b in { { -26, 7, 40, 14, 9 }, { 24, 10, 46, 18, 12 }, { -50, 16, 60, 20, 20 }, { 50, 5, 30, 12, 8 }, { 2, 8, 62, 30, 10 } } do
			put("Wall", V.new(b[4], b[2], b[5]), V.new(b[1], b[2] / 2, b[3]), if n % 2 == 0 then Palette.Stone else Palette.StoneDark)
		end
		local function stand(id, who, at, look, kind)
			local b = Bodies.bot(id, cast[who].name, W, nil, cast[who])
			Bodies.place(b.model, s.at + at, look)
			b.model:SetAttribute("Fighter", id)
			if kind then
				local arm = b.model:FindFirstChild("Right Arm")
				if arm then
					Weapon.build(kind, arm.CFrame * CF.new(0, -1, 0) * CF.Angles(math.rad(-90), 0, 0), b.model)
				end
			end
			return b.model
		end
		s.a = stand("a" .. k, 1, V.new(0, 0, -2), V.new(0, 0, 1), if s.kind == "hit" or s.kind == "swing" then s.which else "Bat")
		s.b = stand("b" .. k, 2, V.new(0.5, 0, if s.kind == "cast" then 9 else 4.5), V.new(0, 0, -1), nil)
		if s.kind == "cast" then
			s.c = stand("c" .. k, 4, V.new(-9, 0, 4), V.new(1, 0, -0.5), nil)
		end
		if s.kind == "steal" or s.kind == "loose" then
			local who = if s.me then s.b elseif s.kind == "loose" then s.b else s.a
			Cocoon.build(s.which, CF.new(who.HumanoidRootPart.CFrame.Position + V.new(0, 5.4, 0)), W)
		end
		local far = if s.how == "far" then 70 elseif s.how == "near" then 26 else 13.5
		s.eye = s.at + (if s.me then V.new(5, 9.9, 4.5 + 12) else V.new(-far * 0.36, 3.4 + far * 0.48, -2 - far * 0.9))
		s.look = s.at + V.new(0, 3.6, if s.me then 1 else 4)
		table.insert(shots, string.format('{"name":"f%d","pos":[%f,%f,%f],"look":[%f,%f,%f],"fov":%s,"shadows":true,"bloom":%s}', k, s.eye.X, s.eye.Y, s.eye.Z, s.look.X, s.look.Y, s.look.Z, process.env.LOOK_FOV or "70", process.env.LOOK_BLOOM or "0.22"))
	end
	local now, dt = 0, 1 / 60
	local Plates = Load.module("src/client/Views/Plates")
	while now <= longest + dt / 2 do
		for _, s in scenes do
			if not s.begun and now >= longest - s.t - 1e-6 then
				s.begun = true
				W.CurrentCamera.CFrame = CF.lookAt(s.eye, s.look)
				local there, here = s.b.HumanoidRootPart.CFrame.Position, s.a.HumanoidRootPart.CFrame.Position
				local way = V.new(0.15, 0, 1).Unit
				local colour = if Config.Rarities[s.which] then Palette.Rarity[s.which].main else Palette.Yellow
				if s.kind == "hit" then
					Blows.hit(s.which, there, way, s.own or s.me, s.how == "more")
				elseif s.kind == "swing" then
					Blows.swing(s.which, s.a.HumanoidRootPart, true)
				elseif s.kind == "loose" then
					Blows.loose(there, colour, s.own or s.me, s.own)
				elseif s.kind == "out" then
					Blows.out(there, way, s.own, s.me, 1)
				elseif s.kind == "dizzy" then
					Blows.dizzy(function()
						return there
					end, 2.4, true)
				elseif s.kind == "steal" then
					Blows.steal(if s.me then there else here, if s.me then here else there, colour, s.own, s.me)
				elseif s.kind == "grab" then
					Blows.grab(here, colour, true)
				elseif s.kind == "vespera" then
					local Gales, feet, on = Load.module("src/client/Fx/Gales"), V.new(s.at.X, 0.2, 6), V.new(0, 0, 1)
					local does = { slash = { 11 }, gale = { on, 38, 40 }, thorns = { on, 45, 46 }, dive = { on, 44, 9 }, wave = {}, storm = { 6 }, petal = { 5 }, returned = { true } }
					if s.which == "returned" then
						feet += V.new(0, 9, 14)
					end
					Gales[s.which](feet, table.unpack(does[s.which]))
				elseif s.kind == "cast" and Casts then
					Casts.still(s.which, { at = here, look = V.new(0, 0, 1), own = s.own, targets = { there }, root = s.a.HumanoidRootPart })
				end
			end
			if s.begun then
				W.CurrentCamera.CFrame = CF.lookAt(s.eye, s.look)
			end
		end
		Load.clock += dt
		Effects.step(nil, dt)
		Ink.step(dt)
		now += dt
	end
	-- (The picture maker knows no ribbons: each is laid out as a row of flat pieces that face its own camera.)
	local flat = { material = Load.roblox.Enum.Material.Neon, shadow = false }
	for _, b in W.Ink:GetDescendants() do
		if b:IsA("Beam") and b.Enabled then
			local board = b.Parent.CFrame
			local A, B = board * b.Attachment0.CFrame, board * b.Attachment1.CFrame
			local p0, p3 = A.Position, B.Position
			local p1, p2 = p0 + A.RightVector * b.CurveSize0, p3 - B.RightVector * b.CurveSize1
			local eye, near = nil, math.huge
			for _, s in scenes do
				if math.abs(s.at.X - p0.X) < near then
					eye, near = s.eye, math.abs(s.at.X - p0.X)
				end
			end
			local c0, c1, see = b.Color.Keypoints[1].Value, b.Color.Keypoints[#b.Color.Keypoints].Value, b.Transparency.Keypoints[1].Value
			local n = if b.CurveSize0 ~= 0 or b.CurveSize1 ~= 0 then 24 else 22
			local function on(t)
				local u = 1 - t
				return p0 * u * u * u + p1 * 3 * u * u * t + p2 * 3 * u * t * t + p3 * t * t * t
			end
			for k = 1, n do
				local p, q = on((k - 1) / n), on(k / n)
				local t = (k - 0.5) / n
				local w = b.Width0 + (b.Width1 - b.Width0) * t
				if (q - p).Magnitude > 1e-3 and w > 0.01 and see < 0.97 then
					local mid, along = (p + q) / 2, (q - p).Unit
					local face = (eye - mid).Unit
					local side = along:Cross(face)
					if side.Magnitude > 1e-3 then
						side = side.Unit
						Kit.block(W, "Flat", V.new(w, (q - p).Magnitude * 1.08, 0.01), CF.fromMatrix(mid, side, along), c0:Lerp(c1, t), { material = flat.material, shadow = false, fade = see })
					end
				end
			end
		end
	end
	for _, b in W.Ink:GetDescendants() do
		if b:IsA("Beam") then b:Destroy() end
	end
	require("@lune/fs").writeFile(process.env.LOOK_CAM, "[" .. table.concat(shots, ",") .. "]")
end
-- What the biggest blows do to the screen itself, and the running total: LOOK_T seconds in, written to LOOK_CAM for
-- tools/ui/render.py. (LOOK_LIST: `steal`, `robbed` or `out`, and then what's been done so far, hit by hit.)
function SHOW.across()
	local Slashes, Tally, Look = Load.module("src/client/Fx/Slashes"), Load.module("src/client/Fx/Tally"), Load.module("src/client/UI/Look")
	local screen = Load.roblox.Instance.new("Folder")
	local words = string.split(process.env.LOOK_LIST, " ")
	Look.scale = 1
	Slashes.mount(screen, Load.roblox.Vector2.new(1280, 720))
	if words[1] == "steal" then
		Slashes.cut(Palette.White, 11, 1.25)
		Slashes.ink(1.3)
	elseif words[1] == "robbed" then
		Slashes.cut(Load.roblox.Color3.fromRGB(255, 196, 190), 8, 1.25)
		Slashes.ink(1.2)
	elseif words[1] == "out" then
		Slashes.cut(Palette.White, 7, 1)
		Slashes.ink(1)
	end
	local t = tonumber(process.env.LOOK_T)
	for _ = 1, math.floor(t * 60 + 0.5) do
		Slashes.step(1 / 60)
	end
	local gui = Load.roblox.Instance.new("ScreenGui")
	gui.Name = "Counts"
	gui.Parent = screen
	local total = 0
	for k = 2, #words do
		total += tonumber(words[k])
		Tally.clear()
		Tally.add("x", total, V.new(0, 0, 0))
		Tally.step(0.09 + k * 0.02)
		local c = Tally.peek()[1]
		local label = c.text
		label.Parent = gui
		label.Size = Load.roblox.UDim2.fromOffset(260, 130)
		label.Position = Load.roblox.UDim2.fromOffset(60 + (k - 2) * 250, 560)
	end
	require("./draw").screen(screen, { 1280, 720 }, process.env.LOOK_CAM)
end
-- Somebody's pet, unleashed: LOOK_T seconds after the press; LOOK_PET whose coat's after a colon; LOOK_MAP where. The
-- player's own camera is printed.
function SHOW.giant()
	local Room = Load.module("src/shared/Room")
	Room.use(process.env.LOOK_MAP or "Garden")
	SHOW.arena()
	local Bodies = Load.module("src/server/Services/Bodies")
	local Config = Load.module("src/shared/Config")
	local Effects = Load.module("src/client/Fx/Effects")
	local GiantView = Load.module("src/client/Views/GiantView")
	local function stand(k, at, look)
		local b = Bodies.bot("b" .. k, Config.Bots.cast[k].name, W, nil, Config.Bots.cast[k])
		Bodies.place(b.model, V.new(at.X, (Room.ground(at.X, at.Z)), at.Z), look)
		return b.model
	end
	local feet = V.new(0, 0, 66)
	local me = stand(1, feet, V.new(0, 0, -1))
	local others = { stand(2, feet + V.new(-13, 0, -12), V.new(0.6, 0, 0.6)), stand(3, feet + V.new(9, 0, -24), V.new(-0.4, 0, 1)), stand(4, feet + V.new(-6, 0, -30), V.new(0.2, 0, 1)) }
	local t0, server = Load.clock, 1000
	me:SetAttribute("Pet", process.env.LOOK_PET or "lion:")
	me:SetAttribute("Unleashed", server + Config.Unleash.rise + Config.Unleash.time)
	local eye = feet + V.new(0, 8.5, 15)
	W.CurrentCamera.CFrame = CF.lookAt(eye, feet + V.new(0, 4, 0))
	local want, pawAt = tonumber(process.env.LOOK_T or "0.8"), tonumber(process.env.LOOK_PAW or "")
	local all = { me, others[1], others[2], others[3] }
	local Poses = Load.module("src/client/Controllers/Poses")
	local U, stood, away = Config.Unleash, {}, {}
	for k, m in others do
		m:SetAttribute("Fighter", m.Name)
		stood[k] = m.HumanoidRootPart.CFrame.Position
		away[k] = ((stood[k] - feet) * V.new(1, 0, 1)).Unit
	end
	while Load.clock - t0 < want do
		Load.clock += 1 / 30
		local t = Load.clock - t0
		-- (Whoever's near enough goes flying as it stomps, as the server would have them do.)
		local air = math.clamp((t - U.rise) / U.flight, 0, 1)
		for k, m in others do
			if air > 0 and not m:GetAttribute("Thrown") then
				m:SetAttribute("Thrown", true)
				Poses.tumble(m.Name, away[k], U.flight)
			end
			local to = stood[k] + away[k] * U.throw * air + V.new(0, 4 * 9 * air * (1 - air), 0)
			m:PivotTo(CF.lookAt(to, to - away[k]))
			if t + 1 / 30 >= want then
				posed(m, function()
					Poses.step(m, 1 / 30)
				end)
			end
		end
		if pawAt and t >= pawAt then
			pawAt = nil
			GiantView.swipe(me, others[2].HumanoidRootPart.CFrame.Position - V.new(0, 3, 0), Config.Unleash.swipeWarn)
		end
		GiantView.step(Load.clock, server + t, 1 / 30, all, me, eye)
		Effects.step(nil, 1 / 30)
	end
	for _, m in W.Unleashed:GetChildren() do
		settle(m)
	end
	local n = 0
	for _, d in W.Unleashed:GetDescendants() do
		n += if d:IsA("BasePart") then 1 else 0
	end
	print("parts", n, "eye", eye, "feet", feet)
end
-- What only its kind can do: KIND (1 to 10, a Common's to a Blessed one's), T seconds after it's begun. LOOK_PET for
-- another pet than the first of that kind; LOOK_MAP where; LOOK_OWN=1 through the eyes of whoever's pet it is (and
-- otherwise of whoever it's for); LOOK_FEW=1 as a phone has it; LOOK_PLAIN=1 on an empty floor, to see only it. The
-- camera's printed.
function SHOW.signature()
	local Room = Load.module("src/shared/Room")
	Room.use(process.env.LOOK_MAP or "Observatory")
	if process.env.LOOK_PLAIN then
		Load.module("src/shared/Kit").block(W, "Floor", V.new(400, 2, 400), CF.new(0, -1, 0), rgb(112, 176, 92), { studs = "T" })
	else
		SHOW.arena()
	end
	local Bodies, Config, Effects = Load.module("src/server/Services/Bodies"), Load.module("src/shared/Config"), Load.module("src/client/Fx/Effects")
	local GiantView, Signature, Blast = Load.module("src/client/Views/GiantView"), Load.module("src/shared/Signature"), Load.module("src/client/Fx/Blast")
	local U, rank, want = Config.Unleash, tonumber(process.env.KIND or "1"), tonumber(process.env.T or "1")
	GiantView.few = process.env.LOOK_FEW ~= nil
	local pet = process.env.LOOK_PET or ({ "hamster", "fox", "panda", "stag", "lion", "dragon", "whale", "raven", "manta", "swan" })[rank] .. ":"
	local function stand(k, at, look)
		local b = Bodies.bot("b" .. k, Config.Bots.cast[k].name, W, nil, Config.Bots.cast[k])
		Bodies.place(b.model, V.new(at.X, (Room.ground(at.X, at.Z)), at.Z), look)
		b.model:SetAttribute("Fighter", b.model.Name)
		return b.model
	end
	local feet, them = V.new(34, 0, -48), V.new(2, 0, -47)
	local own = process.env.LOOK_OWN ~= nil
	local me = stand(1, feet, V.new(-1, 0, 0))
	local others = { stand(2, them, V.new(1, 0, 0)), stand(3, them + V.new(6, 0, 13), V.new(1, 0, -0.5)), stand(4, them + V.new(-14, 0, 4), V.new(1, 0, 0.3)) }
	local server, t0 = 1000, Load.clock
	me:SetAttribute("Pet", pet)
	me:SetAttribute("Unleashed", server + U.rise + U.time[rank])
	local eye, to = feet + V.new(15, 8.5, 0), feet + V.new(0, 4, 0)
	if not own then
		eye, to = them + V.new(-17, 8.5, -4), them + V.new(0, 5, 0)
	end
	W.CurrentCamera.CFrame = CF.lookAt(eye, to)
	local cast = U.rise + U.signAfter
	local s, sent, volley = U.signs[rank], false, 0
	while Load.clock - t0 < cast + want do
		Load.clock += 1 / 30
		local t = Load.clock - t0
		if t >= cast + volley * (s.every or 1) and volley < (s.volleys or 1) then
			volley += 1
			local gap = (them - feet) * V.new(1, 0, 1)
			local at = if s.eye or s.rings or s.lanes or s.sweep then feet + gap.Unit * 9 else them
			local points = { them, them + V.new(6, 0, 13), them + V.new(-14, 0, 4) }
			for k, p in points do
				points[k] = V.new(p.X + volley * 5 - 5, (Room.ground(p.X, p.Z)), p.Z + volley * 3 - 3)
			end
			GiantView.sign(me, V.new(at.X, (Room.ground(at.X, at.Z)), at.Z), gap.Unit, tonumber(process.env.SEED or "5"), if s.volleys or s.stars then points else nil)
			sent = true
		end
		GiantView.step(Load.clock, server + t, 1 / 30, { me, others[1], others[2], others[3] }, me, eye)
		Effects.step(nil, 1 / 30)
	end
	-- (The renderer knows nothing of Highlights, or of the light over everything: the one's painted on, the other's left.)
	for _, d in W.Unleashed:GetDescendants() do
		if d:IsA("Highlight") and d.FillTransparency < 0.5 then
			for _, p in d.Parent:GetDescendants() do
				if p:IsA("BasePart") then
					p.Color, p.Material = d.FillColor, Load.roblox.Enum.Material.Neon
				end
			end
		end
	end
	for _, m in W.Unleashed:GetChildren() do
		settle(m)
	end
	local n = 0
	for _, where in { "Unleashed", "Blast", "Effects" } do
		local f, m = W:FindFirstChild(where), 0
		for _, d in if f then f:GetDescendants() else {} do
			m += if d:IsA("BasePart") and d.CFrame.Position.Y < 1000 then 1 else 0
		end
		n += m
	end
	print("parts", n, "eye", eye, "to", to, "busy", Blast.busy())
end
-- The ring, with LOOK_LEFT seconds to go.
function SHOW.closing()
	local Room = Load.module("src/shared/Room")
	Room.use(process.env.LOOK_MAP or "Garden")
	SHOW.arena()
	local Bodies, Config, ClosingView = Load.module("src/server/Services/Bodies"), Load.module("src/shared/Config"), Load.module("src/client/Views/ClosingView")
	for k, at in { V.new(0, 0, 66), V.new(-9, 0, 40), V.new(14, 0, 30), V.new(-20, 0, 12) } do
		local b = Bodies.bot("b" .. k, Config.Bots.cast[k].name, W, nil, Config.Bots.cast[k])
		Bodies.place(b.model, V.new(at.X, (Room.ground(at.X, at.Z)), at.Z), V.new(0, 0, -1))
	end
	local left = tonumber(process.env.LOOK_LEFT or "14")
	local at = Config.Closing.warn
	while at > left do
		Load.clock += 1 / 20
		at -= 1 / 20
		ClosingView.step(Load.clock, 1 / 20, at, process.env.LOOK_MAP or "Garden", V.new(0, 3, 66), false)
	end
	settle(W.Closing)
end
-- The raccoon with a new player's cocoon: AT seconds in, snatched SNATCH seconds in. (The camera it has then is
-- printed: tools/view wants it told.)
function SHOW.bandit()
	SHOW.base()
	local Plot, Poses, Bandit = Load.module("src/shared/Plot"), Load.module("src/client/Controllers/Poses"), Load.module("src/client/Controllers/Bandit")
	local Effects, Bodies = Load.module("src/client/Fx/Effects"), Load.module("src/server/Services/Bodies")
	-- (A new player's: nothing on the stands, and only the first nest was ever full.)
	for _, m in W:GetChildren() do
		if m:IsA("Model") and (m.Name == "Cocoon" or m.Name == "Pet") or m.Name == "Shaft" then
			m:Destroy()
		end
	end
	local at, snatch = tonumber(process.env.AT or "2.4"), tonumber(process.env.SNATCH or "99")
	local b = Bodies.bot("you", "You", W, nil, Load.module("src/shared/Config").Bots.cast[2])
	b.body.place(Plot.Arrive, V.new(0, 0, -1))
	local feet, started = Plot.Arrive + V.new(0, 3, 0), Load.clock
	local camera = Load.Instance.new("Camera")
	camera.CFrame, camera.FieldOfView = CF.lookAt(feet + V.new(0, 5.5, 13), feet + V.new(0, 1.5, 0)), 70
	for n = 0, math.floor(at * 60) do
		Load.clock = started + n / 60
		posed(b.model, function()
			Bandit.step({ now = Load.clock, frame = CF.new(), nest = 1, rarity = "Common", new = true, ready = true, at = feet, character = b.model, camera = camera })
		end)
		if n == math.floor(snatch * 60) then
			Bandit.snatch(feet)
		end
		Effects.step(nil, 1 / 60)
	end
	do
		local p, l = camera.CFrame.Position, camera.CFrame.Position + camera.CFrame.LookVector * 10
		print(string.format("EYE %.2f,%.2f,%.2f %.2f,%.2f,%.2f %.1f", p.X, p.Y, p.Z, l.X, l.Y, l.Z, camera.FieldOfView))
	end
	for _, m in W.Bandit:GetChildren() do
		for _ = 1, 3 do
			settle(m)
		end
	end
end
-- The last of a new player's five stars, AT seconds into it, played by somebody who does as they're told: they
-- run at him, hit him till he drops it, pick it up and hold on. (STARS=2: only the stand it was on, before.)
function SHOW.practice()
	SHOW.base()
	local Plot, Poses, Practice = Load.module("src/shared/Plot"), Load.module("src/client/Controllers/Poses"), Load.module("src/client/Controllers/Practice")
	local PrizeView, Effects, Bodies = Load.module("src/client/Views/PrizeView"), Load.module("src/client/Fx/Effects"), Load.module("src/server/Services/Bodies")
	for _, m in W:GetChildren() do
		if m:IsA("Model") and (m.Name == "Cocoon" or m.Name == "Pet") or m.Name == "Shaft" then
			m:Destroy()
		end
	end
	local at, before = tonumber(process.env.AT or "2.4"), tonumber(process.env.STARS or "")
	local b = Bodies.bot("you", "You", W, nil, Load.module("src/shared/Config").Bots.cast[2])
	local feet, facing = V.new(6, Plot.FLOOR, -34), V.new(-0.5, 0, -1).Unit
	local camera = Load.Instance.new("Camera")
	local save = { step = 4, rides = 0, won = 0, orin = { snatched = true }, hatching = {}, weapon = "Bat" }
	local function behind()
		local back = V.new(facing.X, 0, facing.Z).Unit
		return CF.lookAt(feet + V.new(0, 9.5, 0) - back * 13, feet + V.new(0, 4.5, 0) + back * 4)
	end
	camera.CFrame, camera.FieldOfView = behind(), 70
	b.body.place(feet, facing)
	local root = b.model:FindFirstChild("HumanoidRootPart")
	b.model:SetAttribute("Fighter", nil) -- (nobody's a fighter at home, till he turns up)
	b.model:SetAttribute("Weapon", nil)
	local started, dt = Load.clock, 1 / 60
	if before then
		for n = 1, 40 do
			PrizeView.step(n * 0.05, 0.05, CF.new(), before, true, false, camera.CFrame.Position)
		end
	else
		for n = 0, math.floor((at + 1.7) * 60) do
			Load.clock = started + n * dt
			local f = Practice.peek()
			if f and f.stage ~= "film" then
				-- (What anybody would do.)
				local to = if f.stage == "loose" then f.drop else f.him
				local gap = V.new(to.X - feet.X, 0, to.Z - feet.Z)
				facing = if gap.Magnitude > 0.1 then facing:Lerp(gap.Unit, 0.2).Unit else facing
				local near = if f.stage == "loose" then 3 elseif f.stage == "hold" then 9 else 6
				if gap.Magnitude > near and f.stage ~= "hold" and f.stage ~= "won" then
					feet += gap.Unit * math.min(16 * dt, gap.Magnitude - near)
				end
				b.body.place(feet, facing)
				if f.stage == "chase" and gap.Magnitude < 8 then
					Practice.press("Hit")
				elseif f.stage == "loose" and gap.Magnitude < 4 then
					Practice.press("Grab")
				elseif f.stage == "hold" and f.act == "wind" and f.held > 2 then
					Practice.press("Hit")
				end
				if not Practice.filming() then
					camera.CFrame = camera.CFrame:Lerp(behind(), 0.12)
				end
			end
			PrizeView.step(Load.clock, dt, CF.new(), 4, not Practice.took(), Practice.on(), camera.CFrame.Position)
			posed(b.model, function()
				Practice.step({ now = Load.clock, dt = dt, frame = CF.new(), save = save, ready = true, paused = false, root = root, character = b.model, camera = camera, touch = false })
				Poses.step(b.model, dt)
			end)
			Effects.step(nil, dt)
		end
		local f = Practice.peek()
		print("STAGE", f and f.stage, f and f.act, f and f.hits, f and math.floor(f.held * 10) / 10)
	end
	do
		local p, l = camera.CFrame.Position, camera.CFrame.Position + camera.CFrame.LookVector * 10
		print(string.format("EYE %.2f,%.2f,%.2f %.2f,%.2f,%.2f %.1f", p.X, p.Y, p.Z, l.X, l.Y, l.Z, camera.FieldOfView))
	end
	settle(b.model) -- (and what's in their hand)
	local out = Load.dm:GetService("Workspace")
	for _, name in { "Practice", "Prize", "Effects" } do
		local f = out:FindFirstChild(name)
		if f then
			f.Parent = W
			for _, m in f:GetDescendants() do
				if m:IsA("Model") then
					for _ = 1, 3 do
						settle(m)
					end
				end
			end
		end
	end
end
-- The runaway cocoon, one of each kind it can be, in full flight along the road.
-- What somebody in their first battle sees marked (STEP: go, grab, chase or hit), from their own camera.
function SHOW.coach()
	SHOW.arena()
	local Coach, Room = Load.module("src/client/Controllers/Coach"), Load.module("src/shared/Room")
	local Bodies, Config = Load.module("src/server/Services/Bodies"), Load.module("src/shared/Config")
	local what = process.env.STEP or "go"
	for _, m in W:GetChildren() do
		if m:IsA("Model") and m.Name == "Cocoon" then
			m:Destroy()
		end
	end
	local feet = V.new(0, (Room.ground(0, 62)), 62)
	local spot = Room.Spots[1]
	for _, at in Room.Spots do
		spot = if (at - feet).Magnitude < (spot - feet).Magnitude then at else spot
	end
	if what == "grab" then
		feet = V.new(spot.X + 5, (Room.ground(spot.X + 5, spot.Z + 5)), spot.Z + 5)
	end
	local Cocoon = Load.module("src/shared/Models/Cocoon")
	local cocoons, fighters = {}, {}
	local function rival(at, to, holding)
		local b = Bodies.bot("r" .. #fighters, "Rival", W, Palette.Team[#fighters + 1], Config.Bots.cast[#fighters + 3])
		b.body.place(at, to)
		b.model:SetAttribute("Fighter", "r" .. #fighters)
		b.model:SetAttribute("Holding", holding)
		table.insert(fighters, b.model)
		settle(b.model)
		return b
	end
	local b = Bodies.bot("you", "You", W, nil, Config.Bots.cast[2])
	table.insert(fighters, b.model)
	b.model:SetAttribute("Fighter", "you")
	b.model:SetAttribute("Weapon", "Bat")
	local taken = what == "chase" or what == "hit"
	if taken then
		local at = if what == "hit" then feet + V.new(-2, 0, -5) else feet + V.new(-16, 0, -26)
		at = V.new(at.X, (Room.ground(at.X, at.Z)), at.Z)
		rival(at, V.new(-0.3, 0, -1).Unit, "c1")
		Cocoon.build("Rare", CF.new(at + V.new(0, 9, 0)), W)
		spot = at
	else
		local o = Cocoon.build("Rare", CF.new(spot + V.new(0, 3.6, 0)), W)
		local root = Load.Instance.new("Part")
		root.CFrame = CF.new(spot + V.new(0, 3, 0))
		root:SetAttribute("State", "free")
		root:SetAttribute("Rarity", "Rare")
		cocoons[1] = root
		rival(V.new(18, (Room.ground(18, 30)), 30), V.new(-1, 0, -0.4).Unit)
	end
	local facing = V.new(spot.X - feet.X, 0, spot.Z - feet.Z).Unit
	b.body.place(feet, facing)
	settle(b.model)
	local camera = Load.Instance.new("Camera")
	camera.CFrame, camera.FieldOfView = CF.lookAt(feet + V.new(0, 11, 0) - facing * 13, feet + V.new(0, 4.5, 0) + facing * 4), 70
	camera.ViewportSize = Load.roblox.Vector2.new(1280, 720)
	Load.dm:GetService("Workspace").CurrentCamera = camera
	local g
	for n = 1, 60 do
		Load.clock += 0.03
		g = Coach.step({
			now = n * 0.03, dt = 0.03, phase = "Fight", left = 60, touch = false, calm = false,
			save = { rides = 1, won = 0, step = 0 }, playing = true, root = b.model:FindFirstChild("HumanoidRootPart"), camera = camera,
			weapon = "Bat", swing = "Swing", holding = false, close = if what == "grab" then cocoons[1] else nil,
			cocoons = cocoons, fighters = fighters, me = "you", hunted = 0, shove = true, boost = true, abilities = {},
		})
	end
	print("TOLD", g and g.text)
	local p, l = camera.CFrame.Position, camera.CFrame.Position + camera.CFrame.LookVector * 10
	print(string.format("EYE %.2f,%.2f,%.2f %.2f,%.2f,%.2f %.1f", p.X, p.Y, p.Z, l.X, l.Y, l.Z, camera.FieldOfView))
	local f = Load.dm:GetService("Workspace"):FindFirstChild("Guide")
	if f then
		f.Parent = W
	end
end
function SHOW.runaway()
	SHOW.lobby()
	local Runaway, RunawayView = Load.module("src/shared/Runaway"), Load.module("src/client/Views/RunawayView")
	for k, rarity in { "Common", "Uncommon", "Rare", "Epic" } do
		local h = RunawayView.make(rarity)
		h.turn = 26 - k * 5
		for _ = 1, 2 do
			RunawayView.pose(h, Runaway.at(h.turn, 1), 1.7 + k * 0.31, 100, (k - 1) / 3)
		end
		for _, m in h.folder:GetChildren() do
			settle(m)
		end
	end
	local a, b = Runaway.at(16, 1), Runaway.at(21, 1)
	print("AT", a.Position, a.LookVector, b.Position)
end
-- One of the finer cocoons part way through opening: FILM=Secret AT=2.4 PET=raven. (The camera it would
-- have then is printed: tools/view wants it told.)
function SHOW.film()
	local Films = Load.module("src/client/Views/Films")
	local CocoonView, PetView = Load.module("src/client/Views/CocoonView"), Load.module("src/client/Views/PetView")
	local kind, at = process.env.FILM or "Secret", tonumber(process.env.AT or "3")
	local film = Films.list[kind]
	if not film.away then
		SHOW.floor(48, 48)
	end
	local cocoon = CocoonView.make(kind, W)
	local pet = PetView.make(process.env.PET or "lion", W, nil, { lit = true })
	local set = Films.make(kind, CF.new(0, 0, 0), W, cocoon, pet)
	pet.seed, cocoon.seed = 0, 0
	local cue = 1
	for n = 0, math.floor(at * 30) do
		local t = n / 30
		while film.cues[cue] and t >= film.cues[cue].at do
			film.cues[cue].act(set)
			cue += 1
		end
		if t < film.burst then
			film.move(set, t, t)
			PetView.pose(pet, CF.new(0, -400, 0), t, 0)
		else
			if not set.opened then
				set.opened = true
				film.open(set)
			end
			PetView.pose(pet, film.after(set, t - film.burst, t), t, 0)
		end
	end
	for _ = 1, 3 do -- (from the root out: a joint's first part, then what hangs from that)
		settle(cocoon.built.model)
		settle(pet.model)
	end
	local round, close, high, look = 18 - math.min(at, 8) * 3.5, 10.6, 4.7, 1
	if film.eye then
		round, close, high, look = film.eye(at)
		high, look = high - 2.9, look - 2.9
	end
	local a = math.rad(round)
	-- (Rotating (-close, high, 0) about the upright.)
	print(string.format("CAM [%.3f,%.3f,%.3f] [0,%.3f,0]", -close * math.cos(a), high, close * math.sin(a), look))
	local fx = W:FindFirstChild("Effects")
	if fx then
		fx:Destroy()
	end
end
local sky: any = nil -- the light it's drawn in, where that isn't an ordinary day
-- A cocoon opening, just as the player has it, words and all, at one moment of it: KIND=Rare PET=owl
-- FINISH=Gold DEVICE=phone (or tall). What's on the screen goes to <out>-ui.json; the camera is printed, for
-- tools/view.
-- (AT: hush, crack1, crack2, crack3, eye, out, yours, after; and +seconds. PRESS=0.3: somebody pressing that often.
-- FIRST=1: as somebody's very first.)
function SHOW.hatch()
	local env = process.env
	local Draw = require("./draw")
	SHOW.lobby()
	local Plot = Load.module("src/shared/Plot")
	local base = Plot.frame(1)
	Load.module("src/server/World/Base").build(W, base, 1)
	Load.services.UserInputService = { TouchEnabled = env.DEVICE ~= nil, MouseEnabled = env.DEVICE == nil, IsKeyDown = function() return false end }
	local Effects, Reveal = Load.module("src/client/Fx/Effects"), Load.module("src/client/Controllers/Reveal")
	local Look, Bodies = Load.module("src/client/UI/Look"), Load.module("src/server/Services/Bodies")
	local Lighting = Load.dm:GetService("Lighting")
	for name, x in { ClockTime = 14.2, Brightness = 2, Ambient = rgb(150, 145, 170), OutdoorAmbient = rgb(150, 145, 170), ColorShift_Top = rgb(255, 240, 220), ExposureCompensation = 0 } do
		Lighting[name] = x
	end
	local air = Load.Instance.new("Atmosphere")
	air.Parent = Lighting
	local size = ({ phone = { 844, 390 }, tall = { 390, 844 } })[env.DEVICE or ""] or { 1280, 720 }
	local view = Load.roblox.Vector2.new(size[1], size[2])
	local k, room = Look.fit(view, env.DEVICE ~= nil)
	Look.scale = k
	local gui = Load.Instance.new("PlayerGui")
	Reveal.mount(gui, room)
	local camera = Load.Instance.new("Camera")
	camera.ViewportSize, camera.FieldOfView = view, 70
	camera.CFrame = base * CF.lookAt(Plot.Nests[1] + V.new(-14, 9, 3), Plot.Nests[1] + V.new(0, 3, 0))
	local you = Bodies.bot("you", "You", W, Palette.Team[1]).model
	Bodies.place(you, base * V.new(4, 0, 24), base.LookVector)
	Reveal.who = function()
		return you
	end
	Reveal.stand = function()
		return base * CF.new(Plot.Spots[2]) * CF.Angles(0, math.pi, 0)
	end
	(if env.FIRST then Reveal.first else Reveal.start)({ nest = 1, rarity = env.KIND or "Rare", id = env.PET or "owl", uid = 7, new = env.OLD == nil, out = true, finish = env.FINISH, size = env.SIZE, luck = { gates = tonumber(env.GATES or "3"), times = 9 ^ tonumber(env.GATES or "3") } }, base)
	local want, more = string.match(env.AT or "out", "^(%a+%d?)%+?([%d%.]*)$")
	local press, since, t = tonumber(env.PRESS or ""), nil, 0
	while t < 30 do
		t += 1 / 60
		Load.clock += 1 / 60
		if press and math.floor(t / press) > math.floor((t - 1 / 60) / press) then
			Reveal.skip()
		end
		Reveal.step(Load.clock, 1 / 60, camera)
		Effects.step(camera, 1 / 60)
		local stage, _, cracks = Reveal.at()
		if since or stage == want or want == "crack" .. cracks or stage == nil and want == "after" then
			since = (since or -1 / 60) + 1 / 60
			if since >= (tonumber(more) or 0) then
				break
			end
		end
	end
	local home = W:FindFirstChild("Hatching") or W
	local double = home:FindFirstChild("Double")
	if double then
		posed(double, function() end)
		double.Parent = W
		you:Destroy()
	end
	for _ = 1, 3 do
		settle(home)
	end
	sky = { time = Lighting.ClockTime, bright = Lighting.Brightness, ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, top = Lighting.ColorShift_Top, exposure = Lighting.ExposureCompensation, haze = air.Haze, air = air.Density, airColour = air.Color, airFade = air.Decay }
	local c = camera.CFrame
	local ahead = c * V.new(0, 0, -10)
	print(string.format('SHOT {"name":"%s","pos":[%.3f,%.3f,%.3f],"look":[%.3f,%.3f,%.3f],"fov":%g,"shadows":%s,"exposure":-0.35,"bloom":0.35}', env.NAME or "hatch", c.X, c.Y, c.Z, ahead.X, ahead.Y, ahead.Z, camera.FieldOfView, tostring(Reveal.at() ~= "ride")))
	Draw.screen(gui, { view.X, view.Y }, string.gsub(out, "%.json$", "-ui.json"))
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
		posed(b.model, function()
			Poses.train(b.model, s.kind, ({ 0.1, 0.45, 0.17, 0.4 })[k])
		end)
	end
end
function SHOW.lobby()
	Load.module("src/server/World/Lobby").build(W)
end
-- The island in a season: LOOK_SEASON says which.
function SHOW.festival()
	SHOW.lobby()
	local Seasons = Load.module("src/shared/Seasons")
	Load.module("src/server/World/Festival").set(W.Lobby, Seasons.byId[process.env.LOOK_SEASON or "winter"])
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
-- Orin: at rest in the middle to walk round, and everything he does with his hands in a row behind.
function SHOW.orin()
	SHOW.floor(56, 56)
	local OrinView, Orin = Load.module("src/client/Views/OrinView"), Load.module("src/shared/Models/Orin")
	local list = {
		{ nil, 0, "Happy" }, { "Wave", 0.75, "Happy" }, { "Cheer", 1.55, "Happy" }, { "Point", 1, "Wink" }, { "Think", 1, "Curious" },
		{ "Sad", 1, "Worried" }, { "Urgent", 0.6, "Worried" }, { "Fly", 0, "Calm" },
	}
	for k, p in list do
		local b = Orin.build(nil)
		Orin.mood(b, p[3])
		OrinView.still(b, p[1], p[2], if k == 1 then CF.new(0, 0, 0) else CF.new((k - 5) * 9, 0, 40) * CF.Angles(0, if p[1] == "Fly" then 0.9 else 0, 0))
		b.model.Parent = W
		if k == 1 then
			local n = 0
			for _, d in b.model:GetDescendants() do
				if d:IsA("BasePart") then n += 1 end
			end
			require("@lune/stdio").ewrite("Orin: " .. n .. " parts\n")
		end
	end
	Kit.block(W, "Player", V.new(2, 5, 1), CF.new(7, 2.5, 0), Palette.Blue)
end
-- Orin where he'll be: in your hall as you arrive, by the first cocoon, and on the way to the elevator.
function SHOW.orinhome()
	SHOW.base()
	local Plot = Load.module("src/shared/Plot")
	local OrinView, Orin = Load.module("src/client/Views/OrinView"), Load.module("src/shared/Models/Orin")
	for _, p in { { V.new(9, Plot.FLOOR, -33), Plot.Arrive, "Wave", 0.75 }, { V.new(-8, 0, 30), V.new(0, 0, 8), "Point", 1 } } do
		local b = Orin.build(nil)
		Orin.mood(b, "Happy")
		OrinView.still(b, p[3], p[4], CF.lookAt(p[1], V.new(p[2].X, p[1].Y, p[2].Z)))
		b.model.Parent = W
	end
	Kit.block(W, "Player", V.new(2, 5, 1), CF.new(Plot.Arrive + V.new(0, 2.5, 0)), Palette.Blue)
end
-- His five faces, as they are in the corner of a panel.
function SHOW.orinfaces()
	local OrinView, Orin = Load.module("src/client/Views/OrinView"), Load.module("src/shared/Models/Orin")
	for k, mood in { "Happy", "Calm", "Curious", "Wink", "Worried" } do
		local b = Orin.bust(nil)
		Orin.mood(b, mood)
		OrinView.still(b, nil, 0, CF.new((3 - k) * 7, -4.6, 0) * CF.Angles(0, -0.3, 0))
		b.model.Parent = W
	end
	Kit.block(W, "Back", V.new(80, 30, 1), CF.new(0, 0, 8), rgb(58, 44, 104), { shadow = false })
end
-- One of the owner's shows over the island: LOOK_SKY says which sky, LOOK_T how far into it (seconds).
function SHOW.show()
	SHOW.lobby()
	local Base = Load.module("src/server/World/Base")
	local Plot = Load.module("src/shared/Plot")
	local ShowView = Load.module("src/client/Views/ShowView")
	local Shows = Load.module("src/shared/Shows")
	Load.module("src/server/World/Sky").set()
	for k = 1, Plot.COUNT do
		Base.build(W, Plot.frame(k), k)
	end
	local kind = process.env.LOOK_SKY or "Thunder"
	local plan
	if kind == "Chaos" then
		plan = Shows.plan("Mega", 4)
	else
		-- (By a sky's name, or a show's, like Halloween or Christmas.)
		plan = Shows.plan(kind, 7)
	end
	local act = plan.acts[tonumber(process.env.LOOK_ACT or "0")] or plan.acts[#plan.acts]
	kind = act.kind
	local want = act.from + tonumber(process.env.LOOK_T or "12")
	local eye = Plot.CENTRE + V.new(0, 5, 70)
	-- (Up to the moment, so that everything that should be on its way is.)
	local t = want - 6
	while t < want do
		t += 0.05
		ShowView.step(t, 0.05, plan, t, eye, eye)
		Load.module("src/client/Views/HuntView").step(t, plan, t, eye, eye)
		Load.module("src/client/Fx/Effects").step(nil, 0.05)
	end
	-- (Some people, lit up by it; the one in the middle is the owner.)
	local Bodies, AuraView = Load.module("src/server/Services/Bodies"), Load.module("src/client/Views/AuraView")
	for k = 1, tonumber(process.env.LOOK_PEOPLE or "5") do
		local x = (k - 3) * 9
		local at = Plot.CENTRE + V.new(x, 0.4, 44 + math.abs(k - 3) * 4)
		local b = Bodies.bot("look" .. k, "Bot", W, Palette.Team[k])
		Bodies.place(b.model, at, V.new(0, 0, 1))
		local own = if kind == "Chaos" then ({ "Storm", "Ice", "Royal", "Fire", "Cosmic" })[k] else AuraView.OF[kind]
		AuraView.make(W, own, if k == 3 then 1.75 else 1, k == 3).step(at, want, 1)
	end
	for _, name in { "Giants", "Hunt" } do
		if W:FindFirstChild(name) then
			settle(W[name])
			settle(W[name])
		end
	end
	local first = act.lights[1]
	print("a light at", first and (first.spot - Plot.CENTRE), "seconds", want)
	sky = Load.module("src/client/Views/Mood").LIGHTS[kind]
end
-- One of them where there's a battle on: LOOK_PLACE says where (an arena, or domain), LOOK_SKY which sky, LOOK_T how
-- far into it. With LOOK_FIGHT, Vespera's there too. (It's all moved so the middle of the place is at nought.)
function SHOW.away()
	local place, kind = process.env.LOOK_PLACE or "Garden", process.env.LOOK_SKY or "Thunder"
	local ShowView, Shows, Mood = Load.module("src/client/Views/ShowView"), Load.module("src/shared/Shows"), Load.module("src/client/Views/Mood")
	local Bodies, Weapon = Load.module("src/server/Services/Bodies"), Load.module("src/shared/Models/Weapon")
	local Room, away = Load.module("src/shared/Room"), Load.module("src/shared/Config").Shows.Away
	local middle, own = Shows.middle(place), "Night"
	if place ~= "domain" then
		Room.use(place)
		SHOW.arena()
		own = place
	elseif process.env.LOOK_FIGHT then
		SHOW.battle()
		for _, d in W:GetDescendants() do
			if d:IsA("BasePart") then d.CFrame = d.CFrame + middle end
		end
	else
		SHOW.domain()
		for _, d in W:GetDescendants() do
			if d:IsA("BasePart") then d.CFrame = d.CFrame + middle end
		end
	end
	local plan = Shows.plan(if kind == "Chaos" then "Mega" else kind, 7, place)
	local act = plan.acts[#plan.acts]
	local want = act.from + tonumber(process.env.LOOK_T or "12")
	local stands = place == "domain" or process.env.LOOK_STAND ~= nil
	local at = if not stands then Room.Arrivals[1] elseif place == "domain" then middle + Load.module("src/shared/Domain").Terrace.at else V.new(Room.Stand.x, Room.Stand.y, Room.Stand.z)
	if place == "domain" and process.env.LOOK_FIGHT then
		at = middle + V.new(0, 0, 30)
		local her = Load.Instance.new("Folder")
		her.Name = "Vespera"
		her:SetAttribute("Stage", "Fight")
		her.Parent = Load.dm:GetService("ReplicatedStorage")
	end
	ShowView.place(place)
	local t = want - 6
	while t < want do
		t += 0.05
		ShowView.step(t, 0.05, plan, t, at, at + V.new(0, 5, 0))
		Load.module("src/client/Fx/Effects").step(nil, 0.05)
	end
	if W:FindFirstChild("Giants") then
		settle(W.Giants)
		settle(W.Giants)
	end
	if place ~= "domain" then
		for k = 1, 7 do
			local spot = Room.Spots[k + 1]
			local side = V.new(if k % 2 == 0 then 6 else -5, 0, if k % 3 == 0 then 5 else -4)
			local b = Bodies.bot("look" .. k, "Bot", W, Palette.Team[k])
			Bodies.place(b.model, spot + side, -side.Unit)
			Weapon.build(({ "Bat", "Pan", "Glove" })[k % 3 + 1], b.model:FindFirstChild("Right Arm").CFrame * CF.new(0, -1, 0) * CF.Angles(math.rad(-90), 0, 0), W)
		end
	end
	for _, l in act.lights do
		if l.at <= want and l.lands > want then
			print("a light at", l.spot - middle, if l.wait then "(where they wait)" else "")
		end
	end
	for _, g in Load.module("src/client/Views/TitanView").list() do
		print("the giant at", g.at.Position - middle)
	end
	for _, d in W:GetDescendants() do
		if d:IsA("BasePart") then d.CFrame = d.CFrame - middle end
	end
	sky = Mood.under(Mood.LIGHTS[own], Mood.LIGHTS[kind], if place == "domain" then away.domain else away.light)
end

-- Everything there is to find (Shared/Hunts), and the golden one of each: close up.
function SHOW.finds()
	SHOW.floor(44, 24)
	local Find = Load.module("src/shared/Models/Find")
	for k, hunt in { "Pumpkins", "Eggs", "Gifts", "Letters", "Clovers", "Turkeys" } do
		for n = 0, 1 do
			local b = Find.build(hunt, n == 1, k + 1)
			local at = CF.new((k - 3.5) * 8, 0, 6 - n * 10) * CF.Angles(0, 0.3 - k * 0.1, 0)
			for _, p in b.pieces do
				p.part.CFrame = at * (if p.joint then b.joints[p.joint] else CF.new()) * p.off
			end
			b.model.Parent = W
		end
	end
end

-- One of the owner's pokes: LOOK_POKE says which, LOOK_T how long since, LOOK_PLACE where (home, arena, domain).
-- They're all looking up the island, away from the camera's usual spot.
function SHOW.poke()
	local Plot, Domain = Load.module("src/shared/Plot"), Load.module("src/shared/Domain")
	local place = process.env.LOOK_PLACE or "home"
	local C = if place == "home" then Plot.CENTRE elseif place == "domain" then Domain.CENTRE else V.new(0, 0, 0)
	if place == "home" then
		SHOW.lobby()
		Load.module("src/server/World/Sky").set()
		for k = 1, Plot.COUNT do
			Load.module("src/server/World/Base").build(W, Plot.frame(k), k)
		end
	else
		SHOW[place]()
	end
	local Bodies, Poses = Load.module("src/server/Services/Bodies"), Load.module("src/client/Controllers/Poses")
	for k = 1, 5 do
		local b = Bodies.bot("look" .. k, "Bot", W, Palette.Team[k])
		local at = C + (if place == "home" then V.new((k - 3) * 10, 0.4, 44 + math.abs(k - 3) * 5) else V.new((k - 3) * 14, 0.4, 30 - k % 2 * 24))
		Bodies.place(b.model, at, if process.env.LOOK_FACE then V.new(0, 0, 1) else V.new(0, 0, -1))
		local p = Load.Instance.new("Player")
		p.Name, p.UserId = "Look" .. k, k
		p:SetAttribute("Place", if place == "home" then "home" else place)
		p.Character = b.model
		table.insert(Load.players, p)
		if k == 3 then
			Load.services.Players.LocalPlayer = p
		end
	end
	local PokeView, Effects, Spare = Load.module("src/client/Views/PokeView"), Load.module("src/client/Fx/Effects"), Load.module("src/client/Spare")
	local want, t = tonumber(process.env.LOOK_T or "1"), 0
	local eye = CF.lookAt(C + V.new(0, 12, 70), C)
	PokeView.go(process.env.LOOK_POKE or "Boom", 0, tonumber(process.env.LOOK_SEED or "4"), 3)
	while t < want do
		t += 1 / 30
		Load.clock += 1 / 30
		Spare.frame(true)
		PokeView.step(Load.clock, 1 / 30, eye)
		Effects.step(nil, 1 / 30)
		PokeView.poses(Load.clock)
	end
	settle(W)
	local n = 0
	for _, d in W.Pokes:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
			d.CFrame -= if place == "domain" then C else V.new(0, 0, 0)
		end
	end
	print("parts", n)
end
-- Orin on his stage: LOOK_PROP says what with, LOOK_T how long since it happened (before: less than nothing).
function SHOW.stage()
	local StageView, OrinView = Load.module("src/client/Views/StageView"), Load.module("src/client/Views/OrinView")
	local t = tonumber(process.env.LOOK_T or "0.1")
	local prop = process.env.LOOK_PROP or "Button"
	local at = StageView.FRAME
	local stage = StageView.make(W, prop)
	stage.step(t, false)
	local acts = { Button = "Slam", Mega = "Slam", Lever = "Pull", Rocket = "Spark", Globe = "Shake", Cord = "Tug", Tap = "Twist" }
	local him = OrinView.actor(W)
	him.play(acts[prop], t + 1.5, at * (if prop == "Mega" then CF.new(0, 0, 1) else CF.new()), 1)
	him.face(if t < 0 then "Curious" else "Happy", false, 1)
	for _, d in W:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = d.CFrame - at.Position
		end
	end
end
-- A whole scene as it's filmed: LOOK_SCENE which (a show, or Gate), LOOK_T when in it. Where the camera is goes to
-- the file LOOK_CAM names.
function SHOW.scene()
	SHOW.lobby()
	local Base, Plot = Load.module("src/server/World/Base"), Load.module("src/shared/Plot")
	local ShowView, Shows = Load.module("src/client/Views/ShowView"), Load.module("src/shared/Shows")
	local ShowScene, Mood = Load.module("src/client/Controllers/ShowScene"), Load.module("src/client/Views/Mood")
	Load.module("src/server/World/Sky").set()
	for k = 1, Plot.COUNT do
		Base.build(W, Plot.frame(k), k)
	end
	local id, want = process.env.LOOK_SCENE or "Admin", tonumber(process.env.LOOK_T or "1")
	local plan = if id ~= "Gate" then Shows.plan(id, 4) else nil
	local at = Plot.CENTRE + V.new(0, 5, 70)
	local camera = { CFrame = CF.new(at), CameraType = "Custom", FieldOfView = 70 }
	if id == "Gate" then
		Load.module("src/server/World/Gate").build(W.Lobby)
		ShowScene.step({ now = 99, plan = nil, t = 0, free = true, at = at, camera = camera })
		ShowScene.gate(function() end)
		local GateView = Load.module("src/client/Views/GateView")
		GateView.still(math.clamp((want - 5) / 2.6, 0, 1))
		W.GateView.GateWings.Core.CFrame = GateView.FRAME
		settle(W.GateView)
	end
	local t = 0
	while t < want do
		ShowScene.step({ now = 100 + t, plan = plan, t = if plan then t else 0, free = true, at = at, camera = camera })
		ShowView.step(100 + t, 1 / 30, plan, t, at, camera.CFrame.Position)
		Load.module("src/client/Fx/Effects").step(nil, 1 / 30)
		t += 1 / 30
		Load.clock += 1 / 30
	end
	if W:FindFirstChild("Giants") then
		settle(W.Giants)
		settle(W.Giants)
	end
	local p, l = camera.CFrame.Position, camera.CFrame.Position + camera.CFrame.LookVector * 20
	require("@lune/fs").writeFile(process.env.LOOK_CAM, string.format('[{"name":"p","pos":[%f,%f,%f],"look":[%f,%f,%f],"fov":%f,"shadows":true,"bloom":0.35}]', p.X, p.Y, p.Z, l.X, l.Y, l.Z, camera.FieldOfView))
	if plan and want > 5.4 then
		sky = Mood.LIGHTS[plan.acts[1].kind]
	end
end
SHOW[what]()
-- (The picture maker knows parts only: a beam is drawn as a stack of thin sheets, seen from the front.)
for _, b in W:GetDescendants() do
	local dim = 1
	if b:IsA("Beam") then
		local ok, bright = pcall(function()
			return b.Brightness
		end)
		dim = if ok and type(bright) == "number" then math.min(1, bright) else 1
	end
	if b:IsA("Beam") and (b.Parent.Name == "Rays" and b.Parent.Parent.Name == "Gold") then
		local a, way = b.Parent.CFrame.Position, b.Attachment1.Position
		for k = 0, 11 do
			local t = (k + 0.5) / 12
			Kit.block(W, "Beam", V.new(b.Width0 + (b.Width1 - b.Width0) * t, 0.01, way.Magnitude / 12), CF.lookAt(a + way * t, a + way * (t + 0.1), V.new(0, 0, 1)), b.Color.Keypoints[1].Value, { material = Load.roblox.Enum.Material.Neon, fade = 1 - (0.5 - 0.5 * t) * 0.6 * dim, shadow = false })
		end
	elseif b:IsA("Beam") and b.Parent.Name == "Rays" then
		-- (One that leans any way it likes, and faces the camera.)
		if b.Enabled then
			local turned = b.Parent.CFrame
			local a, c = turned.Position, turned * b.Attachment1.Position
			local up = (c - a).Unit
			for k = 0, 11 do
				local t = (k + 0.5) / 12
				local see = 0.42 + 0.58 * t
				Kit.block(W, "Beam", V.new(b.Width0 + (b.Width1 - b.Width0) * t, (c - a).Magnitude / 12, 0.01), CF.fromMatrix(a + (c - a) * t, up:Cross(-turned.LookVector), up, -turned.LookVector), b.Color.Keypoints[1].Value, { material = Load.roblox.Enum.Material.Neon, fade = see, shadow = false })
			end
		end
	elseif b:IsA("Beam") and (b.Name == "Flame" or b.Parent.Name == "Ray") then
		-- (A tongue of somebody's aura, or a sky's own light: from one point to another, however it leans.)
		local at = b.Parent.CFrame
		local a, c = at * b.Attachment0.Position, at * b.Attachment1.Position
		local up = (c - a).Unit
		local keys = b.Transparency.Keypoints
		for k = 0, 7 do
			local t, see = (k + 0.5) / 8, 1
			for n = 1, #keys - 1 do
				local x, y = keys[n], keys[n + 1]
				if t >= x.Time and t <= y.Time then
					see = x.Value + (y.Value - x.Value) * (t - x.Time) / (y.Time - x.Time)
				end
			end
			local colour = b.Color.Keypoints[1].Value:Lerp(b.Color.Keypoints[#b.Color.Keypoints].Value, t)
			Kit.block(W, "Beam", V.new(math.max(0.02, b.Width0 + (b.Width1 - b.Width0) * t), (c - a).Magnitude / 8, 0.01), CF.fromMatrix(a + (c - a) * t, up:Cross(V.new(0, 0, 1)).Unit, up), colour, { material = Load.roblox.Enum.Material.Neon, fade = 1 - (1 - see) * dim, shadow = false })
		end
	elseif b:IsA("Beam") then
		local from, high = b.Attachment0.Parent.CFrame.Position, b.Attachment1.Position.Y - b.Attachment0.Position.Y
		for k = 0, 15 do
			local t, see = (k + 0.5) / 16, 1
			local keys = b.Transparency.Keypoints
			for n = 1, #keys - 1 do
				local x, y = keys[n], keys[n + 1]
				if t >= x.Time and t <= y.Time then
					see = x.Value + (y.Value - x.Value) * (t - x.Time) / (y.Time - x.Time)
				end
			end
			Kit.block(W, "Beam", V.new(b.Width0 + (b.Width1 - b.Width0) * t, high / 16, 0.01), CF.new(from + V.new(0, t * high, 0)), b.Color.Keypoints[1].Value, { material = Load.roblox.Enum.Material.Neon, fade = 1 - (1 - see) * dim, shadow = false })
		end
	end
end
local night = what == "observatory" or process.env.NIGHT ~= nil
require("../tools/view/export")(W, if sky then { ClockTime = sky.time, Brightness = sky.bright, Ambient = sky.ambient:Lerp(rgb(0, 0, 0), 0.35), OutdoorAmbient = sky.outdoor, ExposureCompensation = sky.exposure - 0.35, sky = sky } elseif night then { ClockTime = 0.4, Brightness = 2, Ambient = rgb(92, 94, 136), OutdoorAmbient = rgb(134, 138, 194), ExposureCompensation = 0 } else { ClockTime = 14, Brightness = 2, Ambient = rgb(92, 86, 120), OutdoorAmbient = rgb(110, 104, 140), ExposureCompensation = 0 }, out)
