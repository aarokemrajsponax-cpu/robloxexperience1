--!strict
-- How somebody likes to play, learnt a little at a time from what they do in the game and nothing else: do
-- they go straight back up, or have a look round first? Do Orin's ideas help them, or would they sooner be
-- left to it? Are the battles going well, or not at all? Nobody's ever told about it or asked about it: the
-- game just fits them a bit better. Orin's timing and what he brings up go by it, and how hard the computer
-- players try.
--
-- Everything's a guess that has to be earned. Each thing seen moves one of a few numbers a little (`v`, from
-- 0 to 1, 0.5 being nothing in particular), and counts how much there is to go on (`n`). With little to go on
-- the answer stays close to the middle, whatever has been seen; and only so much is ever kept, so somebody
-- who changes how they play is soon seen differently. Days away fade it as well.
--
-- What only their own screen sees (Mind.SCREEN) is its word, so it's only for what's shown on that screen.
-- What the computer players go by, the server saw for itself.

local Config = require(script.Parent.Config)

local M = Config.Mind

local Mind = {}

export type Trait = { v: number, n: number }
export type Kept = {
	fight: Trait, -- 1: straight back up, every time. 0: takes their time
	roam: Trait, -- 1: finds things out for themselves
	listen: Trait, -- 1: takes Orin up on his ideas
	bold: Trait, -- 1: up for anything hard
	form: Trait, -- 1: winning
	likes: { [string]: number }, -- what they do, by which part of the game it is
	off: { [string]: number }, -- ideas they weren't interested in
	her: { no: number, at: number }, -- Vespera: how often they've said no, and in which battle he last asked
	day: number,
}

function Mind.new(): Kept
	local function middle(): Trait
		return { v = 0.5, n = 0 }
	end
	return { fight = middle(), roam = middle(), listen = middle(), bold = middle(), form = middle(), likes = {}, off = {}, her = { no = 0, at = 0 }, day = 0 }
end

-- What there is to see. For each: which numbers it moves, which way, and how much it says. `like`: which part
-- of the game they were busy with.
type Sign = { moves: { { trait: string, to: number, much: number } }, like: string? }
local function sign(like: string?, ...: { any }): Sign
	local moves = {}
	for _, m in { ... } do
		table.insert(moves, { trait = m[1], to = m[2], much = m[3] })
	end
	return { moves = moves, like = like }
end
-- The server's.
Mind.SERVER = {
	won = sign("battle", { "form", 1, 1 }),
	lost = sign("battle", { "form", 0, 1 }),
	straight = sign(nil, { "fight", 1, 1 }, { "roam", 0, 0.4 }), -- back up as soon as they were home
	lingered = sign(nil, { "fight", 0, 0.6 }, { "roam", 1, 0.3 }),
	quit = sign(nil, { "fight", 0, 1 }), -- left in the middle of one
	tookBack = sign(nil, { "bold", 1, 0.6 }),
	dared = sign("boss", { "bold", 1, 1 }), -- in to face Vespera
	train = sign("train"),
	weapon = sign("weapons"),
	ability = sign("abilities"),
	style = sign("style"),
	pets = sign("pets"),
	goals = sign("goals"),
} :: { [string]: Sign }
-- And their own screen's.
Mind.SCREEN = {
	took = sign(nil, { "listen", 1, 1 }),
	waved = sign(nil, { "listen", 0, 1 }),
	passed = sign(nil, { "listen", 0, 0.4 }), -- he said it, and nothing came of it
	talked = sign(nil, { "listen", 1, 0.6 }), -- went up to him themselves
	looked = sign(nil, { "roam", 1, 0.5 }), -- opened something nobody had mentioned
	roamed = sign(nil, { "roam", 1, 0.6 }), -- a good way from home
	phone = sign("phone"),
	herYes = sign("boss", { "listen", 1, 0.6 }),
	herNo = sign(nil), -- (no harm in it: it only counts for when he asks again)
} :: { [string]: Sign }

-- Something they did.
function Mind.see(mind: Kept, what: string)
	local s = Mind.SERVER[what] or Mind.SCREEN[what]
	if not s then
		return
	end
	for _, m in s.moves do
		local t = (mind :: any)[m.trait] :: Trait
		t.v += (m.to - t.v) * m.much / (math.min(t.n, M.most) + m.much + 1)
		t.n = math.min(M.most, t.n + m.much)
	end
	if s.like then
		for name, n in mind.likes do
			mind.likes[name] = n * M.fade
		end
		mind.likes[s.like] = (mind.likes[s.like] or 0) + 1
	end
end

-- What there is to go by, from 0 (nothing) to nearly 1.
function Mind.sure(mind: Kept, trait: string): number
	local n = ((mind :: any)[trait] :: Trait).n
	return n / (n + M.doubt)
end
-- And what to go by: the middle, until there's reason to think otherwise.
function Mind.read(mind: Kept, trait: string): number
	return 0.5 + (((mind :: any)[trait] :: Trait).v - 0.5) * Mind.sure(mind, trait)
end

-- How much of what they do is this, next to what they do most: 0 to 1.
function Mind.liking(mind: Kept, what: string): number
	local most, all = 0, 0
	for _, n in mind.likes do
		most = math.max(most, n)
		all += n
	end
	return if most > 0 then (mind.likes[what] or 0) / most * all / (all + M.doubt) else 0
end

-- An idea of his they'd no use for; and whether to leave that one be for now.
function Mind.refuse(mind: Kept, id: string, much: number)
	mind.off[id] = math.min(4, (mind.off[id] or 0) + much)
end
function Mind.sick(mind: Kept, id: string): boolean
	return (mind.off[id] or 0) >= M.enough
end

-- What their own screen has to say about one of his ideas (`id`), or anything else it saw. (Both the screen and
-- the server go through this, so they agree.)
function Mind.heard(mind: Kept, rides: number, what: string, id: string?)
	if not Mind.SCREEN[what] then
		return
	end
	Mind.see(mind, what)
	if what == "herYes" or what == "herNo" then
		Mind.asked(mind, rides, what == "herYes")
	elseif id == "boss" and what ~= "took" then
		Mind.asked(mind, rides, false) -- (sent off, or left standing: that's a no as well)
	elseif id and what == "took" then
		mind.off[id] = nil
	elseif id and (what == "waved" or what == "passed") then
		Mind.refuse(mind, id, if what == "waved" then 1 else 0.5)
	end
end

-- How long Orin waits between one thing and the next, times the usual: less for somebody who likes to be
-- told, or who's having a hard time; a lot more for whoever finds things out for themselves, or has been
-- here long enough to know.
function Mind.gap(mind: Kept, rides: number): number
	local G = M.gap
	local lean = G.listen * (0.5 - Mind.read(mind, "listen")) + G.roam * (Mind.read(mind, "roam") - 0.5) + G.form * (Mind.read(mind, "form") - 0.5) + G.old * rides / (rides + G.half)
	return math.clamp(2 ^ lean, G.least, G.most)
end

-- What that puts on how good the computer players are (Shared/Skill), or takes off it: somebody who's
-- winning and wants more gets more; somebody who isn't gets room to breathe.
function Mind.push(mind: Kept): number
	local P = M.push
	return math.clamp(P.form * (Mind.read(mind, "form") - 0.5) + P.fight * (Mind.read(mind, "fight") - 0.5) + P.bold * (Mind.read(mind, "bold") - 0.5), -P.most, P.most)
end

-- Whether Orin may bring up Vespera: not in the middle of a bad patch, not soon after a no, and never again
-- by himself after a few of them.
function Mind.may(mind: Kept, rides: number): boolean
	local H, her = M.her, mind.her
	return her.no < H.most and (her.at == 0 or rides >= her.at + H.wait * (her.no + 1)) and (Mind.read(mind, "form") >= H.form or rides >= H.sure)
end
function Mind.asked(mind: Kept, rides: number, yes: boolean)
	mind.her.at = math.max(1, rides)
	mind.her.no = if yes then 0 else mind.her.no + 1
end

-- Another day: what they were like then counts for a bit less.
function Mind.wake(mind: Kept, day: number)
	local away = if mind.day > 0 then math.clamp(day - mind.day, 0, 30) else 0
	mind.day = math.max(mind.day, day)
	if away > 0 then
		local k = M.night ^ away
		for _, name in { "fight", "roam", "listen", "bold", "form" } do
			local t = (mind :: any)[name] :: Trait
			t.n *= k
		end
		for _, list in { mind.likes, mind.off } do
			for name, n in list do
				list[name] = if n * k < 0.05 then nil :: any else n * k
			end
		end
	end
end

-- Whatever was saved, made sound: these numbers and no others.
function Mind.tidy(mind: any): Kept
	local out = Mind.new()
	if type(mind) ~= "table" then
		return out
	end
	local function num(x: any, least: number, most: number, otherwise: number): number
		return if type(x) == "number" and x == x then math.clamp(x, least, most) else otherwise
	end
	for _, name in { "fight", "roam", "listen", "bold", "form" } do
		local t = mind[name]
		if type(t) == "table" then
			(out :: any)[name] = { v = num(t.v, 0, 1, 0.5), n = num(t.n, 0, M.most, 0) }
		end
	end
	for _, name in { "likes", "off" } do
		local list, n = mind[name], 0
		if type(list) == "table" then
			for key, x in list do
				if type(key) == "string" and #key <= 12 and n < 24 then
					n += 1;
					((out :: any)[name] :: any)[key] = num(x, 0, 99, 0)
				end
			end
		end
	end
	if type(mind.her) == "table" then
		out.her = { no = math.floor(num(mind.her.no, 0, 99, 0)), at = math.floor(num(mind.her.at, 0, 1e9, 0)) }
	end
	out.day = math.floor(num(mind.day, 0, 1e6, 0))
	return out
end

return Mind
