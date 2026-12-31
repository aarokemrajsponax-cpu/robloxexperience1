--!strict
-- The owner's panel, on the server's side. Who the owner is comes from their Roblox UserId and from
-- who owns the experience on Roblox: never from a name (anyone can take a name), and never from
-- anything a screen says. Every single request is checked again here, whatever sent it.

local GroupService = game:GetService("GroupService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Guard = require(script.Parent.Parent.Guard)
local Bases = require(script.Parent.Bases)
local Data = require(script.Parent.Data)
local Codes = require(script.Parent.Codes)
local Court = require(script.Parent.Court)
local Holidays = require(script.Parent.Holidays)
local Party = require(script.Parent.Party)
local Pokes = require(script.Parent.Pokes)
local Risk = require(script.Parent.Risk)
local Season = require(script.Parent.Season)
local Shows = require(script.Parent.Shows)

local Owner = {}

local TOPIC = "Owner1"
local LONGEST_WORD = 90
local O = Config.Owner

---------------------------------------------------------------------------------------------------
-- Who
---------------------------------------------------------------------------------------------------
-- Whoever owns the experience on Roblox. A group's is its owner alone, never its other members.
local maker: number? = nil
Owner.maker = function(): number? -- (Replaced in tests.)
	if game.CreatorType == Enum.CreatorType.User then
		return if game.CreatorId > 0 then game.CreatorId else nil
	end
	local info: any = GroupService:GetGroupInfoAsync(game.CreatorId)
	return info and info.Owner and info.Owner.Id
end

function Owner.is(player: Player): boolean
	local id = player.UserId
	-- (In Studio, whoever has the place open can try the panel. IsStudio is never true in the live game.)
	return id == O.userId or (maker ~= nil and id == maker) or RunService:IsStudio()
end

local function nameOf(player: Player): string
	return if player.UserId == O.userId then O.name else player.DisplayName
end

---------------------------------------------------------------------------------------------------
-- Every server at once
---------------------------------------------------------------------------------------------------
-- What another server passes on. Only this game's own servers can send these; it's checked all the
-- same, by the same functions that check the owner's own.
local HEAR: { [string]: (m: any) -> () } = {}
function HEAR.party(m)
	Party.set(m.what, m.times, m.to)
end
function HEAR.drop(m)
	Party.drop(m.rarity)
end
local function everyone(rarity: unknown): number
	local n = 0
	if type(rarity) == "string" and Config.Rarities[rarity] then
		for _, player in Bases.players() do
			Bases.give(player, rarity)
			Bases.show(player, "gift", { from = O.name, cocoon = rarity })
			n += 1
		end
	end
	return n
end
function HEAR.gift(m)
	everyone(m.rarity)
end
function HEAR.say(m)
	if type(m.text) == "string" and type(m.name) == "string" then
		Bases.news({ kind = "say", text = string.sub(m.text, 1, 400), name = string.sub(m.name, 1, 60) })
	end
end
function HEAR.show(m)
	Shows.begin(m.id, m.at, m.seed)
end
function HEAR.showStop()
	Shows.stop()
end
function HEAR.holidays(m)
	Holidays.set(m.value == true)
end
function HEAR.poke(m)
	Pokes.go(m.id, m.seed, m.who)
end
function HEAR.codes()
	Codes.refresh()
end
-- Vespera's event. (Each checked here, so another server's word is checked as well as the owner's.)
local GATE: { [string]: (m: any) -> boolean } = {}
function GATE.open(m)
	local long = Guard.number(m.minutes, 1, Config.Vespera.forcedMost)
	if long then
		Court.open(long)
	end
	return long ~= nil
end
function GATE.shut()
	Court.shut()
	return true
end
function GATE.clock()
	Court.reset()
	return true
end
function GATE.next(m)
	if type(m.level) ~= "string" or not Config.Vespera.levels[m.level] or type(m.double) ~= "boolean" then
		return false
	end
	Court.next(m.level, m.double)
	return true
end
function GATE.tell()
	Court.announce()
	return true
end
function GATE.stop()
	return Court.stop()
end
function HEAR.vespera(m)
	local do_ = if Config.Vespera.on and type(m.what) == "string" then GATE[m.what] else nil
	if do_ then
		do_(m)
	end
end

local function spread(m: { [string]: any }): boolean
	m.from = game.JobId
	return (pcall(function()
		MessagingService:PublishAsync(TOPIC, m)
	end))
end

-- Here, and everywhere else too if asked.
local function act(m: { [string]: any }, all: boolean): (boolean, string)
	HEAR[m.act](m)
	if all then
		return spread(m), "Done here, but Roblox didn't pass it on to the other servers."
	end
	return true, ""
end

---------------------------------------------------------------------------------------------------
-- Powers: only in the lobby and the bases, never in a round
---------------------------------------------------------------------------------------------------
type Powers = { fly: boolean, run: number, jump: number, size: number, hidden: boolean, aura: string }
local powers: { [Player]: Powers } = {}
local CHOICES: { [string]: { any } } = {
	fly = { false, true },
	hidden = { false, true },
	run = { 1, 2, 4 },
	jump = { 1, 2, 4 },
	size = { 0.5, 1, 2, 4 },
	aura = { "Off", "Storm", "Ice", "Fire", "Cosmic", "Royal" },
}

local function plain(): Powers
	return { fly = false, run = 1, jump = 1, size = 1, hidden = false, aura = "Off" }
end
-- (An aura's only for the look of it: with nothing else on, they move like anybody.)
local function moves(p: Powers): boolean
	return p.fly or p.hidden or p.run ~= 1 or p.jump ~= 1 or p.size ~= 1
end
local function isPlain(p: Powers): boolean
	return p.aura == "Off" and not p.fly and not p.hidden and p.run == 1 and p.jump == 1 and p.size == 1
end

local function hide(character: Model, on: boolean)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			local thing: any = d
			local was = d:GetAttribute("Was")
			if on then
				if was == nil then
					d:SetAttribute("Was", thing.Transparency)
				end
				thing.Transparency = 1
			elseif type(was) == "number" then
				thing.Transparency = was
				d:SetAttribute("Was", nil)
			end
		end
	end
end

local JUMP = 7.2 -- studs: Roblox's own
local function wear(player: Player)
	local p = powers[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not p or not character then
		return
	end
	local home = player:GetAttribute("Place") == "home"
	if not home then
		-- (Up the elevator: back to being like everyone else.)
		p = plain()
		powers[player] = nil
	end
	player:SetAttribute("Fly", if p.fly then true else nil)
	player:SetAttribute("Hidden", if p.hidden then true else nil)
	player:SetAttribute("BigAura", if p.aura ~= "Off" then p.aura else nil)
	Bases.free(player, home and moves(p))
	Pokes.wear(player) -- (never two sizes at once: their own goes first)
	pcall(function()
		character:ScaleTo(p.size)
	end)
	hide(character, p.hidden)
	if humanoid then
		humanoid.UseJumpPower = false
		humanoid.JumpHeight = JUMP * p.jump
		if home then
			humanoid.WalkSpeed = Bases.pace(player) * p.run
		end
	end
end

---------------------------------------------------------------------------------------------------
-- What the owner can ask for
---------------------------------------------------------------------------------------------------
local ACT: { [string]: (player: Player, about: any) -> (boolean, string) } = {}
local banned: { { id: number, name: string } } = {} -- from this server, to undo a mistake

local function minutes(v: unknown): number?
	return Guard.number(v, 1, Party.LONGEST / 60)
end

function ACT.look()
	return true, ""
end

function ACT.party(_player, about)
	local on = about.times ~= 1
	local for_ = if on then minutes(about.minutes) else 1
	if not for_ then
		return false, "How long for?"
	end
	local to = Workspace:GetServerTimeNow() + for_ * 60
	local list = (Party.TIMES :: any)[about.what]
	if not list or (on and not table.find(list, about.times)) then
		return false, "That can't be done."
	end
	local ok, why = act({ act = "party", what = about.what, times = about.times, to = to }, about.all == true)
	return ok, if ok then (if on then "It's on!" else "It's off.") else why
end

function ACT.drop(_player, about)
	if type(about.rarity) ~= "string" or not Config.Rarities[about.rarity] then
		return false, "Pick a cocoon first."
	elseif Party.waiting() >= 5 then
		return false, "Five are waiting already."
	end
	local ok, why = act({ act = "drop", rarity = about.rarity }, about.all == true)
	return ok, if ok then "It'll be in the next round." else why
end

-- One of the shows, now or in a while. Every server works out the same one from its seed.
function ACT.show(_player, about)
	if type(about.id) ~= "string" or not Config.Shows.List[about.id] then
		return false, "Pick a show first."
	elseif not table.find(Config.Shows.waits, about.wait) then
		return false, "Start it when?"
	elseif Shows.on() then
		return false, "One's on already. Stop it first."
	end
	local at, seed = Workspace:GetServerTimeNow() + about.wait + (if about.all == true then 2.5 else 1), math.random(1, 1e7)
	local ok, why = act({ act = "show", id = about.id, at = at, seed = seed }, about.all == true)
	if about.all == true then
		Shows.remember(about.id, at, seed)
	end
	return ok, if ok then (if about.wait > 0 then "Everyone's been told. It starts by itself." else "Here we go!") else why
end
function ACT.showStop(_player, about)
	local on = Shows.on()
	local ok, why = act({ act = "showStop" }, about.all == true)
	Shows.forget()
	return ok, if not on then "Nothing was on here." elseif ok then "Stopped." else why
end

-- Whether a holiday's own show starts by itself on the day (Services/Holidays): `value` is true or false.
function ACT.holidays(_player, about)
	if type(about.value) ~= "boolean" then
		return false, "That can't be done."
	end
	local ok, why = act({ act = "holidays", value = about.value }, about.all == true)
	return ok, if ok then (if about.value then "Holidays start by themselves." else "Only you start them now.") else why
end

-- One tap: something big happens to everybody, there and then.
function ACT.poke(player, about)
	if type(about.id) ~= "string" or not Config.Shows.Pokes[about.id] then
		return false, "That can't be done."
	elseif not Pokes.ready(about.id) then
		return false, "It's only just gone off."
	end
	return act({ act = "poke", id = about.id, seed = math.random(1, 1e7), who = player.UserId }, about.all == true)
end

local SAID = {
	open = "The gate is open!",
	shut = "Shut until it's next due.",
	clock = "Back to normal: every day at 3 AM.",
	next = "That's the next battle.",
	tell = "Everyone's been told.",
	stop = "Stopped. Everyone's on their way home.",
}
function ACT.vespera(_player, about)
	local what = about.what
	if not Config.Vespera.on then
		return false, "The event is switched off."
	elseif type(what) ~= "string" or not GATE[what] then
		return false, "That can't be done."
	end
	-- (Here first, to hear if it couldn't be done. Stopping a battle is only ever this server's.)
	if not GATE[what](about) then
		return false, if what == "stop" then "No battle is on." else "That can't be done."
	end
	if about.all == true and what ~= "stop" then
		if not spread({ act = "vespera", what = what, minutes = about.minutes, level = about.level, double = about.double }) then
			return false, "Done here, but Roblox didn't pass it on to the other servers."
		end
	end
	return true, (SAID :: any)[what]
end

function ACT.everyone(_player, about)
	if type(about.rarity) ~= "string" or not Config.Rarities[about.rarity] then
		return false, "Pick a cocoon first."
	end
	local ok, why = act({ act = "gift", rarity = about.rarity }, about.all == true)
	return ok, if ok then "Everyone has one." else why
end

-- What was typed goes through Roblox's filter before anyone sees it. If it can't be checked, it
-- isn't shown.
function ACT.say(player, about)
	local text = if type(about.text) == "string" then string.match(about.text, "^%s*(.-)%s*$") else nil
	if not text or text == "" then
		return false, "Type something first."
	elseif utf8.len(text) == nil or (utf8.len(text) :: number) > LONGEST_WORD then
		return false, "That's too long."
	end
	local ok, safe = pcall(function()
		local r: any = TextService:FilterStringAsync(text, player.UserId)
		return r:GetNonChatStringForBroadcastAsync()
	end)
	if not ok or type(safe) ~= "string" then
		return false, "Roblox couldn't check the words. Try again."
	elseif not string.find(safe, "[^#%s]") then
		return false, "Roblox's filter took all of it out."
	end
	local sent, why = act({ act = "say", text = safe, name = nameOf(player) }, about.all == true)
	return sent, if sent then "Said." else why
end

function ACT.season(_player, about)
	if about.id ~= nil and (type(about.id) ~= "string" or not Seasons.byId[about.id]) then
		return false, "There's no such season."
	end
	Season.force(about.id)
	return true, if about.id then Seasons.byId[about.id].name .. " is on, on this server." else "Back to the real date."
end

function ACT.code(_player, about)
	local days = Guard.number(about.days, 1, 365)
	local def = {
		money = Guard.number(about.money, 1, Codes.MONEY),
		cocoon = Guard.name(about.cocoon),
		most = Guard.number(about.most, 1, 1e6),
		ends = if days then Workspace:GetServerTimeNow() + days * 86400 else nil,
	}
	local ok, why = Codes.set(about.name, def)
	if ok then
		spread({ act = "codes" })
	end
	return ok, why
end
function ACT.endCode(_player, about)
	local ok, why = Codes.set(about.name, nil)
	if ok then
		spread({ act = "codes" })
	end
	return ok, why
end

function ACT.power(player, about)
	local choices = if type(about.what) == "string" then CHOICES[about.what] else nil
	if not choices or table.find(choices, about.value) == nil then
		return false, "That can't be done."
	elseif player:GetAttribute("Place") ~= "home" or Bases.busy(player) or Bases.leaving(player) then
		return false, "Powers only work at home and on the island."
	end
	local p = powers[player] or plain();
	(p :: any)[about.what] = about.value
	powers[player] = p
	wear(player)
	if isPlain(p) then
		powers[player] = nil
	end
	return true, ""
end

-- The start of the game again, on a pretend save, the next time they join.
function ACT.fresh(player, about)
	if type(about.value) ~= "boolean" then
		return false, "That can't be done."
	end
	return Data.asNew(player, about.value), "Your save isn't open just now."
end

-- Somebody on this server, by their UserId. Owners can't be moved, frozen or thrown out.
local function other(about: any): Player?
	local id = about.id
	return if type(id) == "number" and id == id then Players:GetPlayerByUserId(id) else nil
end

function ACT.goTo(player, about)
	local who = other(about)
	local at = who and Bases.feet(who)
	if not who or who == player or not at or who:GetAttribute("Place") ~= "home" then
		return false, "They're in a round just now."
	end
	return Bases.put(player, at + Vector3.new(4, 1, 0)), "You have to be at home for that."
end
function ACT.bring(player, about)
	local who = other(about)
	local at = Bases.feet(player)
	if not who or who == player or not at or player:GetAttribute("Place") ~= "home" then
		return false, "That can't be done just now."
	end
	return Bases.put(who, at + Vector3.new(4, 1, 0)), "They're in a round just now."
end
function ACT.freeze(_player, about)
	local who = other(about)
	if not who or Owner.is(who) then
		return false, "You can't freeze them."
	end
	local on = not Bases.frozen(who)
	if not Bases.freeze(who, on) then
		return false, "They're in a round just now."
	end
	return true, who.DisplayName .. (if on then " is frozen." else " can move again.")
end
function ACT.give(player, about)
	local who = other(about)
	if not who or not Bases.saveOf(who) then
		return false, "They've gone."
	end
	local money = Guard.number(about.money, 1, 1e9)
	if money then
		Bases.pay(who, math.floor(money))
		Bases.show(who, "gift", { from = nameOf(player), money = math.floor(money) })
	elseif type(about.rarity) == "string" and Config.Rarities[about.rarity] then
		Bases.give(who, about.rarity)
		Bases.show(who, "gift", { from = nameOf(player), cocoon = about.rarity })
	else
		return false, "Pick a cocoon first."
	end
	return true, who.DisplayName .. " has it."
end
function ACT.kick(_player, about)
	local who = other(about)
	if not who or Owner.is(who) then
		return false, "You can't do that to them."
	end
	who:Kick("The owner asked you to leave this server. You can join another one.")
	return true, who.DisplayName .. " has gone."
end
-- Roblox's own ban: from every server of this game, and their other accounts with it.
function ACT.ban(player, about)
	local who = other(about)
	local days = about.days
	if not who or Owner.is(who) then
		return false, "You can't do that to them."
	elseif days ~= 1 and days ~= 7 and days ~= -1 then
		return false, "How long for?"
	end
	local id, name = who.UserId, who.DisplayName
	local ok = pcall(function()
		(Players :: any):BanAsync({
			UserIds = { id },
			ApplyToUniverse = true,
			Duration = if days == -1 then -1 else days * 86400,
			DisplayReason = "You broke this game's rules.",
			PrivateReason = "Banned from the owner's panel by " .. player.Name,
		})
	end)
	if not ok then
		return false, "Roblox couldn't do it. Try again."
	end
	table.insert(banned, 1, { id = id, name = name })
	return true, name .. " is banned" .. (if days == -1 then "." elseif days == 1 then " for a day." else " for a week.")
end
function ACT.unban(_player, about)
	for k, b in banned do
		if b.id == about.id then
			local ok = pcall(function()
				(Players :: any):UnbanAsync({ UserIds = { b.id }, ApplyToUniverse = true })
			end)
			if ok then
				table.remove(banned, k)
			end
			return ok, if ok then b.name .. " can come back." else "Roblox couldn't do it. Try again."
		end
	end
	return false, "They aren't on the list."
end

---------------------------------------------------------------------------------------------------
-- What the panel shows
---------------------------------------------------------------------------------------------------
local function state(player: Player): { [string]: any }
	local people = {}
	for _, p in Players:GetPlayers() do
		local save = Bases.saveOf(p)
		if save then
			local odd = 0
			for _, n in Guard.notes(p) do
				odd += n
			end
			table.insert(people, {
				id = p.UserId,
				name = p.DisplayName,
				user = p.Name,
				money = save.money,
				won = save.won,
				place = p:GetAttribute("Place"),
				frozen = Bases.frozen(p),
				odd = odd,
				buying = Risk.level(save, Workspace:GetServerTimeNow()), -- (never which countries: only that it looks odd)
				owner = Owner.is(p),
				me = p == player,
			})
		end
	end
	table.sort(people, function(a, b)
		return a.id < b.id
	end)
	local now = Workspace:GetServerTimeNow()
	local codes = {}
	for _, c in Codes.all() do
		table.insert(codes, { code = c.code, money = c.def.money, cocoon = c.def.cocoon, most = c.def.most, left = if c.def.ends then c.def.ends - now else nil, own = c.own })
	end
	return { people = people, codes = codes, powers = powers[player] or plain(), fresh = Data.isNext(player), trying = Data.trying(player), forced = Season.isForced(), drops = Party.waiting(), holidays = Holidays.on(), banned = banned }
end

local working: { [Player]: boolean } = {}
local function ask(player: Player, about: unknown)
	if not Owner.is(player) then
		Guard.note(player, "owner", os.clock()) -- (nobody else has a button that sends this)
		return
	end
	local what = if type(about) == "table" then (about :: any).act else nil
	local do_ = if type(what) == "string" then ACT[what] else nil
	if not do_ or working[player] then
		return
	end
	working[player] = true
	local ran, ok, text = pcall(do_, player, about)
	working[player] = nil
	if not ran then
		warn("[Owner] " .. tostring(ok))
		ok, text = false, "Something went wrong."
	end
	if what ~= "look" then
		print(string.format("[Owner] %s: %s (%s)", player.Name, what :: string, if ok then "done" else tostring(text)))
	end
	Bases.show(player, "owner", { ok = ok, text = if ok and (what == "goTo" or what == "bring") then "" else text, state = state(player) })
end

---------------------------------------------------------------------------------------------------
local function arrived(player: Player)
	if Owner.is(player) then
		player:SetAttribute("Owner", nameOf(player))
		if not RunService:IsStudio() then
			Bases.news({ kind = "here", who = player.UserId, name = nameOf(player) })
		end
	end
end

local wait_ = 0
function Owner.step(dt: number)
	-- (Who owns the experience can change; and Roblox may not have answered yet.)
	wait_ -= dt
	if wait_ <= 0 then
		wait_ = if maker then 300 else 20
		task.spawn(function()
			local ok, id = pcall(Owner.maker)
			if ok then
				maker = id
				for _, player in Players:GetPlayers() do
					player:SetAttribute("Owner", if Owner.is(player) then nameOf(player) else nil)
				end
			end
		end)
	end
end

function Owner.start()
	Bases.more.owner = ask
	Pokes.big = function(player: Player): boolean
		local p = powers[player]
		return p ~= nil and p.size ~= 1
	end
	Pokes.onPace = wear
	local function watch(player: Player)
		arrived(player)
		player:GetAttributeChangedSignal("Place"):Connect(function()
			wear(player)
		end)
		player.CharacterAdded:Connect(function()
			-- (A new body has none of them.)
			if powers[player] then
				powers[player] = nil
				player:SetAttribute("Fly", nil)
				player:SetAttribute("Hidden", nil)
				player:SetAttribute("BigAura", nil)
				Bases.free(player, false)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		powers[player], working[player] = nil, nil
	end)
	task.spawn(function()
		pcall(function()
			MessagingService:SubscribeAsync(TOPIC, function(message: any)
				local m = message and message.Data
				local hear = if type(m) == "table" and type(m.act) == "string" then HEAR[m.act] else nil
				if hear and m.from ~= game.JobId then
					hear(m)
				end
			end)
		end)
	end)
end

return Owner
