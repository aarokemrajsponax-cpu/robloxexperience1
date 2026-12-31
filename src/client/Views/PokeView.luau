--!strict
-- The owner's pokes as you see them (Config.Shows.Pokes): one tap on the owner's panel, and this goes off all
-- round everybody, wherever they are. What each looks like is in Fx/Poke; this runs them, one after another or
-- several at once, finds who's there for them, and puts everything away: when one's over, and when this player
-- goes somewhere else. The camera's never touched. The computer players' big heads are done here too (a
-- player's own are the server's: Services/Pokes).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Room = require(ReplicatedStorage.Shared.Room)
local Domain = require(ReplicatedStorage.Shared.Domain)
local Shows = require(ReplicatedStorage.Shared.Shows)
local Effects = require(script.Parent.Parent.Fx.Effects)
local PokeKit = require(script.Parent.Parent.Fx.PokeKit)
local Spare = require(script.Parent.Parent.Spare)

local S = Config.Shows
local V = Vector3.new
local PokeView = {}

-- (Each file of them adds its own.)
local POKES: { [string]: PokeKit.Poke } = {}
for _, file in { require(script.Parent.Parent.Fx.Poke.Big), require(script.Parent.Parent.Fx.Poke.Party), require(script.Parent.Parent.Fx.Poke.Change) } do
	for id, poke in file :: any do
		POKES[id] = poke
	end
end
PokeView.POKES = POKES

type Live = {
	id: string, seed: number, who: number?, from: number, began: number, last: number, seconds: number,
	stage: PokeKit.Stage?, draw: PokeKit.Draw?, folder: Folder?,
	todo: { { t: number, fn: () -> () } }, moving: { BasePart }, to: { CFrame }, dark: number,
}
local live: { Live } = {}
local home: Folder? = nil
local place: string? = nil
local lit, swollen = false, false
local count = 0

local function rootOf(model: Model?): BasePart?
	local r = model and model:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- Where this player is, as Shared/Shows has it.
local function where(): string
	local at = Players.LocalPlayer:GetAttribute("Place")
	return if at == "arena" then Room.map elseif at == "domain" then "domain" else "home"
end

-- Everybody who's in the same place.
local function people(): { PokeKit.Person }
	local list: { PokeKit.Person } = {}
	local mine = where()
	local function add(model: Model?, id: string, me: boolean, bot: boolean)
		local root = rootOf(model)
		if model and root then
			table.insert(list, { model = model, root = root, id = id, me = me, bot = bot, fighting = mine ~= "home" and (bot or model:GetAttribute("Fighter") ~= nil) })
		end
	end
	for _, p in Players:GetPlayers() do
		local at = p:GetAttribute("Place")
		local there = if at == "arena" then Room.map elseif at == "domain" then "domain" else "home"
		if there == mine and p:GetAttribute("Hidden") ~= true then
			add(p.Character, "p" .. p.UserId, p == Players.LocalPlayer, false)
		end
	end
	local bots = if mine ~= "home" and mine ~= "domain" then Workspace:FindFirstChild("ComputerPlayers") else nil
	for _, m in if bots then bots:GetChildren() else {} do
		if m:IsA("Model") then
			add(m, tostring(m:GetAttribute("Fighter")), false, true)
		end
	end
	return list
end

local function drop(l: Live)
	local stage = l.stage
	if stage and stage.done then
		stage.done()
	end
	if l.folder then
		l.folder:Destroy()
	end
end
-- Everything away, there and then.
function PokeView.clear()
	for _, l in live do
		drop(l)
	end
	table.clear(live)
	Effects.dark(0)
end

-- One's been set off. `ago`: how long since, by the clock everybody shares. `who`: whose it is, by their UserId.
function PokeView.go(id: string, ago: number, seed: number, who: number?)
	local about = S.Pokes[id]
	if not about or not POKES[id] or ago > 3 then
		return
	end
	for k = #live, 1, -1 do
		-- (The same one again starts it over; and there's only ever one twist.)
		if live[k].id == id or (about.twist and S.Pokes[live[k].id].twist) then
			drop(live[k])
			table.remove(live, k)
		end
	end
	count += 1
	table.insert(live, { id = id, seed = seed, who = who, from = os.clock() - math.max(0, ago), began = count, last = -1, seconds = about.seconds, todo = {}, moving = {}, to = {}, dark = 0 })
end

local CLEAR = 0.66 -- how far to the side of it, in radians
local function build(l: Live, name: string, eye: CFrame)
	local folder = Instance.new("Folder")
	folder.Name = l.id
	local C = Shows.middle(name)
	local root = rootOf(Players.LocalPlayer.Character)
	local look = V(eye.LookVector.X, 0, eye.LookVector.Z)
	local spot = if root then root.CFrame.Position else eye.Position
	local at = V(spot.X, C.Y, spot.Z)
	local way = if look.Magnitude > 0.05 then look.Unit else V(0, 0, -1)
	-- (The elevator stands in the middle of the island: nothing's to come up behind it.)
	local gap = C - at
	if name == "home" and gap.Magnitude > 12 then
		local tower = PokeKit.turn(gap)
		local off = (PokeKit.turn(way) - tower + math.pi) % (math.pi * 2) - math.pi
		if math.abs(off) < CLEAR then
			local turn = tower + (if off > 0 or (off == 0 and l.seed % 2 == 0) then CLEAR else -CLEAR)
			way = V(math.sin(turn), 0, math.cos(turn))
		end
	end
	local todo, moving, to = l.todo, l.moving, l.to
	local stage: PokeKit.Stage = {
		f = folder,
		C = C,
		wide = if name == "home" then Plot.ROAD elseif name == "domain" then Domain.RADIUS else Room.SIZE / 2,
		home = name == "home",
		battle = name ~= "home",
		low = C.Y - 39,
		at = at,
		way = way,
		front = if name == "home" then at + way * 38 else C,
		random = Random.new(l.seed),
		seed = l.seed,
		seconds = l.seconds,
		colour = S.Pokes[l.id].colour,
		calm = Effects.calm,
		people = people,
		owner = function()
			local id = "p" .. tostring(l.who)
			for _, p in people() do
				if p.id == id then
					return p
				end
			end
			return nil
		end,
		me = function()
			return rootOf(Players.LocalPlayer.Character)
		end,
		when = function(t, fn)
			table.insert(todo, { t = t, fn = fn })
		end,
		put = function(p, cf)
			table.insert(moving, p)
			table.insert(to, cf)
		end,
		dark = function(much)
			l.dark = much
		end,
	}
	l.stage, l.folder = stage, folder
	l.draw = POKES[l.id](stage)
end

-- (Thirty times a second is plenty for what's drawn. What happens once happens at once.)
local BEAT = 1 / 31
local function draw(l: Live, now: number, dt: number)
	local t = now - l.from
	for k = #l.todo, 1, -1 do
		local x = l.todo[k]
		if t >= x.t then
			table.remove(l.todo, k)
			-- (A screen that froze doesn't make up for it all at once.)
			if t - x.t < 1 then
				x.fn()
			end
		end
	end
	local step = l.draw
	if step and (t - l.last >= BEAT or l.last < 0) then
		local passed = if l.last < 0 then dt else t - l.last
		l.last = t
		step(t, passed)
		if #l.moving > 0 then
			Workspace:BulkMoveTo(l.moving, l.to, Enum.BulkMoveMode.FireCFrameChanged)
			table.clear(l.moving)
			table.clear(l.to)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The computer players' heads
---------------------------------------------------------------------------------------------------
type Head = { by: number, parts: { { p: BasePart, size: Vector3 } }, welds: { { w: Weld, c0: CFrame } }, neck: Motor6D?, c1: CFrame }
local heads: { [Model]: Head } = {}
local function further(cf: CFrame, times: number): CFrame
	return cf + cf.Position * (times - 1)
end
local function swell(model: Model, times: number)
	local h = heads[model]
	if not h then
		local head = model:FindFirstChild("Head")
		if times == 1 or not head or not head:IsA("BasePart") then
			return
		end
		local new: Head = { by = 1, parts = { { p = head, size = head.Size } }, welds = {}, c1 = CFrame.identity }
		for _, d in model:GetDescendants() do
			if d:IsA("Weld") and d.Part0 == head then
				local p = d.Part1
				if p then
					table.insert(new.parts, { p = p, size = p.Size })
					table.insert(new.welds, { w = d, c0 = d.C0 })
				end
			elseif d:IsA("Motor6D") and d.Part1 == head then
				new.neck, new.c1 = d, d.C1
			end
		end
		heads[model], h = new, new
	end
	local it = h :: Head
	if it.by ~= times then
		it.by = times
		for _, x in it.parts do
			x.p.Size = if times == 1 then x.size else x.size * times
		end
		for _, x in it.welds do
			x.w.C0 = if times == 1 then x.c0 else further(x.c0, times)
		end
		if it.neck then
			it.neck.C1 = if times == 1 then it.c1 else further(it.c1, times)
		end
	end
	if times == 1 then
		heads[model] = nil
	end
end

-- The twist everybody has just now (Services/Pokes says).
function PokeView.twist(): string?
	local f = ReplicatedStorage:FindFirstChild("Party")
	local twist = f and f:GetAttribute("Twist")
	return if type(twist) == "string" and S.Twists[twist] then twist else nil
end

---------------------------------------------------------------------------------------------------
-- Every frame, wherever they are. `eye`: where it's seen from.
function PokeView.step(now: number, dt: number, eye: CFrame)
	local here = where()
	if here ~= place then
		-- (They've gone somewhere else: none of it comes along.)
		if place then
			PokeView.clear()
		end
		place = here
	end
	local twist = PokeView.twist()
	local times = (if twist then S.Twists[twist].head else nil) or 1
	local bots = Workspace:FindFirstChild("ComputerPlayers")
	for _, m in if bots and (times ~= 1 or swollen) then bots:GetChildren() else {} do
		if m:IsA("Model") then
			swell(m, times)
		end
	end
	swollen = times ~= 1
	for m in heads do
		if not m.Parent then
			heads[m] = nil
		end
	end
	if #live == 0 then
		if lit then
			lit = false
			Effects.dark(0)
		end
		return
	end
	lit = true
	local f = home
	if not f or not f.Parent then
		local new = Instance.new("Folder")
		new.Name = "Pokes"
		new.Parent = Workspace
		f, home = new, new
	end
	for k = #live, 1, -1 do
		local l = live[k]
		if now - l.from >= l.seconds then
			drop(l)
			table.remove(live, k)
		elseif not l.draw then
			-- (A bit at a time, if it's a lot: it's there within a few frames.)
			local whole = Spare.make("poke " .. l.began, function(): boolean
				build(l, here, eye)
				return true
			end)
			if whole and l.folder then
				draw(l, now, dt)
				l.folder.Parent = f
			end
		else
			draw(l, now, dt)
		end
	end
	local dark = 0
	for _, l in live do
		dark = math.max(dark, l.dark)
	end
	Effects.dark(dark)
end

-- Is there to be music to dance to?
function PokeView.dancing(): boolean
	for _, l in live do
		if l.id == "Dance" then
			return true
		end
	end
	return false
end

-- How everybody stands, for the ones that say. (Just after their own animations: Main.)
function PokeView.poses(now: number)
	for _, l in live do
		local stage = l.stage
		if stage and stage.poses and l.last >= 0 then
			stage.poses(now, now - l.from)
		end
	end
end

return PokeView
