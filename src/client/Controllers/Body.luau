--!strict
-- Reads how somebody's moving: what anybody watching over their shoulder would see. They're hopping on the
-- spot; they're running rings round nothing; they've stopped to look about for the third time; they've just
-- been robbed, and they're hitting every key there is. Out of all that come six numbers from 0 to 1, each
-- slow to come and slower to go, for whoever wants to be of some use to them (Controllers/Sense when it's
-- quiet at home, Controllers/Coach in a battle):
--
--   idle   nobody's there: not a key, a step or a turn of the camera for a while
--   bored  here, and restless: hopping, circling, spinning, flicking menus open and shut
--   lost   doesn't know what to do: up and down, stopping to look round, pressing what does nothing, swinging at air
--   keen   can't get enough: one battle straight after another, quick presses, straight to things
--   cross  something's just gone wrong late on, or for the second time, and it shows
--   busy   getting along fine: new ground under their feet, or a menu they're really reading
--
-- They're guesses, so nothing hangs on them but when something's said on this screen, and what. They're kept
-- nowhere and sent to nobody: not the server, not the save. Nothing here has to do with prices or the shop.

local UserInputService = game:GetService("UserInputService")

local Body = {}

export type How = { idle: number, bored: number, lost: number, keen: number, cross: number, busy: number }
Body.how = { idle = 0, bored = 0, lost = 0, keen = 0, cross = 0, busy = 0 } :: How
Body.SURE = 0.5 -- as good as certain: what the others go by

export type See = {
	now: number,
	at: Vector3?, -- where they are (nil: they've no body just now)
	eye: Vector3?, -- which way their camera looks (nil: it's being moved for them)
	rise: number?, -- how fast they're going up, studs a second: a jump
	menu: string?, -- what they have open
	busy: boolean, -- whatever they're doing is what they're meant to be doing: holding one, training, a film
	battle: Battle?, -- (nil: at home)
}
export type Battle = {
	phase: string,
	late: boolean, -- the last seconds of it
	playing: boolean,
	out: boolean,
	robbed: boolean, -- somebody has just had theirs off them
	won: number, -- cocoons they've ever won
	swung: number, -- when they last swung
	foe: (reach: number) -> boolean, -- is anybody that near?
}

local EVERY = 0.5 -- seconds between one look at where they've got to and the next,
local WEIGH = 0.2 -- and between one time it's all weighed up and the next
local LOOKS = 18 -- and that many of them are gone by: nine seconds' worth
local CELL = 14 -- studs: ground this size is new, or it isn't,
local STALE = 70 -- and is new again after this long
local ABOUT = 2.3 -- radians: a turn as sharp as this is turning back
local AWAY, GONE = 15, 45 -- seconds without a sign of anybody: from when it counts, and when it's certain
local JUMP = 18
local FLICK = 1.6 -- a menu shut again this soon was never read; and after this long, one's being read
local READ = 5
local AIR = 16 -- studs: a swing with nobody this near was at nothing
local STRAIGHT = 30 -- up again within this many seconds of getting home
local SULK = 25 -- how long after something went wrong the way they carry on is put down to that

-- Things that happened, each counting for less as time goes by: it's halved every so many seconds.
local HALF: { [string]: number } = { hops = 6, sweep = 5, round = 8, turns = 10, looks = 28, flicks = 15, duds = 14, airs = 12, goods = 12, mash = 1.5, ground = 9, ups = 260, sore = 42 }
local n: { [string]: number } = {}
for name in HALF do
	n[name] = 0
end

local steps: { Vector3 } = {} -- where they were at the last few looks, oldest first
local cells: { [string]: number } = {}
local lookAt, stepAt, weighedAt, lifeAt = -math.huge, -math.huge, -math.huge, 0
local path, nowhere = 0, 0 -- how far they've gone lately, and how little good it did them: 1 is none
local yaw: number? = nil
local way: number? = nil -- which way they were going
local seenAt: Vector3? = nil
local rest, turned = 0, 0 -- how long they've been standing, and how far they've looked round meanwhile
local rising = false
local crowded = false -- there's somebody near, in a battle: up and down, and stopping and starting, is only sense then
local menu, menuAt = nil :: string?, 0
local up, upAt, homeAt = false, 0, nil :: number?
local phase, playing, wasOut, wasRobbed, swungAt = "", false, false, false, -math.huge
local wonAt: number? = nil
local judgeAt: number? = nil
local row = 0 -- lost, one after another
local hurtAt, manner = -math.huge, 0
local why = ""

local function ramp(x: number, from: number, to: number): number
	return math.clamp((x - from) / (to - from), 0, 1)
end
-- Any of these will do; two of them together say more than either.
local function any(...: number): number
	local left = 1
	for _, x in { ... } do
		left *= 1 - x
	end
	return 1 - left
end
local function bend(a: number, b: number): number
	return (a - b + math.pi) % (2 * math.pi) - math.pi
end

-- Something went wrong. `much`: how much anybody would mind. (What's said about it is only ever what was worst:
-- having it taken in the last seconds is one thing, and at the start another.)
local function hurt(what: string, much: number, now: number)
	if much > 0.5 and not (what == "lost" and now - hurtAt < SULK and why ~= "") then
		why = what
	elseif n.sore < 0.2 then
		why = "lost"
	end
	n.sore = math.min(1, n.sore + much)
	hurtAt = now
end

-- They pressed something. `well`: it did what it does; if not, it did nothing at all.
function Body.press(well: boolean, much: number?)
	lifeAt = os.clock()
	n.mash += 1
	if well then
		n.goods += 1
		n.duds, n.turns, n.looks, n.hops = n.duds * 0.4, n.turns * 0.4, n.looks * 0.5, n.hops * 0.4
		Body.how.bored *= 0.6
		Body.how.lost *= 0.6
	else
		n.duds += much or 1
	end
end
-- Another battle there and then, without so much as going home.
function Body.again()
	n.ups += 1
end

local function look(now: number, at: Vector3, busy: boolean)
	local last: Vector3? = steps[#steps]
	if last and (at - last).Magnitude > 45 then
		table.clear(steps) -- (put down somewhere else)
		way, last = nil, nil
	end
	table.insert(steps, at)
	if #steps > LOOKS then
		table.remove(steps, 1)
	end
	local key = at.X // CELL .. " " .. at.Z // CELL
	if now - (cells[key] or -math.huge) > STALE and last then
		n.ground += 1
	end
	cells[key] = now
	local gap = if last then Vector3.new(at.X - last.X, 0, at.Z - last.Z) else Vector3.zero
	if gap.Magnitude < 1.5 then
		return
	end
	local to = math.atan2(gap.X, gap.Z)
	if way and not busy then
		local by = bend(to, way)
		if math.abs(by) > ABOUT then
			n.turns += 1
		else
			n.round += by
		end
	end
	way = to
end

-- How much ground they've covered, and where that got them.
local function measure()
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	path = 0
	for k, at in steps do
		if k > 1 then
			path += Vector3.new(at.X - steps[k - 1].X, 0, at.Z - steps[k - 1].Z).Magnitude
		end
		low, high = low:Min(at), high:Max(at)
	end
	if path < 16 then
		nowhere = 0
		return
	end
	local span = math.max(high.X - low.X, high.Z - low.Z)
	nowhere = math.max(math.clamp(1 - span / (path * 0.5), 0, 1), if n.ground < 0.6 then 0.75 else 0)
end

local function battle(now: number, b: Battle)
	if not up then
		up, upAt = true, now
		if homeAt and now - homeAt < STRAIGHT then
			n.ups += 1
		end
	end
	if b.phase == "Fight" and b.playing then
		if wonAt == nil then
			wonAt = b.won
		end
		if b.robbed and not wasRobbed then
			hurt("robbed", if b.late then 0.75 else 0.35, now)
		end
		if b.out and not wasOut then
			hurt("out", if b.late then 0.65 else 0.25, now)
		end
		if b.swung > swungAt and swungAt > -math.huge and not b.foe(AIR) then
			n.airs += 1
		end
	end
	if b.phase == "Results" and wonAt and not judgeAt then
		judgeAt = now + 2.5 -- (the news that they've won one takes a moment to get here)
	end
	wasRobbed, wasOut, swungAt = b.robbed, b.out, math.max(swungAt, b.swung, 0)
	phase, playing = b.phase, b.playing
end
-- How the last one went.
local function judge(now: number, won: number)
	if won > (wonAt :: number) then
		row, n.sore = 0, 0
	else
		row += 1
		hurt("lost", if row >= 2 then 0.7 else 0.25, now)
	end
	wonAt, judgeAt = nil, nil
end

-- Every frame, wherever they are. (`won`: as in Battle, for when they're home before it's been counted.)
function Body.step(s: See, won: number?)
	local now, how = s.now, Body.how
	local gone = math.max(0, now - stepAt) -- (all of it: what they were up to a minute ago is a minute old, whoever was looking)
	local dt = math.min(gone, 0.5)
	if now - stepAt > 1 then
		-- (Somewhere nobody was looking: what that was like isn't known, and isn't held against them.)
		lifeAt, lookAt, rest, turned, yaw, menu, rising = now, -math.huge, 0, 0, nil, s.menu, false
		table.clear(steps)
	end
	stepAt = now
	for name, half in HALF do
		n[name] *= 0.5 ^ (gone / half)
	end

	-- Battles, and what came of them.
	local b = s.battle
	if b then
		battle(now, b)
	elseif up then
		up, homeAt = false, now
		if phase == "Fight" and playing and now - upAt > 5 then
			-- (Out through the door in the middle of it. If something had just gone wrong, that's why.)
			manner = if now - hurtAt < SULK then 1 else manner
			wonAt, judgeAt = nil, nil
		elseif wonAt and not judgeAt then
			judgeAt = now + 2.5
		end
		phase, playing, wasOut, wasRobbed = "", false, false, false
	end
	if judgeAt and now >= judgeAt then
		judge(now, if b then b.won else won or (wonAt :: number))
	end

	-- The camera.
	local eye, by = s.eye, 0
	if eye and math.abs(eye.Y) < 0.99 then
		local to = math.atan2(eye.X, eye.Z)
		by = if yaw then math.abs(bend(to, yaw)) else 0
		yaw = to
		if by > 0.004 then
			lifeAt = now
		end
	else
		yaw = nil
	end
	-- Their feet.
	local at = s.at
	local moving = false
	if at then
		local was = seenAt
		moving = was ~= nil and (at - was).Magnitude > dt * 2
		seenAt = at
		if moving then
			lifeAt = now
			if rest > 0.8 and turned > 1.4 and not s.busy and not crowded then
				n.looks += 1 -- (stopped, had a look round, and off again)
			end
			rest, turned = 0, 0
		else
			rest += dt
			turned += by
			if not s.busy then
				n.sweep += by
			end
		end
		if now - lookAt >= EVERY then
			lookAt = now
			crowded = b ~= nil and b.foe(AIR)
			look(now, at, s.busy or crowded)
			measure()
		end
	end
	local rise = (s.rise or 0) > JUMP
	if rise and not rising and not s.busy then
		n.hops += 1
	end
	rising = rise
	-- And menus.
	if s.menu ~= menu then
		if menu and not s.menu and now - menuAt < FLICK then
			n.flicks += 1
		end
		menu, menuAt, lifeAt = s.menu, now, now
	end

	if now - weighedAt < WEIGH then
		return
	end
	local since = math.min(now - weighedAt, 1)
	weighedAt = now
	local here = 1 - ramp(now - lifeAt, AWAY, GONE)
	local restless = any(
		ramp(n.hops, 2.5, 6) * (if path > 16 then nowhere else 1) * 0.9,
		ramp(n.sweep, 7, 15) * 0.8,
		ramp(math.abs(n.round), 5, 11) * nowhere * 0.95,
		ramp(n.flicks, 1.2, 3) * 0.9
	)
	local lost = any(
		ramp(n.turns, 1.6, 4) * nowhere * 0.75,
		ramp(n.duds, 1.5, 4.5) * 0.85,
		ramp(n.airs, 1.5, 4.5) * 0.9,
		ramp(n.looks, 1.3, 3) * 0.8
	)
	local quick = path > 60 and nowhere < 0.1
	local keen = any(ramp(n.ups, 0.4, 2.2), ramp(n.goods, 1.5, 6) * 0.5, if quick then 0.2 else 0)
	local reading = s.menu ~= nil and now - menuAt > READ
	local busy = any(ramp(n.ground, 1.5, 5) * (1 - nowhere), if reading then 0.8 else 0)
	-- (The way they take it: standing there, hitting everything, or gone.)
	if now - hurtAt < SULK then
		manner = math.max(manner, if n.mash > 4 then 1 elseif rest > 3 and now - lifeAt < AWAY then 0.85 else 0.35)
	elseif n.sore < 0.15 then
		manner = 0
	end

	local function to(name: string, x: number, rise_: number, fall: number)
		local v = (how :: any)[name] :: number;
		(how :: any)[name] = v + (x - v) * (1 - math.exp(-since / (if x > v then rise_ else fall)))
	end
	how.idle = 1 - here
	to("bored", if s.busy then 0 else restless * here * (1 - 0.6 * busy), 3, 7)
	to("lost", if s.busy then 0 else lost * here, 3, 9)
	to("keen", keen * here, 3, 20)
	to("cross", n.sore * manner, 1.2, 12)
	to("busy", busy * here, 3, 6)
end

-- Which of them it is, if it's any: the one that matters most first. nil: nothing out of the way.
function Body.mostly(how: How): string?
	local S = Body.SURE
	return if how.idle >= S then "idle" elseif how.cross >= S then "cross" elseif how.lost >= S and how.lost >= how.bored then "lost" elseif how.bored >= S then "bored" elseif how.keen >= S then "keen" else nil
end
-- What it was that went wrong: "robbed", "out" or "lost".
function Body.why(): string
	return why
end

-- Keys that do something in a battle and nothing at home. (E has a mind of its own: Home.use.)
local ELSEWHERE: { [Enum.KeyCode]: boolean } = { [Enum.KeyCode.F] = true, [Enum.KeyCode.Q] = true, [Enum.KeyCode.One] = true, [Enum.KeyCode.Two] = true, [Enum.KeyCode.Three] = true, [Enum.KeyCode.Four] = true }
function Body.start()
	UserInputService.InputBegan:Connect(function(input: InputObject, taken: boolean)
		lifeAt = os.clock()
		if taken or up then
			n.mash += if up and input.UserInputType ~= Enum.UserInputType.MouseButton2 then 1 else 0
			return
		elseif ELSEWHERE[input.KeyCode] then
			Body.press(false)
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			Body.press(false, 0.4) -- (clicking on things to see what they do)
		elseif input.UserInputType == Enum.UserInputType.Touch then
			Body.press(false, 0.12) -- (on a phone that's how anybody looks round: it takes a lot of it to mean anything)
		end
	end)
end

-- (For tests.)
function Body.peek(): { [string]: number }
	return n
end
function Body.reset()
	for name in n do
		n[name] = 0
	end
	for name in Body.how do
		(Body.how :: any)[name] = 0
	end
	table.clear(steps)
	table.clear(cells)
	lookAt, stepAt, weighedAt, lifeAt, yaw, way, seenAt = -math.huge, -math.huge, -math.huge, 0, nil, nil, nil
	path, nowhere = 0, 0
	rest, turned, rising, crowded, menu, menuAt = 0, 0, false, false, nil, 0
	up, upAt, homeAt, phase, playing, wasOut, wasRobbed, swungAt = false, 0, nil, "", false, false, false, -math.huge
	wonAt, judgeAt, row, hurtAt, manner, why = nil, nil, 0, -math.huge, 0, ""
end

return Body
