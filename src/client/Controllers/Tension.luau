--!strict
-- What a round feels like from inside it. Three things, and one short line on the screen at a time:
--   * Holding a cocoon with somebody coming for it: the edges redden on the side they're on, and a heart
--     beats faster the closer they are.
--   * Somebody took yours: they're marked, through walls, until you've had the chance to take it back.
--   * What's worth knowing just now: who has the finest one, whose grip is nearly gone, how long is left.
-- It only ever says what's true, and never two things at once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Tension = {}

export type Line = { text: string, hot: boolean }
export type Rival = { id: string, name: string, at: Vector3, idle: boolean } -- `idle`: out, in ice or asleep
export type Cocoon = { id: number, rarity: string, holder: string?, name: string?, grip: number }
export type Now = {
	now: number,
	dt: number,
	left: number,
	me: string,
	at: Vector3?, -- where this player is: nowhere if they're out
	look: Vector3, -- which way the camera faces, and its right
	right: Vector3,
	holding: boolean,
	new: boolean, -- in their first rounds: Orin's talking them through those
	busy: boolean, -- something bigger is on the screen
	rivals: { Rival },
	cocoons: { Cocoon },
}

local NEAR, FAR = 9, 30 -- studs: as bad as it gets, and not worth a thought
local HUNT = 12 -- seconds a thief stays marked
local QUIET = 5 -- seconds between one of the smaller lines and the next
local FINE = Config.Rarities.Epic.order

local danger, side = 0, 0
local CHASE = 26 -- studs: nearer than this and on their feet, they're after what you're holding
local after, afterAt = 0, -math.huge -- how many are, and when it was last that many
local was: { [string]: number } = {} -- how far off each rival was
local pace: { [string]: number } = {} -- and how fast they're closing, studs a second
local thief: { id: string, object: number, till: number }? = nil
local line: { text: string, hot: boolean, rank: number, till: number }? = nil
local saidAt = -math.huge
local known: { [number]: string } = {} -- whose name has been called for each cocoon

function Tension.reset()
	danger, side = 0, 0
	table.clear(was)
	table.clear(pace)
	table.clear(known)
	thief, line, saidAt = nil, nil, -math.huge
	after, afterAt = 0, -math.huge
end

-- One line at a time: what matters more takes its place, what matters less waits its turn and is dropped.
local function say(now: number, rank: number, seconds: number, text: string, hot: boolean)
	local l = line
	if l and now < l.till and l.rank > rank then
		return
	end
	line = { text = text, hot = hot, rank = rank, till = now + seconds }
	saidAt = now
end

-- Somebody took this player's cocoon.
function Tension.robbed(now: number, id: string, name: string, object: number)
	thief = { id = id, object = object, till = now + HUNT }
	say(now, 4, 3, name .. " has your cocoon! Get it back!", true)
end
-- Somebody's been sent after this player's cocoon (Server/Rival).
function Tension.hunt(now: number, name: string)
	say(now, 3, 2.4, name .. " wants your cocoon! RUN!", true)
end
-- ...or after them, for standing about with nothing in their hands.
function Tension.idle(now: number, name: string, holding: boolean)
	say(now, 3, 2.4, if holding then name .. " can see you! RUN!" else name .. " is coming for you! MOVE!", true)
end
-- All of them at once; and it's over, and it's still theirs.
function Tension.gang(now: number, many: number)
	say(now, 5, 3, "They teamed up! " .. many .. " against you! RUN!", true)
end
function Tension.beaten(now: number)
	say(now, 5, 3, "They gave up! Extra money for you!", false)
end
-- Somebody has tripped over his own feet, and there it lies.
function Tension.fumble(now: number, name: string)
	say(now, 4, 3, name .. " dropped one! Go and get it!", true)
end
-- Is this the one who did? (Asked as it's taken back.)
function Tension.even(now: number, id: unknown): boolean
	local t = thief
	return t ~= nil and t.id == id and now < t.till
end
-- The ring starts to close, and everybody's Boost is back to get in with.
function Tension.rush(now: number, holding: boolean)
	say(now, 4, 2.8, if holding then "The ring's closing! Boost to the middle!" else "The ring's closing! They're all coming in!", true)
end
-- Caught outside it.
function Tension.outside(now: number)
	say(now, 5, 1.2, "Get back in the ring!", true)
end
-- Their meter's full; they've pressed it; somebody else has, a long way off.
function Tension.charged(now: number)
	say(now, 3, 2.4, "Your pet's ready! UNLEASH it!", true)
end
function Tension.quiet()
	line = nil
end
function Tension.giant(now: number, text: string)
	say(now, 2, 2.2, text, false)
end
function Tension.tighter(now: number)
	say(now, 2, 2, "Your grip got tighter! Keep going!", false)
end

-- How close it is to going wrong, 0 to 1; and which side that's on, -1 to 1.
function Tension.danger(): (number, number)
	return danger, side
end
-- How many of them are after what this player's holding.
function Tension.after(): number
	return after
end
function Tension.marked(now: number): string?
	local t = thief
	return if t and now < t.till then t.id else nil
end
function Tension.line(now: number): Line?
	local l = line
	return if l and now < l.till then l else nil
end

local function hunted(s: Now)
	local want, close, behind, near = 0, 0, false, 0
	local here = s.at
	if here and s.holding then
		local worst = 0
		for _, r in s.rivals do
			local far = (r.at - here).Magnitude
			local before = was[r.id]
			was[r.id] = far
			if before and s.dt > 0 then
				pace[r.id] = (pace[r.id] or 0) + ((before - far) / s.dt - (pace[r.id] or 0)) * math.min(1, s.dt * 5)
			end
			near += if not r.idle and far < CHASE then 1 else 0
			if not r.idle then
				-- (Somebody walking off the other way isn't after anybody, unless they could still reach.)
				local coming = far < NEAR + 3 or (pace[r.id] or 0) > 2
				local much = if coming then math.clamp((FAR - far) / (FAR - NEAR), 0, 1) else 0
				close += if coming and far < 18 then 1 else 0
				if much > worst then
					worst = much
					local way = Vector3.new(r.at.X - here.X, 0, r.at.Z - here.Z)
					way = if way.Magnitude > 0.1 then way.Unit else Vector3.zero
					side = math.clamp(way:Dot(s.right) * 1.4, -1, 1)
					behind = way:Dot(s.look) < -0.2
				end
			end
		end
		want = worst
	else
		table.clear(was)
		table.clear(pace)
	end
	-- (Up at once; down only when it's been fewer for a moment, or the number would flicker.)
	if near >= after or not s.holding then
		after, afterAt = near, s.now
	elseif s.now - afterAt > 0.6 then
		after, afterAt = near, s.now
	end
	danger += (want - danger) * math.min(1, s.dt * (if want > danger then 6 else 3))
	if danger < 0.01 then
		danger = 0
	end
	if s.busy or s.new or not s.holding or s.now - saidAt < QUIET then
		return
	elseif close >= 2 and danger > 0.5 then
		say(s.now, 3, 1.6, close .. " of them after you! RUN!", true)
	elseif behind and danger > 0.6 then
		say(s.now, 3, 1.4, "Right behind you!", true)
	end
end

function Tension.step(s: Now)
	hunted(s)
	local t = thief
	if t then
		local has = false
		for _, c in s.cocoons do
			has = has or (c.id == t.object and c.holder == t.id)
		end
		if not has or s.now >= t.till then
			thief = nil
			if line and line.rank == 4 then
				line = nil
			end
		end
	end
	if s.new or s.busy then
		return
	end
	local best = nil :: Cocoon?
	for _, c in s.cocoons do
	if best == nil or Config.Rarities[c.rarity].order > Config.Rarities[best.rarity].order then
			best = c
		end
	end
	if s.now - saidAt < QUIET then
		return
	end
	-- (The finest one of the round, when it's one worth crossing the arena for: each time it changes hands.)
	if best and best.holder and best.holder ~= s.me and best.name and Config.Rarities[best.rarity].order >= FINE and known[best.id] ~= best.holder then
		known[best.id] = best.holder
		say(s.now, 2, 2.4, best.name .. " has the " .. best.rarity .. "!", false)
		return
	end
	local here = s.at
	if here and not s.holding then
		for _, c in s.cocoons do
			if c.holder and c.holder ~= s.me and c.name and c.grip <= 40 then
				for _, r in s.rivals do
					if r.id == c.holder and (r.at - here).Magnitude < 45 then
						say(s.now, 1, 1.8, c.name .. "'s about to drop it! GO!", true)
						return
					end
				end
			end
		end
	end
end

return Tension
