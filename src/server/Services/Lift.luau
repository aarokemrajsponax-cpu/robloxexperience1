--!strict
-- The elevator: takes the fare, shuts the doors on that player's screen, asks for the ground at the
-- other end to load, then moves them. Home again works the same way, for nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local First = require(ReplicatedStorage.Shared.First)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Mind = require(ReplicatedStorage.Shared.Mind)
local Skill = require(ReplicatedStorage.Shared.Skill)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Bases = require(script.Parent.Bases)
local RoundService = require(script.Parent.RoundService)
local Season = require(script.Parent.Season)
local Track = require(script.Parent.Track)

local Lift = {}

local CLOSING = 0.75 -- the doors take this long to shut
local moving: { [Player]: boolean } = {}
local owed: { [Player]: number } = {} -- fares taken, and the doors not shut yet

local function take(player: Player, to: string, arrive: () -> (), at: Vector3?)
	Bases.land(player)
	moving[player] = true
	Bases.show(player, "lift", { to = to })
	task.spawn(function()
		pcall(function()
			local there = if at then at elseif to == "arena" then Vector3.new(0, 4, 0) else Plot.frame((player:GetAttribute("Base") :: any) or 1) * Plot.Arrive
			local p: any = player
			p:RequestStreamAroundAsync(there, 4)
		end)
	end)
	task.delay(CLOSING, function()
		moving[player] = nil
		if Bases.saveOf(player) then -- (still here)
			arrive()
		end
	end)
end

-- (Services/Court travels the same way.)
Lift.take = take
function Lift.moving(player: Player): boolean
	return moving[player] == true
end

local lent: { [Player]: string? } = {} -- what they're trying, this round
local tried: { [Player]: string? } = {} -- and one they've tried, till they're home to hear about it

local since: { [Player]: number } = {} -- when they last got home
-- How somebody plays, a little at a time (Shared/Mind).
local function saw(player: Player, what: string)
	local save = Bases.saveOf(player)
	if save then
		Mind.see(save.mind, what)
	end
end

local function goHome(player: Player)
	if moving[player] or not RoundService.isAboard(player) then
		return
	end
	take(player, "home", function()
		if RoundService.fighting(player) then
			saw(player, "quit")
		end
		local back = RoundService.leave(player)
		Bases.refund(player, back)
		Bases.arrive(player)
		since[player] = os.clock()
		if tried[player] then
			Bases.show(player, "tried", { thing = tried[player] })
			tried[player] = nil
		end
		if back == 0 then -- (they were in a round, not just waiting for one)
			Bases.console(player)
		end
	end)
end

function Lift.start()
	Bases.onRide = function(player: Player)
		-- (Only from the island: not out of the middle of a battle with Vespera.)
		if moving[player] or RoundService.isAboard(player) or Bases.busy(player) or player:GetAttribute("Place") ~= "home" then
			return
		end
		local save = Bases.saveOf(player)
		if save and First.locked(save) then
			-- (There's no button for it on their screen: this is for whoever finds the elevator by themselves.)
			Bases.show(player, "no", { why = "Get your cocoon back first" })
			return
		end
		local paid = Bases.fare(player)
		if paid then
			owed[player] = paid
			local home = since[player]
			if save and home and not First.fresh(save) then
				local spent = os.clock() - home
				if spent < Config.Mind.straight then
					saw(player, "straight")
				elseif spent > Config.Mind.linger then
					saw(player, "lingered")
				end
			end
			since[player] = nil
			take(player, "arena", function()
				owed[player] = nil
				RoundService.board(player, paid, os.clock())
			end)
		end
	end
	Bases.onHome = goHome
	Bases.leaving = function(player: Player): boolean
		return moving[player] == true
	end
	Bases.onAgain = function(player: Player)
		if not moving[player] and RoundService.canStay(player) then
			local paid = Bases.fare(player)
			if paid then
				RoundService.again(player, paid)
				saw(player, "straight")
				Bases.show(player, "staying")
			end
		end
	end
	RoundService.onDone = goHome
	RoundService.doors = CLOSING
	-- (They get the fare back however they leave, and whichever of these hears of it first.)
	RoundService.onQuit = Bases.refund
	Bases.onClosed = function(player: Player): number
		local back = owed[player] or 0
		owed[player], lent[player], tried[player], since[player] = nil, nil, nil, nil
		return back + RoundService.leave(player)
	end
	RoundService.going = Lift.moving
	RoundService.levels = function(player: Player)
		local save = Bases.saveOf(player)
		return if save then table.clone(save.levels) else { speed = 0, strength = 0, power = 0, grip = 0 }
	end
	RoundService.weapon = function(player: Player)
		local save = Bases.saveOf(player)
		return if save then save.weapon else "Bat"
	end
	RoundService.lend = function(player: Player, whole: boolean)
		-- (It's the only time they'll have it: so not in a round that's half over.)
		lent[player] = if whole then Bases.lend(player) else nil
		return lent[player]
	end
	RoundService.mastery = function(player: Player, weapon: string): number
		local save = Bases.saveOf(player)
		return if save and save.weapons[weapon] then Mastery.rank(save.mastery[weapon]) else 0
	end
	RoundService.slots = function(player: Player)
		local save = Bases.saveOf(player)
		return if save then table.clone(save.slots) else {}
	end
	RoundService.learning = function(player: Player): boolean
		local save = Bases.saveOf(player)
		return save ~= nil and First.learning(save)
	end
	RoundService.onStay = function(player: Player)
		Bases.show(player, "staying", { free = true })
	end
	RoundService.ease = function(player: Player): number
		local save = Bases.saveOf(player)
		return if save then First.ease(save) else 0
	end
	RoundService.first = function(player: Player): number?
		local save = Bases.saveOf(player)
		return if save then math.max(1, save.rides) else nil
	end
	RoundService.comeback = Bases.comeback
	RoundService.skill = function(player: Player): number
		local save = Bases.saveOf(player)
		return if save then Skill.of(save :: any) else Config.Skill.start
	end
	RoundService.onPlayed = function(player: Player, did: Skill.Did, share: number, rivals: string?)
		local save, score = Bases.saveOf(player), Skill.score(did)
		if save and score and share > 0 then
			local paid = lent[player] ~= nil or Config.Weapons[save.weapon].premium == true
			for _, name in save.slots do
				paid = paid or (name ~= "" and Config.Abilities[name].premium == true)
			end
			save.skill = Skill.after(save.skill, score, share, paid, Skill.far(save :: any))
		end
		if score then
			saw(player, if did.won > 0 then "won" else "lost")
			if save then
				Mind.fought(save.mind, did.hits, did.knocks or 0, did.held)
			end
		end
		tried[player] = lent[player] or tried[player]
		if did.won == 0 then
			Bases.lost(player, did.swings + did.grabs)
		end
		if save and save.rides <= Config.First.ripe then
			-- (Their first: what they've just won, and Orin's present, opened as soon as they're home.)
			Bases.ripen(player)
		end
		Track.round(player, did.won, rivals)
	end
	RoundService.onPay = Bases.pay
	RoundService.onSpinning, RoundService.onSpin, RoundService.spun = Bases.spinning, Bases.spin, Bases.spun
	RoundService.income = Bases.earns
	RoundService.onWin = function(player: Player, rarity: string)
		Bases.won(player)
		Bases.give(player, rarity)
		Season.won(player)
		if Config.Rarities[rarity].show >= 3 then
			Bases.news({ kind = "won", who = player.UserId, name = player.DisplayName, rarity = rarity })
		end
	end
end

return Lift
