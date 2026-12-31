--!strict
-- The owner's shows (Shared/Shows says what happens when): starts them, and does what matters in them. What
-- lands on a pet, who was standing in a light when it was struck and who ran through a coin are all worked out
-- here, from where people are: nobody's screen is asked for anything. (Services/Owner checks who's asking.)

local MemoryStoreService = game:GetService("MemoryStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Room = require(ReplicatedStorage.Shared.Room)
local Shared = require(ReplicatedStorage.Shared.Shows)
local Bases = require(script.Parent.Bases)
local Hunting = require(script.Parent.Hunting)
local Party = require(script.Parent.Party)

local S = Config.Shows
local Shows = {}

local done = 0 -- how far through it everything has been seen to
local caught: { [Player]: { [string]: boolean } } = {} -- coins they've had
local boosted, given, ended = true, true, true

local function folder(): Instance?
	return ReplicatedStorage:FindFirstChild("Party")
end
local function set(id: string?, at: number?, seed: number?)
	local f = folder()
	if f then
		f:SetAttribute("ShowSeed", seed)
		f:SetAttribute("ShowAt", at)
		f:SetAttribute("Show", id)
	end
end

-- `at`: when, by the clock every server shares. (Checked: it can come from another server.)
function Shows.begin(id: unknown, at: unknown, seed: unknown): boolean
	local now = Workspace:GetServerTimeNow()
	if type(id) ~= "string" or not S.List[id] or type(at) ~= "number" or at ~= at or type(seed) ~= "number" or seed ~= seed then
		return false
	elseif at > now + 900 or seed < 1 or seed > 1e7 or seed % 1 ~= 0 then
		return false
	end
	local plan = Shared.plan(id, seed)
	if not plan or now - at > plan.over - 5 then
		return false
	end
	set(id, at, seed)
	table.clear(caught)
	Hunting.clear()
	done = math.max(0, now - at)
	boosted, given, ended = false, false, false
	Bases.news({ kind = "show", id = id, at = at })
	return true
end

function Shows.on(): boolean
	return (Shared.now(Workspace:GetServerTimeNow())) ~= nil
end

function Shows.stop(): boolean
	local plan = Shared.now(Workspace:GetServerTimeNow())
	set(nil, nil, nil)
	boosted, given, ended = true, true, true
	if plan then
		-- (And what it had put on.)
		local about = S.List[plan.id]
		for _, kind in { "money", "luck" } do
			if (about :: any)[kind] then
				Party.set(kind, 1, 0)
			end
		end
		Bases.news({ kind = "showOver", id = plan.id })
	end
	return plan ~= nil
end

local function flat(a: Vector3, b: Vector3): number
	return if math.abs(a.Y - b.Y) > 12 then math.huge else (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end
-- Whoever's there ("home", "arena" or "domain"), and where they stand.
local function there(place: string): { { player: Player, at: Vector3 } }
	local list = {}
	for _, player in Bases.players() do
		local at = Bases.feet(player)
		if at and player:GetAttribute("Place") == place then
			table.insert(list, { player = player, at = at })
		end
	end
	return list
end

-- A pet of theirs is struck: or if none would be the better for it, there's money instead.
local function strike(player: Player, kind: string, pick: number?)
	local mutation = S.Acts[kind].mutation
	if not mutation then
		return
	end
	local pet = Bases.mutate(player, mutation, pick)
	local k = Bases.at(player)
	if pet and k then
		Bases.news({ kind = "struck", who = player.UserId, name = player.DisplayName, base = k, uid = pet.uid, id = pet.id, sky = kind, mutation = mutation })
	elseif not pet then
		local money = math.floor(math.max(100, Bases.earns(player) * S.instead))
		Bases.pay(player, money)
		Bases.show(player, "struckMoney", { amount = money })
	end
end

-- One part of it, for the people in one place, from one moment to another.
local function fall(people: { { player: Player, at: Vector3 } }, act: Shared.Act, from: number, t: number)
	for _, light in act.lights do
		if light.lands > from and light.lands <= t then
			for _, p in people do
				if flat(p.at, light.spot) <= S.reach then
					strike(p.player, light.kind)
				end
			end
		end
	end
	for n, coin in act.coins do
		if t >= coin.at and from <= coin.at + S.coinStays then
			for _, p in people do
				local had = caught[p.player] or {}
				-- (Each once: what's the same moment somewhere else is the same coin.)
				if flat(p.at, coin.spot) <= S.coinReach and not had[n .. act.kind] then
					caught[p.player] = had
					had[n .. act.kind] = true
					local money = math.max(S.coinLeast, math.floor(Bases.earns(p.player) * S.coin))
					Bases.pay(p.player, money)
					Bases.show(p.player, "caught", { n = n, act = act.kind, amount = money })
				end
			end
		end
	end
end

function Shows.step()
	local plan, t = Shared.now(Workspace:GetServerTimeNow())
	if not plan then
		return
	end
	if t < 0 then
		return
	end
	local from = done
	done = t
	local about = S.List[plan.id]
	if not boosted and t >= plan.starts then
		boosted = true
		local now = Workspace:GetServerTimeNow()
		local to = now - t + (about.boost or 0) * 60
		if about.money and to > now then
			Party.set("money", about.money, to, true)
		end
		if about.luck and to > now then
			Party.set("luck", about.luck, to, true)
		end
	end
	-- What comes down on people: the lights and the coins there are wherever each of them is.
	for where, place in { home = "home", arena = Room.map, domain = "domain" } :: { [string]: string } do
		local people = there(where)
		local here = if #people > 0 and not Shared.hushed(place) then (Shared.now(Workspace:GetServerTimeNow(), place)) else nil
		if here then
			for _, act in here.acts do
				if t >= act.from and from <= act.to + S.coinStays + 2 then
					fall(people, act, from, t)
				end
			end
		end
	end
	for _, act in plan.acts do
		if t >= act.from and from <= act.to then
			for k, b in act.bases do
				if b.at > from and b.at <= t then
					for _, player in Bases.players() do
						if Bases.at(player) == k then
							strike(player, b.kind, b.pick)
						end
					end
				end
			end
		end
	end
	Hunting.step(plan.id, plan.seed, t)
	if not given and t >= plan.ends then
		given = true
		local gift = about.gift
		if gift then
			for _, player in Bases.players() do
				Bases.give(player, gift)
				Bases.show(player, "gift", { from = Config.Owner.name, cocoon = gift })
			end
		end
	end
	if not ended and t >= plan.over - 0.5 then
		ended = true
		table.clear(caught)
	end
end

-- (A server that starts while one's on, or on its way, joins in.)
Shows.memory = function(): any -- (Replaced in tests.)
	return MemoryStoreService:GetHashMap("Shows")
end
function Shows.remember(id: string, at: number, seed: number)
	pcall(function()
		local plan = Shared.plan(id, seed)
		if plan then
			Shows.memory():SetAsync("now", { id = id, at = at, seed = seed }, math.ceil(math.max(1, at - Workspace:GetServerTimeNow() + plan.over)))
		end
	end)
end
function Shows.forget()
	pcall(function()
		Shows.memory():RemoveAsync("now")
	end)
end
function Shows.start()
	task.spawn(function()
		local ok, was = pcall(function()
			return Shows.memory():GetAsync("now")
		end)
		if ok and type(was) == "table" and not Shows.on() then
			Shows.begin(was.id, was.at, was.seed)
		end
	end)
end

return Shows
