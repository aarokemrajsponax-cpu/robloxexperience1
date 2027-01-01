--!strict
-- Everyone's best pet, walking with them: on the island, and in the arena. It trots along a step
-- behind, hops when they run, and says what it is if it's a fine one. Which pet is the server's word
-- (the player's Buddy attribute); how it moves is this screen's own.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Look = require(script.Parent.Parent.UI.Look)
local Pets = require(ReplicatedStorage.Shared.Pets)
local PetView = require(script.Parent.PetView)
local Spare = require(script.Parent.Parent.Spare)

local BuddyView = {}

local FAR = 100 -- drawn when this close...
local MOST = 6 -- ...and never more than this many at once: the nearest
local SIZE = 0.72

type Buddy = { tag: BillboardGui?, key: string, view: PetView.View, at: Vector3, face: number, joy: number }
local buddies: { [Player]: Buddy } = {}

local function folder(): Folder
	local f = Workspace:FindFirstChild("Buddies")
	if f and f:IsA("Folder") then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Buddies"
	new.Parent = Workspace
	return new
end

local function drop(player: Player)
	local b = buddies[player]
	if b then
		buddies[player] = nil
		b.view.model:Destroy()
	end
end

-- What it's called, over a fine one.
local function tag(view: PetView.View): BillboardGui?
	local id, finish = view.id, view.finish
	if Pets.show(id, finish) < 1 then
		return nil
	end
	local rarity = Pets.byId[id].rarity
	local gui = Instance.new("BillboardGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Name = "Tag"
	gui.Size = UDim2.fromOffset(220, 36)
	gui.StudsOffsetWorldSpace = Vector3.new(0, view.top + 1, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 48
	gui.Adornee = view.rig.root
	gui.Parent = view.rig.root
	local name = Look.text(gui, "Name", 15, true, Look.bright(Look.rarity(rarity)))
	name.Text = Pets.title(id, finish)
	Look.outline(name, 2)
	local tier = Look.text(gui, "Tier", 12, true, Look.WHITE)
	tier.Text = Pets.tier(rarity)
	tier.Position = UDim2.fromOffset(0, 17)
	Look.outline(tier, 1.5)
	return gui
end

function BuddyView.clear()
	for player in buddies do
		drop(player)
	end
end

-- `hidden`: this player's own is out of sight (it's the one hatching on their screen).
function BuddyView.step(now: number, dt: number, eye: Vector3, hidden: boolean)
	local near: { { player: Player, root: BasePart, far: number } } = {}
	for _, player in Players:GetPlayers() do
		local model = player.Character
		local root = model and model:FindFirstChild("HumanoidRootPart")
		local key = player:GetAttribute("Buddy")
		if model and root and root:IsA("BasePart") and type(key) == "string" and player:GetAttribute("Hidden") ~= true and not (hidden and player == Players.LocalPlayer) then
			-- (Nothing gives away somebody who has faded from sight; and it sits out while they do.)
			local away = model:GetAttribute("Decoy") ~= nil or model:GetAttribute("Out") == true
			-- (One that's out already counts as a little nearer, so two at the edge don't keep swapping:
			-- a pet is a lot of parts to make again.)
			local far = (root.CFrame.Position - eye).Magnitude - (if buddies[player] then 12 else 0)
			if far < FAR and not away then
				table.insert(near, { player = player, root = root, far = far })
			end
		end
	end
	table.sort(near, function(a, b)
		return a.far < b.far
	end)
	local seen: { [Player]: boolean } = {}
	for k = 1, math.min(MOST, #near) do
		local player, root = near[k].player, near[k].root
		seen[player] = true
		local key = tostring(player:GetAttribute("Buddy"))
		local at = root.CFrame
		local feet = at.Position - Vector3.new(0, 3, 0)
		local had: Buddy? = buddies[player]
		if had and had.key ~= key then
			drop(player)
			had = nil
		end
		-- A step behind and to one side.
		local look = Vector3.new(at.LookVector.X, 0, at.LookVector.Z)
		look = if look.Magnitude > 0.05 then look.Unit else Vector3.new(0, 0, -1)
		local side = Vector3.new(-look.Z, 0, look.X)
		local want = feet - look * 3.6 + side * 2.8
		local b: Buddy
		if had then
			b = had
		else
			local bits = string.split(key, ":")
			if not Pets.byId[bits[1]] then
				continue
			end
			local finish = if bits[2] and bits[2] ~= "" then bits[2] else nil
			local view = Spare.make("buddy " .. player.UserId .. key, function(): PetView.View
				return PetView.make(bits[1], folder(), finish, { lit = true, size = SIZE * Pets.scale(finish, true) })
			end)
			if not view then
				continue
			end
			b = { key = key, view = view, at = want, face = math.atan2(-look.X, -look.Z), joy = 0 }
			b.tag = tag(b.view)
			buddies[player] = b
		end
		local gap = want - b.at
		if gap.Magnitude > 40 then
			b.at = want
			gap = Vector3.zero
		end
		local flat = Vector3.new(gap.X, 0, gap.Z)
		-- (It doesn't mind being a little out of place: no shuffling about when its owner only turns.)
		local pull = math.max(0, flat.Magnitude - 1.2)
		local move = if pull > 0 then flat.Unit * pull * math.min(1, dt * 6) else Vector3.zero
		b.at = Vector3.new(b.at.X + move.X, b.at.Y + gap.Y * math.min(1, dt * 9), b.at.Z + move.Z)
		local speed = if dt > 0 then move.Magnitude / dt else 0
		b.joy += (math.clamp(speed / 26, 0, 0.7) - b.joy) * math.min(1, dt * 7)
		-- It faces the way it's going, or looks where its owner looks.
		local to = if speed > 2 then move else look
		local turn = math.atan2(-to.X, -to.Z) - b.face
		turn = (turn + math.pi) % (math.pi * 2) - math.pi
		b.face += turn * math.min(1, dt * 8)
		if b.tag then
			-- (In a fight with Vespera, no names in the way.)
			b.tag.Enabled = player:GetAttribute("Place") ~= "domain"
		end
		PetView.pose(b.view, CFrame.new(b.at) * CFrame.Angles(0, b.face, 0), now, b.joy, at.Position + Vector3.new(0, 1.5, 0))
	end
	for player in buddies do
		if not seen[player] then
			drop(player)
		end
	end
end

return BuddyView
