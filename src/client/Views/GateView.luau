--!strict
-- The gate on the island, on this screen. Shut, it's sealed by a pair of great wings, asleep: grey,
-- with only a faint light along their edges, and the time until it opens on the sign. When the day
-- comes round they unfold, the pool inside the ring lights, and the light about it turns to dusk.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Domain = require(ReplicatedStorage.Shared.Domain)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Wings = require(ReplicatedStorage.Shared.Models.Wings)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Spare = require(script.Parent.Parent.Spare)
local Butterflies = require(script.Parent.Butterflies)
local Mood = require(script.Parent.Mood)
local Rig = require(script.Parent.Rig)

local GateView = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local TEAL, GOLD, VIOLET = rgb(120, 240, 236), rgb(255, 214, 130), rgb(170, 116, 250)
local WAKE = 5 -- seconds, from sealed to open
local FAR = 420 -- beyond this it's left as it is

GateView.FRAME = Plot.around(Domain.GATE.turn, Domain.GATE.far)
local MID = GateView.FRAME * CF(0, 20.5, -2)
GateView.MID = MID

type Part = { part: BasePart, asleep: Color3, awake: Color3 }
local folder: Folder? = nil
local rig: Rig.Rig? = nil
local wings: { Part } = {}
local flock: Butterflies.Flock? = nil
local light: PointLight? = nil
local beam: BasePart? = nil
local open = 0 -- 0 sealed, 1 open
local drawn = -1
local first = true
local seen: { pools: { BasePart }, lamps: { BasePart }, title: TextLabel?, status: TextLabel?, time: TextLabel? }? = nil
local lookAt = 0

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function make()
	local f = Instance.new("Folder")
	f.Name = "GateView"
	local m = Kit.model(f, "GateWings")
	local core = Kit.block(m, "Core", V(1, 1, 1), CF(), TEAL, { fade = 1, shadow = false })
	local joints: { [string]: { base: CFrame, parts: { BasePart } } } = {}
	wings = {}
	local far, near = Wings.Asleep, Wings.Vespera
	local plain = Kit.model(nil, "Colours")
	for _, side in { -1, 1 } do
		local at = CF(side * 20, 17.5, if side > 0 then 5.4 else 7)
		local up, low = Wings.side(m, at, side, 30, far, 3)
		-- (The same wing, awake, only to learn its colours from.)
		local up_, low_ = Wings.side(plain, at, side, 30, near, 3)
		local letter = if side < 0 then "L" else "R"
		joints["up" .. letter] = { base = at, parts = up.parts }
		joints["low" .. letter] = { base = at, parts = low.parts }
		for n, pair in { { up, up_ }, { low, low_ } } do
			local _ = n
			for k, p in pair[1].parts do
				table.insert(wings, { part = p, asleep = p.Color, awake = pair[2].parts[k].Color })
			end
		end
	end
	plain:Destroy()
	local r = Rig.bind(m, core, joints)
	core.CFrame = GateView.FRAME
	rig = r
	local glow = Kit.block(f, "Glow", V(1, 1, 1), MID * CF(0, 0, 9), TEAL, { fade = 1, shadow = false })
	light = Kit.light(glow, VIOLET, 0, 60)
	beam = Kit.cylinder(f, "GateBeam", 9, 260, GateView.FRAME * CF(0, 130 + 40, -2), VIOLET, { material = Enum.Material.Neon, fade = 1, shadow = false })
	f.Parent = Workspace
	folder = f
end

local function gather()
	local lobby = Workspace:FindFirstChild("Lobby")
	local gate = lobby and lobby:FindFirstChild("Gate")
	if not gate then
		seen = nil
		return
	end
	local new = { pools = {}, lamps = {}, title = nil :: TextLabel?, status = nil :: TextLabel?, time = nil :: TextLabel? }
	for _, d in gate:GetDescendants() do
		if d:IsA("BasePart") then
			if d:GetAttribute("GateLamp") then
				table.insert(new.lamps, d)
			elseif type(d:GetAttribute("GatePool")) == "number" then
				table.insert(new.pools, d)
			end
		elseif d:IsA("TextLabel") then
			if d.Name == "Title" then
				new.title = d
			elseif d.Name == "Status" then
				new.status = d
			elseif d.Name == "Time" then
				new.time = d
			end
		end
	end
	seen = new
end

-- How far round the wings are: right over the ring when it's sealed, and out beyond it when it's open.
local function set(o: number, now: number)
	local r = rig
	if not r then
		return
	end
	local x = smooth(o)
	local breathe = math.sin(now * (if o > 0.5 then 0.8 else 0.45)) * (if o > 0.5 then 0.07 else 0.018)
	for _, side in { -1, 1 } do
		local letter = if side < 0 then "L" else "R"
		local late = smooth(o * 1.2 - 0.2)
		local round, round_ = math.rad(176 - 190 * x) + breathe, math.rad(176 - 190 * late) + breathe * 0.8
		Rig.turn(r, "up" .. letter, A(0, -side * round, 0) * A(0, 0, side * (math.rad(-17) * (1 - x) + breathe * 0.3)))
		Rig.turn(r, "low" .. letter, A(0, -side * round_, 0) * A(0, 0, side * math.rad(20) * (1 - late)))
	end
end

local function colour(o: number)
	for _, w in wings do
		w.part.Color = w.asleep:Lerp(w.awake, smooth(o * 1.4 - 0.2))
	end
	local s = seen
	if s then
		for k, p in s.lamps do
			p.Color = rgb(92, 84, 128):Lerp(if k % 2 == 0 then TEAL else GOLD, smooth(o * 2 - (k % 12) / 12))
		end
	end
end

-- `far`: how much of the light by the gate reaches here. For a still picture too (tests/look.luau).
function GateView.still(o: number)
	make()
	set(o, 0)
	colour(o)
end

-- The time, large: "3:12:09".
local function clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d:%02d", s // 3600, s // 60 % 60, s % 60)
end
GateView.clock = clock

-- It stays shut this many seconds more, whatever it should be: Orin's about to open it (Controllers/ShowScene).
local heldTo = 0
-- How far open it is on this screen, 0 to 1.
function GateView.open(): number
	return open
end
function GateView.hold(seconds: number)
	heldTo = os.clock() + seconds
	open = 0
end

function GateView.step(now: number, dt: number, serverNow: number, at: Vector3?, state: Instance)
	if not folder then
		local whole = Spare.make("The gate", function(): boolean
			make()
			return true
		end)
		if not whole then
			return
		end
	end
	if now >= lookAt or not seen then
		lookAt = now + 3
		gather()
		drawn = -1
	end
	local want = state:GetAttribute("Open") == true and os.clock() >= heldTo
	local s = seen
	local away = if at then (at - MID.Position).Magnitude else math.huge
	if first and state:GetAttribute("Opens") ~= nil then
		-- (Already open when they arrived: no ceremony.)
		first = false
		open = if want then 1 else 0
	end
	local was = open
	open = math.clamp(open + (if want then dt else -dt) / WAKE, 0, 1)
	if was == 0 and open > 0 and away < FAR then
		Sounds.play("gateOpen")
		Effects.shake(if away < 120 then 0.9 else 0.4)
	elseif was < 0.62 and open >= 0.62 and away < FAR then
		-- The light comes through.
		Effects.ring(MID.Position, TEAL, 80, 1.1, GateView.FRAME.Rotation * A(math.rad(90), 0, 0))
		Effects.ring(MID.Position, GOLD, 52, 0.8, GateView.FRAME.Rotation * A(math.rad(90), 0, 0))
		Effects.sparkle((MID * CF(0, 0, 6)).Position, TEAL, 60, 46, 1.8)
		Butterflies.burst((MID * CF(0, 0, 5)).Position, 26, 2.4, 5.5)
		Mood.flash(0.25)
	elseif was == 1 and open < 1 and away < FAR then
		Sounds.play("gateShut")
	end
	if s then
		local left = if want then state:GetAttribute("Closes") else state:GetAttribute("Opens")
		local time = if type(left) == "number" then left - serverNow else 0
		if s.status then
			local stage = state:GetAttribute("Stage")
			s.status.Text = if not want then "SHE RETURNS IN" elseif stage == "Gather" then "A GROUP IS GATHERING. COME IN!" elseif stage == "Fight" then "A BATTLE IS ON" else "THE GATE IS OPEN"
			s.status.TextColor3 = if want then TEAL else rgb(190, 176, 232)
		end
		if s.time then
			s.time.Text = if not want then clock(time) elseif time < 3600 then "CLOSES IN " .. clock(time) else "FACE THE HOLLOW MONARCH"
			s.time.TextColor3 = if want then GOLD else rgb(255, 255, 255)
		end
	end
	if away > FAR then
		Mood.blend("Gate", 0)
		return
	end
	set(open, now)
	if math.abs(open - drawn) > 0.004 then
		drawn = open
		colour(open)
	elseif open == 0 then
		-- (Asleep, but not gone: a faint light runs along the edges.)
		for k, w in wings do
			if w.part.Material == Enum.Material.Neon then
				w.part.Color = w.asleep:Lerp(w.awake, 0.1 + 0.24 * math.max(0, math.sin(now * 0.9 + k * 0.05)) ^ 2)
			end
		end
	end
	if s then
		for _, p in s.pools do
			local n = p:GetAttribute("GatePool") :: number
			local swirl = 0.5 + 0.5 * math.sin(now * 2.4 - n * 1.3)
			p.Color = ({ rgb(44, 32, 86), rgb(64, 46, 120), rgb(86, 64, 154), rgb(112, 90, 180) })[n]:Lerp((if n % 2 == 0 then TEAL else VIOLET):Lerp(rgb(255, 255, 255), swirl * 0.35), smooth(open * 1.5 - 0.5))
			local across = ({ 28.6, 21, 13, 6 })[n] * (1 + (if n > 1 then math.sin(now * 1.7 - n) * 0.06 * open else 0))
			p.Size = V(p.Size.X, across, across)
		end
	end
	if light then
		light.Brightness = open * 2.2
	end
	if beam then
		-- (A pillar of light over it, to be seen from anywhere on the island.)
		beam.Transparency = 1 - smooth(open * 2 - 1) * (0.3 + math.sin(now * 1.3) * 0.05)
	end
	if open > 0.6 and not flock then
		flock = Butterflies.live(9, GateView.FRAME.Position, 30, 5, 34, 2)
	elseif open < 0.3 and flock then
		Butterflies.gone(flock)
		flock = nil
	end
	if flock and away < 220 then
		Butterflies.step(flock, now)
	end
	-- Dusk, the nearer you are to it.
	Mood.blend("Gate", open * smooth((150 - away) / 100) * 0.9)
end

-- The place in front of it where it can be asked about.
function GateView.near(at: Vector3): boolean
	local gap = GateView.FRAME:PointToObjectSpace(at)
	return Config.Vespera.on and math.abs(gap.X) < 15 and gap.Z > -4 and gap.Z < 27 and math.abs(gap.Y) < 16
end

function GateView.leave()
	if folder then
		folder:Destroy()
	end
	if flock then
		Butterflies.gone(flock)
	end
	folder, rig, flock, light, beam, seen = nil, nil, nil, nil, nil, nil
	wings = {}
	first, lookAt, drawn = true, 0, -1
end

return GateView
