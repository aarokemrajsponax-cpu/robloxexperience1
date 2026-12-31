--!strict
-- The guide in somebody's first battle: one short line at the top of the screen about what's in front of them
-- just now, and a ring round the button for it. That's all there is to it: nothing over the cocoons, nothing on
-- the ground and nothing at the edge of the screen to say where to go. Where to go is up to them. Each thing's
-- said once, for a few seconds, and not at all to somebody who has done it already; only if they're getting
-- nowhere is it said again (Shared/Coach). After the first battle there's hardly a word of it: unless they still look
-- lost (Controllers/Body), and then it goes on for as long as they do. Somebody who does it all before it can be
-- said isn't told the rest.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Book = require(ReplicatedStorage.Shared.Coach)
local Closing = require(ReplicatedStorage.Shared.Closing)
local Config = require(ReplicatedStorage.Shared.Config)
local First = require(ReplicatedStorage.Shared.First)
local Swing = require(ReplicatedStorage.Shared.Swing)

local Coach = {}

local V = Vector3.new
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
	save: any, -- (nil: not here yet)
	playing: boolean, -- in this round, and on their feet
	root: BasePart?,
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
	unleash: { charge: number, wants: boolean, left: number }?, -- their pet's button
	lost: number?, -- how lost they look, from 0 to 1 (Controllers/Body)
}
export type Guide = { text: string, hot: boolean, button: string?, clock: boolean? }

local id = "" -- what they should be doing,
local since = 0 -- since when with nothing to show for it,
local least = math.huge -- and the nearest they've been to it
local shown = false
local shownAt = 0
local times: { [string]: number } = {} -- how often they've done each thing
local said: { [string]: number } = {} -- and how often it's been up in this round without their doing it
local used: { [string]: boolean } = {} -- the powers they know about
local knew: { [string]: boolean } = {} -- which of them they did before they were told,
local knack = 0 -- and how many that is
local lost = false
local FOUND = 0.2 -- (they've to look a good deal less lost than they did before they're left to it again)
local target: BasePart? = nil -- the cocoon picked out for them
local wasShove, wasBoost, wasHolding, wasOut = false, false, false, false

local function flat(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end
local function rootOf(m: Instance): BasePart?
	local r = m:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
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
	lost = (v.lost or 0) >= (if lost then FOUND else 0.5)
	local help = if v.save then Book.help(First.help(v.save), lost, knack, v.save.rides) else 0
	if not v.playing or not root or not v.save or (v.phase ~= "Look" and v.phase ~= "Fight") then
		if v.phase ~= "Fight" and v.phase ~= "Look" then
			target, id = nil, ""
			table.clear(said)
		end
		wasHolding, shown = false, false
		return nil
	end
	local at = root.CFrame.Position
	local look = flat(root.CFrame.LookVector)
	look = if look.Magnitude > 0.05 then look.Unit else V(0, 0, -1)

	-- What they've done since the last frame.
	local function did(what: string)
		if (said[what] or 0) == 0 and what ~= "go" and not knew[what] then
			knew[what] = true
			knack += 1
		end
		times[what], said[what] = (times[what] or 0) + 1, 0
	end
	if v.holding and not wasHolding then
		if id == "hit" or id == "back" then
			did("hit") -- (off somebody else)
		end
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
	local out = v.unleash ~= nil and v.unleash.left > 0
	if out and not wasOut then
		did("unleash")
	end
	wasOut = out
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
		ring = v.phase == "Fight" and Closing.outside(at, v.left - 2) > -3,
		pet = v.unleash ~= nil and v.unleash.charge >= 1 and v.unleash.left <= 0 and not v.unleash.wants,
	})
	if not step then
		id, shown = "", false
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
		id, since, least, shown = step.id, now, far, false
	elseif spot and far < least - GAIN and not shown then
		since, least = now, far
	end
	local wait = Book.patience(help, id, times[id] or 0, said[id] or 0, lost)
	if not shown and wait ~= nil and now - since >= wait then
		shown, shownAt = true, now
		said[id] = (said[id] or 0) + 1
	elseif shown and now - shownAt > (if lost then Book.LINGERS else Book.STAYS) then
		-- (They've read it. From here on it's up to them, unless they really are stuck.)
		shown, since, least = false, now, far
	end
	return if shown then { text = step.text, hot = step.hot, button = step.button, clock = step.clock } else nil
end

-- (For tests.)
function Coach.peek(): { id: string, shown: boolean, times: { [string]: number }, target: BasePart?, knack: number }
	return { id = id, shown = shown, times = times, target = target, knack = knack }
end
function Coach.reset()
	id, since, least, shown, shownAt = "", 0, math.huge, false, 0
	target = nil
	wasShove, wasBoost, wasHolding, wasOut = false, false, false, false
	knack, lost = 0, false
	table.clear(knew)
	table.clear(times)
	table.clear(said)
	table.clear(used)
end

return Coach
