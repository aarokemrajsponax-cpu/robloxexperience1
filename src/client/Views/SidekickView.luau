--!strict
-- Bandit, once he's on somebody's side (the Starter Pack): he scampers along on the other side of them from
-- their pet, tosses his coin when they stop, and does a flip when they get hold of a cocoon. Who has him is
-- the server's word (the player's Sidekick attribute); how he moves is this screen's own. Only for show.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Bandit = require(ReplicatedStorage.Shared.Models.Bandit)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Look = require(script.Parent.Parent.UI.Look)
local PetView = require(script.Parent.PetView)
local Rig = require(script.Parent.Rig)
local Scarf = require(script.Parent.Scarf)

local SidekickView = {}

local FAR = 100 -- drawn when this close...
local MOST = 4 -- ...and never more than this many at once: the nearest
local SIZE = 0.78
local DROP, FLIP, TOSS = 0.5, 0.75, 1.1 -- how long he takes to land, to go head over heels, and to throw a coin up and catch it

type Him = {
	view: PetView.View, scarf: Scarf.Scarf, coin: BasePart, folder: Folder,
	at: Vector3, face: number, joy: number,
	came: number, -- when he dropped in (0: he was there already)
	flip: number, toss: number, -- when he last began one
	idle: number, -- since when they've been standing still
	holding: boolean,
}
local out: { [Player]: Him } = {}
local without: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- seen before he was theirs

local function home(): Folder
	local f = Workspace:FindFirstChild("Sidekicks")
	if f and f:IsA("Folder") then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Sidekicks"
	new.Parent = Workspace
	return new
end

local function drop(player: Player)
	local h = out[player]
	if h then
		out[player] = nil
		h.folder:Destroy()
	end
end

-- On a raccoon that's already a moving thing: what's his alone goes with his head and his body.
function SidekickView.dress(view: PetView.View, size: number)
	local joints = view.rig.joints
	local top, rest = Bandit.wear(view.model, view.rig.root.CFrame, size)
	for name, parts in { head = top, body = rest } :: { [string]: { BasePart } } do
		local to = if joints[name] then joints[name].weld.Part1 else nil
		for _, p in parts do
			if to and to:IsA("BasePart") then
				Rig.hang(to, p)
			else
				p:Destroy()
			end
		end
	end
end

local function make(at: Vector3, face: number, fresh: boolean): Him
	local folder = Instance.new("Folder")
	folder.Name = "Bandit"
	folder.Parent = home()
	local view = PetView.make("raccoon", folder, nil, { lit = true, size = SIZE })
	SidekickView.dress(view, SIZE)
	local coin = Kit.cylinder(folder, "Coin", 0.8, 0.14, CFrame.new(0, -440, 0), Palette.Gold, { shine = 0.18, shadow = false })
	local tag = Instance.new("BillboardGui")
	tag.Name = "Tag"
	tag.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	tag.Size = UDim2.fromOffset(160, 18)
	tag.StudsOffsetWorldSpace = Vector3.new(0, view.top + 0.9, 0)
	tag.LightInfluence = 0
	tag.MaxDistance = 44
	tag.Adornee = view.rig.root
	tag.Parent = view.rig.root
	local name = Look.text(tag, "Name", 15, true, Color3.fromRGB(255, 150, 150))
	name.Text = "Bandit"
	Look.outline(name, 2)
	return { view = view, scarf = Scarf.make(folder, SIZE / 2, 5), coin = coin :: BasePart, folder = folder, at = at, face = face, joy = 0, came = if fresh then os.clock() else 0, flip = -math.huge, toss = -math.huge, idle = os.clock(), holding = false }
end

function SidekickView.clear()
	for player in out do
		drop(player)
	end
end

-- Something good has happened to them: head over heels.
function SidekickView.cheer(player: Player)
	local h = out[player]
	local now = os.clock()
	if h and now - h.flip > FLIP + 0.4 then
		h.flip = now
	end
end

-- (For tests.)
function SidekickView.peek(player: Player): Him?
	return out[player]
end

-- `hidden`: this player's own is out of sight (a cocoon's hatching on their screen).
function SidekickView.step(now: number, dt: number, eye: Vector3, hidden: boolean)
	local near: { { player: Player, root: BasePart, far: number } } = {}
	for _, player in Players:GetPlayers() do
		local model = player.Character
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if not model or not root or not root:IsA("BasePart") then
			continue
		end
		if player:GetAttribute("Sidekick") ~= "Bandit" then
			without[player] = true
		elseif player:GetAttribute("Hidden") ~= true and not (hidden and player == Players.LocalPlayer) then
			local away = model:GetAttribute("Decoy") ~= nil or model:GetAttribute("Out") == true
			local far = (root.CFrame.Position - eye).Magnitude - (if out[player] then 12 else 0)
			if far < FAR and not away then
				table.insert(near, { player = player, root = root, far = far })
			end
		end
	end
	table.sort(near, function(a, b)
		return a.far < b.far
	end)
	local clock = os.clock()
	local seen: { [Player]: boolean } = {}
	for n = 1, math.min(MOST, #near) do
		local player, root = near[n].player, near[n].root
		seen[player] = true
		local at = root.CFrame
		local feet = at.Position - Vector3.new(0, 3, 0)
		local look = Vector3.new(at.LookVector.X, 0, at.LookVector.Z)
		look = if look.Magnitude > 0.05 then look.Unit else Vector3.new(0, 0, -1)
		-- (Their pet's on one side. He's on the other.)
		local side = Vector3.new(-look.Z, 0, look.X)
		local want = feet - look * 2.6 - side * 3.2
		local h: Him = out[player] or make(want, math.atan2(-look.X, -look.Z), without[player] == true)
		out[player], without[player] = h, nil
		local gap = want - h.at
		if gap.Magnitude > 40 then
			h.at = want
			gap = Vector3.zero
		end
		local flat = Vector3.new(gap.X, 0, gap.Z)
		local pull = math.max(0, flat.Magnitude - 1.2)
		local move = if pull > 0 then flat.Unit * pull * math.min(1, dt * 7) else Vector3.zero
		h.at = Vector3.new(h.at.X + move.X, h.at.Y + gap.Y * math.min(1, dt * 9), h.at.Z + move.Z)
		local speed = if dt > 0 then move.Magnitude / dt else 0
		h.joy += (math.clamp(speed / 24, 0, 0.8) - h.joy) * math.min(1, dt * 7)
		local to = if speed > 2 then move else look
		local turn = math.atan2(-to.X, -to.Z) - h.face
		turn = (turn + math.pi) % (math.pi * 2) - math.pi
		h.face += turn * math.min(1, dt * 8)
		-- They've got hold of a cocoon!
		local model = player.Character
		local holding = model ~= nil and model:GetAttribute("Holding") ~= nil
		if holding and not h.holding then
			SidekickView.cheer(player)
		end
		h.holding = holding
		if speed > 2 then
			h.idle = clock
		elseif clock - h.idle > 5 and clock - h.toss > 6 and not Effects.calm then
			h.toss = clock
		end
		local up, over = 0, 0
		local fall = (clock - h.came) / DROP
		if h.came > 0 and fall < 1 then
			up = 16 * (1 - fall * fall)
		elseif h.came > 0 then
			h.came = 0
			h.flip = clock + 0.12
			Effects.dust(h.at, 6)
			Effects.ring(h.at + Vector3.new(0, 0.2, 0), Bandit.SCARF, 12, 0.4)
			Effects.sparkle(h.at + Vector3.new(0, 1.6, 0), Palette.Gold, 14, 12, 0.6)
		end
		local k = (clock - h.flip) / FLIP
		if k >= 0 and k < 1 then
			up += math.sin(k * math.pi) * 3.4
			over = k * math.pi * 2
		end
		local body = CFrame.new(h.at + Vector3.new(0, up, 0)) * CFrame.Angles(0, h.face, 0)
		if over > 0 then
			-- (About his middle, not about his feet.)
			body *= CFrame.new(0, 1.5 * SIZE, 0) * CFrame.Angles(over, 0, 0) * CFrame.new(0, -1.5 * SIZE, 0)
		end
		PetView.pose(h.view, body, now, math.max(h.joy, if over > 0 then 1 else 0), at.Position + Vector3.new(0, 1.5, 0))
		Scarf.step(h.scarf, body, body * (Vector3.new(0.86, 1.82, 0.4) * SIZE), now, dt)
		-- Up it goes, and he never misses.
		local t = (clock - h.toss) / TOSS
		if t < 1 then
			local high = 1.5 * SIZE + 4 * 3.4 * t * (1 - t)
			h.coin.CFrame = body * CFrame.new(0, high, -1.25 * SIZE) * CFrame.Angles(t * 26, 0, 0)
		elseif h.coin.CFrame.Position.Y > -400 then
			Effects.sparkle((body * CFrame.new(0, 1.5 * SIZE, -1.25 * SIZE)).Position, Palette.Gold, 6, 6, 0.4)
			h.coin.CFrame = CFrame.new(0, -440, 0)
		end
	end
	for player in out do
		if not seen[player] then
			drop(player)
		end
	end
end

return SidekickView
