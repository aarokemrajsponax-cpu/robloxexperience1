--!strict
-- The arrow that shows a new player where to go: a line of chevrons along the ground, moving towards
-- the place, and one bobbing over it.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)

local Trail = {}

local COUNT, GAP = 9, 4.2
local LIGHTS, APART = 16, 6.5 -- the little lights over the way, and how far apart
local folder: Folder? = nil
local marks: { { BasePart } } = {}
local over: { BasePart } = {}

local function piece(parent: Instance, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "Arrow"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = Palette.Yellow
	p.Size = size
	p.Transparency = 1
	p.Parent = parent
	return p
end

local function build()
	local f = Instance.new("Folder")
	f.Name = "Guide"
	f.Parent = Workspace
	folder = f
	for k = 1, COUNT do
		marks[k] = { piece(f, Vector3.new(0.5, 0.12, 1.9)), piece(f, Vector3.new(0.5, 0.12, 1.9)) }
	end
	over = { piece(f, Vector3.new(0.9, 2.8, 0.9)), piece(f, Vector3.new(0.8, 2.2, 0.8)), piece(f, Vector3.new(0.8, 2.2, 0.8)) }
end

-- A new player's way there has little lights over it, that go out one by one as they run through them.
-- (Set by Controllers/Home: what's seen and heard as one does; `k`: how many that makes, on this way.)
Trail.pop = function(_at: Vector3, _k: number) end
local lights: { { part: Part, at: Vector3, on: boolean } } = {}
local to: Vector3? = nil -- where the ones that are out lead
local popped = 0
local function lay(at: Vector3, stops: { Vector3 })
	for _, l in lights do
		l.part:Destroy()
	end
	table.clear(lights)
	popped, to = 0, stops[#stops]
	local from, left = at, APART
	for _, stop in stops do
		local way = stop - from
		local long = way.Magnitude
		while left < long and #lights < LIGHTS do
			local spot = from + way.Unit * left + Vector3.new(0, 1.9, 0)
			local p = piece(folder :: Folder, Vector3.new(0.75, 0.75, 0.75))
			p.Name = "Light"
			table.insert(lights, { part = p, at = spot, on = true })
			left += APART
		end
		left -= long
		from = stop
	end
end
local function shine(now: number, at: Vector3?, stops: { Vector3 }, on: boolean)
	if not at or not on or #stops == 0 then
		if #lights > 0 or to then
			for _, l in lights do
				l.part:Destroy()
			end
			table.clear(lights)
			to = nil
		end
		return
	end
	-- (Somewhere else to go, or they've wandered well off it: laid out again from here.)
	local near = math.huge
	for _, l in lights do
		if l.on then
			near = math.min(near, (l.at - at).Magnitude)
		end
	end
	local last = stops[#stops]
	if not to or (to - last).Magnitude > 1 or (near < math.huge and near > 45) then
		lay(at, stops)
	end
	for k, l in lights do
		if not l.on then
			continue
		end
		if ((l.at - at) * Vector3.new(1, 0.4, 1)).Magnitude < 4 then
			l.on = false
			l.part.Transparency = 1
			popped += 1
			Trail.pop(l.at, popped)
		else
			l.part.Transparency = 0
			l.part.CFrame = CFrame.new(l.at + Vector3.new(0, math.sin(now * 3.4 - k * 0.7) * 0.28, 0)) * CFrame.Angles(now * 1.8, now * 2.3 + k, math.rad(45))
		end
	end
end

-- From `at`, through each of `stops` in turn. No stops: no arrow. `lit`: with lights over it.
function Trail.step(now: number, at: Vector3?, stops: { Vector3 }, lit: boolean?)
	if not folder then
		if #stops == 0 then
			return
		end
		build()
	end
	shine(now, at, stops, lit == true)
	local shown = 0
	if at and #stops > 0 then
		local along = 2.5 + (now * 5) % GAP -- how far along the whole way the next mark goes
		local from = at
		local walked = 0
		for _, stop in stops do
			local way = stop - from
			local long = way.Magnitude
			if long > 0.5 then
				local unit = way.Unit
				while shown < COUNT do
					local far = along - walked
					if far > long then
						break
					end
					along += GAP
					shown += 1
					local p = from + unit * far + Vector3.new(0, 0.35, 0)
					local cf = CFrame.lookAt(p, p + unit)
					local fade = 0.15 + (shown / COUNT) * 0.6
					for k, s in { -1, 1 } do
						local m = marks[shown][k]
						m.CFrame = cf * CFrame.new(s * 0.55, 0, 0) * CFrame.Angles(0, s * math.rad(42), 0)
						m.Transparency = fade
					end
				end
				walked += long
				from = stop
			end
		end
		local last = stops[#stops] + Vector3.new(0, 9 + math.sin(now * 4) * 0.7, 0)
		local turn = CFrame.new(last) * CFrame.Angles(0, now * 1.6, 0)
		over[1].CFrame = turn * CFrame.new(0, 1.1, 0)
		over[2].CFrame = turn * CFrame.new(0.62, -0.35, 0) * CFrame.Angles(0, 0, math.rad(-45))
		over[3].CFrame = turn * CFrame.new(-0.62, -0.35, 0) * CFrame.Angles(0, 0, math.rad(45))
	end
	for k = shown + 1, COUNT do
		for _, m in marks[k] do
			m.Transparency = 1
		end
	end
	for _, m in over do
		m.Transparency = if at and #stops > 0 then 0 else 1
	end
end

return Trail
