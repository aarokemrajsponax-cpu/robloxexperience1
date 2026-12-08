--!strict
-- Sitting down anywhere in the house: the sofas and chairs of the public rooms, the Terrace's
-- loungers, and every seat in a guest's own Suite. (The sorting tables keep their own chairs.)
--
-- A guest's screen walks them up to a seat and asks; the server checks the seat is real, near
-- and free, and sits them in a seat of their own, made for the moment at that place and taken
-- away when they get up, so two guests in their own Suites (which share one place in the world)
-- never fight over a sofa. Nothing a guest's screen sends is trusted: a public seat is named by
-- the number the server gave it, a Suite seat by its spot and which seat of the piece it is, and
-- the server works out where that is from the guest's own Suite.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Furniture = require(ReplicatedStorage.Shared.Furniture)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Wing = require(ReplicatedStorage.Shared.Wing)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Suite = require(ReplicatedStorage.Shared.Suite)
local Profiles = require(script.Parent.Profiles)
local RemoteGuard = require(script.Parent.RemoteGuard)

local Seating = {}

-- The profile of the Suite a guest stands in (set by Main: their friend's, when visiting one).
Seating.suiteData = function(player: Player): Profiles.Data?
	return Profiles.get(player)
end

local REACH = 14 -- studs from a guest to the seat they ask for

-- The public seats, by the number each was given.
local spots: { [number]: BasePart } = {}
local nextId = 0
-- Who sits where: the guest's own seat, and the public spot it took (if any).
type Sitting = { seat: Seat, spot: BasePart? }
local sitting: { [Player]: Sitting } = {}
local taken: { [BasePart]: Player } = {}

local folder: Folder? = nil
local function seatsFolder(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = "GuestSeats"
	nf.Parent = Workspace
	folder = nf
	return nf
end

-- (Build 103) Every SitSpot the server builds anywhere in the world is a seat: the house's rooms,
-- and the attractions (the Grand Ballroom's sofas, benches and bar stools, the Executive Suite's,
-- the Island's), which stand in their own folder, not the house's. A copy of a seat (a private
-- wing is a copy of the house's Suite and Vault) carries its original's number, so it is given a
-- number of its own: the number always names the seat where it really is.
local function register(part: Instance)
	if part.Name ~= "SitSpot" or not part:IsA("BasePart") then
		return
	end
	local had = part:GetAttribute("SeatId")
	if type(had) ~= "number" or spots[had] ~= part then
		part:SetAttribute("Taken", nil)
		nextId += 1
		part:SetAttribute("SeatId", nextId)
		spots[nextId] = part
		CollectionService:AddTag(part, "SitSpot")
	end
end

local function characterOf(player: Player): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

-- (Build 122) Running on a treadmill (the Luxe Lounge's, or the one in a guest's Suite gym): the
-- guest is set on the belt, facing its console, held there by a weld to an anchor of their own
-- (the belts no longer pull anyone off the end), and runs by themselves until they get off. The
-- spin bike is a seat. Either one trains Speed for Steal a Luxe (server/Attractions/Luxe), read
-- from the "Exercise" attribute the server sets here ("treadmill" or "bike").
type Running = { anchor: BasePart, home: CFrame, off: number }
local running: { [Player]: Running } = {}

-- Whether `player` may run on `belt` (set by Main: the golden treadmill is its owner's).
Seating.canRun = function(_player: Player, _belt: BasePart?): (boolean, string?)
	return true, nil
end

local function clearExercise(player: Player)
	player:SetAttribute("Exercise", nil)
	player:SetAttribute("ExerciseGolden", nil)
end

-- Gets a guest off their treadmill (if they're on one), a step back off the end.
function Seating.stopRunning(player: Player)
	local r = running[player]
	if not r then
		return
	end
	running[player] = nil
	clearExercise(player)
	local moved = (r.anchor.CFrame.Position - r.home.Position).Magnitude > 1
	r.anchor:Destroy()
	local _, root = characterOf(player)
	if root and not moved then
		root.CFrame = r.home * CFrame.new(0, 0, r.off)
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

-- What a guest is training on now ("treadmill", "bike"), or nil.
function Seating.exercising(player: Player): string?
	local v = player:GetAttribute("Exercise")
	return if type(v) == "string" then v else nil
end

-- Gets a guest up from their seat (if they're in one of ours), freeing it.
function Seating.release(player: Player)
	local s = sitting[player]
	if not s then
		return
	end
	sitting[player] = nil
	if player:GetAttribute("Exercise") == "bike" then
		clearExercise(player)
	end
	if s.spot and taken[s.spot] == player then
		taken[s.spot] = nil
		s.spot:SetAttribute("Taken", nil)
	end
	local weld = s.seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	s.seat:Destroy()
end

-- Whether a guest sits in one of the house's seats now.
function Seating.isSeated(player: Player): boolean
	return sitting[player] ~= nil
end

-- Sits `player` at `at` (where they sit: the top of the seat, facing its front).
local function sitAt(player: Player, humanoid: Humanoid, at: CFrame, spot: BasePart?): boolean
	Seating.release(player)
	local seat = Instance.new("Seat")
	seat.Name = "GuestSeat"
	seat.Size = Vector3.new(2, 0.2, 2)
	seat.CFrame = at * CFrame.new(0, -0.1, 0)
	seat.Anchored = true
	seat.CanCollide = false
	seat.CanTouch = false
	seat.CanQuery = false
	seat.Transparency = 1
	seat:SetAttribute("UserId", player.UserId)
	seat.Parent = seatsFolder()
	sitting[player] = { seat = seat, spot = spot }
	if spot then
		taken[spot] = player
		spot:SetAttribute("Taken", player.UserId)
	end
	seat:Sit(humanoid)
	-- Up again (a jump, or anything else): the seat goes.
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if seat.Occupant == nil then
			task.defer(function()
				local s = sitting[player]
				if s and s.seat == seat then
					Seating.release(player)
				elseif seat.Parent then
					seat:Destroy()
				end
			end)
		end
	end)
	return true
end

local function onAsk(player: Player, request: unknown): any
	local r = RemoteGuard.message(request, 4, 0)
	if not r then
		RemoteGuard.reject(player, "sitAsk", "malformed")
		return { ok = false }
	end
	if r.op == "stand" then
		local s = sitting[player]
		local humanoid = characterOf(player)
		Seating.stopRunning(player)
		Seating.release(player)
		if s and humanoid then
			humanoid.Sit = false
		end
		return { ok = true }
	elseif r.op == "run" then
		return Seating.run(player, r.suite == true)
	elseif r.op ~= "sit" then
		return { ok = false }
	end
	local humanoid, root = characterOf(player)
	if not humanoid or not root then
		return { ok = false, why = "Not just now." }
	end
	local at: CFrame? = nil
	local spot: BasePart? = nil
	local id = RemoteGuard.number(r.seat, 1, 1e6, true)
	if id then
		-- A public seat: real, still in the house, and free.
		local part = spots[id]
		if not part or not part:IsDescendantOf(Workspace) then
			return { ok = false, why = "That seat isn't there any more." }
		end
		-- The Terrace cabana is the Gold Key's.
		if part:GetAttribute("GoldKey") == true then
			local data = Profiles.get(player)
			if not data or not data.goldKey then
				return { ok = false, why = "The cabana is for Gold Key holders." }
			end
		end
		local holder = taken[part]
		if holder and holder ~= player and holder.Parent then
			return { ok = false, why = "Someone is sitting there." }
		end
		spot = part
		at = part.CFrame * CFrame.new(0, part.Size.Y / 2, 0)
	else
		-- A seat of the Suite the guest is in (their own, or a friend's they're visiting): worked
		-- out from what stands in that Suite.
		local spotId = RemoteGuard.string(r.suite, 40)
		local index = RemoteGuard.number(r.index, 1, 16, true)
		local data = Seating.suiteData(player)
		if not spotId or not index or not data then
			RemoteGuard.reject(player, "sitAsk", "malformed")
			return { ok = false, why = "That seat isn't ready yet. Try again in a moment." }
		end
		if Layout.zoneAt(root.Position) ~= "suite" then
			return { ok = false, why = "That's in your Suite." }
		end
		local style = Suite.pieces(data.suite, data.goldKey)[spotId]
		local kind = style and Suite.kindOf(spotId, style)
		local frame = Layout.Suite.spots[spotId]
		if not style or not kind or not frame then
			return { ok = false, why = "Nothing stands there to sit on." }
		end
		local seats = Furniture.seatsOf(kind, style, Layout.SUITE_FURNITURE)
		local seatAt = seats[index]
		if not seatAt then
			return { ok = false, why = "Nothing stands there to sit on." }
		end
		-- (Build 102) In a private wing: the same seat, up where that wing is.
		local _, wing = Wing.toHouse(root.Position)
		at = (if wing then frame + Wing.offset(wing) else frame) * seatAt
	end
	local target = at :: CFrame
	if (target.Position - root.Position).Magnitude > REACH then
		return { ok = false, far = true, why = "Come a little closer." }
	end
	local ok = sitAt(player, humanoid, target, spot)
	-- (Build 122) On the Suite's spin bike: riding it trains Speed.
	if ok and not spot and type(r.suite) == "string" then
		local data = Seating.suiteData(player)
		local style = data and Suite.pieces(data.suite, data.goldKey)[r.suite]
		if style and Suite.kindOf(r.suite, style) == "bike" then
			player:SetAttribute("Exercise", "bike")
		end
	end
	return { ok = ok }
end

-- Where a runner's feet go on a treadmill: the top of its belt, facing its console.
local SUITE_BELT = Vector3.new(0, 0.755, 0.1) -- (the Suite treadmill's belt, in its own frame)
local function standOn(top: CFrame, humanoid: Humanoid, root: BasePart): CFrame
	local half = if root.Size then root.Size.Y / 2 else 1
	local lift = if humanoid.RigType == Enum.HumanoidRigType.R6 then half + 2 else (tonumber(humanoid.HipHeight) or 2) + half
	return top * CFrame.new(0, lift, 0)
end

-- Puts a guest on the treadmill nearest them: the Luxe Lounge's (`suite` false) or their Suite
-- gym's. Checked here: a real treadmill, near, and (the golden one) theirs.
function Seating.run(player: Player, suite: boolean): { [string]: any }
	local humanoid, root = characterOf(player)
	if not humanoid or not root then
		return { ok = false, why = "Not just now." }
	end
	local top: CFrame? = nil
	local off = 6.5
	local golden = false
	if suite then
		local data = Seating.suiteData(player)
		local style = data and Suite.pieces(data.suite, data.goldKey)["treadmill"]
		local frame = Layout.Suite.spots.treadmill
		if not style or not frame or Layout.zoneAt(root.CFrame.Position) ~= "suite" then
			return { ok = false, why = "That's the treadmill in your Suite's gym." }
		end
		local _, wing = Wing.toHouse(root.CFrame.Position)
		local k = Layout.SUITE_FURNITURE
		top = (if wing then frame + Wing.offset(wing) else frame) * CFrame.new(SUITE_BELT * k)
		off = 4.6 * k
	else
		local best: BasePart? = nil
		for _, belt in CollectionService:GetTagged("LuxeTreadmill") do
			if belt:IsA("BasePart") and belt:IsDescendantOf(Workspace) then
				local d = (belt.CFrame.Position - root.CFrame.Position).Magnitude
				if d <= REACH and (not best or d < (best.CFrame.Position - root.CFrame.Position).Magnitude) then
					best = belt
				end
			end
		end
		if not best then
			return { ok = false, far = true, why = "Come a little closer." }
		end
		local allowed, why = Seating.canRun(player, best)
		if not allowed then
			return { ok = false, why = why or "Not that one." }
		end
		golden = best:GetAttribute("Golden") == true
		-- (The Lounge's consoles stand at the belt's back end, local +Z: the runner faces them.)
		top = best.CFrame * CFrame.new(0, best.Size.Y / 2, 0) * CFrame.Angles(0, math.pi, 0)
	end
	local at = top :: CFrame
	if (at.Position - root.CFrame.Position).Magnitude > REACH then
		return { ok = false, far = true, why = "Come a little closer." }
	end
	Seating.stopRunning(player)
	Seating.release(player)
	humanoid.Sit = false
	local home = standOn(at, humanoid, root)
	local anchor = Instance.new("Part")
	anchor.Name = "GuestTread"
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = home
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor:SetAttribute("UserId", player.UserId)
	anchor.Parent = seatsFolder()
	root.CFrame = home
	root.AssemblyLinearVelocity = Vector3.zero
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	pcall(function()
		weld.Part1 = root
	end)
	weld.Parent = anchor
	running[player] = { anchor = anchor, home = home, off = off }
	player:SetAttribute("Exercise", "treadmill")
	player:SetAttribute("ExerciseGolden", if golden then true else nil)
	return { ok = true, golden = golden }
end

-- (A runner carried off by anything else, a ride or a trip to an attraction: off the belt.)
local function watchRunners()
	for player, r in running do
		local humanoid = characterOf(player)
		local away = type(player:GetAttribute("Attraction")) == "string"
		if not humanoid or not r.anchor.Parent or away or (r.anchor.CFrame.Position - r.home.Position).Magnitude > 1 then
			Seating.stopRunning(player)
		end
	end
end
Seating.watchRunners = watchRunners

function Seating.start()
	for _, d in Workspace:GetDescendants() do
		register(d)
	end
	-- (Seats built later, and copies made later: a private wing, the attractions as they're
	-- built. Only a name is looked at, so the rest of what comes and goes costs nothing.)
	pcall(function()
		Workspace.DescendantAdded:Connect(register)
	end)
	RemoteGuard.invoke(Remotes.func("SitAsk"), "sitAsk", onAsk)
	Players.PlayerRemoving:Connect(Seating.release)
	Players.PlayerRemoving:Connect(Seating.stopRunning)
	task.spawn(function()
		while true do
			task.wait(0.5)
			pcall(watchRunners)
		end
	end)
	-- A guest who dies or changes character in a seat leaves it.
	Players.PlayerAdded:Connect(function(player: Player)
		player.CharacterRemoving:Connect(function()
			Seating.release(player)
			Seating.stopRunning(player)
		end)
	end)
	for _, player in Players:GetPlayers() do
		player.CharacterRemoving:Connect(function()
			Seating.release(player)
			Seating.stopRunning(player)
		end)
	end
end

return Seating
