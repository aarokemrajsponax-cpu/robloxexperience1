--!strict
-- Small butterflies: a few that live somewhere and go round it, and a cloud of them let go all at
-- once. Two wings and a body each, so a dozen cost next to nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Wings = require(ReplicatedStorage.Shared.Models.Wings)
local Rig = require(script.Parent.Rig)

local Butterflies = {}

local rgb = Color3.fromRGB
local COLOURS: { { Color3 } } = {
	{ rgb(150, 92, 240), rgb(92, 214, 226) },
	{ rgb(84, 196, 220), rgb(170, 120, 250) },
	{ rgb(236, 196, 116), rgb(176, 110, 240) },
}
Butterflies.calm = false

type One = { model: Model, rig: Rig.Rig, n: number, size: number }
export type Flock = { list: { One }, centre: Vector3, reach: number, low: number, high: number }
type Loose = { one: One, from: Vector3, way: Vector3, born: number, life: number }

local folder: Folder? = nil
local function home(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Butterflies"
	new.Parent = Workspace
	folder = new
	return new
end

local function one(n: number, size: number): One
	local m = Kit.model(nil, "Butterfly")
	local c = COLOURS[(n - 1) % #COLOURS + 1]
	local s = Wings.small(m, size, c[1], c[2])
	local rig = Rig.bind(m, s.root, { left = { base = CFrame.new(), parts = s.left }, right = { base = CFrame.new(), parts = s.right } })
	m.Parent = home()
	return { model = m, rig = rig, n = n, size = size }
end

local function flap(o: One, now: number, quick: number)
	local a = math.sin(now * quick + o.n * 1.9)
	Rig.turn(o.rig, "left", CFrame.Angles(0, 0, -0.35 - a * 0.85))
	Rig.turn(o.rig, "right", CFrame.Angles(0, 0, 0.35 + a * 0.85))
end

-- Some that stay about a place: between `low` and `high` over it, no further than `reach`.
function Butterflies.live(count: number, centre: Vector3, reach: number, low: number, high: number, size: number): Flock
	local list = {}
	for n = 1, if Butterflies.calm then math.ceil(count / 3) else count do
		table.insert(list, one(n, size * (0.8 + (n * 0.37) % 0.5)))
	end
	return { list = list, centre = centre, reach = reach, low = low, high = high }
end

function Butterflies.step(f: Flock, now: number)
	for _, o in f.list do
		-- (A wandering loop of its own, and it faces where it's going.)
		local function at(t: number): Vector3
			local a = t * (0.16 + (o.n % 3) * 0.05) * (if o.n % 2 == 0 then 1 else -1) + o.n * 2.4
			local far = f.reach * (0.45 + 0.5 * math.sin(t * 0.21 + o.n * 1.3) ^ 2)
			local up = f.low + (f.high - f.low) * (0.5 + 0.5 * math.sin(t * 0.43 + o.n * 2.1)) + math.sin(t * 3.1 + o.n) * 0.4
			return f.centre + Vector3.new(math.sin(a) * far, up, math.cos(a) * far)
		end
		local here, next_ = at(now), at(now + 0.2)
		if (next_ - here).Magnitude > 1e-3 then
			o.rig.root.CFrame = CFrame.lookAt(here, next_)
		end
		flap(o, now, 11 + o.n % 4)
	end
end

function Butterflies.gone(f: Flock)
	for _, o in f.list do
		o.model:Destroy()
	end
	table.clear(f.list)
end

-- A cloud of them, out of somewhere and away.
local loose: { Loose } = {}
function Butterflies.burst(from: Vector3, count: number, size: number, life: number)
	for n = 1, if Butterflies.calm then math.ceil(count / 3) else count do
		local a = n * 2.399
		local way = Vector3.new(math.cos(a) * (0.35 + (n % 5) * 0.16), 0.75 + (n % 4) * 0.24, math.sin(a) * (0.35 + (n % 5) * 0.16))
		table.insert(loose, { one = one(n, size * (0.7 + (n * 0.37) % 0.7)), from = from, way = way, born = os.clock() + (n % 9) * 0.05, life = life * (0.75 + (n % 4) * 0.12) })
	end
end

function Butterflies.fly(now: number)
	for i = #loose, 1, -1 do
		local l = loose[i]
		local t = (now - l.born) / l.life
		if t >= 1 then
			l.one.model:Destroy()
			table.remove(loose, i)
		else
			local s = math.max(0, now - l.born)
			local function at(x: number): Vector3
				return l.from + l.way * (x * 13 - x * x * 0.7) + Vector3.new(math.sin(x * 3.1 + l.one.n), math.sin(x * 4 + l.one.n) * 0.5, math.cos(x * 2.7 + l.one.n)) * math.min(3, x * 2.4)
			end
			l.one.rig.root.CFrame = CFrame.lookAt(at(s), at(s + 0.1) + Vector3.new(0, 0.01, 0))
			flap(l.one, now, 15)
		end
	end
end

function Butterflies.clear()
	for _, l in loose do
		l.one.model:Destroy()
	end
	table.clear(loose)
end

return Butterflies
