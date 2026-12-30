--!strict
-- The player's side of Vespera: the gate on the island, and in her Domain everything that's seen and
-- heard. The server says what she does (Shared/Vespera has the rules) and what became of it; this
-- turns that into her movements, the warnings on the floor, the light, the music, the films when she
-- comes in and when she falls, and the words on the screen. Nothing here decides anything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local First = require(ReplicatedStorage.Shared.First)
local Domain = require(ReplicatedStorage.Shared.Domain)
local Vespera = require(ReplicatedStorage.Shared.Vespera)
local Eastern = require(ReplicatedStorage.Shared.Eastern)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Net = require(ReplicatedStorage.Shared.Net)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Short = require(ReplicatedStorage.Shared.Short)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Music = require(script.Parent.Parent.Fx.Music)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Blink = require(script.Parent.Parent.UI.Blink)
local BossHud = require(script.Parent.Parent.UI.BossHud)
local BossWords = require(script.Parent.Parent.UI.BossWords)
local GateMenu = require(script.Parent.Parent.UI.GateMenu)
local Herald = require(script.Parent.Parent.UI.Herald)
local Hud = require(script.Parent.Parent.UI.Hud)
local Look = require(script.Parent.Parent.UI.Look)
local Panel = require(script.Parent.Parent.UI.Panel)
local Toasts = require(script.Parent.Parent.UI.Toasts)
local Butterflies = require(script.Parent.Parent.Views.Butterflies)
local DomainView = require(script.Parent.Parent.Views.DomainView)
local GateView = require(script.Parent.Parent.Views.GateView)
local HazardView = require(script.Parent.Parent.Views.HazardView)
local MonarchView = require(script.Parent.Parent.Views.MonarchView)
local Mood = require(script.Parent.Parent.Views.Mood)

local Court = {}

local E = Config.Vespera
local V, CF = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local GOLD, TEAL, VIOLET, ROSE = rgb(255, 214, 130), rgb(120, 240, 236), rgb(170, 116, 250), rgb(255, 110, 162)
local player = Players.LocalPlayer
local me = "p" .. player.UserId

local ENTER, FALL, LOST = E.film, 6.2, 2.6 -- how long each film lasts (and how long after losing the card waits)

-- Set by Controllers/Home.
Court.ask = function(_what: string, _about: any?) end
Court.invite = function() end

local state: Instance? = nil
local inside = false
local film: { at: number, kind: string, time: number, fov: number }? = nil
local facing: number? = nil -- just come in: the camera's to be turned to her (until when to try)
local jobs: { { at: number, act: () -> () } } = {}
local ending: { at: number, r: BossHud.Result }? = nil
local ended = false -- the card is up
local calledAt = -math.huge
local beatAt = 0
local guardedAt = 0
local told = 0 -- the day the open gate was last mentioned on this screen
local arrived: number? = nil

type Drop = { model: Model, ball: BasePart, ring: BasePart, at: Vector3, born: number }
local drops: { [number]: Drop } = {}
type Beacon = { model: Model, beam: BasePart, ring: BasePart }
local beacons: { [Model]: Beacon } = {}

local function of(name: string): any
	return state and state:GetAttribute(name)
end
local function world(at: Vector3): Vector3
	return Domain.CENTRE + at
end
local function later(seconds: number, act: () -> ())
	table.insert(jobs, { at = os.clock() + seconds, act = act })
end
local function pick(list: { string }?): string?
	return if list and #list > 0 then list[math.random(1, #list)] else nil
end

-- The last battle's end, for Orin, who takes it away once he's heard.
Court.last = nil :: { won: boolean }?

function Court.inDomain(): boolean
	return player:GetAttribute("Place") == "domain"
end
-- How it ended is on the screen.
function Court.ended(): boolean
	return BossHud.ended()
end
-- Whether buttons do anything: the battle is on, and she's finished coming in.
function Court.fighting(): boolean
	return inside and of("Stage") == "Fight" and film == nil
end
-- Is there any nectar near enough for a magnet?
function Court.nectar(at: Vector3, reach: number): boolean
	for _, d in drops do
		if V(d.at.X - at.X, 0, d.at.Z - at.Z).Magnitude <= reach then
			return true
		end
	end
	return false
end

local function rootOf(model: Model?): BasePart?
	local r = model and model:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end
local function characterOf(id: unknown): Model?
	for _, p in Players:GetPlayers() do
		if "p" .. p.UserId == id then
			return p.Character
		end
	end
	return nil
end
local function where(id: unknown): Vector3?
	local r = rootOf(characterOf(id))
	return if r then r.CFrame.Position else nil
end
-- How far from here, for how much a thing shakes.
local function near(at: Vector3, reach: number): number
	local mine = where(me)
	return if mine then math.clamp(1 - (mine - at).Magnitude / reach, 0, 1) else 0
end

---------------------------------------------------------------------------------------------------
-- Nectar, and friends who are down
---------------------------------------------------------------------------------------------------
local function clearDrop(id: number)
	local d = drops[id]
	if d then
		d.model:Destroy()
		drops[id] = nil
	end
end
local function addDrop(id: number, at: Vector3)
	clearDrop(id)
	local m = Kit.model(Workspace, "Nectar")
	local ball = Kit.ball(m, "Drop", 1.5, CF(world(at + V(0, 2, 0))), GOLD, { material = Enum.Material.Neon, shadow = false })
	local ring = Kit.cylinder(m, "Ring", 3.4, 0.1, CF(world(at + V(0, 0.1, 0))), GOLD, { material = Enum.Material.Neon, fade = 0.55, shadow = false })
	drops[id] = { model = m, ball = ball, ring = ring, at = world(at), born = os.clock() }
end

local function beaconFor(model: Model): Beacon
	local known = beacons[model]
	if known then
		return known
	end
	local m = Kit.model(Workspace, "Beacon")
	local b: Beacon = {
		model = m,
		beam = Kit.cylinder(m, "Beam", 1.1, 16, CF(), GOLD, { material = Enum.Material.Neon, fade = 0.6, shadow = false }),
		ring = Kit.cylinder(m, "Ring", E.reach * 2, 0.08, CF(), GOLD, { material = Enum.Material.Neon, fade = 0.75, shadow = false }),
	}
	beacons[model] = b
	return b
end

local function company(now: number)
	for _, d in drops do
		local up = math.min(1, (now - d.born) / 0.35)
		d.ball.CFrame = CF(d.at + V(0, 2 + math.sin(now * 3 + d.at.X) * 0.35 + math.sin(up * math.pi) * 2, 0)) * CFrame.Angles(0, now * 2, 0)
		d.ring.Transparency = 0.6 + math.sin(now * 4 + d.at.Z) * 0.12
	end
	local down: { [Model]: boolean } = {}
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local r = rootOf(c)
		if p ~= player and c and r and c:GetAttribute("Out") == true and p:GetAttribute("Place") == "domain" then
			down[c] = true
			local b = beaconFor(c)
			local at = r.CFrame.Position
			local floor = V(at.X, Domain.CENTRE.Y, at.Z)
			b.beam.CFrame = CF(floor + V(0, 8, 0)) * b.beam.CFrame.Rotation
			b.beam.Transparency = 0.6 + math.sin(now * 5) * 0.12
			b.ring.CFrame = CF(floor + V(0, 0.32, 0)) * b.ring.CFrame.Rotation
		end
	end
	for model, b in beacons do
		if not down[model] then
			b.model:Destroy()
			beacons[model] = nil
		end
	end
end

---------------------------------------------------------------------------------------------------
-- What she does
---------------------------------------------------------------------------------------------------
-- What's heard as she begins something, and when it lands.
-- (Every one of them different, so it can be known with your back to her.)
type Cue = { sound: string, pitch: number?, volume: number? }
local BEGINS: { [string]: { Cue } } = {
	Enter = { { sound = "herEnter" } },
	Slash = { { sound = "dash", pitch = 0.7 } },
	Petals = { { sound = "herPetals" } },
	Gust = { { sound = "rise" } },
	Ring = { { sound = "hop", pitch = 0.6 } },
	Brood = { { sound = "herBrood" }, { sound = "swarm" } },
	Beams = { { sound = "herBeams", pitch = 1.4, volume = 0.5 } },
	Mark = { { sound = "herMark" } },
	Thorns = { { sound = "crumble", pitch = 1.2, volume = 0.6 } },
	Light = { { sound = "magnet", pitch = 0.8 } },
	Last = { { sound = "magnet", pitch = 0.6 }, { sound = "herGuard" } },
	Return = { { sound = "comet", pitch = 1.25 } },
	Dive = { { sound = "herDive" } },
	Storm = { { sound = "herStorm" } },
	Guard = { { sound = "herGuard" }, { sound = "bloomWake" } },
	Eclipse = { { sound = "herGuard", pitch = 0.75 }, { sound = "bloomWake", pitch = 0.75 } },
	Rage = { { sound = "herRage" } },
	Transform = { { sound = "herTurn" } },
	Fall = { { sound = "herFall" } },
}
local LANDS: { [string]: { sound: string, volume: number, shake: number } } = {
	Slash = { sound = "herSlash", volume = 1, shake = 0.3 },
	Gust = { sound = "herGust", volume = 1, shake = 0.3 },
	Ring = { sound = "herRing", volume = 1, shake = 0.5 },
	Petals = { sound = "landPetal", volume = 1, shake = 0 },
	Storm = { sound = "landBoom", volume = 0.6, shake = 0.35 },
	Dive = { sound = "landBoom", volume = 1, shake = 0.6 },
	Thorns = { sound = "herThorns", volume = 1, shake = 0.3 },
	Beams = { sound = "herBeams", volume = 1, shake = 0 },
}
HazardView.onLand = function(h)
	local l = LANDS[h.kind]
	if l then
		-- (Her own are heard wherever you are; the rest from where they fall.)
		local own = string.sub(l.sound, 1, 3) == "her"
		Sounds.play(l.sound, { at = if own then nil else world(h.at), volume = l.volume })
		if l.shake > 0 then
			local much = near(world(h.at), if own then 70 else 26)
			if much > 0 then
				Effects.shake(l.shake * much * 0.7)
			end
		end
	end
end

local function heart(): Vector3
	return MonarchView.heart() or world(V(0, 7, 0))
end

-- Her hand, raised: where a light comes from.
HazardView.source = function(): Vector3
	return heart() + V(0, 4.5, 0)
end

local ON: { [string]: (e: any) -> () } = {}

function ON.act(e)
	local name, time = tostring(e.name), tonumber(e.time) or 1
	MonarchView.act(name, time)
	for _, cue in BEGINS[name] or {} :: { Cue } do
		Sounds.play(cue.sound, { pitch = cue.pitch, volume = cue.volume })
	end
	-- (What to do about the blooms stays up for as long as they do. A light says it for itself: ON.hazard.)
	local call = BossWords.CALLS[name]
	if call and name ~= "Light" and name ~= "Last" then
		BossHud.call(if name == "Mark" and (#Players:GetPlayers() < 2 or (of("Count") or 1) < 2) then BossWords.ALONE else call, if name == "Guard" then E.attacks.Blooms.time elseif name == "Eclipse" then E.attacks.Eclipse.time else math.min(time, 5))
	end
	if name == "Enter" then
		film = { at = os.clock(), kind = "Enter", time = ENTER, fov = 60 }
		Blink.go(0.4)
		later(time * 0.5, function()
			BossHud.title("", "VESPERA", "The Hollow Monarch", 2.8)
		end)
		later(time * 0.53, function()
			Mood.flash(0.18)
			Effects.shake(0.4)
			Butterflies.burst(heart(), 22, 2.2, 4)
			Effects.ring(heart(), VIOLET, 60, 0.9)
		end)
	elseif name == "Wake" then
		-- (Nobody wanted to wait for it.)
		table.clear(jobs)
		if film then
			film.time = 0
		end
		later(time * 0.4, function()
			Effects.shake(0.3)
			Effects.ring(heart(), VIOLET, 60, 0.7)
			Sounds.play("landBoom", { volume = 0.7 })
		end)
	elseif name == "Rage" or name == "Transform" then
		later(time * 0.64, function()
			local at = heart()
			Mood.flash(0.24)
			Effects.shake(0.6)
			Effects.ring(at - V(0, 6, 0), if name == "Transform" then ROSE else TEAL, 110, 1)
			Effects.sparkle(at, if name == "Transform" then ROSE else TEAL, 50, 44, 1.4)
			Butterflies.burst(at, 18, 2.4, 4)
			Sounds.play("landBoom")
			if name == "Transform" then
				MonarchView.rise()
			end
		end)
	elseif name == "Fall" then
		film = { at = os.clock(), kind = "Fall", time = FALL, fov = 56 }
		Blink.go(0.4)
		HazardView.hush()
		Mood.flash(0.3)
		Effects.shake(0.6)
		-- (Nothing but her for a while; the trumpets come with the card, and the sun after them.)
		Music.duck(1, (FALL + 0.3) / 0.75)
		-- (She comes apart into everything she was made of, and the light goes back where it was taken from.)
		later(4.3, function()
			local from = heart()
			for _, p in Players:GetPlayers() do
				local to = if p:GetAttribute("Place") == "domain" then where("p" .. p.UserId) else nil
				if to then
					Effects.streak(from, to, GOLD, 1, 1.1)
					Effects.sparkle(to, GOLD, 14, 10, 1.4)
				end
			end
			for _, bloom in Domain.Blooms do
				Effects.streak(from, world(bloom) + V(0, 7, 0), TEAL, 1.2, 1.3)
			end
			local at = heart()
			MonarchView.dissolve(1.7)
			Butterflies.burst(at, 46, 2.6, 6)
			Effects.sparkle(at, GOLD, 80, 40, 2.4)
			Effects.ring(at, GOLD, 90, 1.4)
			Mood.flash(0.35)
			Sounds.play("landLight", { pitch = 0.7 })
		end)
	end
end
function ON.say(e)
	local line = pick(BossWords.SAY[tostring(e.name)])
	if line then
		later(if e.name == "Enter" then 1.2 else 0.5, function()
			BossHud.say(line)
		end)
	end
end
function ON.hazard(e)
	local h = e.hazard
	if type(h) ~= "table" then
		return
	elseif h.shape == "edge" then
		DomainView.warn(h.from, h.lands)
	else
		HazardView.add(h)
	end
	if h.answers then
		local n = tonumber(h.n) or 1
		BossHud.call(if h.who ~= me then BossWords.BESIDE elseif n > 1 then BossWords.RETURN elseif of("State") == "final" then BossWords.CALLS.Last else BossWords.CALLS.Light, h.lands - h.from + 0.2)
		local from = where(h.who)
		if n == 1 and from then
			-- (It goes out of them, and into her hand.)
			Effects.streak(from, HazardView.source(), GOLD, 1, 0.7)
			Effects.sparkle(from, GOLD, 12, 10, 0.6)
			later((h.lands - h.from) * 0.42, function()
				Sounds.play("comet")
			end)
		end
	end
end
-- Somebody has swung as it landed.
function ON.answered(e)
	HazardView.answered(e.id, Workspace:GetServerTimeNow(), tonumber(e.time) or 0.6)
	BossHud.hush()
	if typeof(e.at) == "Vector3" then
		local at, own = world(e.at) + V(0, 3, 0), e.who == me
		Effects.ring(at, GOLD, 22, 0.4)
		Effects.sparkle(at, GOLD, 20, 24, 0.6)
		Sounds.play("landLight", { at = if own then nil else at, pitch = 1.3 })
		if own then
			Effects.word("SENT BACK!", at + V(0, 4, 0), GOLD, 42)
			Effects.punch(0.8)
			Effects.shake(0.25)
		end
	end
end
-- (Swung too soon: that was their chance at this one.)
function ON.soon(e)
	local at = if e.who == me then where(me) else nil
	if at then
		Effects.word("TOO SOON!", at + V(0, 4.5, 0), Look.WHITE, 30)
	end
end
function ON.unanswered(e)
	local at = HazardView.unanswered(e.id)
	if at then
		Effects.dome(at + V(0, 3, 0), ROSE, 14, 0.35)
		Effects.bits(at + V(0, 3, 0), { GOLD, ROSE }, 8, 20, 0.5, 0.5)
		Sounds.play("landBoom", { at = at, volume = 0.7 })
	end
end
-- The last swing of all: it's her it hits.
function ON.returned(e)
	local at = heart()
	Effects.dome(at, GOLD, if e.ok then 44 else 30, 0.5)
	Effects.ring(at, GOLD, if e.ok then 90 else 50, 0.6)
	Effects.bits(at, { GOLD, VIOLET, TEAL }, 14, 34, 0.7, 0.8)
	Effects.shake(if e.ok then 0.7 else 0.45)
	Effects.punch(1)
	Sounds.play("landBoom", { pitch = 1.2 })
	MonarchView.struck()
end
function ON.hush()
	HazardView.hush()
	MonarchView.hush()
end
function ON.phase(e)
	local p = BossWords.PHASES[tonumber(e.n) or 0]
	if p then
		BossHud.title("Phase " .. e.n, p.name, p.line, 3.2)
	end
end
function ON.collapse()
	Sounds.play("crumble")
	Sounds.play("landBoom", { pitch = 0.8 })
	Effects.shake(0.6)
end
function ON.open(e)
	MonarchView.act(tostring(e.name), tonumber(e.time) or 3)
	local big = e.name == "Stunned"
	Sounds.play("guardOff", { volume = if big then 1 else 0.7 })
	if big then
		Effects.dome(heart(), GOLD, 26, 0.5)
	end
	Effects.word("GUARD DOWN!", heart() + V(0, 7, 0), GOLD, if big then 46 else 36)
end
function ON.lit(e)
	if typeof(e.at) == "Vector3" then
		local at = world(e.at)
		Sounds.play("bloomLit")
		Effects.ring(at + V(0, 0.4, 0), TEAL, 26, 0.7)
		Effects.sparkle(at + V(0, 5, 0), TEAL, 34, 22, 1.2)
		-- (Its light goes to her.)
		Effects.streak(at + V(0, 7, 0), heart(), TEAL, 1.2, 0.8)
	end
end
function ON.bloomsDone(e)
	BossHud.hush()
	if e.ok then
		Mood.flash(0.2)
	end
end
function ON.night()
	Sounds.play("landBoom", { pitch = 0.7 })
	Effects.shake(0.6)
	Effects.ring(heart(), VIOLET, 160, 1.1)
end
function ON.shared(e)
	if typeof(e.at) == "Vector3" then
		local at = world(e.at)
		Sounds.play("landLight", { at = at })
		Effects.ring(at + V(0, 0.5, 0), GOLD, 24, 0.5)
		if (tonumber(e.n) or 0) > 1 then
			Effects.word("SHARED!", at + V(0, 6, 0), GOLD, 34)
		end
	end
end
-- (This player's own weapon, on its way: what it does waits for it to land.)
Court.landing = function(): number -- (set by Main: how long that is)
	return 0
end
local function landed(act: () -> ())
	local wait_ = Court.landing()
	if wait_ > 0 then
		task.delay(wait_, act)
	else
		act()
	end
end
function ON.struck(e)
	landed(function()
		local at = heart()
		local character = player.Character
		local weapon = tostring((character and character:GetAttribute("Weapon")) or "Bat")
		MonarchView.struck()
		if e.ok then
			Effects.punch(0.5)
		end
		Effects.hit(weapon, at - V(0, 2, 0), true)
		Sounds.play("hit_" .. weapon)
		Effects.word(tostring(e.amount), at + V((math.random() - 0.5) * 7, 1 + math.random() * 3, 0), if e.ok then GOLD else Look.WHITE, if e.ok then 40 else 28)
	end)
end
function ON.guarded(e)
	if e.who ~= me then
		return
	end
	landed(function()
		local at = heart()
		Sounds.play("shieldEnd", { volume = 0.8 })
		Effects.ring(at, TEAL, 12, 0.25, CFrame.Angles(math.rad(90), 0, 0))
		if os.clock() - guardedAt > 1.4 then
			guardedAt = os.clock()
			Effects.word("GUARDED", at + V(0, 4, 0), TEAL, 28)
		end
	end)
end
function ON.moth(e)
	if typeof(e.at) == "Vector3" then
		Effects.sparkle(world(e.at) + V(0, 2, 0), VIOLET, 10, 12, 0.6)
	end
end
function ON.bite(e)
	MonarchView.mothHurt(e.id, true)
end
function ON.swatted(e)
	local own = e.who == me
	local function act()
		MonarchView.mothHurt(e.id)
		if typeof(e.at) == "Vector3" then
			local at = world(e.at) + V(0, 2.6, 0)
			Effects.bits(at, { VIOLET, TEAL }, if e.ok then 10 else 4, 18, 0.4, 0.6)
			Sounds.play("landSlash", if own then nil else { at = at })
			if e.ok then
				Butterflies.burst(at, 3, 1.2, 1.6)
			end
		end
	end
	if own then
		landed(act)
	else
		act()
	end
end
function ON.drop(e)
	if type(e.id) == "number" and typeof(e.at) == "Vector3" then
		addDrop(e.id, e.at)
	end
end
function ON.nectar(e)
	local d = drops[e.id]
	if d then
		Effects.sparkle(d.at + V(0, 2, 0), GOLD, 16, 14, 0.7)
		if e.who == me then
			Effects.word("+" .. tostring(e.amount), d.at + V(0, 4.5, 0), Palette.Lime, 32)
			Sounds.play("heal")
		end
		clearDrop(e.id)
	end
end
function ON.dried(e)
	clearDrop(e.id)
end
function ON.rescued(e)
	local at = where(e.who)
	if at then
		Effects.ring(at - V(0, 2.4, 0), GOLD, 20, 0.6)
		Effects.sparkle(at, GOLD, 26, 18, 1)
		if e.by == me or e.who == me then
			Effects.word(if e.by == me then "RESCUED!" else "BACK UP!", at + V(0, 5, 0), GOLD, 36)
			Sounds.play("upgrade")
		end
	end
end
function ON.joined(e)
	Toasts.show(tostring(e.name) .. " joined the battle!", TEAL)
end
function ON.result(e)
	e.me = player.UserId
	e.again = of("Open") == true
	Court.last = { won = e.won == true }
	ending = { at = os.clock() + (if e.won then FALL + 0.3 else LOST), r = e }
end

---------------------------------------------------------------------------------------------------
-- The films
---------------------------------------------------------------------------------------------------
local function ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- Where the camera is, `t` seconds in, as (in front of her, up, to the side), and how wide it sees.
local SHOTS: { [string]: { { at: number, from: Vector3, to: Vector3, fov: number, high: number } } } = {
	Enter = {
		{ at = 0, from = V(-15, 3, 44), to = V(-9, 4, 36), fov = 62, high = 0 },
		{ at = 3, from = V(12, 5, 34), to = V(3, 7, 31), fov = 66, high = 1 },
	},
	Fall = {
		{ at = 0, from = V(18, 7, 26), to = V(5, 8, 25), fov = 58, high = 0 },
		{ at = 3.4, from = V(-10, 5, 32), to = V(-3, 9, 40), fov = 62, high = 2 },
	},
}

-- Gives the camera back: behind the player's shoulder, facing her, looking a little down. (Roblox's own
-- camera goes on from whichever way this one was left pointing: a film shot from the floor would leave
-- it lying there, looking up, for the whole fight.)
local DOWN = math.tan(math.rad(15))
local function hand(camera: Camera, toward: Vector3?)
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	local root = rootOf(player.Character)
	local head = if root then root.CFrame.Position + V(0, 1.5, 0) else camera.CFrame.Position
	local to = if toward then toward - head else camera.CFrame.LookVector
	local flat = V(to.X, 0, to.Z)
	if flat.Magnitude < 1 and toward or flat.Magnitude < 0.05 then
		flat = if root then root.CFrame.LookVector else V(0, 0, 1)
		flat = V(flat.X, 0, flat.Z)
	end
	flat = if flat.Magnitude > 0.05 then flat.Unit else V(0, 0, 1)
	local look = (flat - V(0, DOWN, 0)).Unit
	camera.CFrame = CFrame.lookAt(head - look * 13, head)
end
-- Where she is, or will be.
local function throne(): Vector3
	local base = MonarchView.at()
	return if base then base.Position else world(V(0, 0, -16))
end

local function shoot(now: number, camera: Camera)
	local f = film
	if not f then
		return
	end
	local t = now - f.at
	if t >= f.time then
		film = nil
		Blink.go(0.4)
		hand(camera, throne())
		return
	end
	local list = SHOTS[f.kind]
	local shot, ends = list[1], f.time
	for k, s in list do
		if t >= s.at then
			shot, ends = s, if list[k + 1] then list[k + 1].at else f.time
		end
	end
	camera.CameraType = Enum.CameraType.Scriptable
	local base = MonarchView.at() or CF(world(V(0, 0, -16)), world(V(0, 0, 0)))
	local x = ease((t - shot.at) / (ends - shot.at))
	-- (She looks down -Z of her own frame: the camera goes that way, on the floor.)
	local ground = V(base.Position.X, Domain.CENTRE.Y, base.Position.Z)
	local look = V(base.LookVector.X, 0, base.LookVector.Z)
	look = if look.Magnitude > 0.1 then look.Unit else V(0, 0, 1)
	local off = shot.from:Lerp(shot.to, x)
	local eye = ground + look * off.Z + V(0, off.Y, 0) + V(-look.Z, 0, look.X) * off.X
	camera.CFrame = CFrame.lookAt(eye, heart() + V(0, shot.high, 0))
	camera.FieldOfView = shot.fov
end

---------------------------------------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------------------------------------
local function group(): { BossHud.Friend }
	local list: { BossHud.Friend } = {}
	local others: { Player } = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Place") == "domain" and p ~= player then
			table.insert(others, p)
		end
	end
	table.sort(others, function(a, b)
		return a.UserId < b.UserId
	end)
	table.insert(others, 1, player)
	for _, p in others do
		local c = p.Character
		local function has(name: string): any
			return if c then c:GetAttribute(name) else nil
		end
		local help = has("Help")
		table.insert(list, {
			name = p.DisplayName,
			health = has("Health") or 100,
			lives = has("Lives") or E.lives,
			out = has("Out") == true,
			help = if type(help) == "number" then help / 100 else nil,
			ready = p:GetAttribute("Ready") == true,
		})
	end
	return list
end

-- The friend this player is standing by and getting up.
local function lifting(at: Vector3?): { name: string, help: number }?
	if not at then
		return nil
	end
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local r = rootOf(c)
		if p ~= player and c and r and c:GetAttribute("Out") == true and p:GetAttribute("Place") == "domain" then
			local gap = r.CFrame.Position - at
			if V(gap.X, 0, gap.Z).Magnitude <= E.reach then
				return { name = p.DisplayName, help = ((c:GetAttribute("Help") :: any) or 0) / 100 }
			end
		end
	end
	return nil
end

local function come()
	inside = true
	table.clear(jobs)
	ending, ended, film = nil, false, nil
	facing = os.clock() + 3
	Mood.blend("Gate", 0)
	BossHud.show(true)
end

local function go(camera: Camera?)
	inside = false
	table.clear(jobs)
	if film and camera then
		hand(camera, nil)
	end
	film, ending, ended, facing = nil, nil, false, nil
	for id in drops do
		clearDrop(id)
	end
	for model, b in beacons do
		b.model:Destroy()
		beacons[model] = nil
	end
	BossHud.show(false)
	HazardView.clear()
	MonarchView.clear()
	DomainView.leave()
end

local MUSIC = { "waltz", "storm", "fury" }

-- Which side of the screen a blow comes from: right and ahead are 1. Nil when it's right on top of them.
-- (A strip comes from its middle line, not from where it starts.)
function Court.side(h: { at: Vector3, shape: string, look: Vector3, lands: number, turn: number? }, at: Vector3, look: Vector3, now: number): Vector2?
	local gap = h.at - (at - Domain.CENTRE)
	gap = V(gap.X, 0, gap.Z)
	if h.shape == "line" then
		local way = if h.turn then Vespera.spin(h.look, h.turn * math.max(0, now - h.lands)) else h.look
		gap -= way * gap:Dot(way)
	end
	local ahead = V(look.X, 0, look.Z)
	if gap.Magnitude < 2 or ahead.Magnitude < 0.05 then
		return nil
	end
	gap, ahead = gap.Unit, ahead.Unit
	return Vector2.new(gap:Dot(V(-ahead.Z, 0, ahead.X)), gap:Dot(ahead))
end

-- In the Domain. Returns what the rest of the screen should be: nothing at all (a film, or the end),
-- or this player's own things.
function Court.step(now: number, dt: number, serverNow: number, camera: Camera?): { bare: boolean, down: boolean }
	if not inside then
		come()
	end
	local character = player.Character
	local root = rootOf(character)
	local at = if root then root.CFrame.Position else nil
	local s = state
	if not s then
		return { bare = false, down = false }
	end
	for k = #jobs, 1, -1 do
		if jobs[k].at <= now then
			(table.remove(jobs, k) :: any).act()
		end
	end
	local stage, phase, how = of("Stage"), tonumber(of("Phase")) or 0, tostring(of("State"))
	-- (Come in late, and she has already changed.)
	if phase == 3 and how ~= "turn" and not MonarchView.risen() then
		MonarchView.rise()
	end
	DomainView.step(now, dt, serverNow, at, s)
	MonarchView.step(now, dt)
	HazardView.step(serverNow, where)
	Butterflies.fly(now)
	company(now)
	local opened = of("OpenTo")
	HazardView.invite(if type(opened) == "number" and opened > serverNow and stage == "Fight" and film == nil then throne() else nil, now)
	Music.step(if stage == "Won" then "dawn" elseif stage == "Lost" then "dust" elseif stage == "Fight" then MUSIC[math.clamp(phase, 1, 3)] else "garden", dt)
	Sounds.air(if stage == "Fight" then 0.4 else 1, dt)
	if camera then
		-- (Stepping in: turned to face her, as soon as the player's really there.)
		if facing and at and (at - Domain.CENTRE).Magnitude < 400 then
			facing = nil
			if not film then
				hand(camera, throne())
			end
		elseif facing and now > facing then
			facing = nil
		end
		shoot(now, camera)
	end
	local ends = of("EndsAt")
	local left = if type(ends) == "number" then math.max(0, ends - serverNow) else 0
	local card = ending
	if card and now >= card.at then
		ending, ended = nil, true
		BossHud.result(card.r)
		Sounds.play(if card.r.won then "winBig" else "lose")
		if card.r.won then
			if at then
				Effects.sparkle(at + V(0, 3, 0), GOLD, 40, 26, 1.4)
				-- (The one that counts for most today.)
				if card.r.first then
					Butterflies.burst(at + V(0, 4, 0), 30, 1.8, 5)
					Effects.ring(at, GOLD, 60, 1)
					Effects.flare()
				end
			end
		end
	end
	if stage == "Gather" or stage == "Idle" or stage == "Fight" then
		if ended then
			BossHud.result(nil) -- (straight into another)
		end
		ended = false
	end
	-- (Her heart, faster and faster as the moon goes out.)
	local to = of("BloomsTo")
	local time = if type(to) == "number" then math.max(0, to - serverNow) else nil
	if how == "last" and time and now >= beatAt then
		beatAt = now + math.clamp(time / 24, 0.32, 1.1)
		Sounds.play("beat")
	end

	local function mine(name: string): any
		return if character then character:GetAttribute(name) else nil
	end
	local fighting = stage == "Fight"
	local out = fighting and mine("Out") == true
	local most, health, openTo = of("MostHealth"), of("Health"), of("OpenTo")
	local list: { [number]: number } = {}
	local any = false
	for k = 1, #Domain.Blooms do
		local charge = of("Bloom" .. k)
		if type(charge) == "number" then
			list[k], any = charge, true
		end
	end
	local coming = if at and fighting and not out then HazardView.over(at, serverNow) else nil
	local rises, help = mine("Rises"), mine("Help")
	local people = group()
	BossHud.update({
		stage = tostring(stage),
		left = left,
		most = (of("Most") :: any) or E.most,
		group = people,
		ready = people[1].ready,
		callIn = math.max(0, 15 - (now - calledAt)),
		cost = (of("Cost") :: any) or E.cost,
		boss = if type(most) == "number" and type(health) == "number" then {
			health = health / math.max(1, most),
			phase = math.max(1, phase),
			guard = of("Guard") == true,
			open = if type(openTo) == "number" and openTo > serverNow then openTo - serverNow else nil,
			state = how,
			level = of("Level"),
			high = MonarchView.high() > 5,
		} else nil,
		blooms = if any and time then { list = list :: any, left = time, of = if how == "last" then E.attacks.Eclipse.time else E.attacks.Blooms.time } else nil,
		down = if out then { left = if type(rises) == "number" then math.max(0, rises - serverNow) else nil, lives = mine("Lives") or 0, help = if type(help) == "number" then help / 100 else nil } else nil,
		lift = if fighting and not out then lifting(at) else nil,
		danger = coming ~= nil and not coming.share and coming.lands - serverNow < 0.9,
		from = if coming and at and camera then Court.side(coming, at, camera.CFrame.LookVector, serverNow) else nil,
		quiet = film ~= nil,
		skip = film ~= nil and film.kind == "Enter" and player:GetAttribute("Seen") == true,
	}, dt)
	return { bare = film ~= nil or ending ~= nil or ended, down = out }
end

-- On the island: the gate. (`at`: where this player is.) And in the arena, nothing.
function Court.away(now: number, dt: number, serverNow: number, at: Vector3?, home: boolean, camera: Camera?)
	if inside then
		go(camera)
	end
	Sounds.air(0, dt)
	local s = state
	if not s or not E.on then
		return
	end
	if home then
		GateView.step(now, dt, serverNow, at, s)
	else
		Mood.blend("Gate", 0)
	end
	Butterflies.fly(now)
	if Panel.current() == "Vespera" then
		GateMenu.tick(s, serverNow)
	end
end

-- How her day stands: is her gate open, until when, and has this player beaten her today?
function Court.today(save: any): { open: boolean, closes: number, opens: number, cost: number, beaten: boolean }?
	if not state or not E.on or of("Open") == nil then
		return nil
	end
	return { open = of("Open") == true, closes = tonumber(of("Closes")) or 0, opens = tonumber(of("Opens")) or 0, cost = tonumber(of("Cost")) or E.cost, beaten = save.vespera.day ~= 0 and save.vespera.day == of("Day") }
end

-- What standing at the gate offers.
function Court.prompt(at: Vector3, save: any): { title: string, note: string?, ready: boolean }?
	local s = state
	if not s or not E.on or not GateView.near(at) then
		return nil
	end
	local open, day = of("Open") == true, of("Day")
	return { title = if open then "Face Vespera" else "The sealed gate", note = if open and save.vespera.day == day then "Won today" else "", ready = true }
end

-- For the home screen's own button: is she open, and is there still something to win today?
function Court.chip(serverNow: number, save: any): { name: string, line: string }?
	if not state or not E.on or of("Open") ~= true then
		return nil
	end
	local closes, stage = of("Closes"), of("Stage")
	local left = if type(closes) == "number" then closes - serverNow else 0
	local won = save.vespera.day ~= 0 and save.vespera.day == of("Day")
	if won and stage ~= "Gather" then
		return nil
	end
	return { name = "Vespera", line = if stage == "Gather" then "Group gathering!" elseif left < 3600 then "Closes in " .. Short.time(left) else "Open now!" }
end

---------------------------------------------------------------------------------------------------
-- What everyone hears about, and what the server answers
---------------------------------------------------------------------------------------------------
type Big = (title: string, line: string, colour: Color3, more: { icon: string?, cocoon: string? }, short: string) -> ()
local PINK = rgb(126, 84, 220)

function Court.news(e: any, big: Big)
	if Court.inDomain() and (e.what == "open" or e.what == "soon" or e.what == "gathering" or e.what == "call") then
		return
	end
	local own = e.who == player.UserId
	if e.what == "open" then
		told = tonumber(of("Day")) or 0
		big("VESPERA IS OPEN!", "The Hollow Monarch is awake. Go through her gate, and bring everyone!", PINK, { icon = "Butterfly" }, "Vespera's gate is open!")
	elseif e.what == "soon" then
		local left = math.max(0, (tonumber(e.at) or 0) - Workspace:GetServerTimeNow())
		if left < 3600 then
			big("Vespera wakes in " .. Short.time(left), "Her gate opens at " .. Eastern.clock(E.opens) .. " Eastern.", PINK, { icon = "Butterfly" }, "Vespera wakes in " .. Short.time(left))
		else
			big("Vespera returns", "Her gate opens at " .. Eastern.clock(E.opens) .. " Eastern, every day.", PINK, { icon = "Butterfly" }, "Vespera's gate opens at " .. Eastern.clock(E.opens) .. " Eastern")
		end
	elseif e.what == "gathering" and not own then
		big(e.name .. " is facing Vespera!", "There's room for more. Go through her gate!", PINK, { icon = "Butterfly" }, e.name .. " is facing Vespera. Join in!")
	elseif e.what == "call" and not own then
		big(e.name .. " needs you!", "Vespera wakes any moment. Go through her gate!", PINK, { icon = "Butterfly" }, e.name .. " is calling everyone to Vespera!")
	elseif e.what == "beaten" then
		local time = string.format("%d:%02d", e.seconds // 60, e.seconds % 60)
		if not Court.inDomain() then
			big("Vespera has fallen!", (if e.n == 1 then "One player" else e.n .. " players") .. " beat her in " .. time .. ".", Palette.Gold, { icon = "Butterfly" }, "Vespera has fallen, in " .. time .. "!")
		end
	elseif e.what == "style" and not own then
		local style = Config.Styles[e.style]
		if style then
			big(style.name .. "!", "A " .. (E.bonus[e.style] or 0) .. "% drop from Vespera, for " .. e.name .. "!", Palette.Gold, { icon = "Butterfly" }, e.name .. " won the " .. style.name .. "!")
		end
	end
end

local ANSWERS: { [string]: (e: any) -> () } = {
	shut = function()
		Sounds.play("nope")
		Toasts.show("Her gate is sealed until " .. Eastern.clock(E.opens) .. " Eastern", Palette.Red)
	end,
	full = function()
		Sounds.play("nope")
		Toasts.show("That battle is full. Try the next one!", Palette.Red)
	end,
	wait = function()
		Sounds.play("nope")
		Toasts.show("A battle is on. You can go in when it's over!", Palette.Red)
	end,
	dust = function(e)
		Sounds.play("nope")
		Toasts.show("You need " .. Short.count(e.short) .. " more moondust", Palette.Red)
	end,
	refund = function(e)
		Toasts.show("Your " .. Short.money(e.amount) .. " entry is back", Palette.Yellow, function(parent)
			Hud.icon(parent, "Coin")
		end)
	end,
	pet = function(e)
		local pet = Pets.byId[e.id]
		if pet then
			Herald.show({ title = pet.name .. "!", line = "It's yours. Find it in your pets.", colour = Look.rarity(pet.rarity), pet = e.id, sound = "revealBig", life = 6 })
		end
	end,
}
function Court.show(e: any)
	local act = ANSWERS[tostring(e.what)]
	if act then
		act(e)
	end
end

-- A little after they arrive: she's open, if they haven't faced her today. Once, and never over a
-- new player's first minutes.
function Court.remind(now: number, save: any, big: Big)
	if not E.on or not state then
		return
	end
	-- (Not until they've had a few battles: she's nobody they've heard of.)
	local knows = First.shows(save, "Vespera") and not First.fresh(save)
	arrived = if not knows then now + 20 else arrived or now
	local day = tonumber(of("Day")) or 0
	if of("Open") == true and told ~= day and now - (arrived :: number) > 9 and knows then
		told = day
		if save.vespera.day ~= day then
			big("VESPERA IS OPEN!", "Beat her today and take her " .. E.reward.cocoon .. " cocoon!", PINK, { icon = "Butterfly" }, "Vespera's gate is open!")
		end
	end
end

-- (Again when the window has another size.)
function Court.fit(screen: Vector2, touch: boolean)
	BossHud.unmount()
	BossHud.mount(player:WaitForChild("PlayerGui"), touch, screen)
	BossHud.show(false)
end

function Court.start(screen: Vector2, touch: boolean)
	Court.fit(screen, touch)
	BossHud.onButton = function(name: string)
		if name == "Ready" then
			Court.ask("vespera", "ready")
			Sounds.play("press")
		elseif name == "Call" then
			if os.clock() - calledAt > 15 then
				calledAt = os.clock()
				Court.ask("vespera", "call")
				Toasts.show("Everyone on this server has been called!", TEAL)
			end
		elseif name == "Friends" then
			Court.invite()
		elseif name == "Home" then
			Court.ask("vespera", "leave")
		elseif name == "Again" then
			Court.ask("vespera", "again")
		elseif name == "Skip" then
			Court.ask("vespera", "skip")
			if film then
				film.time = 0
			end
		end
	end
	Net.event("Boss").OnClientEvent:Connect(function(e: any)
		if type(e) == "table" and ON[e.kind] and Court.inDomain() then
			ON[e.kind](e)
		end
	end)
	-- (The server makes it before anyone can join.)
	state = ReplicatedStorage:WaitForChild("Vespera", 20)
end

-- (For tests.)
function Court.peek(): { [string]: any }
	return { inside = inside, film = film, drops = drops, beacons = beacons, ending = ending, ended = ended }
end

return Court
