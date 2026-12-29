--!strict
-- The runaway cocoon as you see it: a cocoon that's grown a face and a pair of red trainers, going like mad
-- round the road. Where it is comes from Shared/Runaway; everything here is only for show.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Runaway = require(ReplicatedStorage.Shared.Runaway)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local CocoonView = require(script.Parent.CocoonView)

local RunawayView = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local LEG = 1.9 -- how far off the ground its shell is
local HIGH = LEG + 2.3 -- and its middle

type Piece = { part: BasePart, at: CFrame }
type Leg = { side: number, shin: Part, sock: Part, shoe: Part, sole: Part, toe: Part }
type Him = {
	view: CocoonView.View, folder: Folder, face: { Piece }, lids: { Piece }, legs: { Leg },
	rarity: string, turn: number, left: number, hop: number, puff: number, way: number, lean: number,
}
local him: Him? = nil
RunawayView.where = nil :: Vector3? -- where it's drawn, this frame

local INK, WHITE = Color3.fromRGB(28, 22, 44), Palette.White
local SHOE, SOLE = Color3.fromRGB(226, 48, 62), Color3.fromRGB(250, 248, 255)

local function make(rarity: string): Him
	local folder = Instance.new("Folder")
	folder.Name = "RunawayCocoon"
	folder.Parent = Workspace
	local view = CocoonView.make(rarity, folder, 60)
	local face: { Piece }, lids: { Piece } = {}, {}
	local function on(list: { Piece }, part: BasePart, at: CFrame)
		table.insert(list, { part = part, at = at })
	end
	for _, s in { -1, 1 } do
		-- Big worried eyes, looking back over its shoulder; brows up in the middle.
		on(face, Kit.egg(folder, "Eye", V(1.24, 1.5, 0.62), CF(), WHITE, { shine = 0.1 }), CF(s * 0.7, 0.5, -1.92) * A(0, -s * 0.22, 0))
		on(face, Kit.egg(folder, "Pupil", V(0.66, 0.84, 0.34), CF(), INK, { shadow = false }), CF(s * 0.66, 0.46, -2.17) * A(0, -s * 0.22, 0))
		on(face, Kit.ball(folder, "Glint", 0.24, CF(), WHITE, { material = Enum.Material.Neon, shadow = false }), CF(s * 0.66 + 0.14, 0.7, -2.33))
		on(lids, Kit.block(folder, "Brow", V(0.98, 0.26, 0.3), CF(), INK, { shadow = false }), CF(s * 0.78, 1.5, -1.9) * A(0, -s * 0.22, s * -0.42))
	end
	on(face, Kit.egg(folder, "Mouth", V(0.86, 0.66, 0.4), CF(), INK, { shadow = false }), CF(0, -0.62, -2.0))
	on(face, Kit.egg(folder, "Tongue", V(0.5, 0.28, 0.3), CF(), Color3.fromRGB(255, 122, 140), { shadow = false }), CF(0, -0.78, -2.08))
	local legs: { Leg } = {}
	for _, s in { -1, 1 } do
		table.insert(legs, {
			side = s,
			shin = Kit.cylinder(folder, "Shin", 0.5, 1.5, CF(), Color3.fromRGB(255, 208, 170)),
			sock = Kit.cylinder(folder, "Sock", 0.66, 0.5, CF(), WHITE),
			shoe = Kit.egg(folder, "Shoe", V(1.15, 0.95, 1.9), CF(), SHOE, { shine = 0.08 }),
			toe = Kit.egg(folder, "Toe", V(0.95, 0.56, 0.7), CF(), SOLE),
			sole = Kit.block(folder, "Sole", V(1.05, 0.26, 1.7), CF(), SOLE),
		})
	end
	return { view = view, folder = folder, face = face, lids = lids, legs = legs, rarity = rarity, turn = 0, left = 0, hop = -math.huge, puff = 0, way = 1, lean = 0 }
end

-- Everything of it, at its feet there: `t` drives its legs, `fast` how hard it's going (0 to 1).
function RunawayView.pose(h: Him, at: CFrame, t: number, now: number, fast: number)
	local beat = t * (15 + fast * 9)
	local bounce = math.abs(math.sin(beat)) * 0.42
	local jump = math.clamp((now - h.hop) / 0.5, 0, 1)
	local up = math.sin(jump * math.pi) * 2.6
	-- (Leaning into it, and rocking from foot to foot.)
	local body = at * CF(0, HIGH + bounce + up, 0) * A(-0.12 - fast * 0.16, 0, math.sin(beat) * 0.13)
	CocoonView.pose(h.view, body, t, 1.4)
	for _, p in h.face do
		p.part.CFrame = body * p.at
	end
	for _, p in h.lids do
		p.part.CFrame = body * CF(0, math.sin(beat * 0.5) * 0.07, 0) * p.at
	end
	for _, leg in h.legs do
		-- Round and round, one foot half a turn behind the other.
		local a = beat + (if leg.side > 0 then math.pi else 0)
		local swing, lift = math.sin(a) * (0.95 + fast * 0.3), math.max(0, math.cos(a)) * 0.85
		local hip = body * CF(leg.side * 0.78, -2.05, 0)
		local foot = at * CF(leg.side * 0.78, 0.42 + lift + up * 1.05, -swing) * A(-math.max(0, math.cos(a)) * 0.55, 0, 0)
		local from, to = hip.Position, (foot * CF(0, 0.4, 0.3)).Position
		local along = to - from
		local long = along.Magnitude
		leg.shin.Size = V(long, leg.shin.Size.Y, leg.shin.Size.Z)
		leg.shin.CFrame = CFrame.lookAt(from + along / 2, to, at.LookVector) * A(0, math.pi / 2, 0)
		leg.sock.CFrame = CFrame.lookAt(to - along.Unit * 0.15, to + along, at.LookVector) * A(0, math.pi / 2, 0)
		leg.shoe.CFrame = foot
		leg.toe.CFrame = foot * CF(0, -0.12, -0.72)
		leg.sole.CFrame = foot * CF(0, -0.36, -0.02)
	end
end

local function drop()
	local h = him
	if h then
		h.folder:Destroy()
		him = nil
	end
	RunawayView.where = nil
end

-- `eye`: where the camera is. nil: not on the island.
function RunawayView.step(now: number, dt: number, serverNow: number, eye: Vector3?)
	local state = if eye then Runaway.on(serverNow) else nil
	if not state or not eye then
		drop()
		return
	end
	local turn = Runaway.turn(state, serverNow)
	if him and him.rarity ~= state.rarity then
		drop()
	end
	local h: Him = him or make(state.rarity)
	if not him then
		h.turn, h.left, h.way = turn, state.left, state.way
		him = h
	end
	local gap = (turn - h.turn + 180) % 360 - 180
	-- (A tag's told a moment after it happened: it's caught up with, not jumped to.)
	h.turn = if math.abs(gap) > 40 then turn else h.turn + gap * math.min(1, dt * 14)
	h.way += (state.way - h.way) * math.min(1, dt * 10)
	local road = Runaway.at(h.turn, state.way)
	local spin = math.acos(math.clamp(h.way * state.way, -1, 1)) -- (round it turns, when it doubles back)
	local at = road * A(0, spin, 0)
	RunawayView.where = road.Position
	local dash = Runaway.dashing(state, serverNow)
	if state.left < h.left then
		h.left = state.left
		h.hop = now
		Effects.sparkle(road.Position + V(0, HIGH, 0), Palette.Yellow, 14, 14, 0.6)
		Effects.dust(road.Position, 7)
	end
	h.lean += ((if dash then 1 else 0) - h.lean) * math.min(1, dt * 8)
	RunawayView.pose(h, at, now, now, h.lean)
	h.puff -= dt
	if h.puff <= 0 and (eye - road.Position).Magnitude < 120 then
		h.puff = if dash then 0.09 else 0.24
		Effects.dust(road.Position + road.LookVector * -1.4, if dash then 3.4 else 2.2)
	end
end

-- Whoever has it now: gone in a burst of its own colour.
function RunawayView.caught(rarity: string)
	local at = RunawayView.where
	if at then
		local colour = Palette.Rarity[rarity].glow
		Effects.burst(at + V(0, HIGH, 0), colour, 16, 10)
		Effects.silk(at + V(0, HIGH, 0), { colour, WHITE }, 18)
		Sounds.play("crack")
	end
	drop()
end

-- (For drawing it, tests/look.luau.)
RunawayView.make = make

return RunawayView
