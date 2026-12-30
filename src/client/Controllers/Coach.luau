--!strict
-- The guide in somebody's first battles: what to do this moment, shown where it's to be done. The cocoon to go
-- for has the big arrow over it and the way to it on the ground; in reach, the key to press hangs over it and
-- the button has a ring round it; and one short line at the top says the same. When they've got the hang of a
-- thing it isn't shown any more, unless they're getting nowhere (Shared/Coach). Nothing's in their way: it's
-- all only marks, and the battle goes on under them like anybody else's.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Book = require(ReplicatedStorage.Shared.Coach)
local Config = require(ReplicatedStorage.Shared.Config)
local First = require(ReplicatedStorage.Shared.First)
local Nav = require(ReplicatedStorage.Shared.Nav)
local Swing = require(ReplicatedStorage.Shared.Swing)
local Cue = require(script.Parent.Parent.UI.Cue)
local Trail = require(script.Parent.Parent.Views.Trail)

local Coach = {}

local V = Vector3.new
local FEET = V(0, 2.6, 0) -- from the middle of a fighter to just over the floor
local ROUTE, CHASE = 0.8, 1.5 -- at least this long between working out the way there and working it out again (and to somebody who's running),
local ASTRAY = 9 -- and then only if they've gone this far off it, or it has moved
local GAIN = 4 -- studs nearer: they're getting somewhere
local WORTH: { [string]: number } = { Uncommon = 3, Rare = 9, Epic = 16 } -- studs further that anybody would go for a better one
local BEST = 24
-- Which powers get somebody out of trouble with a cocoon in their hands.
local HELPS = { Dash = true, Repel = true, Shield = true, Wind = true, Hop = true, Freeze = true, Grip = true, Decoy = true }

export type View = {
	now: number,
	dt: number,
	phase: string,
	left: number,
	touch: boolean,
	calm: boolean,
	save: any, -- (nil: not here yet)
	playing: boolean, -- in this round, and on their feet
	root: BasePart?,
	camera: Camera?,
	weapon: string,
	swing: string, -- what its button says
	holding: boolean,
	close: BasePart?, -- the cocoon that could be picked up from here
	cocoons: { any },
	fighters: { Model },
	nameOf: (Model) -> string,
	me: string,
	hunted: number,
	thief: string?, -- whoever took theirs, for as long as he has it (Controllers/Tension)
	shove: boolean,
	boost: boolean,
	abilities: { { name: string, left: number } }?, -- in their slots
}
export type Guide = { text: string, hot: boolean, button: string?, clock: boolean? }

local id = "" -- what they should be doing,
local since = 0 -- since when with nothing to show for it,
local least = math.huge -- and the nearest they've been to it
local shown = false
local times: { [string]: number } = {} -- how often they've done each thing
local said: { [string]: number } = {} -- and how often it's been up in this round without their doing it
local used: { [string]: boolean } = {} -- the powers they know about
local target: BasePart? = nil -- the cocoon picked out for them
local way: { Vector3 }, wayAt = {}, -math.huge
local wayFrom, wayTo = V(0, 0, 0), V(0, 0, 0)
local wasShove, wasBoost, wasHolding = false, false, false

local function flat(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end
local function rootOf(m: Instance): BasePart?
	local r = m:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- How far they are from the way that's drawn. (It's let go of behind them as they get to each corner.)
local function off(at: Vector3): number
	local best, from = math.huge, wayFrom
	for _, stop in way do
		local along = flat(stop - from)
		local k = if along.Magnitude > 0.1 then math.clamp(flat(at - from):Dot(along) / along:Dot(along), 0, 1) else 0
		best = math.min(best, flat(at - (from + (stop - from) * k)).Magnitude)
		from = stop
	end
	return best
end

-- Nothing on the ground, over anything, or at the edge of the screen.
local function clear(now: number, dt: number, camera: Camera?)
	Trail.step(now, nil, {})
	Cue.edge(now, dt, camera, nil)
	Cue.tag(now, dt, nil)
	shown = false
end

-- The one to go for: near, worth having, and not about to be somebody else's. (They stay with the one they've
-- set off for, unless it goes or there's a much better.)
local function pick(v: View, at: Vector3): BasePart?
	local best: BasePart?, score = nil, math.huge
	for _, o in v.cocoons do
		if o:IsA("BasePart") and o:GetAttribute("State") ~= "held" then
			local there = o.CFrame.Position
			local far = flat(there - at).Magnitude
			local first = math.huge
			for _, m in v.fighters do
				local r = if m:GetAttribute("Fighter") ~= v.me and m:GetAttribute("Out") ~= true and m:GetAttribute("Holding") == nil then rootOf(m) else nil
				if r then
					first = math.min(first, flat(there - r.CFrame.Position).Magnitude)
				end
			end
			local rarity = tostring(o:GetAttribute("Rarity"))
			local s = far - (if rarity == "Common" then 0 else WORTH[rarity] or BEST) + (if first < far - 5 then 14 else 0) - (if o == target then 9 else 0)
			if s < score then
				best, score = o, s
			end
		end
	end
	target = best
	return best
end

-- Every frame of a round. Handed back: what the screen should say, and which button to ring (UI/Hud).
function Coach.step(v: View): Guide?
	local now, root = v.now, v.root
	local help = if v.save then First.help(v.save) else 0
	if (help > 0 or shown) and not Nav.ready() then
		-- (While they're waiting for the round, if there's time.)
		task.spawn(Nav.prepare, task.wait)
	end
	if not v.playing or not root or not v.save or (v.phase ~= "Look" and v.phase ~= "Fight") then
		if v.phase ~= "Fight" and v.phase ~= "Look" then
			target, id = nil, ""
			table.clear(said)
		end
		wasHolding = false
		clear(now, v.dt, v.camera)
		return nil
	end
	Cue.calm, Trail.calm = v.calm, v.calm
	local at = root.CFrame.Position
	local look = flat(root.CFrame.LookVector)
	look = if look.Magnitude > 0.05 then look.Unit else V(0, 0, -1)

	-- What they've done since the last frame.
	local function did(what: string)
		times[what], said[what] = (times[what] or 0) + 1, 0
	end
	if v.holding and not wasHolding then
		did("grab")
		did("go")
	end
	if wasShove and not v.shove and v.holding then
		did("shove")
	end
	if wasBoost and not v.boost then
		did("boost")
	end
	wasHolding, wasShove, wasBoost = v.holding, v.shove, v.boost
	local powers = v.abilities or ({} :: { { name: string, left: number } })
	for _, a in powers do
		if a.left > 0 then
			used[a.name] = true
		end
	end

	-- What there is round them.
	local free = if v.holding then nil else pick(v, at)
	if v.close and not v.holding then
		free = v.close
		target = free
	end
	local near: Model?, nearFar = nil, math.huge -- the nearest rival on their feet
	local got: Model?, gotFar = nil, math.huge -- and the nearest with a cocoon
	local thief: Model? = nil -- (or the one with theirs)
	for _, m in v.fighters do
		local r = if m:GetAttribute("Fighter") ~= v.me and m:GetAttribute("Out") ~= true then rootOf(m) else nil
		if r then
			local far = flat(r.CFrame.Position - at).Magnitude
			if far < nearFar then
				near, nearFar = m, far
			end
			if m:GetAttribute("Holding") ~= nil and far < gotFar then
				got, gotFar = m, far
			end
			if v.thief and not v.holding and m:GetAttribute("Fighter") == v.thief and m:GetAttribute("Holding") ~= nil then
				thief = m
			end
		end
	end
	if thief then
		got = thief
	end
	local gotRoot = if got then rootOf(got) else nil
	local trick: { name: string, slot: number }? = nil
	if v.holding and nearFar < 16 then
		for slot, a in powers do
			if a.left <= 0 and HELPS[a.name] and not used[a.name] then
				trick = { name = Config.Abilities[a.name].name, slot = slot }
				break
			end
		end
	end
	local step = Book.next({
		phase = v.phase, left = v.left, touch = v.touch, swing = v.swing,
		holding = v.holding,
		free = free ~= nil,
		-- (Before GO there's no picking anything up: only being where it is.)
		reach = v.close ~= nil or (v.phase == "Look" and free ~= nil and flat(free.CFrame.Position - at).Magnitude < Config.Contest.grabReach - 2),
		taken = gotRoot ~= nil,
		near = gotRoot ~= nil and Swing.meets(v.weapon, at, look, gotRoot.CFrame.Position, 0.5),
		close = if near then nearFar else nil,
		thief = if thief then v.nameOf(thief) else nil,
		hunted = v.hunted, shove = v.shove, boost = v.boost,
		trick = trick,
	})
	if not step then
		clear(now, v.dt, v.camera)
		id = ""
		return nil
	end

	-- Are they getting anywhere?
	local spot: Vector3? = nil
	if step.to == "free" and free then
		spot = free.CFrame.Position
	elseif step.to == "taken" and gotRoot then
		spot = gotRoot.CFrame.Position
	end
	local far = if spot then flat(spot - at).Magnitude else 0
	if step.id ~= id then
		id, since, least, shown, way = step.id, now, far, false, {}
	elseif spot and far < least - GAIN and not shown then
		since, least = now, far
	end
	local wait = Book.patience(help, id, times[id] or 0, said[id] or 0)
	if not shown and wait ~= nil and now - since >= wait then
		shown = true
		said[id] = (said[id] or 0) + 1
	end
	if not shown then
		clear(now, v.dt, v.camera)
		shown = false
		return nil
	end

	-- The way there.
	if spot then
		if not Nav.ready() then
			way = {}
		elseif #way == 0 or (now - wayAt > (if step.to == "taken" then CHASE else ROUTE) and ((spot - wayTo).Magnitude > 6 or off(at) > ASTRAY)) then
			wayAt, wayFrom, wayTo = now, at - FEET, spot
			way = Nav.path(wayFrom, spot)
		end
		local stops = way
		if #stops == 0 then
			stops = { flat(spot) + V(0, at.Y - FEET.Y, 0) }
		end
		-- (Right over it, wherever it has got to since; and what's behind them already isn't on the way.)
		while #way > 1 and flat(way[1] - at).Magnitude < 4 do
			wayFrom = table.remove(way, 1) :: Vector3
		end
		local last = stops[#stops]
		stops = table.clone(stops)
		stops[#stops] = V(spot.X, last.Y, spot.Z)
		-- (Lower as they get to it, so that it's still on the screen.)
		local high = (if step.to == "taken" then 12.4 else 7) + math.clamp((far - 8) / 22, 0, 1) * 3.5
		Trail.step(now, at - FEET, stops, { high = high, bare = far < 9 or (step.to == "taken" and far < 14) })
		Cue.edge(now, v.dt, v.camera, spot + V(0, 4, 0))
	else
		Trail.step(now, nil, {})
		Cue.edge(now, v.dt, v.camera, nil)
	end

	-- And the key for it. (On a phone the button itself is marked.)
	local over: Vector3? = nil
	if not v.touch and step.key then
		if step.over == "free" and spot then
			over = spot + V(0, 6, 0)
		elseif step.over == "taken" and spot then
			over = spot + V(0, 10, 0)
		elseif step.over == "close" and near then
			local r = rootOf(near)
			over = if r then r.CFrame.Position + V(0, 6.5, 0) else nil
		end
	end
	Cue.tag(now, v.dt, over, step.key, step.word)
	return { text = step.text, hot = step.hot, button = step.button, clock = step.clock }
end

-- (For tests.)
function Coach.peek(): { id: string, shown: boolean, times: { [string]: number }, target: BasePart? }
	return { id = id, shown = shown, times = times, target = target }
end
function Coach.reset()
	id, since, least, shown = "", 0, math.huge, false
	target, way, wayAt = nil, {}, -math.huge
	wasShove, wasBoost, wasHolding = false, false, false
	table.clear(times)
	table.clear(said)
	table.clear(used)
end

return Coach
