--!strict
-- The owner's crown: a gold band with rubies, tall points and short ones, four arches closing over a velvet
-- cap, and an orb on the top. It turns over their head on the island (client/Views/CrownTag), and stands on
-- what they say (client/UI/Decree). It rests on `at`, about three studs across and three high (`size` times).

local Kit = require(script.Parent.Parent.Kit)

local Crown = {}

local CF, V = CFrame.new, Vector3.new
local rad = math.rad
local GOLD, BRIGHT, DEEP = Color3.fromRGB(255, 190, 44), Color3.fromRGB(255, 226, 122), Color3.fromRGB(204, 126, 20)
local RUBY, SPARK = Color3.fromRGB(224, 22, 58), Color3.fromRGB(255, 150, 160)
local VELVET, PEARL = Color3.fromRGB(134, 14, 44), Color3.fromRGB(255, 248, 236)
local METAL: Kit.Look = { shine = 0.22 }
local GEM: Kit.Look = { shine = 0.3, shadow = false }
local LIT: Kit.Look = { material = Enum.Material.Neon, shadow = false }

function Crown.build(at: CFrame, parent: Instance?, size: number?): (Model, Part)
	local m = Kit.model(nil, "OwnerCrown")
	local root = Kit.block(m, "Root", V(1, 1, 1), at * CF(0, 1.3, 0), GOLD, { fade = 1, shadow = false })
	m.PrimaryPart = root
	local R = 1.32
	-- (A cut stone in its setting, facing outwards.)
	local function stone(cf: CFrame, wide: number, tall: number)
		Kit.egg(m, "Setting", V(wide * 1.42, tall * 1.36, 0.2), cf, BRIGHT, METAL)
		Kit.egg(m, "Ruby", V(wide, tall, 0.3), cf * CF(0, 0, -0.06), RUBY, GEM)
		Kit.egg(m, "Glint", V(wide * 0.26, tall * 0.3, 0.06), cf * CF(wide * 0.17, tall * 0.2, -0.2), SPARK, LIT)
	end
	-- The band, between two bright rims.
	Kit.ring(m, "Band", R * 2, 0.16, 0.62, at * CF(0, 0.5, 0), { GOLD }, 28, METAL)
	Kit.ring(m, "Rim", R * 2 + 0.12, 0.28, 0.17, at * CF(0, 0.13, 0), { BRIGHT }, 28, METAL)
	Kit.ring(m, "Rim", R * 2 + 0.08, 0.22, 0.12, at * CF(0, 0.84, 0), { BRIGHT }, 28, METAL)
	-- The cap inside.
	Kit.egg(m, "Velvet", V(R * 1.94, 2.1, R * 1.94), at * CF(0, 1.05, 0), VELVET, { material = Enum.Material.Fabric })
	for k = 0, 7 do
		local turn = at * CFrame.Angles(0, k * rad(45), 0)
		local tall = k % 2 == 0
		stone(turn * CF(0, 0.48, -R - 0.07), if tall then 0.42 else 0.26, if tall then 0.4 else 0.26)
		if tall then
			-- A tall point, like a lily: a spear with a leaf to either side.
			local foot = turn * CF(0, 0.86, -R) * CFrame.Angles(rad(9), 0, 0)
			Kit.egg(m, "Point", V(0.52, 1.42, 0.2), foot * CF(0, 0.52, 0), GOLD, METAL)
			for side = -1, 1, 2 do
				Kit.egg(m, "Leaf", V(0.26, 0.74, 0.17), foot * CF(side * 0.3, 0.42, 0) * CFrame.Angles(0, 0, -side * rad(38)), BRIGHT, METAL)
			end
			stone(foot * CF(0, 0.5, -0.05), 0.24, 0.42)
			Kit.ball(m, "Pearl", 0.27, foot * CF(0, 1.3, 0), PEARL, GEM)
			-- And from behind it an arch, up and over to the middle.
			local from = V(0, 1.15, -R + 0.1)
			local last = from
			for j = 1, 6 do
				local t = j / 6
				local a = t * rad(90)
				local to = V(0, 1.15 + math.sin(a) * 1.18 - math.sin(t * math.pi) * -0.12, (-R + 0.1) * math.cos(a) ^ 0.8)
				Kit.block(m, "Arch", V(0.2, 0.13, (to - last).Magnitude * 1.2), turn * CFrame.lookAt((to + last) / 2, to), if j % 2 == 0 then GOLD else BRIGHT, METAL)
				if j < 6 then
					Kit.ball(m, "Pearl", 0.13, (turn * CF(to + V(0, 0.1, 0))), PEARL, GEM)
				end
				last = to
			end
		else
			-- A short one, with a pearl.
			local foot = turn * CF(0, 0.86, -R) * CFrame.Angles(rad(9), 0, 0)
			Kit.egg(m, "Point", V(0.34, 0.78, 0.17), foot * CF(0, 0.22, 0), DEEP, METAL)
			Kit.ball(m, "Pearl", 0.24, foot * CF(0, 0.66, 0), PEARL, GEM)
		end
	end
	-- The orb, with a stone shaped like a drop over it.
	Kit.cylinder(m, "Collar", 0.52, 0.12, at * CF(0, 2.36, 0), BRIGHT, METAL)
	Kit.ball(m, "Orb", 0.54, (at * CF(0, 2.62, 0)), GOLD, METAL)
	Kit.ring(m, "Belt", 0.56, 0.05, 0.08, at * CF(0, 2.62, 0), { BRIGHT }, 12, METAL)
	Kit.egg(m, "Ruby", V(0.26, 0.44, 0.26), at * CF(0, 3.04, 0), RUBY, GEM)
	Kit.egg(m, "Glint", V(0.07, 0.14, 0.05), at * CF(0.05, 3.1, -0.12), SPARK, LIT)
	if size and size ~= 1 then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Size = (p.Size * size):Max(Vector3.one * 0.05)
				p.CFrame = p.CFrame + (p.CFrame.Position - at.Position) * (size - 1)
			end
		end
	end
	if parent then
		m.Parent = parent
	end
	return m, root
end

return Crown
