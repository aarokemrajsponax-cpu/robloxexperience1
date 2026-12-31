--!strict
-- The owner's pokes (Config.Shows.Pokes): one tap, and something big happens to everybody, there and then. What
-- it looks like is each screen's own (client/Views/PokeView, told by the news). What matters in it is done here:
-- the money, holding people still, and the twists on everybody's bodies, which a part of a show can bring as well
-- (`twist` in Config.Shows.Acts). There's one twist at a time, and a poke's goes before a show's. Nothing of it
-- stays on anybody: whatever's changed is put back as it was, to the last digit. (Services/Owner checks who's asking.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Shared = require(ReplicatedStorage.Shared.Shows)
local Bases = require(script.Parent.Bases)

local S = Config.Shows
local Pokes = {}

local last: { [string]: number } = {} -- when each was last set off here
local poked: { twist: string, to: number }? = nil
local on: string? = nil -- the twist everybody has
local iced: { [Player]: boolean } = {}
local iceTo = 0

-- (Set by Services/Owner.) Has the owner made themselves another size?
Pokes.big = function(_player: Player): boolean
	return false
end
-- ...and how fast somebody walks has just been set afresh.
Pokes.onPace = function(_player: Player) end

---------------------------------------------------------------------------------------------------
-- Bodies
---------------------------------------------------------------------------------------------------
-- (An R15 body's own: how many times each way it's as big. Nothing else about a body is touched. An older kind
-- of body has none of these, and stays as it is.)
local ALL = { "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" }
type Worn = { character: Model, size: number, head: number, was: { [string]: number }, set: { [string]: number } }
local worn: { [Player]: Worn } = {}

-- (Before their own looks have arrived, whatever's changed is only written over.)
local function dressed(player: Player): boolean
	local ok, yes = pcall(function()
		return player:HasAppearanceLoaded()
	end)
	return not ok or yes ~= false
end

-- Puts on somebody whatever everybody has just now, or takes it off again.
function Pokes.wear(player: Player)
	local character = player.Character
	local w: Worn? = worn[player]
	if w and w.character ~= character then
		-- (A new body has none of it.)
		worn[player] = nil
		w = nil
	end
	local about = if on then S.Twists[on] else nil
	local size, head = 1, 1
	if about and about.size and player:GetAttribute("Place") == "home" and not Bases.leaving(player) then
		size = if Pokes.big(player) then 1 else about.size
	elseif about then
		head = about.head or 1
	end
	if if w then w.size == size and w.head == head else size == 1 and head == 1 then
		return
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or not (w or dressed(player)) then
		return
	end
	local new: Worn = w or { character = character, size = 1, head = 1, was = {}, set = {} }
	new.size, new.head = size, head
	for _, name in ALL do
		local v = humanoid:FindFirstChild(name)
		if v and v:IsA("NumberValue") then
			if v.Value ~= new.set[name] then
				new.was[name] = v.Value -- (theirs, or somebody else's doing since)
			end
			local times = size * (if name == "HeadScale" then head else 1)
			v.Value = if times == 1 then new.was[name] else new.was[name] * times
			new.set[name] = v.Value
		end
	end
	if size == 1 and head == 1 then
		worn[player] = nil
	else
		worn[player] = new
	end
end

---------------------------------------------------------------------------------------------------
-- The pokes
---------------------------------------------------------------------------------------------------
-- (A double tap doesn't set it off twice.)
function Pokes.ready(id: string): boolean
	return os.clock() - (last[id] or -math.huge) >= S.pokeApart
end

-- `who`: whose it is, by their UserId. (Checked: it can come from another server.)
function Pokes.go(id: unknown, seed: unknown, who: unknown): boolean
	local p = if type(id) == "string" then S.Pokes[id] else nil
	if not p or type(seed) ~= "number" or seed ~= seed or seed < 1 or seed > 1e7 then
		return false
	end
	local now = os.clock()
	last[id :: string] = now
	if p.twist then
		poked = { twist = p.twist, to = now + p.seconds }
	end
	if p.holds then
		iceTo = now + p.holds
		for _, player in Bases.players() do
			-- (Not anybody the owner's holding already: they'd be let go.)
			if not Bases.frozen(player) and Bases.freeze(player, true) then
				iced[player] = true
			end
		end
	end
	local here = if type(who) == "number" and who == who then Players:GetPlayerByUserId(who) else nil
	Bases.news({ kind = "poke", id = id, at = Workspace:GetServerTimeNow(), seed = math.floor(seed), who = here and here.UserId })
	if p.pay then
		for _, player in Bases.players() do
			Bases.pay(player, p.pay)
			Bases.show(player, "poked", { amount = p.pay })
		end
	end
	Pokes.step()
	return true
end

-- What there should be just now.
local function due(now: number): string?
	if poked and now < poked.to then
		return poked.twist
	end
	poked = nil
	local plan, t = Shared.now(Workspace:GetServerTimeNow())
	local kind = if plan then Shared.kind(plan, t) else nil
	return if kind then (S.Acts :: any)[kind].twist else nil
end

function Pokes.step()
	local now = os.clock()
	local twist = due(now)
	if twist ~= on then
		on = twist
		-- (Every screen reads it here: what weighs less there is up to each, and so are the computer players' heads.)
		local f = ReplicatedStorage:FindFirstChild("Party")
		if f then
			f:SetAttribute("Twist", twist)
		end
		local quick = if twist then S.Twists[twist].run or 1 else 1
		if quick ~= Bases.quick then
			Bases.quick = quick
			for _, player in Bases.players() do
				Bases.stride(player)
				Pokes.onPace(player)
			end
		end
	end
	for _, player in Players:GetPlayers() do
		Pokes.wear(player)
	end
	if iceTo > 0 and now >= iceTo then
		iceTo = 0
		for player in iced do
			iced[player] = nil
			Bases.thaw(player)
		end
	end
end

function Pokes.start()
	Players.PlayerRemoving:Connect(function(player: Player)
		worn[player], iced[player] = nil, nil
	end)
end

return Pokes
