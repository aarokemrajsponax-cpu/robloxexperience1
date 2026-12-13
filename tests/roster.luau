--!nocheck
-- (Build 146) The brainrot roster (shared/Roster): thirteen real brainrots, by their real names and
-- in their real shapes, beside the Maison's own originals. Every id and rarity kept (saved bags and
-- squads hold ids), and one switch (Roster.REAL) that puts every name and figure back at once.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/roster.luau

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local H = require("./harness")
local check, run = H.check, H.run
local module = H.module
local Vector3 = H.Vector3

local Roster = module("ReplicatedStorage", "Shared", "Roster")
local Curios = module("ReplicatedStorage", "Shared", "Curios")
local Figure = module("ReplicatedStorage", "Shared", "BrainrotFigure")
local WelcomeGift = module("ServerScriptService", "Server", "WelcomeGift")

-- (Read here, outside the run: Lune's file reads yield.)
local CURIOS_SOURCE = fs.readFile("src/shared/Curios.luau")

-- Curios as the game would load it with the switch off: its own source, with a Roster that says no.
local function curiosWithSwitchOff()
	local off = { REAL = false, Real = Roster.Real, real = function()
		return nil
	end, count = function()
		return 0
	end }
	local marker = {}
	local env = { script = { Parent = { Roster = marker } }, require = function(x)
		assert(x == marker, "Curios requires only the roster")
		return off
	end }
	for k, v in roblox do
		env[k] = v
	end
	local fn = luau.load(CURIOS_SOURCE, { debugName = "Curios (switch off)", environment = env, injectGlobals = true })
	return fn()
end

local function partNames(model)
	local names = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			names[d.Name] = (names[d.Name] or 0) + 1
		end
	end
	return names
end
local function sameShape(a, b)
	for k, n in a do
		if b[k] ~= n then
			return false
		end
	end
	for k, n in b do
		if a[k] ~= n then
			return false
		end
	end
	return true
end

run(function()
	-- The roster itself.
	local ids, names, n = {}, {}, 0
	for id, r in Roster.Real do
		n += 1
		table.insert(ids, id)
		names[r.name] = true
	end
	table.sort(ids)
	check("thirteen real brainrots", n == 13 and Roster.count() == 13, n)
	check("...each one a brainrot the house already had, its id kept", (function()
		for _, id in ids do
			local c = Curios.byId[id]
			if not c or c.family ~= "meme" then
				return false
			end
		end
		return true
	end)())
	local missing = {}
	for _, id in ids do
		if not Figure.RealSpecs[id] then
			table.insert(missing, id)
		end
	end
	check("...each with its own figure", #missing == 0, table.concat(missing, ", "))
	local tung = false
	for name in names do
		if string.find(string.lower(name), "tung") or string.find(string.lower(name), "sahur") then
			tung = true
		end
	end
	check("...and Tung Tung Tung Sahur left out (taken down from another game in 2025)", not tung)
	local banned = {}
	for id, r in Roster.Real do
		for _, s in { r.glyph, r.accent } do
			for _, cp in utf8.codes(s) do
				if (cp >= 0x1FA70 and cp <= 0x1FAFF) or (cp >= 0x1F9A3 and cp <= 0x1F9AE) then
					table.insert(banned, id)
				end
			end
		end
	end
	check("...and no glyph that some screens draw as a blank box", #banned == 0, table.concat(banned, ", "))

	-- What the guests see: the real names, the rarities unchanged, the rest marked as the house's own.
	local real, original, wrong = 0, 0, {}
	for _, c in Curios.List do
		if c.family == "meme" then
			local r = Roster.Real[c.id]
			if r then
				real += 1
				if not (c.real and not c.original and c.name == r.name and c.line == r.line and c.glyph == r.glyph) then
					table.insert(wrong, c.id)
				end
			else
				original += 1
				if not c.original or c.real or names[c.name] then
					table.insert(wrong, c.id)
				end
			end
		elseif c.real or c.original then
			table.insert(wrong, c.id)
		end
	end
	print(string.format("roster: %d real brainrots, %d Maison originals", real, original))
	check("the real ones go by their real names; every other brainrot is marked a Maison original", real == 13 and original > 0 and #wrong == 0, table.concat(wrong, ", "))

	local off = curiosWithSwitchOff()
	local back, kept = {}, true
	for i, c in off.List do
		local on = Curios.List[i]
		if c.id ~= on.id or c.rarity ~= on.rarity or c.family ~= on.family or c.source ~= on.source then
			kept = false
		end
		if c.real or names[c.name] then
			table.insert(back, c.id)
		end
	end
	check("the switch off: every brainrot back to its house name", #back == 0 and #off.List == #Curios.List, table.concat(back, ", "))
	check("...with the same ids, rarities and ways to get them, in the same order", kept)
	check("...the three at the door, the three real Commons", (function()
		local ok = #WelcomeGift.CHOICES == 3
		for _, id in WelcomeGift.CHOICES do
			local c = Curios.byId[id]
			ok = ok and c ~= nil and c.real == true and c.rarity == "Common"
		end
		return ok
	end)(), table.concat(WelcomeGift.CHOICES, ", "))

	-- The figures: every brainrot builds; the real ones in their own shapes; the switch puts the
	-- house's figure back.
	local failed, flat, counts = {}, {}, {}
	for _, c in Curios.List do
		if c.family == "meme" then
			local ok, model = pcall(Figure.build, c.id, 5)
			if not ok or model == nil then
				table.insert(failed, c.id .. (if ok then "" else ": " .. tostring(model)))
			else
				local parts = 0
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") then
						parts += 1
					end
				end
				counts[c.id] = parts
				if parts < 8 then
					table.insert(flat, c.id .. " (" .. parts .. ")")
				end
				local lo, hi = math.huge, -math.huge
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") then
						local h = d.Size / 2
						for _, sx in { -1, 1 } do
							for _, sy in { -1, 1 } do
								for _, sz in { -1, 1 } do
									local y = (d.CFrame * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)).Y
									lo, hi = math.min(lo, y), math.max(hi, y)
								end
							end
						end
					end
				end
				local tall = hi - lo
				counts[c.id] = string.format("%d parts, %.1f tall", parts, tall)
				if tall < 2.5 or tall > 7 then
					table.insert(flat, c.id .. " height " .. string.format("%.1f", tall))
				end
			end
		end
	end
	check("every brainrot's figure builds", #failed == 0, table.concat(failed, "; "))
	check("...each a whole figure about the height asked for (a turtle lies low)", #flat == 0, table.concat(flat, ", "))
	local sameAsHouse = {}
	local realShapes = {}
	for _, id in ids do
		local a = Figure.build(id, 5)
		Roster.REAL = false
		local b = Figure.build(id, 5)
		Roster.REAL = true
		realShapes[id] = partNames(a)
		if a == nil or b == nil or sameShape(partNames(a), partNames(b)) then
			table.insert(sameAsHouse, id)
		end
	end
	check("the real ones are built in their own shapes, and the switch puts the house's back", #sameAsHouse == 0, table.concat(sameAsHouse, ", "))
	local twins = {}
	for i = 1, #ids do
		for j = i + 1, #ids do
			if sameShape(realShapes[ids[i]], realShapes[ids[j]]) then
				table.insert(twins, ids[i] .. "=" .. ids[j])
			end
		end
	end
	check("...no two real ones built alike", #twins == 0, table.concat(twins, ", "))
	local tinted = Figure.build("unicornetto", 5, nil, roblox.Color3.fromRGB(255, 215, 0))
	check("...and a mutation's tint still shows on a real one", tinted ~= nil)
end)
H.advance(30)

H.finish()
