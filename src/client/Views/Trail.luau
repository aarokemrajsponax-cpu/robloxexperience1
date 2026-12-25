--!strict
-- The arrow that shows a new player where to go: a line of chevrons along the ground, moving towards
-- the place, and one bobbing over it.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)

local Trail = {}

local COUNT, GAP = 9, 4.2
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

-- From `at`, through each of `stops` in turn. No stops: no arrow.
function Trail.step(now: number, at: Vector3?, stops: { Vector3 })
	if not folder then
		if #stops == 0 then
			return
		end
		build()
	end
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
