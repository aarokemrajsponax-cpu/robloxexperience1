--!strict
-- The first thing a new player sees, and does: the doors open on a raccoon making off with their cocoon,
-- and they snatch it back. What the game's called, in the first few seconds of it.
-- All of it is on their own screen. The cocoon has been theirs, in its nest, the whole time, so nothing here
-- can win or lose anything; and if they leave him to it he soon drops it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Look = require(script.Parent.Parent.UI.Look)
local CocoonView = require(script.Parent.Parent.Views.CocoonView)
local HomeView = require(script.Parent.Parent.Views.HomeView)
local PetView = require(script.Parent.Parent.Views.PetView)
local Poses = require(script.Parent.Poses)

local Bandit = {}
Bandit.onBack = function() end -- (set by Home) it's theirs again, however that came about

local WAY = { Vector3.new(21, 1, -36), Vector3.new(14, 1, -39.5), Vector3.new(6.6, 1, -37.5) } -- from the nest to right in front of them
local SNEAK = 1.7 -- how long that takes him
local PATIENCE = 14 -- and how long he stands there before he drops it
local REACH = 15
local GONE = 50 -- this far off, they've better things to do: he drops it there and then
local LIFT = 0.24 -- out of his paws, and over their head...
local HOLD = 1.05 -- ...for them to enjoy...
local HOME = 0.7 -- ...and into its nest
local SIZE = 2

type Scene = {
	stage: "sneak" | "caught" | "mine" | "home",
	at: number, -- when that began
	frame: CFrame,
	nest: number,
	him: PetView.View?,
	egg: CocoonView.View,
	from: Vector3, -- where the cocoon was then
	fling: Vector3, -- which way he goes
	spot: CFrame,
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

local function done()
	local s = scene
	if s then
		scene = nil
		s.folder:Destroy()
		HomeView.hide("nest" .. s.nest, false)
	end
end

local function begin(frame: CFrame, nest: number, rarity: string, now: number)
	local folder = Instance.new("Folder")
	folder.Name = "Bandit"
	folder.Parent = Workspace
	local him = PetView.make("raccoon", folder, nil, { size = SIZE })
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
	scene = { stage = "sneak", at = now, frame = frame, nest = nest, him = him, egg = egg, from = Vector3.zero, fling = Vector3.zero, spot = along(frame, 0), mark = gui, folder = folder }
end

-- Is it still to be got back?
function Bandit.on(): boolean
	return scene ~= nil
end

-- Where he is, for the arrows on the ground: nil once they've got it.
function Bandit.spot(): Vector3?
	local s = scene
	return if s and (s.stage == "sneak" or s.stage == "caught") then s.spot.Position else nil
end

-- Is he close enough to be robbed?
function Bandit.near(at: Vector3): boolean
	local spot = Bandit.spot()
	return spot ~= nil and ((spot - at) * Vector3.new(1, 0, 1)).Magnitude < REACH
end

-- Are they standing by the nest he took it from? (There's nothing in it to open.)
function Bandit.empty(at: Vector3): boolean
	local s = scene
	return s ~= nil and ((s.frame * Plot.Nests[s.nest] - at) * Vector3.new(1, 0, 1)).Magnitude < 11
end

local function away(s: Scene, now: number, from: Vector3?)
	s.from = s.egg.rig.root.CFrame.Position
	local flat = if from then (s.spot.Position - from) * Vector3.new(1, 0, 1) else Vector3.zero
	-- (Off to the side he came from, whichever way he was robbed: not through the player, or the pets.)
	s.fling = (if flat.Magnitude > 0.1 then flat.Unit else -s.spot.LookVector) + s.frame:VectorToWorldSpace(Vector3.new(0.9, 0, 0))
	s.at = now
	if s.mark then
		s.mark:Destroy()
		s.mark = nil
	end
end

-- Snatched. (`at`: where they're standing.)
function Bandit.snatch(at: Vector3)
	local s = scene
	if not s or s.stage == "mine" or s.stage == "home" or not Bandit.near(at) then
		return
	end
	local now = os.clock()
	away(s, now, at)
	s.stage = "mine"
	local p = s.spot.Position + Vector3.new(0, 3, 0)
	Effects.word("SNATCHED!", s.from + Vector3.new(0, 2, 0), Palette.Yellow, 46)
	Effects.ring(p, Palette.White, 12, 0.35)
	Effects.bits(p, { Palette.White, Palette.Yellow, Palette.Cloud }, 12, 26, 0.6, 0.7)
	Effects.shake(0.55)
	Effects.punch(6)
	Sounds.play("steal")
	Bandit.onBack()
end

export type Now = { now: number, frame: CFrame, nest: number?, rarity: string?, new: boolean, ready: boolean, at: Vector3?, character: Model? }

-- Every frame at home. `new`: they've never opened a cocoon, or got this one back before; `ready`: the doors are open.
function Bandit.step(c: Now)
	local now = c.now
	if not scene then
		if over or not c.new or not c.ready or not c.nest or not c.rarity or not c.at then
			return
		end
		over = true
		begin(c.frame, c.nest, c.rarity, now)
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
	if s.stage == "sneak" or s.stage == "caught" then
		local x = if s.stage == "sneak" then math.min(1, t / SNEAK) else 1
		s.spot = along(s.frame, x)
		if s.stage == "caught" then
			-- (Seen! He turns round to them, and stands there shaking.)
			local to = (at - s.spot.Position) * Vector3.new(1, 0, 1)
			local face = if to.Magnitude > 0.1 then CFrame.lookAt(s.spot.Position, s.spot.Position + to) else s.spot
			s.spot = s.spot:Lerp(face, smooth(math.min(1, t / 0.25))) * CFrame.new(math.sin(now * 38) * 0.07, if t < 0.3 then math.sin(t / 0.3 * math.pi) * 1.3 else 0, 0)
			if t > PATIENCE or to.Magnitude > GONE then
				away(s, now, nil)
				s.stage = "home"
				Bandit.onBack()
				return
			end
		elseif x >= 1 then
			s.stage, s.at = "caught", now
			if s.mark then
				s.mark.Enabled = true
			end
			Sounds.play("pop")
		end
		if him then
			PetView.pose(him, s.spot, now, if s.stage == "sneak" then 0.45 else 0)
			local wobble = math.sin(now * 9) * 0.08
			CocoonView.pose(s.egg, s.spot * CFrame.new(0, him.top + 2.5, 0) * CFrame.Angles(0, 0, wobble), now, 1)
		end
		return
	end
	-- He's off, head over heels, and gone in a puff.
	if him then
		local k = t / 0.85
		if k >= 1 then
			Effects.bits(him.rig.root.CFrame.Position, { Palette.White, Palette.Cloud }, 9, 12, 0.7, 0.5)
			Sounds.play("pop")
			him.model:Destroy()
			s.him = nil
		else
			local p = s.spot.Position + s.fling * t * 17 + Vector3.new(0, 24 * t - 26 * t * t, 0)
			PetView.pose(him, CFrame.new(p) * s.spot.Rotation * CFrame.new(0, 2, 0) * CFrame.Angles(t * 13, t * 4, 0) * CFrame.new(0, -2, 0), now, 1)
		end
	end
	local nest = s.frame * (Plot.Nests[s.nest] + Vector3.new(0, 2.4, 0))
	if s.stage == "mine" then
		-- Over their head, both arms up.
		local top = at + Vector3.new(0, 5.6, 0)
		local x = smooth(math.min(1, t / LIFT))
		CocoonView.pose(s.egg, CFrame.new(s.from:Lerp(top, x)) * CFrame.Angles(0, t * 5, 0), now, 1.4)
		if c.character then
			Poses.lift(c.character, x)
		end
		if t > LIFT + HOLD then
			s.stage, s.at, s.from = "home", now, top
		end
	else
		local x = math.min(1, t / HOME)
		CocoonView.pose(s.egg, CFrame.new(s.from:Lerp(nest, smooth(x)) + Vector3.new(0, math.sin(x * math.pi) * 5, 0)) * CFrame.Angles(0, (1 - x) * 6, 0), now, 1.4)
		if x >= 1 and not s.him then
			Effects.ring(nest - Vector3.new(0, 1.6, 0), Palette.Yellow, 9, 0.4)
			Effects.sparkle(nest, Palette.White, 14, 9, 0.5)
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
