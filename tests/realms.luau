-- The places a cocoon flies through (Shared/Climb says which; Views/Realms is all of them): that every one that's asked
-- for is there, is cheap enough for a phone, is only ever parts, keeps out of the cocoon's way, and is all gone after.
--   lune run tests/realms.luau [count]: how many parts are in each, too
local process = require("@lune/process")
local Load = require("./load")
local check = Load.check
local Instance, CFrame, Vector3 = Load.Instance, Load.CFrame, Load.roblox.Vector3
local Climb, Config = Load.module("src/shared/Climb"), Load.module("src/shared/Config")
local Realms, RealmKit = Load.module("src/client/Views/Realms"), Load.module("src/client/Views/RealmKit")
local Workspace = Load.dm:GetService("Workspace")

local HIGH, PARTS, LETTERS, CLEAR = 150, 90, 22, 5
local STAGE = CFrame.new(300, 1700, -200) * CFrame.Angles(0, 2.1, 0)

-- Every name there is in Climb, and who wants it.
local wanted, names = {}, {}
local function want(name, who)
	if not wanted[name] then
		wanted[name] = who
		table.insert(names, name)
	end
end
for kind, road in Climb.ROADS do
	for _, name in road do
		want(name, kind)
	end
	check(kind .. " has a realm for every gate there could be", #road >= Climb.MOST, #road)
end
for _, name in Climb.plan("no such kind", "pup", Climb.MOST).road do
	want(name, "a season's own")
end
for kind, name in Climb.TOPS do
	want(name, "the top of " .. kind)
end
for kind, down in Climb.DOWN do
	for _, name in down do
		want(name, "the way down from " .. kind)
	end
end
for _, name in Climb.LADDER do
	want(name, "the dimensions")
end
table.sort(names)
do
	local missing = {}
	for _, name in names do
		if not Realms.all[name] then
			table.insert(missing, name .. " (" .. wanted[name] .. ")")
		end
	end
	check(string.format("every realm in Climb is made (%d of %d)", #names - #missing, #names), #missing == 0, table.concat(missing, ", "))
	local idle = {}
	for name in Realms.all do
		if not wanted[name] then
			table.insert(idle, name)
		end
	end
	check("...and none's made that nobody goes through", #idle == 0, table.concat(idle, ", "))
end

-- How near a part comes to the line up the middle. (Near enough: a wedge by its slope, an egg by how much it has to
-- swell to get there.)
local function near(p)
	local half = p.Size / 2
	-- (What hangs from something else is wherever that's got to.)
	local weld = p:FindFirstChildOfClass("Weld")
	local frame = if weld then weld.Part0.CFrame * weld.C0 * weld.C1:Inverse() else p.CFrame
	local at = STAGE:PointToObjectSpace(frame.Position)
	if math.sqrt(at.X ^ 2 + at.Z ^ 2) - half.Magnitude > CLEAR then
		return math.huge
	end
	local mesh = p:FindFirstChildOfClass("SpecialMesh")
	local round = mesh ~= nil or p.ClassName == "Part" and p.Shape.Name == "Ball"
	local tube = p.ClassName == "Part" and p.Shape.Name == "Cylinder"
	local least = math.huge
	for y = 0, HIGH, 2 do
		local q = frame:PointToObjectSpace((STAGE * CFrame.new(0, y, 0)).Position)
		local x, up, z = math.max(0, math.abs(q.X) - half.X), math.max(0, math.abs(q.Y) - half.Y), math.max(0, math.abs(q.Z) - half.Z)
		local d = math.sqrt(x * x + up * up + z * z)
		if round then
			local k = math.sqrt((q.X / (half.X + CLEAR)) ^ 2 + (q.Y / (half.Y + CLEAR)) ^ 2 + (q.Z / (half.Z + CLEAR)) ^ 2)
			d = CLEAR * k
		elseif tube then
			local out = math.max(0, math.sqrt(q.Y * q.Y + q.Z * q.Z) - half.Y)
			d = math.sqrt(x * x + out * out)
		elseif p.ClassName == "WedgePart" then
			d = math.max(d, (q.Y * half.Z - q.Z * half.Y) / math.sqrt(half.Y ^ 2 + half.Z ^ 2))
		end
		least = math.min(least, d)
	end
	return least
end

local FINE = { Part = true, WedgePart = true, SpecialMesh = true, Weld = true, Model = true, Folder = true }
local heavy, lamps, strange, errors, long, blocked, made, jumps, litter = {}, {}, {}, {}, {}, {}, {}, {}, {}
local most, sum, count = 0, 0, 0
local before = #Workspace:GetDescendants()
local all = {}
for name in Realms.all do
	table.insert(all, name)
end
table.sort(all)
for _, name in all do
	local realm = Realms.all[name]
	local home = Instance.new("Folder")
	home.Parent = Workspace
	local scene = { home = home, base = STAGE, high = HIGH, random = Load.Random.new(#name * 7 + string.byte(name)), turners = {}, things = {} }
	local ok, why = pcall(realm.build, scene)
	if not ok then
		table.insert(errors, name .. ": " .. tostring(why))
	else
		count += 1
		local parts = {}
		for _, d in home:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
				if d.CanCollide or d.CanTouch or d.CanQuery or d.CastShadow then
					strange[name] = strange[name] or d.Name .. " can be touched, or has a shadow"
				end
			elseif d:IsA("Light") then
				lamps[name] = true
			end
			if not FINE[d.ClassName] or d.ClassName == "SpecialMesh" and d.MeshId ~= "" then
				strange[name] = strange[name] or d.ClassName .. " " .. d.Name
			end
		end
		most, sum = math.max(most, #parts), sum + #parts
		if process.args[1] then
			print(name, #parts)
		end
		if #parts > PARTS then
			table.insert(heavy, name .. " " .. #parts)
		end
		if realm.name ~= string.upper(realm.name) or #realm.name > LETTERS or #realm.name < 3 then
			table.insert(long, name .. ": " .. realm.name)
		end
		-- Up it, and down it again, as Ride does it.
		local had, worst, what = #home:GetDescendants(), math.huge, ""
		local was, looked = nil, nil
		for k = 0, 120 do
			local t, now = if k <= 80 then k / 80 else (120 - k) / 40, 100 + k / 60
			local fine, wrong = pcall(function()
				RealmKit.step(scene, now)
				if realm.step then
					realm.step(scene, t, now)
				end
				if k <= 80 and (realm.path or realm.view) then
					local at = if realm.path then realm.path(scene, t, now).Position else Vector3.new(0, HIGH * t, 0)
					local eye, look = at, at
					if realm.view then
						eye, look = realm.view(scene, t, now, at)
					end
					assert(at == at and eye == eye and look == look, "nowhere at all")
					if (was and (at - was).Magnitude > 14 or looked and (eye - looked).Magnitude > 14) then
						jumps[name] = string.format("%.2f", t)
					end
					if realm.view and (look - eye).Magnitude < 1 then
						jumps[name] = "looks at nothing"
					end
					was, looked = at, eye
				end
			end)
			if not fine then
				table.insert(errors, name .. ": " .. tostring(wrong))
				break
			end
			if not realm.path and k % 20 == 0 then
				for _, p in parts do
					if p.Transparency < 0.95 then
						local d = near(p)
						if d < worst then
							worst, what = d, p.Name
						end
					end
				end
			end
		end
		if worst < CLEAR then
			table.insert(blocked, string.format("%s: %s, %.1f", name, what, worst))
		end
		if #home:GetDescendants() ~= had then
			table.insert(made, name)
		end
	end
	home:Destroy()
	if #Workspace:GetDescendants() ~= before then
		table.insert(litter, name)
		before = #Workspace:GetDescendants()
	end
end
local function list(t)
	local out = {}
	for k, v in t do
		table.insert(out, if type(k) == "string" then k .. (if v == true then "" else ": " .. tostring(v)) else tostring(v))
	end
	table.sort(out)
	return #out == 0, table.concat(out, "; ")
end
check("all of them build, and move, without a mistake", list(errors))
check(string.format("no more than %d parts to any of them (%d at the most, %.0f usually)", PARTS, most, sum / math.max(1, count)), list(heavy))
check("no lamps", list(lamps))
check("nothing but parts, that nobody can bump into: no pictures, meshes, words or sounds", list(strange))
check("their names are in capitals, and short enough to be as big as a house", list(long))
check("nothing stands in the cocoon's way", list(blocked))
check("nothing's made while it's going by", list(made))
check("wherever one takes the cocoon or whoever's looking, it's smoothly", list(jumps))
check("and when it's gone there's nothing left of it", list(litter))
Load.done()
