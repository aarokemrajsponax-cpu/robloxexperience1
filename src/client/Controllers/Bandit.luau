--!strict
-- The first thing a new player sees, and does: the doors open on a raccoon coming through the skylight. He
-- knocks their cocoon out of its nest, catches it, and runs at them with it (that much is a film, just under
-- three seconds long); and they snatch it back. What the game's called, in the first few seconds of it.
-- All of it is on their own screen. The cocoon has been theirs, in its nest, the whole time, so nothing here
-- can win or lose anything; and if they leave him to it he soon drops it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Music = require(script.Parent.Parent.Fx.Music)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Caper = require(script.Parent.Parent.UI.Caper)
local Look = require(script.Parent.Parent.UI.Look)
local CocoonView = require(script.Parent.Parent.Views.CocoonView)
local HomeView = require(script.Parent.Parent.Views.HomeView)
local PetView = require(script.Parent.Parent.Views.PetView)
local Rays = require(script.Parent.Parent.Views.Rays)
local Rig = require(script.Parent.Parent.Views.Rig)
local Poses = require(script.Parent.Poses)

local Bandit = {}
Bandit.onBack = function() end -- (set by Home) it's theirs again, however that came about

local LAND = Vector3.new(20.5, 1, -34.5) -- where he comes down, by the nest
local WAY = { LAND, Vector3.new(14, 1, -40.5), Vector3.new(6.6, 1, -37.5) } -- from there to right in front of them
local GLASS = Vector3.new(4, 21.4, -46) -- where he comes in through the skylight...
local OUT = Vector3.new(1, 21.4, -53) -- ...and goes out
-- The film: down, the catch, off he goes, he sees them, and it's theirs. (Seconds.)
local SLAM, CATCH, GO, SKID, FILM = 0.42, 0.98, 1.5, 2.32, 2.8
local PART = 0.2 -- the doors have to be out of the way first
local PATIENCE = 14 -- and how long he stands there before he drops it
local REACH = 15
local GONE = 50 -- this far off, they've better things to do: he drops it there and then
local STOP = 0.13 -- everything stops as they get hold of it
local LIFT = 0.24 -- out of his paws, and over their head...
local HOLD = 1.15 -- ...for them to enjoy...
local HOME = 0.7 -- ...and into its nest
local FLY = 0.8 -- how long he takes to leave by the way he came in
local SIZE = 2

type Link = { part: BasePart, at: Vector3 }
type Scene = {
	stage: "film" | "caught" | "mine" | "home",
	at: number, -- when that began
	frame: CFrame,
	nest: number,
	him: PetView.View?,
	egg: CocoonView.View,
	from: Vector3, -- where the cocoon was then
	spot: CFrame,
	beat: number, -- how much of the film has happened
	eye: CFrame?, -- where the camera was before it...
	stood: Vector3, -- ...and where they were
	last: Vector3, -- where he was a moment ago
	puff: number, -- when he last left a mark on the ground, or in the air
	rays: Rays.Rays?,
	scarf: { Link }, -- the end of it, a link at a time
	seen: number, -- the last frame
	neck: Vector3, -- where his scarf was tied, then
	mark: BillboardGui?,
	folder: Folder,
}
local scene: Scene? = nil
local over = false -- (once a visit)

local function smooth(x: number): number
	return x * x * (3 - 2 * x)
end

-- Along the way, 0 to 1: where, and which way he's facing.
local function along(frame: CFrame, x: number): CFrame
	local legs = #WAY - 1
	local k = math.min(legs, math.floor(x * legs) + 1)
	local a, b = frame * WAY[k], frame * WAY[k + 1]
	local at = a:Lerp(b, x * legs - (k - 1))
	return CFrame.lookAt(at, at + (b - a) * Vector3.new(1, 0, 1))
end

-- What makes him the one and only: eyebrows that mean it, and a red scarf.
local SCARF, LINK = Color3.fromRGB(232, 58, 70), 0.95
local function dress(him: PetView.View, folder: Instance): { Link }
	local joints = him.rig.joints
	local head = if joints.head then joints.head.weld.Part1 else nil
	local body = if joints.body then joints.body.weld.Part1 else nil
	local from = him.rig.root.CFrame
	local function on(to: Instance?, p: BasePart)
		if to and to:IsA("BasePart") then
			Rig.hang(to, p)
		else
			p:Destroy()
		end
	end
	-- (These instead of his own small ones.)
	for _, d in him.model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Brow" then
			d.Transparency = 1
		end
	end
	for side = -1, 1, 2 do
		on(head, Kit.block(him.model, "Brow", Vector3.new(0.74, 0.2, 0.2) * SIZE, from * CFrame.new(Vector3.new(side * 0.5, 2.98, -1.22) * SIZE) * CFrame.Angles(0.2, side * -0.28, side * 0.42), Color3.fromRGB(44, 46, 60), { shadow = false }))
	end
	on(body, Kit.egg(him.model, "Scarf", Vector3.new(1.72, 0.5, 1.66) * SIZE, from * CFrame.new(Vector3.new(0, 1.78, -0.02) * SIZE), SCARF, { shadow = false }))
	on(body, Kit.ball(him.model, "Knot", 0.46 * SIZE, from * CFrame.new(Vector3.new(0.5, 1.78, 0.72) * SIZE), SCARF, { shadow = false }))
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range = Palette.Yellow, 2.2, 16
	lamp.Parent = him.rig.root
	local links: { Link } = {}
	for k = 1, 5 do
		table.insert(links, { part = Kit.block(folder, "ScarfEnd", Vector3.new(0.9 - k * 0.07, 0.12, LINK * 1.12), CFrame.new(0, -440, 0), Palette.shade(SCARF, if k % 2 == 0 then 0.1 else 0), { shadow = false }) :: BasePart, at = Vector3.zero })
	end
	return links
end

-- It follows him, a link behind a link, and hangs down when he stops.
local function flutter(s: Scene, now: number, dt: number)
	local him = s.him
	if not him then
		for _, link in s.scarf do
			link.part.Transparency = 1
		end
		return
	end
	local root = him.rig.root.CFrame
	local before = root * (Vector3.new(0.86, 1.82, 0.4) * SIZE)
	-- (The faster he goes, the higher it streams.)
	local fast = math.min(1, (before - s.neck).Magnitude / math.max(dt, 1e-3) / 25)
	s.neck = before
	for k, link in s.scarf do
		local at = if link.at == Vector3.zero then before + root.LookVector * -LINK * k else link.at
		at += Vector3.new(0, (fast * 16 - 9) * dt, 0) + root.LookVector * (-5 * dt) + root.RightVector * (math.sin(now * 13 - k * 1.1) * 2.2 * dt * k)
		local gap = at - before
		at = before + (if gap.Magnitude > 0.05 then gap.Unit else -root.LookVector) * LINK
		link.at = at
		link.part.CFrame = CFrame.lookAt(before:Lerp(at, 0.5), at)
		before = at
	end
end

-- The camera's theirs again. (Where it was: or as far from them as it was, if they've walked on.)
local function hand(s: Scene, camera: Camera?, at: Vector3?)
	local eye = s.eye
	if camera and eye then
		camera.CFrame = if at then eye + (at - s.stood) else eye
		camera.CameraType = Enum.CameraType.Custom
	end
	s.eye = nil
	Caper.edges(false)
	Caper.rush(0)
	Caper.unname()
	Effects.gloom(0)
end

local function done()
	local s = scene
	if s then
		scene = nil
		hand(s, Workspace.CurrentCamera, nil)
		Caper.clear()
		s.folder:Destroy()
		HomeView.hide("nest" .. s.nest, false)
	end
end

local function begin(c: any)
	local now: number, frame: CFrame, nest: number, rarity: string, at: Vector3 = c.now, c.frame, c.nest, c.rarity, c.at
	local folder = Instance.new("Folder")
	folder.Name = "Bandit"
	folder.Parent = Workspace
	local him = PetView.make("raccoon", folder, nil, { size = SIZE })
	local scarf = dress(him, folder)
	local egg = CocoonView.make(rarity, folder)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Mark"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Size = UDim2.fromOffset(90, 90)
	gui.StudsOffsetWorldSpace = Vector3.new(0, him.top + 7.4, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Enabled = false
	gui.Adornee = him.rig.root
	gui.Parent = folder
	local t = Look.text(gui, "Text", 64, true, Palette.Yellow)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "!"
	Look.outline(t, 4)
	HomeView.hide("nest" .. nest, true)
	local eye: CFrame? = nil
	local camera: Camera? = c.camera
	if camera and camera.CameraType ~= Enum.CameraType.Scriptable then
		eye = camera.CFrame
		camera.CameraType = Enum.CameraType.Scriptable
		if c.gui then
			Caper.mount(c.gui, camera.ViewportSize)
			Caper.edges(true)
		end
	end
	scene = {
		stage = "film", at = now + PART, frame = frame, nest = nest, him = him, egg = egg, from = frame * (Plot.Nests[nest] + Vector3.new(0, 2.4, 0)), spot = frame * CFrame.new(GLASS),
		beat = 0, eye = eye, stood = at, last = frame * GLASS, puff = now, seen = now, neck = frame * GLASS, mark = gui, folder = folder, scarf = scarf,
	}
	Effects.gloom(1)
	Sounds.play("comet")
	Music.duck(0.7, 3.4)
end

-- Is it still to be got back?
function Bandit.on(): boolean
	return scene ~= nil
end

-- Where he is, for the arrows on the ground: nil once they've got it.
function Bandit.spot(): Vector3?
	local s = scene
	return if s and (s.stage == "film" or s.stage == "caught") then s.spot.Position else nil
end

-- Is it still a film? (There's nothing to press yet, and nothing else on the screen.)
function Bandit.filming(): boolean
	local s = scene
	return s ~= nil and s.stage == "film" and s.eye ~= nil
end

-- Is he close enough to be robbed?
function Bandit.near(at: Vector3): boolean
	local spot = if Bandit.filming() then nil else Bandit.spot()
	return spot ~= nil and ((spot - at) * Vector3.new(1, 0, 1)).Magnitude < REACH
end

-- Are they standing by the nest he took it from? (There's nothing in it to open.)
function Bandit.empty(at: Vector3): boolean
	local s = scene
	return s ~= nil and ((s.frame * Plot.Nests[s.nest] - at) * Vector3.new(1, 0, 1)).Magnitude < 11
end

local function away(s: Scene, now: number)
	s.from = s.egg.rig.root.CFrame.Position
	s.at, s.puff = now, now
	s.last = s.spot.Position
	if s.mark then
		s.mark:Destroy()
		s.mark = nil
	end
end

-- Snatched. (`at`: where they're standing.)
function Bandit.snatch(at: Vector3)
	local s = scene
	if not s or s.stage ~= "caught" or not Bandit.near(at) then
		return
	end
	local now = os.clock()
	away(s, now)
	s.stage = "mine"
	local p = s.spot.Position + Vector3.new(0, 3, 0)
	Effects.word("SNATCHED!", s.from + Vector3.new(0, 2, 0), Palette.Yellow, 66)
	Effects.burst(p, Palette.Yellow, 22, 12)
	Effects.ring(p, Palette.White, 14, 0.35)
	Effects.ring(s.spot.Position + Vector3.new(0, 0.3, 0), Palette.Yellow, 26, 0.5)
	Effects.bits(p, { Palette.White, Palette.Yellow, Palette.Cloud }, 18, 34, 0.7, 0.8)
	Effects.dust(s.spot.Position, 16)
	Effects.gloom(0)
	Effects.flare()
	Effects.shake(1.2)
	if s.him then
		Effects.flash(s.him.model)
	end
	Sounds.play("steal")
	Sounds.play("landBoom")
	s.rays = Rays.make(s.folder, Palette.Yellow)
	Bandit.onBack()
end

export type Now = { now: number, frame: CFrame, nest: number?, rarity: string?, new: boolean, ready: boolean, at: Vector3?, character: Model?, camera: Camera?, gui: Instance? }

-- Where he and the cocoon are, `t` seconds into the film.
local function acted(s: Scene, t: number): (CFrame, CFrame, number)
	local f, top = s.frame, if s.him then s.him.top else 5
	local nest = f * (Plot.Nests[s.nest] + Vector3.new(0, 2.4, 0))
	local land = f * LAND
	local to = f * Vector3.new(12, 1, -20) -- (towards the camera, and them)
	local facing = CFrame.lookAt(land, Vector3.new(to.X, land.Y, to.Z))
	if t < SLAM then
		-- In a ball, down through the glass.
		local k = t / SLAM
		local at = (f * GLASS):Lerp(land, k ^ 1.4) + Vector3.new(0, math.sin(k * math.pi) * 3, 0)
		return CFrame.new(at) * facing.Rotation * CFrame.new(0, 2.4, 0) * CFrame.Angles(-(1 - k) * 15, 0, 0) * CFrame.new(0, -2.4, 0), CFrame.new(nest), 1
	elseif t < GO then
		-- The cocoon goes up, and he goes up after it: they meet at the top, and hang there.
		local k = math.min(1, (t - SLAM) / (CATCH - SLAM))
		local jump = if k < 0.4 then 0 else math.sin((k - 0.4) / 0.6 * math.pi / 2) * 4
		local hang = math.max(0, t - CATCH) / (GO - CATCH)
		local him = CFrame.new(0, jump - hang * 0.9, 0) * facing
		local over = him.Position + Vector3.new(0, top + 2.5, 0)
		local up = nest:Lerp(over, smooth(k)) + Vector3.new(0, math.sin(k * math.pi) * 4.5, 0)
		return him * CFrame.Angles(0, 0, math.sin(hang * 9) * 0.05), CFrame.new(up) * CFrame.Angles((1 - k) * 7, k * 5, 0), if k < 1 then 0.4 else 1
	end
	-- Off, and right up to them.
	local x = math.min(1, (t - GO) / (SKID - GO))
	local spot = along(f, x)
	local drop = math.max(0, 1 - (t - GO) / 0.12) * 3.1
	local hop = math.abs(math.sin(x * math.pi * 4)) * 1.5 * (1 - x * x)
	if t >= SKID then
		-- (On his heels, and round to see who that is.)
		local y = math.min(1, (t - SKID) / 0.3)
		local face = CFrame.lookAt(spot.Position, Vector3.new(s.stood.X, spot.Y, s.stood.Z))
		spot = spot:Lerp(face, smooth(y)) * CFrame.Angles(math.sin(y * math.pi) * 0.4, 0, 0)
	end
	spot = CFrame.new(0, drop + hop, 0) * spot
	if t < SKID then
		-- (Head down and rocking: nobody runs like that who's allowed to be there.)
		spot *= CFrame.Angles(-0.3, 0, math.sin(x * math.pi * 8) * 0.2)
	end
	return spot, spot * CFrame.new(0, top + 2.5, 0) * CFrame.Angles(0, 0, math.sin(t * 24) * 0.1), if t >= SKID then 0 else 0.7
end

-- And from where it's seen. (Then: how wide, and how much of a rush it is.)
local function shot(s: Scene, t: number, him: CFrame): (CFrame, number, number)
	local f = s.frame
	if t < CATCH then
		-- Low by the door, looking up: he comes down right in front of it.
		local x = t / CATCH
		return CFrame.lookAt(f * Vector3.new(10 + x * 1.5, 2.2, -26 - x * 0.8), (f * Vector3.new(21, 0, -34.5)) + Vector3.new(0, 6.5 + 2.6 * smooth(math.clamp((t - SLAM) / 0.4, 0, 1)), 0)) * CFrame.Angles(0, 0, math.rad(-5)), 76, 0
	elseif t < GO then
		-- Right in, under his chin.
		local x = (t - CATCH) / (GO - CATCH)
		return CFrame.lookAt(f * Vector3.new(15.6 + x * 0.8, 3.6, -24.4 - x * 0.7), him.Position + Vector3.new(-0.6, 4.8, 0)) * CFrame.Angles(0, 0, math.rad(7)), 64 - x * 4, 0.35
	end
	-- Ahead of him, backing off as he comes.
	local x = math.min(1, (t - GO) / (SKID - GO))
	local way = him.LookVector * Vector3.new(1, 0, 1)
	if t >= SKID then
		way = along(f, 1).LookVector
	end
	local at = along(f, x).Position
	return CFrame.lookAt(at + way * (9.6 - x * 1.6) + Vector3.new(0, 2.9, 0) + f:VectorToWorldSpace(Vector3.new(0, 0, 2.6)), at + Vector3.new(0, 5.2, 0)) * CFrame.Angles(0, 0, math.rad(-9) * math.sin(x * math.pi)), 74 + 20 * math.sin(math.min(1, x * 1.15) * math.pi / 2), 1
end

local SHARDS = { Palette.White, Palette.Cloud, Palette.Glow }
-- What goes off, once each, as he gets there.
local BEATS: { { at: number, act: (s: Scene) -> () } } = {
	{ at = 0.03, act = function(s)
		local p = s.frame * GLASS
		Effects.bits(p, SHARDS, 16, 20, 0.8, 1)
		Effects.sparkle(p, Palette.White, 18, 16, 0.7)
		Effects.shake(0.5)
		Sounds.play("crack")
	end },
	{ at = SLAM, act = function(s)
		local p = s.frame * LAND
		Effects.dust(p, 20)
		Effects.dust(p, 11)
		Effects.ring(p + Vector3.new(0, 0.3, 0), Palette.Yellow, 28, 0.45)
		Effects.burst(p + Vector3.new(0, 3, 0), Palette.Yellow, 20, 10)
		Effects.bits(p, { Palette.White, Palette.Cloud, Palette.Trim }, 14, 30, 0.8, 0.8)
		Effects.word("CRASH!", p + Vector3.new(-3.5, 7, 0), Palette.White, 54)
		Effects.shake(1.3)
		Sounds.play("landBoom")
		Sounds.play("crash")
	end },
	{ at = CATCH, act = function(s)
		local p = s.egg.rig.root.CFrame.Position
		-- (The colour goes out of it, and everything in the air stays there.)
		Effects.hush()
		Effects.flare()
		Effects.ring(p, Palette.Yellow, 16, 0.4, CFrame.Angles(0, 0, math.pi / 2))
		Effects.sparkle(p, Palette.Yellow, 22, 16, 0.8)
		Effects.shake(0.7)
		Caper.name()
		Sounds.play("grab")
		Sounds.play("go", { pitch = 0.9 })
	end },
	{ at = GO, act = function(s)
		Effects.dust(s.frame * LAND, 12)
		Effects.shake(0.6)
		Caper.unname()
		Caper.rush(1)
		Sounds.play("dash")
		Sounds.play("rise")
	end },
	{ at = SKID, act = function(s)
		local p = along(s.frame, 1).Position
		Effects.dust(p, 14)
		Effects.dust(p + s.frame:VectorToWorldSpace(Vector3.new(2, 0, 0)), 9)
		Effects.shake(0.9)
		Caper.rush(0)
		Caper.edges(false)
		Sounds.play("outSlide")
	end },
}

-- Every frame at home. `new`: they've never opened a cocoon, or got this one back before; `ready`: the doors are open.
function Bandit.step(c: Now)
	local now = c.now
	if not scene then
		if over or not c.new or not c.ready or not c.nest or not c.rarity or not c.at then
			return
		end
		over = true
		begin(c)
	end
	local s = scene :: Scene
	if not c.nest or not c.at then
		-- (It's open already, or they've no body to snatch anything with.)
		done()
		return
	end
	local t = now - s.at
	local at: Vector3 = c.at
	local him = s.him
	local dt = math.clamp(now - s.seen, 0, 0.1)
	Caper.step(dt)
	flutter(s, now, dt)
	s.seen = now
	if s.stage == "film" then
		while BEATS[s.beat + 1] and t >= BEATS[s.beat + 1].at do
			s.beat += 1
			BEATS[s.beat].act(s)
		end
		local spot, egg, joy = acted(s, math.clamp(t, 0, FILM))
		s.spot = spot
		if him then
			PetView.pose(him, spot, now, joy)
		end
		CocoonView.pose(s.egg, egg, now, 1.6)
		-- (What he leaves behind him: light in the air, dust on the ground.)
		if ((t > 0 and t < SLAM) or (t > GO and t < SKID)) and now - s.puff > 0.045 then
			local mid = spot.Position + Vector3.new(0, 2.6, 0)
			Effects.streak(s.last, mid, if t < SLAM then Palette.White else Palette.Yellow, if t < SLAM then 3 else 2.2, 0.4)
			if t > GO then
				Effects.bits(spot.Position + Vector3.new(0, 0.4, 0), { Palette.Cream, Palette.White }, 2, 9, 0.7, 0.4)
			end
			s.last, s.puff = mid, now
		elseif t >= SLAM and t <= GO then
			s.last = spot.Position + Vector3.new(0, 2.6, 0)
		end
		local eye, camera = s.eye, c.camera
		if camera and eye then
			local view, fov, rush = shot(s, math.max(0, t), spot)
			if t < SKID then
				camera.CFrame, camera.FieldOfView = view, fov
			else
				-- (Round behind them again, fast and then gently.)
				local k = 1 - (1 - math.min(1, (t - SKID) / (FILM - SKID))) ^ 3
				camera.CFrame, camera.FieldOfView = view:Lerp(eye + (at - s.stood), k), fov + (70 - fov) * k
			end
			Caper.rush(if t >= SKID then 0 else rush)
		end
		if t >= FILM then
			hand(s, c.camera, at)
			Effects.gloom(0.55)
			s.stage, s.at = "caught", now
			if s.mark then
				s.mark.Enabled = true
			end
			Sounds.play("notice")
		end
		return
	elseif s.stage == "caught" then
		-- (Seen! He's round to face them, and stands there shaking.)
		s.spot = along(s.frame, 1)
		local to = (at - s.spot.Position) * Vector3.new(1, 0, 1)
		local face = if to.Magnitude > 0.1 then CFrame.lookAt(s.spot.Position, s.spot.Position + to) else s.spot
		s.spot = face * CFrame.new(math.sin(now * 38) * 0.07, if t < 0.3 then math.sin(t / 0.3 * math.pi) * 1.6 else 0, 0)
		if t > PATIENCE or to.Magnitude > GONE then
			away(s, now)
			s.stage = "home"
			Bandit.onBack()
			return
		end
		if him then
			PetView.pose(him, s.spot, now, 0)
			CocoonView.pose(s.egg, s.spot * CFrame.new(0, him.top + 2.5, 0) * CFrame.Angles(0, 0, math.sin(now * 9) * 0.08), now, 1.6)
		end
		-- (Here! A ring goes out from under him, over and over, with a heart going.)
		if now - s.puff > 0.62 then
			s.puff = now
			Effects.ring(s.spot.Position + Vector3.new(0, 0.3, 0), Palette.Yellow, 15, 0.6)
			Sounds.play("beat", { pitch = 1.2, volume = 0.7 })
		end
		return
	end
	-- He's off, head over heels, and out by the way he came in.
	if him then
		local k = (t - STOP) / FLY
		if k >= 1 then
			local p = s.frame * OUT
			Effects.bits(p, SHARDS, 14, 18, 0.8, 0.9)
			Effects.burst(p, Palette.White, 18, 8)
			Effects.sparkle(p, Palette.White, 20, 14, 0.8)
			Effects.shake(0.4)
			Sounds.play("crack")
			him.model:Destroy()
			s.him = nil
		elseif k <= 0 then
			-- (For a moment nothing moves at all.)
			PetView.pose(him, s.spot * CFrame.new(math.sin(now * 90) * 0.3, 0, 0), now, 0)
		else
			local from = s.spot.Position
			local p = from:Lerp(s.frame * OUT, k) + Vector3.new(0, math.sin(k * math.pi) * 2, 0)
			PetView.pose(him, CFrame.new(p) * s.spot.Rotation * CFrame.new(0, 2, 0) * CFrame.Angles(k * 17, k * 6, 0) * CFrame.new(0, -2, 0), now, 1)
			if now - s.puff > 0.05 then
				local mid = p + Vector3.new(0, 2, 0)
				Effects.streak(s.last, mid, Palette.White, 2.4, 0.45)
				Effects.bits(mid, { Palette.Cloud, Palette.White }, 1, 5, 1, 0.5)
				s.last, s.puff = mid, now
			end
		end
	end
	local nest = s.frame * (Plot.Nests[s.nest] + Vector3.new(0, 2.4, 0))
	if s.stage == "mine" then
		-- Over their head, both arms up, in a light of its own.
		local top = at + Vector3.new(0, 5.6, 0)
		local held = math.max(0, t - STOP)
		local x = smooth(math.min(1, held / LIFT))
		CocoonView.pose(s.egg, CFrame.new(s.from:Lerp(top, x)) * CFrame.Angles(0, held * 5, 0), now, 1.8)
		if c.character then
			Poses.lift(c.character, x)
		end
		local rays = s.rays
		local eye = if c.camera then c.camera.CFrame.Position else at + Vector3.new(0, 6, 16)
		if rays then
			local mid = s.egg.rig.root.CFrame.Position
			local out = if (mid - eye).Magnitude > 0.5 then (mid - eye).Unit else Vector3.new(0, 0, -1)
			local much = math.clamp((held - LIFT * 0.5) / 0.2, 0, 1) * math.clamp((STOP + LIFT + HOLD - t) / 0.2, 0, 1)
			Rays.pose(rays, CFrame.lookAt(mid + out * 2.2, eye), 11 * Effects.pop(much), now * 0.5, 0)
		end
		if x >= 1 and s.beat < 90 then
			s.beat = 90
			Effects.silk(top, { Palette.Yellow, Palette.White }, 16)
			Effects.sparkle(top, Palette.Yellow, 24, 16, 0.9)
			Effects.ring(top, Palette.Yellow, 18, 0.45)
			Sounds.play("reveal")
		end
		if t > STOP + LIFT + HOLD then
			if rays then
				Rays.pose(rays, CFrame.new(0, -440, 0), 0, 0, 1)
			end
			s.stage, s.at, s.from, s.last = "home", now, top, top
		end
	else
		local x = math.min(1, t / HOME)
		local p = s.from:Lerp(nest, smooth(x)) + Vector3.new(0, math.sin(x * math.pi) * 5, 0)
		CocoonView.pose(s.egg, CFrame.new(p) * CFrame.Angles(0, (1 - x) * 6, 0), now, 1.4)
		if now - s.puff > 0.05 and x < 1 then
			Effects.streak(s.last, p, Palette.Yellow, 1.4, 0.35)
			s.last, s.puff = p, now
		end
		if x >= 1 and not s.him then
			Effects.column(nest - Vector3.new(0, 2, 0), Palette.Yellow, 0.9)
			Effects.ring(nest - Vector3.new(0, 1.6, 0), Palette.Yellow, 14, 0.45)
			Effects.sparkle(nest, Palette.White, 18, 10, 0.6)
			Sounds.play("settle")
			done()
		end
	end
end

-- Gone somewhere else in the middle of it.
function Bandit.stop()
	if scene then
		done()
	end
end

return Bandit
