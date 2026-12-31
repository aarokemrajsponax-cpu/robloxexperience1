--!strict
-- The giants of the owner's shows: a pet as tall as a mountain for every sky. It comes up behind the island,
-- roars, and goes round it for as long as its part lasts, and whatever's about to land on a light comes from
-- its mouth. Where it is comes only from how long it has been here, so every screen has it in the same place.
-- This screen's own, a long way off, and nothing to bump into.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Shows = require(ReplicatedStorage.Shared.Shows)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local PetView = require(script.Parent.PetView)
local Spare = require(script.Parent.Parent.Spare)

local S = Config.Shows
local TitanView = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local C = Plot.CENTRE -- (TitanView.place: wherever this player is)
local SEA = -39 -- (the top of it, under that)
-- Where there's something else to look at they keep further off: `least` far out, and coming in over the middle by
-- no more than `swing`. `sink`: how much lower those that walk are, where there's no sea.
export type Room = { least: number, swing: number, sink: number }
local room: Room? = nil
local WHITE = Palette.White

-- `way`: how it gets about. `pitch`: its voice. `far`: how far out it keeps, `high`: and how high.
export type About = { pet: string, coat: string, size: number, way: string, pitch: number, far: number, high: number, speed: number }
local GIANTS: { [string]: About } = {
	Thunder = { pet = "lion", coat = "Gold+Shocked", size = 58, way = "walk", pitch = 0.85, far = 300, high = SEA - 16, speed = 0.05 },
	Blizzard = { pet = "glacier", coat = "+Frozen", size = 29, way = "fly", pitch = 0.75, far = 185, high = 34, speed = 0.2 },
	Meteors = { pet = "dragon", coat = "+Molten", size = 29, way = "fly", pitch = 0.62, far = 185, high = 34, speed = 0.21 },
	Galaxy = { pet = "whale", coat = "+Cosmic", size = 26, way = "swim", pitch = 0.45, far = 150, high = 74, speed = 0.13 },
	Gold = { pet = "hamster", coat = "Gold", size = 46, way = "hop", pitch = 1.5, far = 270, high = SEA - 8, speed = 0.42 },
}
TitanView.GIANTS = GIANTS
TitanView.NAMES = { Thunder = "STORM LION", Blizzard = "FROST DRAGON", Meteors = "FIRE DRAGON", Galaxy = "STAR WHALE", Gold = "GOLDEN HAMSTER" } :: { [string]: string }
local COMES = 1.1 -- after its sky does
local ROAR = 2.3 -- once it's here
TitanView.ROARS = COMES + ROAR -- (after its sky comes)
local OFF = 4.4 -- and then it goes about its business
local HOP = 3.4

type Giant = { kind: string, about: About, view: PetView.View, began: number, turn: number, stage: number, steps: number, fired: number, aim: Vector3?, at: CFrame, roared: boolean }
local here: { Giant } = {}
local home: Folder? = nil
local wake = 0 -- (no two are made on the same frame)

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function back(x: number): number
	x = math.clamp(x, 0, 1) - 1
	return 1 + 2.4 * x ^ 3 + 1.4 * x ^ 2
end

-- Where one is, `s` seconds after it came, and how lively. `left`: how long till it goes.
local function place(about: About, turn: number, s: number, left: number): (CFrame, number)
	local away = smooth(1 - left / 2.6)
	local come = back(s / 1.9)
	local gone = math.max(0, s - OFF)
	-- (Eased into it.)
	local along = gone - 1.5 * (1 - math.exp(-gone / 1.5))
	if about.way == "hop" then
		local n = math.floor(gone / HOP)
		local x = math.clamp((gone / HOP - n) * HOP / 1.25, 0, 1)
		local a = turn + (n + smooth(x)) * about.speed
		local y = about.high + math.sin(x * math.pi) * 74 - (1 - come) * 190 - away * 190
		local far = math.max(about.far, if room then room.least else 0)
		local at = C + V(math.sin(a) * far, y - (if room then room.sink else 0), math.cos(a) * far)
		-- (Squashed down to it, and as it lands.)
		return CFrame.lookAt(at, V(C.X, at.Y, C.Z)), if x > 0 and x < 1 then 0.7 else 0.95
	end
	local a = turn + along * about.speed
	local far = math.max(about.far, if room then room.least else 0)
	if about.way ~= "walk" then
		-- In over the houses, and out again.
		local swing = math.min(if about.way == "swim" then 74 else 50, if room then room.swing else math.huge)
		far += swing * (math.cos((a - turn) * 1.5) - 1) + (1 - come) * 420 + away * 460
	end
	local y = about.high
	if about.way == "walk" then
		y += (come - 1) * 200 - away * 200 - (if room then room.sink else 0)
	else
		y += math.sin(s * 0.7) * 6 + (1 - come) * 60 + away * 120
	end
	local at = C + V(math.sin(a) * far, y, math.cos(a) * far)
	local inward = CFrame.lookAt(at, V(C.X, at.Y, C.Z))
	local on = CFrame.lookAt(at, at + V(math.cos(a), 0, -math.sin(a)))
	local x = smooth(gone / 2.2)
	local cf = inward:Lerp(on, x)
	if about.way ~= "walk" then
		-- (Leaning in to the turn.)
		cf *= A(0, 0, (if about.way == "swim" then 0.14 else 0.3) * x)
	end
	return cf, if about.way == "swim" then 0.6 else 0.7 * (if about.way == "walk" then x else 1)
end

local function make(kind: string, turn: number, began: number): Giant
	local about = GIANTS[kind]
	local f = home
	if not f or not f.Parent then
		local new = Instance.new("Folder")
		new.Name = "Giants"
		new.Parent = Workspace
		f, home = new, new
	end
	local view = PetView.make(about.pet, f, about.coat, { size = about.size })
	view.model.Name = "Giant"
	for _, d in view.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = false
		end
	end
	return { kind = kind, about = about, view = view, began = began, turn = turn, stage = 0, steps = 0, fired = -math.huge, aim = nil, at = CF(C + V(0, -400, 0)), roared = false }
end

local function mouth(g: Giant): Vector3
	local neck = g.view.neck
	local size = g.about.size
	return g.at * ((if neck then neck.Position else V(0, g.view.top * 0.55, 0)) + V(0, size * 0.1, -size * 1.5))
end

-- Something's on its way down to `spot`: it's from this one.
function TitanView.fire(kind: string, spot: Vector3)
	for _, g in here do
		if g.kind == kind and g.roared then
			local colour = S.Acts[kind].colour
			local from = mouth(g)
			g.fired, g.aim = os.clock(), spot
			-- (No wider than the light it's for: whoever's in that has to see out.)
			Effects.streak(from, spot, WHITE, 1.6, 0.5)
			Effects.streak(from, spot, colour, 4.4, 0.7)
			Effects.dome(from, colour, g.about.size * 1.1, 0.35)
			Sounds.play("herBeams", { pitch = 0.8, volume = 0.5 })
			return
		end
	end
end

-- The middle of the place they come up round, and how much room they leave it (nil: they come right in). Views/ShowView
-- says, and clears what was there.
function TitanView.place(middle: Vector3, leave: Room?)
	C, room = middle, leave
end

function TitanView.clear()
	for _, g in here do
		g.view.model:Destroy()
	end
	table.clear(here)
end

-- Which there should be, `t` seconds into a show: the kind, when it came, when it goes, and from what side.
type Due = { kind: string, from: number, to: number, turn: number }
function TitanView.due(plan: Shows.Plan, t: number): { Due }
	local list: { Due } = {}
	for k, act in plan.acts do
		local from = (if k == 1 then S.beat else act.from) + COMES
		if t < from or t >= act.to + 1.2 then
			continue
		end
		-- (The first comes up right in front of Orin's stage; the rest from anywhere.)
		local turn = if k == 1 then math.pi + 0.34 else (k * 2.4 + plan.ends) % (math.pi * 2)
		if act.kind == "Chaos" then
			for n, kind in act.mix do
				table.insert(list, { kind = kind, from = from + (n - 1) * 1.6, to = act.to + 1.2, turn = turn + (n - 1) * math.pi / 2 })
			end
		elseif GIANTS[act.kind] then
			table.insert(list, { kind = act.kind, from = from, to = act.to + 1.2, turn = turn })
		end
	end
	return list
end

-- `t`: how far into the show we are. `eye`: from where it's seen.
function TitanView.step(now: number, plan: Shows.Plan?, t: number, eye: Vector3)
	local due: { Due } = {}
	if plan then
		due = TitanView.due(plan, t)
	end
	for i = #here, 1, -1 do
		local g = here[i]
		local still = false
		for _, d in due do
			still = still or (d.kind == g.kind and d.from == g.began)
		end
		if not still then
			g.view.model:Destroy()
			table.remove(here, i)
		end
	end
	for _, d in due do
		local s, left = t - d.from, d.to - t
		local g: Giant? = nil
		for _, x in here do
			g = if x.kind == d.kind and x.began == d.from then x else g
		end
		if not g then
			if s < 0 or left < 2 or now - wake < 0.1 then
				continue
			end
			local new = Spare.make("giant " .. d.kind .. d.from, function(): Giant
				return make(d.kind, d.turn, d.from)
			end)
			if not new then
				continue
			end
			wake = now
			-- (Joining half way through: it has said hello already.)
			new.roared = s > ROAR + 1.5
			new.steps = if GIANTS[d.kind].way == "hop" then math.floor(math.max(0, s - OFF - 1.25) / HOP) else math.floor(math.max(0, s - OFF) / 1.1)
			table.insert(here, new)
			g = new
		end
		local it = g :: Giant
		local about = it.about
		local at, joy = place(about, it.turn, s, left)
		local colour = if about.coat == "Gold" then Palette.Gold else S.Acts[it.kind].colour
		-- Up on its toes, and down into it.
		local r = s - ROAR
		if r > -0.6 and r < 1.7 then
			local up = if r < 0 then smooth((r + 0.6) / 0.6) else 1 - smooth(r / 0.22)
			local down = if r < 0 then 0 else math.sin(math.clamp(r / 1.7, 0, 1) * math.pi)
			at *= A(0.3 * up - 0.16 * down, 0, math.sin(now * 46) * 0.012 * down)
			joy = 0
		end
		local f = os.clock() - it.fired
		if f < 0.6 then
			at *= A(-0.12 * math.sin(f / 0.6 * math.pi), 0, 0)
		end
		it.at = at
		PetView.pose(it.view, at, now, joy, if f < 1.4 then it.aim elseif s < OFF then eye else nil)
		if s > 0.35 and it.stage == 0 then
			it.stage = 1
			if s < 2 and (about.way == "walk" or about.way == "hop") then
				-- Up out of the sea.
				local foot = V(at.Position.X, C.Y + SEA, at.Position.Z)
				Effects.hoop(foot, WHITE, about.size * 7, 1.8)
				Effects.hoop(foot, WHITE, about.size * 4.5, 1.3)
				Effects.shake(0.7)
				Sounds.play("crumble", { pitch = 0.7 })
			end
		end
		if s >= ROAR and not it.roared then
			it.roared = true
			local from = mouth(it)
			Sounds.play("titanRoar", { pitch = about.pitch })
			Effects.shake(1)
			Effects.rumble(1.15, 1.7)
			for k = 0, 2 do
				Effects.hoop(from + (C - from).Unit * k * 26, if k == 1 then WHITE else colour, about.size * (6 + k * 3.5), 1.1 + k * 0.35, CFrame.lookAt(from, C).Rotation * A(math.pi / 2, 0, 0))
			end
			TitanView.onRoar(it.kind, d.from < S.intro)
		end
		-- Its feet.
		if s > OFF + 1 and left > 2.6 then
			local beat = if about.way == "hop" then math.floor((s - OFF - 1.25) / HOP) else math.floor((s - OFF) / 1.1)
			if beat > it.steps then
				it.steps = beat
				local foot = V(at.Position.X, C.Y + SEA, at.Position.Z)
				if about.way == "hop" then
					Effects.hoop(foot, Palette.Gold, about.size * 7, 1.4)
					Effects.hoop(foot, WHITE, about.size * 4.5, 1.1)
					Effects.shake(0.85)
					Effects.bits(foot + V(0, about.size, 0), { Palette.Gold, Palette.Yellow }, 26, 90, 5, 1.8)
					Sounds.play("landBoom", { pitch = 0.6, volume = 0.8 })
					Sounds.play("coins", { volume = 0.6 })
				elseif about.way == "walk" then
					Effects.hoop(foot, WHITE, about.size * 3.4, 1.2)
					Effects.shake(0.38)
					Sounds.play("landBoom", { pitch = 0.5, volume = 0.45 })
				end
			end
		end
	end
end
-- (Set by Controllers/ShowScene.)
TitanView.onRoar = function(_kind: string, _first: boolean) end

-- Where the biggest thing in the sky has its head, and how big it is: for the camera.
function TitanView.face(): (Vector3?, number)
	local g = here[1]
	if not g then
		return nil, 0
	end
	local neck = g.view.neck
	return g.at * (if neck then neck.Position + V(0, g.about.size * 0.3, 0) else V(0, g.view.top * 0.6, 0)), g.about.size
end

function TitanView.list(): { Giant }
	return here
end

return TitanView
