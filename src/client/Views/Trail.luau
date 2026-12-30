--!strict
-- What shows somebody where to go: fat chevrons running along the ground to it, each on a dark plate so that
-- they show up on any floor; and over the place itself a big arrow, hopping, in a pillar of light that can be
-- seen from right across the base. In the first few minutes there are lights over the way as well, to run
-- through. The same marks at home (Controllers/Home) and in the arena (Controllers/Coach): one colour,
-- and it always means "over here".

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Shaft = require(script.Parent.Shaft)

local Trail = {}
Trail.calm = false

local V = Vector3.new
-- (Plain paint and not Neon: neon in the sun goes nearly white, and this has to be the yellowest thing there.)
local YELLOW = Color3.fromRGB(255, 196, 0)
local COUNT, GAP = 12, 6.6 -- the chevrons, and how far apart
local LONG, WIDE = 4.8, 1.3 -- each of a chevron's two arms (wide enough to be seen on both sides of whoever's running up them)
local CLOSE = 14 -- this near, there's no pillar of light: they'd only have it in their eyes
local RIM = 0.5 -- the dark edge all round one
local LIGHTS, APART = 16, 6.5 -- the little lights over the way, and how far apart
local AWAY = CFrame.new(0, -440, 0) -- (never as low as 500: Roblox clears away what's down there)

local folder: Folder? = nil
type Chevron = { arms: { BasePart }, plates: { BasePart }, on: boolean }
local marks: { Chevron } = {}
local over: { { part: BasePart, at: CFrame } } = {} -- the big arrow, piece by piece, from its tip
local shaft: Shaft.Shaft? = nil
local overOn = false
local ringAt = 0

local function piece(parent: Instance, name: string, size: Vector3, colour: Color3, neon: boolean?): Part
	return Kit.block(parent, name, size, AWAY, colour, { material = if neon then Enum.Material.Neon else nil, shadow = false })
end

local function build()
	local f = Instance.new("Folder")
	f.Name = "Guide"
	f.Parent = Workspace
	folder = f
	for k = 1, COUNT do
		local c: Chevron = { arms = {}, plates = {}, on = false }
		for s = 1, 2 do
			c.arms[s] = piece(f, "Arrow", V(WIDE, 0.22, LONG), YELLOW)
			c.plates[s] = piece(f, "Plate", V(WIDE + RIM * 2, 0.14, LONG + RIM * 2), Palette.Ink)
		end
		marks[k] = c
	end
	-- The big arrow: a yellow one, and round its edge a dark one that's a little thinner.
	local function put(p: BasePart, at: CFrame)
		table.insert(over, { part = p, at = at })
		p.CFrame = AWAY
	end
	put(piece(f, "Pointer", V(1.7, 2.7, 1), YELLOW), CFrame.new(0, 3.8, 0))
	put(piece(f, "Pointer", V(2.7, 3.3, 0.6), Palette.Ink), CFrame.new(0, 3.95, 0))
	for _, w in Kit.triangle(f, "Pointer", V(0, 0, 0), V(-2.4, 2.6, 0), V(2.4, 2.6, 0), 1, YELLOW, { shadow = false }) do
		put(w, w.CFrame)
	end
	for _, w in Kit.triangle(f, "Pointer", V(0, -0.76, 0), V(-3.62, 3.1, 0), V(3.62, 3.1, 0), 0.6, Palette.Ink, { shadow = false }) do
		put(w, w.CFrame)
	end
	local s = Shaft.make(f, YELLOW, 7, 64)
	Shaft.move(s, AWAY.Position)
	shaft = s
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
			local spot = from + way.Unit * left + V(0, 2.4, 0)
			local p = piece(folder :: Folder, "Light", V(0.85, 0.85, 0.85), YELLOW, true)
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
		if ((l.at - at) * V(1, 0.4, 1)).Magnitude < 4 then
			l.on = false
			l.part.Transparency = 1
			popped += 1
			Trail.pop(l.at, popped)
		else
			l.part.CFrame = CFrame.new(l.at + V(0, math.sin(now * 3.4 - k * 0.7) * 0.28, 0)) * CFrame.Angles(now * 1.8, now * 2.3 + k, math.rad(45))
		end
	end
end

local LEAN = math.rad(45)
local OUT = LONG / 2 - WIDE / 2 -- from a chevron's point to the middle of an arm
local function chevron(c: Chevron, at: Vector3, unit: Vector3, bright: number)
	local cf = CFrame.lookAt(at, at + unit)
	for k, s in { -1, 1 } do
		local arm = cf * CFrame.new(s * OUT * math.sin(LEAN), 0, OUT * math.cos(LEAN)) * CFrame.Angles(0, s * LEAN, 0)
		c.arms[k].CFrame = arm * CFrame.new(0, 0.14 + k * 0.01, 0)
		c.arms[k].Color = YELLOW:Lerp(Palette.White, bright)
		c.plates[k].CFrame = arm * CFrame.new(0, if k == 1 then 0 else 0.02, 0)
	end
	c.on = true
end

-- `high`: how far over the last stop the big arrow hangs. `lit`: with lights over the way. `bare`: only the
-- arrow over the place, with nothing on the ground on the way to it.
export type How = { lit: boolean?, high: number?, bare: boolean? }

-- From `at`, through each of `stops` in turn. No stops: no arrows.
function Trail.step(now: number, at: Vector3?, stops: { Vector3 }, how: How?)
	if not folder then
		if #stops == 0 then
			return
		end
		build()
	end
	local lit = how ~= nil and how.lit == true
	shine(now, at, stops, lit)
	local shown = 0
	local going = at ~= nil and #stops > 0
	if at and going and not (how and how.bare) then
		-- (They run along it; and a brightness runs along them, faster.)
		local along = 3 + (now * 6) % GAP
		local from = at
		local walked = 0
		for _, stop in stops do
			local way = stop - from
			local long = way.Magnitude
			if long > 0.5 then
				local unit = way.Unit
				while shown < COUNT do
					-- (Never right on a corner: two there would lie across each other.)
					local far = math.max(along - walked, if walked > 0 then 2.6 else 0)
					if far > long - 2.2 then
						break
					end
					along += GAP
					shown += 1
					local wave = if Trail.calm then 0 else math.max(0, math.sin((far + walked) * 0.32 - now * 8)) ^ 3
					chevron(marks[shown], from + unit * far + V(0, 0.42 + wave * 0.5, 0), unit, wave * 0.55)
				end
				walked += long
				from = stop
			end
		end
	end
	for k = shown + 1, COUNT do
		local c = marks[k]
		if c.on then
			c.on = false
			for _, list in { c.arms, c.plates } do
				for _, m in list do
					m.CFrame = AWAY
				end
			end
		end
	end
	if going then
		local last = stops[#stops]
		local hop = if Trail.calm then 0.5 else math.abs(math.sin(now * 3.4)) * 1.7
		local tip = last + V(0, (if how and how.high then how.high else 7) + hop, 0)
		local camera = Workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else tip + V(0, 0, 10)
		local face = V(eye.X - tip.X, 0, eye.Z - tip.Z)
		local turn = if face.Magnitude > 0.1 then CFrame.lookAt(tip, tip + face) else CFrame.new(tip)
		for _, p in over do
			p.part.CFrame = turn * p.at
		end
		if shaft then
			local by = at ~= nil and ((last - at) * V(1, 0, 1)).Magnitude < CLOSE
			Shaft.move(shaft, if by then AWAY.Position else last)
		end
		if now - ringAt > (if Trail.calm then 2.4 else 1.1) then
			ringAt = now
			Effects.ring(last + V(0, 0.4, 0), YELLOW, 15, 0.8)
		end
		overOn = true
	elseif overOn then
		overOn = false
		for _, p in over do
			p.part.CFrame = AWAY
		end
		if shaft then
			Shaft.move(shaft, AWAY.Position)
		end
	end
end

-- (For tests: how many chevrons there are now, and whether there's an arrow over somewhere.)
function Trail.peek(): (number, boolean)
	local n = 0
	for _, c in marks do
		n += if c.on then 1 else 0
	end
	return n, overOn
end

return Trail
