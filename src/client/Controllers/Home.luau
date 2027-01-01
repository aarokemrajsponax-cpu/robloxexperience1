--!strict
-- The player's side of home: what the server last said about them, what they're standing next to,
-- the menus, a cocoon opening, the elevator doors, and the arrow that shows a new player round.

local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Awards = require(ReplicatedStorage.Shared.Awards)
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local First = require(ReplicatedStorage.Shared.First)
local Net = require(ReplicatedStorage.Shared.Net)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Party = require(ReplicatedStorage.Shared.Party)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Products = require(ReplicatedStorage.Shared.Products)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Shows = require(ReplicatedStorage.Shared.Shows)
local Short = require(ReplicatedStorage.Shared.Short)
local Steady = require(ReplicatedStorage.Shared.Steady)
local Storm = require(ReplicatedStorage.Shared.Storm)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Music = require(script.Parent.Parent.Fx.Music)
local PokeKit = require(script.Parent.Parent.Fx.PokeKit)
local Skies = require(script.Parent.Parent.Fx.Skies)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Calendar = require(script.Parent.Parent.UI.Calendar)
local Cue = require(script.Parent.Parent.UI.Cue)
local Doors = require(script.Parent.Parent.UI.Doors)
local Herald = require(script.Parent.Parent.UI.Herald)
local Billing = require(script.Parent.Parent.UI.Billing)
local Dress = require(script.Parent.Parent.UI.Dress)
local GateMenu = require(script.Parent.Parent.UI.GateMenu)
local LuckMenu = require(script.Parent.Parent.UI.LuckMenu)
local Domain = require(ReplicatedStorage.Shared.Domain)
local Goals = require(ReplicatedStorage.Shared.Goals)
local Ideas = require(ReplicatedStorage.Shared.Ideas)
local Mind = require(ReplicatedStorage.Shared.Mind)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Road = require(ReplicatedStorage.Shared.Road)
local Try = require(ReplicatedStorage.Shared.Try)
local Runaway = require(ReplicatedStorage.Shared.Runaway)
local Goodbye = require(script.Parent.Parent.UI.Goodbye)
local Buy = require(script.Parent.Parent.UI.Buy)
local HomeHud = require(script.Parent.Parent.UI.HomeHud)
local Hud = require(script.Parent.Parent.UI.Hud)
local Menus = require(script.Parent.Parent.UI.Menus)
local OwnerPanel = require(script.Parent.Parent.UI.OwnerPanel)
local Panel = require(script.Parent.Parent.UI.Panel)
local Pointer = require(script.Parent.Parent.UI.Pointer)
local Surround = require(script.Parent.Parent.UI.Surround)
local Talk = require(script.Parent.Parent.UI.Talk)
local Toasts = require(script.Parent.Parent.UI.Toasts)
local BuddyView = require(script.Parent.Parent.Views.BuddyView)
local Cheer = require(script.Parent.Cheer)
local SidekickView = require(script.Parent.Parent.Views.SidekickView)
local CocoonView = require(script.Parent.Parent.Views.CocoonView)
local RunawayView = require(script.Parent.Parent.Views.RunawayView)
local Butterflies = require(script.Parent.Parent.Views.Butterflies)
local CrownTag = require(script.Parent.Parent.Views.CrownTag)
local DomainView = require(script.Parent.Parent.Views.DomainView)
local OrinView = require(script.Parent.Parent.Views.OrinView)
local Look = require(script.Parent.Parent.UI.Look)
local HomeView = require(script.Parent.Parent.Views.HomeView)
local Holo = require(script.Parent.Parent.Views.Holo)
local LobbyView = require(script.Parent.Parent.Views.LobbyView)
local PetView = require(script.Parent.Parent.Views.PetView)
local PokeView = require(script.Parent.Parent.Views.PokeView)
local PrizeView = require(script.Parent.Parent.Views.PrizeView)
local RarestView = require(script.Parent.Parent.Views.RarestView)
local HuntView = require(script.Parent.Parent.Views.HuntView)
local ShowView = require(script.Parent.Parent.Views.ShowView)
local StyleView = require(script.Parent.Parent.Views.StyleView)
local AuraView = require(script.Parent.Parent.Views.AuraView)
local Afar = require(script.Parent.Parent.Views.Afar)
local Strikes = require(script.Parent.Parent.Fx.Strikes)
local Push = require(ReplicatedStorage.Shared.Push)
local Trail = require(script.Parent.Parent.Views.Trail)
local Weather = require(script.Parent.Parent.Views.Weather)
local Handset = require(script.Parent.Parent.Phone.Handset)
local Bandit = require(script.Parent.Bandit)
local Body = require(script.Parent.Body)
local Court = require(script.Parent.Court)
local Flight = require(script.Parent.Flight)
local Orin = require(script.Parent.Orin)
local Tour = require(script.Parent.Tour)
local Poses = require(script.Parent.Poses)
local Practice = require(script.Parent.Practice)
local Reveal = require(script.Parent.Reveal)
local Sense = require(script.Parent.Sense)
local ShowAway = require(script.Parent.ShowAway)
local SeeYou = require(script.Parent.SeeYou)
local ShowScene = require(script.Parent.ShowScene)

local player = Players.LocalPlayer
local Home = {}

type You = { base: number, at: number, income: number, padMost: number, boost: number?, save: any }
local you: You? = nil
local here: { act: () -> (), title: string, price: number?, note: string?, ready: boolean, rush: string?, own: boolean?, luck: string?, nest: number?, train: string? }? = nil
local alert = false
local staying = false -- in for another round
local began = os.clock()
local arrived = false
local landed, told = false, false -- the world's here; and the server knows, so they can walk
local SLOWEST = 110 -- seconds a save can take to open; the server has said so by then if it won't
local looked = 0
local showMe: string? = nil -- what they've asked to be shown the way to (GO, on the line that says what's next, or Orin's "Show me"): "nest", "pad", "gate", a machine, or something to see (Plot.Sights)
local showAt = 0 -- and when
local SHOWN = 60 -- seconds the arrows to it stay
local FIVE = "ALL FIVE STARS!"
local go: (() -> ())? = nil -- what GO does just now
local pressing: string? = nil -- the button on the screen that does what's next, for somebody new: "Use" or "Play"
local rang: { [string]: boolean } = {} -- cocoons already announced as ready
local free = false -- to have the phone out (Home.phone)
local OFFER = 45 -- seconds a free try is on the goal line for, once a visit
local offeredAt: number? = nil
local spare = false -- they've five pets to trade up (worked out when their things change: it's too slow for every frame)

Home.TRAINS = { speed = "speed", strength = "strength", power = "hitting power", grip = "grip" } :: { [string]: string }

local function ask(what: string, about: any?)
	Net.event("Ask"):FireServer(what, about)
end
Menus.ask = ask
GateMenu.ask = ask
Court.ask = ask
Handset.ask = ask
Handset.save = function(): any
	return if you then you.save else nil
end
Handset.calm = function(): boolean
	return Effects.calm
end
Handset.onOpen = function()
	Panel.close(true)
end

function Home.atHome(): boolean
	local place = player:GetAttribute("Place")
	return place ~= "arena" and place ~= "domain"
end
function Home.you(): You?
	return you
end

local function rootOf(): BasePart?
	local character = player.Character
	local r = character and character:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end
local function training(): boolean
	local character = player.Character
	return character ~= nil and character:GetAttribute("Training") ~= nil
end

local function coin(parent: Instance)
	Hud.icon(parent, "Coin")
end

local function apply(s: any)
	Music.group.Volume = s.music
	Sounds.group.Volume = s.sounds
	Effects.calm = s.calm
	Cue.calm, Trail.calm, Practice.calm, Surround.calm = s.calm, s.calm, s.calm, s.calm
	AuraView.calm = s.calm
	Billing.calm = s.calm
	StyleView.calm = s.calm
	PetView.calm = s.calm
	CocoonView.calm = s.calm
	Weather.calm = s.calm
	DomainView.calm = s.calm
	Butterflies.calm = s.calm
	OrinView.calm = s.calm
	Pointer.calm = s.calm
	Holo.calm = s.calm
	Dress.calm = s.calm
	Goodbye.calm = s.calm
	Buy.calm, Talk.calm = s.calm, s.calm
end
Menus.onSetting = apply

-- What there is to see on the island, and which of it they've been to this time.
local SIGHT: { [string]: Plot.Sight } = {}
for _, sight in Plot.Sights do
	SIGHT[sight.id] = sight
end
local been: { [string]: boolean } = {}

-- Shown the way to something: from home, unless it's out on the island.
local function lead(what: string)
	showMe, showAt = what, os.clock()
	local root = rootOf()
	if what ~= "gate" and not SIGHT[what] and you and root and (root.CFrame.Position - Plot.frame(you.base) * Vector3.new(0, 0, -44)).Magnitude > 60 then
		Home.toBase()
	end
end

-- Something they've done for the first time, that only their own screen sees (Shared/Ideas).
local function noted(name: string)
	if you and you.save.orin[name] ~= true then
		you.save.orin[name] = true
		ask("orin", name)
	end
end

-- Out and about: whatever they've come up to, they've seen. (And having been out at all is worth remembering: he
-- needn't tell them there's an island.)
local function sightsee(at: Vector3)
	for id, sight in SIGHT do
		if not been[id] and Vector3.new(at.X - sight.at.X, 0, at.Z - sight.at.Z).Magnitude < sight.near then
			been[id] = true
			noted("explore")
		end
	end
end

-- Something about how they like to play that only this screen can see (Shared/Mind): noted here, and on the
-- server, the same way.
local function saw(what: string, id: string?)
	local y = you
	if y and y.save.mind then
		Mind.heard(y.save.mind, y.save.rides, what, id)
		ask("saw", { what = what, id = id })
	end
end

-- (And only the once each time they're home: it's what they do from one visit to the next that says something.)
local noticed: { [string]: number } = {}
local function once(what: string, which: string?)
	local y = you
	local key = what .. (which or "")
	if y and noticed[key] ~= y.save.rides then
		noticed[key] = y.save.rides
		saw(what)
	end
end

-- Still on their first few minutes: everything that isn't about getting to a battle waits (Shared/First).
local function fresh(): boolean
	return you == nil or First.fresh(you.save)
end
-- Whether one of the buttons is any use to them yet.
local function has(name: string): boolean
	-- (Their first ride up has already counted while the doors are still closing: nothing pops up behind them.)
	return you ~= nil and First.shows(you.save, name) and not (name == "Shop" and you.save.rides == 1 and Doors.shutting())
end

local eager = false -- PLAY, pressed in the middle of a workout: up they go as soon as it's over
local function play()
	eager = training()
	if eager then
		Toasts.show("Right after this workout!", Palette.Lime)
	elseif you and not First.locked(you.save) and not Practice.on() and not Doors.shutting() then
		Panel.close()
		ask("ride")
	end
end

Calendar.onCode = function(code: string)
	if string.find(code, "%w") then
		ask("code", code)
	else
		Sounds.play("nope")
		Calendar.say({ ok = false, text = "Type a code in the box first!" })
		Menus.draw()
	end
end

-- Roblox's own invite screen (it's not there for everyone: some accounts can't send them).
local function invite()
	task.spawn(function()
		local ok, can = pcall(function()
			return (SocialService :: any):CanSendGameInviteAsync(player)
		end)
		if ok and can then
			pcall(function()
				SocialService:PromptGameInvite(player)
			end)
		else
			Toasts.show("Friends who join you make you both 20% more money", Palette.Mint)
		end
	end)
end
Court.invite = invite
-- (Can they? Orin only suggests what they can do.)
local inviting = false
local function invites()
	local ok, can = pcall(function()
		return (SocialService :: any):CanSendGameInviteAsync(player)
	end)
	inviting = ok and can == true
end

-- A message from Roblox once their pets have earned a while, for whoever wants one. The button's there
-- only if the game can send it and Roblox would ask this player (13 and over, and not asked lately); its
-- own window does the asking.
-- "Show me": straight to whatever Orin has just suggested.
local function take(to: Ideas.Go)
	if to.menu then
		Menus.open(to.menu)
		if to.tab then
			Menus.tab(to.tab)
			if to.tab == "Book" then
				noted("book")
			end
		end
		if to.pick then
			local uid = tonumber(string.match(to.pick, "^#(%d+)$"))
			if uid then
				Menus.pick(uid)
			else
				Menus.choose(to.pick)
			end
		end
		if to.inside then
			Tour.point(to.menu, to.at, to.inside)
		end
	elseif to.walk then
		lead(to.walk)
	elseif to.phone then
		Handset.open(to.phone)
		if to.phone == "Cuddle" then
			noted("cuddle")
		end
	elseif to.invite then
		noted("friend")
		invite()
	elseif to.play then
		play()
	end
end

local function reminds()
	local ok, can = pcall(function()
		return ExperienceNotificationService:CanPromptOptInAsync()
	end)
	Menus.reminds = ok and can == true and Workspace:GetAttribute("Remind") == true
	Menus.draw(true)
end
Menus.onRemind = function()
	Menus.reminds = false
	task.spawn(function()
		pcall(function()
			ExperienceNotificationService:PromptOptIn()
		end)
	end)
end
if Workspace:GetAttribute("Remind") then
	task.spawn(reminds)
	ExperienceNotificationService.OptInPromptClosed:Connect(function()
		ask("remind")
		Menus.draw(true)
	end)
end

-- What something costs this player, from Roblox (asked once).
local prices: { [number]: number } = {}
local wanted: { [number]: boolean } = {}
local priced = false -- some have come, and the menu's about to be drawn again with them (all of them at once)
Menus.rush = function(): boolean
	return player:GetAttribute("Rush") == true
end
Menus.robux = function(product: number): number?
	if not prices[product] and not wanted[product] then
		wanted[product] = true
		task.spawn(function()
			local ok, info = pcall(function()
				return (MarketplaceService :: any):GetProductInfoAsync(product, Enum.InfoType.Product)
			end)
			if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
				prices[product] = info.PriceInRobux
			else
				task.delay(10, function()
					wanted[product] = nil
				end)
			end
			if not priced then
				priced = true
				task.delay(0.1, function()
					priced = false
					Menus.draw()
				end)
			end
		end)
	end
	return prices[product]
end

local pressed: string? = nil
OwnerPanel.me = { who = player.UserId, name = player.DisplayName }
OwnerPanel.ask = function(about: { [string]: any })
	pressed = if about.act ~= "look" then about.act else pressed
	-- (Something to watch: the panel's out of the way of it.)
	if (about.act == "show" and about.wait == 0) or (about.act == "vespera" and about.what == "open") then
		Panel.close()
	end
	ask("owner", about)
end
OwnerPanel.redraw = function()
	Menus.draw()
end

HomeHud.onNew = function()
	Sounds.play("notice")
end
HomeHud.onButton = function(name: string)
	Body.press(true)
	if name == "Play" then
		play()
	elseif name == "Skip" then
		ask("skip")
		Orin.skip()
		Cheer.skip()
	elseif name == "Go" then
		if go and not training() and not Doors.shutting() then
			go()
		end
	elseif name == "Use" then
		Home.use()
	elseif name == "Base" then
		Home.toBase()
	elseif name == "Rush" then
		if you and not training() then
			ask(if you.save.rush > 0 then "rush" else "buy", if you.save.rush > 0 then nil else "Hatch")
		end
	elseif name == "Luck" then
		if here and here.nest and not training() then
			Menus.luck(here.nest)
		end
	elseif name == "Phone" then
		once("phone")
		Handset.open()
	elseif name == "Friends" then
		invite()
	elseif name == "Owner" then
		if player:GetAttribute("Owner") ~= nil then
			ask("owner", { act = "look" })
			Menus.open("Owner")
		end
	else
		if name == "Pets" then
			alert = false
		end
		if not Tour.on() and not Orin.suggesting() then
			once("looked", name) -- (nobody told them to)
		end
		Menus.open(name)
	end
end

function Home.use()
	if here and here.ready and not Panel.current() and not Reveal.running() and Home.atHome() then
		Body.press(true)
		here.act()
	elseif here and not here.ready then
		Body.press(false)
		Sounds.play("nope")
	elseif not here then
		Body.press(false)
	end
end

-- What's next on the Cocoon Road, and how many steps off. nil: walked to the end, or still learning.
local function road(y: You): (Road.Stop?, number, string)
	local steps = Road.steps(y.save.walk, Workspace:GetServerTimeNow())
	local stop = Road.next(steps)
	if not stop then
		return nil, steps, ""
	end
	return stop, steps, if stop.cocoon then stop.cocoon .. " cocoon" else Short.money(Road.pay(stop, y.income or 0))
end

-- And how many of the pets in the cocoon they've won they haven't found. (Not for a season's or an event's: what's
-- in those isn't always the same.)
function Home.fresh(wins: { { rarity: string, mine: boolean? } }): { rarity: string, new: number, all: number }?
	local y = you
	for _, w in wins do
		if y and w.mine and table.find(Economy.RARITIES, w.rarity) then
			local have, all = Economy.set(y.save.found, w.rarity)
			return { rarity = w.rarity, new = all - have, all = all }
		end
	end
	return nil
end

-- For a round's results: how far it is to what's next on the road; or once that's been walked, the one of the
-- day's goals nearest to done, or their next rank with their weapon if that's nearer.
function Home.toward(): { line: string, icon: string, did: number, most: number, pay: string, cocoon: string? }?
	local y = you
	if not y then
		return nil
	end
	local stop, steps, what = road(y)
	if stop then
		return { line = "Cocoon Road: " .. what, icon = "Gift", did = steps, most = stop.at, pay = "", cocoon = stop.cocoon }
	end
	local best, far = nil, -1
	local now = Workspace:GetServerTimeNow()
	-- (With the three done, the one after them. And the next rank with the weapon they've in hand.)
	local over = Goals.over(y.save.goals, now)
	local list: { Goals.Goal } = if over then { Goals.more(y.save.more, player.UserId) } else Goals.list(y.save.goals, player.UserId, now)
	local arms = y.save.weapon
	local points = y.save.mastery[arms] or 0
	local rank, share = Mastery.next(points)
	if rank and share > 0 then
		far = share
		best = { line = Config.Weapons[arms].name .. ": " .. rank.name .. " rank", icon = arms, did = points, most = rank.at, pay = Short.money(math.max(Config.Goals.least, (y.income or 0) * Config.Mastery.pay)) }
	end
	for _, g in list do
		if not g.paid and g.did / g.most > far then
			far = g.did / g.most
			best = { line = g.line, icon = g.icon, did = g.did, most = g.most, pay = Short.money(if over then Goals.morePay(y.income or 0) else Goals.pay(y.income or 0)) }
		end
	end
	return best
end

-- Straight back to your own base.
function Home.toBase()
	if you and Home.atHome() and not training() and not Doors.shutting() and not Reveal.running() then
		Panel.close()
		ask("base")
	end
end

-- What the fight screen's "Again" and "Home" do.
-- Uses one of the Extra Times they have.
function Home.extra()
	ask("extra")
end
function Home.again()
	if not staying then
		Body.again()
		ask("again")
	end
end
-- Who's up in the arena waiting for a round, and how long until it starts; or who's in one that still has
-- room (an empty place, or a computer player's).
function Home.waiting(serverNow: number): { n: number, of: number, left: number, on: boolean? }?
	local round = ReplicatedStorage:FindFirstChild("Round")
	local function of(name: string): number
		return tonumber(round and round:GetAttribute(name)) or 0
	end
	local phase, left = round and round:GetAttribute("Phase"), of("EndsAt") - serverNow
	if phase == "Break" and of("Ready") > 0 and left > 0 then
		return { n = of("Ready"), of = of("Here"), left = left }
	elseif (phase == "Look" or (phase == "Fight" and left > Config.Round.joinIn + 3)) and of("Players") > 0 and of("Players") < Config.Round.most then
		return { n = of("Players"), of = of("Here"), left = left, on = true }
	end
	return nil
end
function Home.leave()
	ask("home")
end
function Home.againText(): string?
	local y = you
	if staying or not y then
		return nil
	end
	local fare = Economy.ride(y.save.rides, y.save.money)
	return if fare == 0 then "Play again" else "Play again " .. Short.money(fare)
end

---------------------------------------------------------------------------------------------------
-- What the server says
---------------------------------------------------------------------------------------------------
local SHOW: { [string]: (e: any) -> () } = {}

function SHOW.hatched(e)
	local y = you
	if y then
		Panel.close(true)
		alert = alert or e.new
		if Bandit.given(e) then
			-- (Their first: it's over their head, and opens there in a moment.)
			HomeView.hide(tostring(e.uid), true)
			return
		end
		if e.first then
			Reveal.first(e, Plot.frame(y.base))
		else
			Reveal.start(e, Plot.frame(y.base))
		end
	end
end
function SHOW.numbered(e)
	Reveal.number(e.uid, e.no)
end
function SHOW.collected(e)
	local root = rootOf()
	if e.more then
		if root then
			Effects.word("+" .. Short.money(e.amount), root.CFrame.Position + Vector3.new(0, 4.5, 0), Palette.Lime, 26)
		end
		return
	end
	local flying = false
	if root then
		local at = root.CFrame.Position
		Effects.word("+" .. Short.money(e.amount), at + Vector3.new(0, 4.5, 0), Palette.Lime, 40)
		Effects.bits(at - Vector3.new(0, 2, 0), { Palette.Gold, Palette.Yellow }, if Effects.calm then 4 else math.clamp(math.floor(e.amount / 12), 5, 16), 20, 0.5, 0.8)
		local camera = Workspace.CurrentCamera
		if camera and not Effects.calm then
			local seen, on = camera:WorldToScreenPoint(at)
			if on then
				-- (Heard as they land, when the money starts to climb.)
				flying = HomeHud.coins(Vector2.new(seen.X, seen.Y), math.clamp(math.floor(e.amount / 20), 3, 10), function()
					Sounds.play("coins")
				end)
			end
		end
	end
	Sounds.play(if flying then "pop" else "coins")
end
function SHOW.trained(e)
	Sounds.play("upgrade")
	local name = Home.TRAINS[e.stat] or "strength"
	Toasts.show(string.format("%s is now level %d!", string.upper(string.sub(name, 1, 1)) .. string.sub(name, 2), e.level), Palette.Lime)
	if type(e.cocoon) == "string" then
		-- (Every tenth level.)
		Sounds.play("win")
		Toasts.show(Short.one(e.cocoon, true) .. " cocoon for level " .. e.level .. "!", Look.rarity(e.cocoon), function(box)
			Hud.eggIcon(box, e.cocoon)
		end)
	end
	local root = rootOf()
	if root then
		Effects.ring(root.CFrame.Position - Vector3.new(0, 2.4, 0), Palette.Lime, 14, 0.5)
		Effects.sparkle(root.CFrame.Position, Palette.Lime, 26, 18, 1)
	end
end
function SHOW.poor(e)
	Sounds.play("nope")
	Toasts.show("You need " .. Short.money(math.ceil(e.short)) .. " more", Palette.Red, coin)
end
function SHOW.petUp(e)
	Sounds.play("upgrade")
	local pet = Pets.byId[e.id]
	Toasts.show(string.format("%s is now level %d!", if pet then pet.name else "Your pet", e.level), Palette.Lime)
end
function SHOW.sold(e)
	Sounds.play("register")
	Toasts.show("+" .. Short.money(e.amount), Palette.Yellow, coin)
end
function SHOW.full(e)
	Sounds.play("nope")
	Toasts.show(string.format("%d pets is the most you can keep. Sell one first.", e.most), Palette.Red)
end
-- (Won a cocoon with no room left in the line for it: said, so it isn't just gone.)
function SHOW.crowded(e)
	Sounds.play("register")
	Toasts.show(string.format("Your line is full, so the %s cocoon was sold: +%s", e.cocoon, Short.money(e.amount)), Palette.Yellow, coin, 4)
end
function SHOW.goal(e)
	local about = Config.Goals.list[e.goal]
	if about then
		Sounds.play("coins")
		Toasts.show(string.format("%s: done! +%s", about.line, Short.money(e.amount)), Palette.Lime, coin, 3.5)
	end
end
function SHOW.goals(e)
	Herald.show({ title = "All three goals done!", line = Short.one(e.cocoon, true) .. " cocoon is at home. Extra goals are open now!", colour = Look.rarity(e.cocoon), cocoon = e.cocoon, sound = "fanfare", life = 4.5 })
end
-- One of the goals after the day's three; a rank with a weapon; a golden or starlit pet that's new to the book.
function SHOW.more(e)
	if e.cocoon then
		Herald.show({ title = "Extra goal done!", line = Short.one(e.cocoon, true) .. " cocoon and " .. Short.money(e.amount) .. ". Next: " .. e.next, colour = Look.rarity(e.cocoon), cocoon = e.cocoon, sound = "fanfare", life = 4.5 })
	else
		Sounds.play("coins")
		Toasts.show(string.format("%s: done! +%s", e.line, Short.money(e.amount)), Palette.Lime, coin, 3.5)
	end
end
function SHOW.mastery(e)
	local rank, weapon = Mastery.about(e.rank), Config.Weapons[e.weapon]
	if rank and weapon then
		Herald.show({ title = rank.name .. " with the " .. weapon.name .. "!", line = "+" .. Short.money(e.amount) .. ", and your pets earn " .. math.floor(Config.Mastery.lift * 100 + 0.5) .. "% more, for good.", colour = rank.colour, icon = e.weapon, sound = "fanfare", life = 5 })
	end
end
function SHOW.stamp(e)
	local finish = Config.Finishes[e.finish]
	if e.page then
		Herald.show({ first = true, title = "Every " .. e.page .. " pet, " .. string.lower(finish.name) .. "!", line = "You earn " .. math.floor(Config.Economy.setLift * 100 + 0.5) .. "% more, for good. +" .. Short.money(e.amount), colour = Look.rarity(e.page), cocoon = e.page, sound = "winBig", life = 6 })
	else
		Toasts.show(finish.name .. " " .. Pets.byId[e.id].name .. ": new in your Pet Book! +" .. Short.money(e.amount), Palette.Yellow, coin, 4)
	end
end
function SHOW.fused(e)
	Sounds.play("fanfare")
	Toasts.show(string.format("Three became one %s!", Pets.title(e.id, e.finish)), Palette.Yellow, nil, 4)
	Menus.pick(e.uid)
end
function SHOW.traded(e)
	Herald.show({ first = true, title = "Good trade!", line = Short.one(e.cocoon, true) .. " cocoon for five pets. It's at home.", colour = Look.rarity(e.cocoon), cocoon = e.cocoon, sound = "fanfare", life = 4 })
end
-- Awards: one has its own name; several at once (from before there were any) are one notice.
function SHOW.awards(e)
	local a = Awards.byId[e.awards[1]]
	local one = #e.awards == 1 and a
	local title = if one then a.name else #e.awards .. " awards!"
	local paid = "+" .. Short.money(e.amount)
	if Home.atHome() then
		Herald.show({ title = if one then "Award: " .. title else title, line = if one then a.line .. ". " .. paid else "For what you've done already. " .. paid, colour = Palette.Gold, icon = if one then a.icon else "Crown", sound = "fanfare", life = 5 })
	else
		Sounds.play("coins")
		Toasts.show("Award: " .. title .. " " .. paid, Palette.Yellow, coin, 4)
	end
end
function SHOW.evolved(e)
	Panel.close(true)
	Herald.show({ first = true, sound = "winBig", title = "You evolved! Star " .. e.stars, line = string.format("Your pets earn %d%% more, for good. A %s cocoon is at home.", math.floor((Economy.starLift(e.stars) - 1) * 100 + 0.5), Config.Stars.gift), colour = Palette.Gold, icon = "Star", life = 6 })
	local root = rootOf()
	if root then
		local at = root.CFrame.Position
		Effects.column(at - Vector3.new(0, 3, 0), Palette.Yellow, 2.4)
		Effects.ring(at - Vector3.new(0, 2.4, 0), Palette.Gold, 40, 1)
		Effects.sparkle(at, Palette.Yellow, 60, 28, 2)
		Effects.shake(0.6)
	end
end
function SHOW.space(e)
	Sounds.play("upgrade")
	Toasts.show(string.format("Room for %d pets now!", e.spaces), Palette.Lime)
end
function SHOW.bought(e)
	Sounds.play("register")
	local w, a, s = Config.Weapons[e.weapon], Config.Abilities[e.ability], Config.Styles[e.style]
	local thing = w or a or s
	local how = if a then (if Menus.touch then " Tap it in the arena." else " Use it in the arena.") else ""
	Toasts.show(if thing then thing.name .. " is yours!" .. how else "It's yours!", Palette.Lime)
end
-- Paid for with Robux.
function SHOW.paid(e)
	local item = Products.byId[e.item]
	if not item then
		return
	end
	local w, a, s = Config.Weapons[e.name], Config.Abilities[e.name], Config.Styles[e.name]
	local title, line, icon, colour = "Thank you!", "", "Gem", Palette.Violet
	if item.kind == "weapon" and w then
		title, line = w.name .. " is yours!", "It's in your hand."
	elseif item.kind == "ability" and a then
		title, icon = a.name .. " is yours!", a.icon
		line = if table.find(you and you.save.slots or {}, e.name) then "It's on one of your buttons." else "Give it a button from the Robux shop."
	elseif item.kind == "time" then
		local n = item.count or 1
		title, icon = (if n == 1 then "An Extra Time" else n .. " Extra Times") .. "!", "Time"
		line = "In a round, press the button by the clock."
	elseif item.kind == "hatch" then
		icon = "Hatch"
		title = if e.used then "Ready to open!" else "Hatch Now is yours!"
		line = if e.used then "Every cocoon in your nests." else "Kept for the next cocoon you're waiting for."
	elseif item.kind == "luck" then
		title, line, icon = (item.title or "") .. " is yours!", "Use it on one cocoon that's ready to open.", "Star"
	elseif item.kind == "storm" then
		return -- (told with everybody else)
	elseif item.kind == "auto" then
		title, line, icon, colour = "Auto Collect is yours!", "Your pets' money comes straight to you now.", "Coin", Palette.Gold
	elseif item.kind == "pack" then
		title, line, icon, colour = "Bandit is on your side!", "Loot Bag in your hand, his scarf round your neck.", "Gift", Palette.Red
	elseif s then
		title, line, icon, colour = s.name .. " is yours!", "You're wearing it.", "Hat", s.colour
	end
	Herald.show({ first = true, title = title, line = line, colour = colour, icon = icon, sound = "fanfare", life = 4 })
	Menus.draw(true)
end
-- (Put down in their base: looking in at it, whichever way they were looking before.)
function SHOW.base()
	local camera = Workspace.CurrentCamera
	if you and camera and camera.CameraType ~= Enum.CameraType.Scriptable then
		local from, into = camera.CFrame.Position, Plot.frame(you.base).LookVector
		camera.CFrame = CFrame.lookAt(from, from + into - Vector3.new(0, 0.25, 0))
	end
	Sounds.play("click")
end
-- (Something they asked for that can't be, and why.)
-- One round with a weapon that's sold for Robux: it's coming, and it's been.
function SHOW.try(e)
	if type(e.thing) == "string" then
		Herald.show({ title = Try.name(e.thing) .. ": yours to try!", line = "It's in your next round, and only that one.", colour = Palette.Blue, icon = "Gift", sound = "register", life = 4.5, first = true })
	end
end
function SHOW.tried(e)
	if type(e.thing) == "string" then
		Toasts.show("Hope you liked the " .. Try.name(e.thing) .. "! It's in the Robux shop if you want one.", Palette.Blue, nil, 5)
	end
end
function SHOW.no(e)
	Menus.refused(e.thing)
	Sounds.play("nope")
	Toasts.show(tostring(e.why) .. ".", Palette.Red)
end
function SHOW.earned(e)
	local style = Config.Styles[e.style]
	if style then
		Herald.show({ title = style.name .. " is yours!", line = "A new " .. style.kind .. ". Wear it from the Style menu.", colour = style.colour, icon = "Hat", sound = "fanfare", life = 5 })
	end
end
function SHOW.friend(e)
	Sounds.play("upgrade")
	Toasts.show(string.format("%s is here: your pets earn %d%% more!", e.name, math.floor((e.boost - 1) * 100 + 0.5)), Palette.Mint, nil, 5)
end
-- All five of a new player's stars: their cocoon's in its nest already, and is told of as the last star lands.
local promised: any = nil
Cheer.full = function()
	local e = promised
	if e then
		promised = nil
		Herald.show({ first = true, title = FIVE, line = "The Rare cocoon is yours. Go and open it!", colour = Palette.Lime, icon = "Star", sound = "fanfare", life = 4 })
	end
end
function SHOW.gift(e)
	if e.stars then
		promised = e
	elseif e.cocoon then
		Herald.show({ title = "A gift from " .. e.from .. "!", line = Short.one(e.cocoon, true) .. " cocoon. It's at home.", colour = Look.rarity(e.cocoon), cocoon = e.cocoon, sound = "fanfare", life = 5 })
	else
		Herald.show({ title = "A gift from " .. e.from .. "!", line = Short.money(e.money) .. " for you.", colour = Palette.Gold, icon = "Coin", sound = "fanfare", life = 5 })
	end
end
function SHOW.present(e)
	-- (What's coming tomorrow is on it too.)
	local next_ = "Tomorrow: " .. (if e.after == "money" then "money" else Short.one(e.after) .. " cocoon")
	Herald.show({
		title = "Day " .. e.n .. " present!",
		line = (if e.cocoon then e.cocoon .. " cocoon. " else Short.money(e.money) .. ". ") .. next_ .. ".",
		colour = if e.cocoon then Look.rarity(e.cocoon) else Palette.Gold,
		cocoon = e.cocoon,
		icon = if e.cocoon then nil else "Coin",
		sound = "fanfare",
		life = 6,
	})
end
function SHOW.road(e)
	if you and you.save.rides <= 1 and not e.cocoon then
		-- (Their first battle's about what they won. There's a road to hear about next time.)
		Toasts.show("Your first battle! +" .. Short.money(e.money), Palette.Gold, coin, 3.5)
		return
	end
	Herald.show({
		title = if e.last then "You walked it all!" else "Cocoon Road!",
		line = (if e.last then "" else "Every battle's a step. This one had ") .. (if e.cocoon then Short.one(e.cocoon, e.last) .. " cocoon!" else Short.money(e.money) .. "!") .. (if e.last then " A new road tomorrow!" else ""),
		colour = if e.cocoon then Look.rarity(e.cocoon) else Palette.Gold,
		cocoon = e.cocoon,
		icon = if e.cocoon then nil else "Coin",
		sound = "fanfare",
		life = 4.5,
	})
end
-- You tagged the runaway.
function SHOW.tag(e)
	Sounds.play("hook", { pitch = 1.1 + math.random() * 0.15 })
	local at = RunawayView.where
	if at then
		Effects.word(if e.left > 0 then "TAG!" else "GOTCHA!", at + Vector3.new(0, 7.4, 0), Palette.Yellow)
	end
	if e.amount then
		Toasts.show("+" .. Short.money(e.amount) .. (if e.left > 0 then "  Tagged! " .. e.left .. " more to catch it" else "  Tagged!"), Palette.shade(Palette.Gold, 0.35), nil, 2)
	end
end
function SHOW.owner(e)
	local own = pressed ~= nil
	if own and e.text ~= "" then
		Sounds.play(if e.ok then "notice" else "nope")
		Toasts.show(e.text, if e.ok then Palette.Lime else Palette.Red)
	end
	if own and e.ok then
		OwnerPanel.done(pressed :: string)
	end
	pressed = nil
	OwnerPanel.set(e.state, own)
end
function SHOW.code(e)
	Sounds.play(if e.ok then "fanfare" else "nope")
	Calendar.say(e)
	Menus.draw()
end
-- One of their pets has been struck in a show: it's something else now.
function SHOW.mutated(e)
	local pet, about = Pets.byId[e.id], Config.Mutations[e.mutation]
	if not pet or not about then
		return
	end
	local title = Pets.title(e.id, e.coat) .. "!"
	local colour = Palette.Mutation[e.mutation].main
	if Home.atHome() then
		Herald.show({ title = title, line = "It makes " .. about.worth .. "x the money now.", colour = colour, pet = e.id, finish = e.coat, life = 3.6, sound = "revealBig" })
	else
		ShowAway.word(string.upper(e.mutation) .. " " .. string.upper(pet.name) .. "!", colour)
		Sounds.play("revealBig", { volume = 0.6 })
		Toasts.show("Your " .. pet.name .. " turned " .. e.mutation .. "! It makes " .. about.worth .. "x the money now.", Palette.shade(colour, 0.3), nil, 5)
	end
end
function SHOW.struckMoney(e)
	if Home.atHome() then
		Toasts.show("Struck! +" .. Short.money(e.amount), Palette.Gold)
	else
		ShowAway.word("Struck! +" .. Short.money(e.amount), Palette.Gold)
	end
	Sounds.play("coins")
end
-- A coin from the gold rain.
function SHOW.caught(e)
	local root = rootOf()
	local at = if root then root.CFrame.Position else nil
	ShowView.caught(e.n, e.act, at)
	if at then
		Effects.word("+" .. Short.money(e.amount), at + Vector3.new(0, 4, 0), Palette.Gold, 32)
	end
	Sounds.play("ding")
end
-- Something found in a hunt; the golden one, and a full basket, are a cocoon each.
function SHOW.found(e)
	local root = rootOf()
	HuntView.found(e, if root then root.CFrame.Position else nil)
	local about = Config.Shows.Hunts[e.hunt]
	for _, x in { { cocoon = e.cocoon, title = "The " .. about.gold .. "!" }, { cocoon = e.full, title = "A full basket!" } } do
		if x.cocoon then
			Herald.show({ title = x.title, line = Short.one(x.cocoon, true) .. " cocoon for you. It's at home.", colour = Look.rarity(x.cocoon), cocoon = x.cocoon, sound = "fanfare", life = 4 })
		end
	end
end

-- Everybody's, from the owner's money rain.
function SHOW.poked(e)
	local root = rootOf()
	if root then
		Effects.word("+$" .. Short.money(e.amount), root.CFrame.Position + Vector3.new(0, 4, 0), Palette.Gold, 40)
	end
end
function SHOW.paused()
	Sounds.play("nope")
	Toasts.show("Buying is paused on this account for a day. What you already have is safe.", Palette.Gold, nil, 5)
end
function SHOW.season(e)
	local s = Seasons.byId[e.id]
	if not s then
		return
	end
	local running = Seasons.running(Workspace:GetServerTimeNow())
	if e.what == "begin" then
		Herald.show({ title = s.name .. " is on!", line = "Win " .. s.cocoon .. " cocoons" .. (if running.to > 0 then " until " .. Seasons.short(running.to - 86400) .. "." else " today."), colour = s.colour, cocoon = s.cocoon })
	elseif e.what == "day" then
		Herald.show({ title = s.dayName .. " gift!", line = Short.one(s.cocoon, true) .. " cocoon for you. It's at home.", colour = s.colour, cocoon = s.cocoon, sound = "fanfare", life = 5 })
	elseif e.what == "cocoon" then
		Herald.show({ title = e.won .. " wins this season!", line = Short.one(s.cocoon, true) .. " cocoon for you. It's at home.", colour = s.colour, cocoon = s.cocoon, sound = "fanfare", life = 5 })
	elseif e.what == "pet" then
		Herald.show({ title = Pets.title(s.pet, "Gold") .. "!", line = e.won .. " wins this season. It's yours!", colour = Palette.Gold, pet = s.pet, finish = "Gold", sound = "fanfare", life = 6 })
	end
end
function SHOW.away(e)
	Toasts.show("Your pets earned " .. Short.money(e.amount) .. " while you were away", Palette.Yellow, coin, 6)
end
function SHOW.lift(e)
	Panel.close(true)
	Sounds.play("doors")
	Doors.shut(if e.to == "arena" then "GOING UP" elseif e.to == "domain" then "HER GATE OPENS" else "GOING HOME", e.to ~= "home")
end
function SHOW.vespera(e)
	Court.show(e)
end
-- `free`: they got there half way through one, so the next is on the house.
function SHOW.staying(e)
	staying = true
	Sounds.play("press")
	if e.free then
		Toasts.show("That was only half a battle. Here's a whole one, for free!", Palette.Lime, nil, 6)
	end
end

-- News that waits while a cocoon is opening: nothing talks over that. One at a time after it.
local LATER: { [string]: boolean } = { goal = true, goals = true, more = true, mastery = true, stamp = true, road = true, earned = true, friend = true, gift = true, present = true, season = true, away = true }
local later: { any } = {}
local laterAt = 0
local function catchUp(now: number)
	if #later > 0 and now >= laterAt and not Reveal.running() then
		local e = table.remove(later, 1) :: any
		laterAt = now + 0.5
		SHOW[e.kind](e)
	end
end

-- What everyone hears about. In the middle of a fight it's only a line at the top.
local NEWS: { [string]: (e: any) -> () } = {}
-- One of the owner's pokes.
function NEWS.poke(e)
	local about = if type(e.id) == "string" then Config.Shows.Pokes[e.id] else nil
	if not about then
		return
	end
	PokeView.go(e.id, Workspace:GetServerTimeNow() - e.at, e.seed, e.who)
	-- (A minute of something: say so, where it does anything.)
	if about.twist and (Home.atHome() or Config.Shows.Twists[about.twist].head) then
		Toasts.show(about.line, about.colour, nil, 4)
	end
end
function NEWS.hatched(e)
	local pet = Pets.byId[e.id]
	Handset.news(e) -- (it's on Petstagram already)
	if not pet or e.who == player.UserId then
		return -- (their own screen is showing it to them)
	end
	Afar.tell(e.who, e.id, e.finish, os.clock())
	local title, tier = Pets.title(e.id, e.finish), Pets.tier(pet.rarity)
	local one = Pets.oneIn(e.id, e.finish, e.boost)
	local helped = if e.boost then " with x" .. Short.exact(e.boost) .. " luck" else ""
	-- (One of the three finest kinds stops everybody, wherever they are.)
	if Home.atHome() or Pets.finest(pet.rarity) then
		Herald.show({ title = title, line = string.format("%s just hatched %s! %s", e.name, if e.no then "#" .. Short.exact(e.no) .. " ever" else "one", (if one then "1 in " .. Short.count(one) else tier) .. helped), colour = Look.rarity(pet.rarity), pet = e.id, finish = e.finish })
	else
		Toasts.show(string.format("%s hatched %s!", e.name, if e.no then title .. " #" .. Short.exact(e.no) else Short.one(title)), Palette.shade(Look.rarity(pet.rarity), 0.3))
	end
end
-- What the owner has put on, or said.
local function big(title: string, line: string, colour: Color3, more: { icon: string?, cocoon: string? }, short: string)
	if Home.atHome() then
		Herald.show({ title = title, line = line, colour = colour, icon = more.icon, cocoon = more.cocoon, life = 6 })
	else
		Toasts.show(short, Palette.shade(colour, 0.3), nil, 6)
	end
end
function NEWS.fused(e)
	local pet = Pets.byId[e.id]
	if pet and e.who ~= player.UserId then
		Toasts.show(string.format("%s fused %s!", e.name, Short.one(Pets.title(e.id, e.finish))), Palette.shade(Look.rarity(pet.rarity), 0.3))
	end
end
function NEWS.evolved(e)
	if e.who ~= player.UserId then
		big(e.name .. " evolved!", "Star " .. e.stars .. ". Say well done!", Palette.Gold, { icon = "Star" }, e.name .. " evolved to Star " .. e.stars .. "!")
	end
end
function NEWS.won(e)
	if e.who ~= player.UserId and Config.Rarities[e.rarity] and (Home.atHome() or Pets.finest(e.rarity)) then
		Herald.show({ title = e.rarity .. " cocoon won!", line = e.name .. " held on to it.", colour = Look.rarity(e.rarity), cocoon = e.rarity })
	end
end
-- (The runaway: for whoever's on the island. Nobody in a round, or still learning, hears of it.)
local function chasing(): boolean
	return Home.atHome() and not fresh()
end
function NEWS.runaway(e)
	if chasing() and Config.Rarities[e.rarity] then
		Surround.burst(Look.rarity(e.rarity), 1, 1.4)
		Herald.show({ title = "A " .. string.upper(e.rarity) .. " cocoon got loose!", line = "Hardly anybody ever sees this. Go and TAG IT!", colour = Look.rarity(e.rarity), cocoon = e.rarity, life = 4.5, sound = "notice", first = true })
	end
end
function NEWS.caught(e)
	if not Config.Rarities[e.rarity] then
		return
	end
	RunawayView.caught(e.rarity)
	if e.who == player.UserId then
		Herald.show({
			title = "You caught it!",
			line = if e.money then "That's today's five cocoons, so here's " .. Short.money(e.money) .. "!" else "The " .. e.rarity .. " cocoon is yours. It's in a nest at home!",
			colour = Look.rarity(e.rarity), cocoon = e.rarity, life = 5, sound = "fanfare", first = true,
		})
	elseif chasing() then
		Toasts.show(e.name .. " caught the runaway cocoon!", Palette.shade(Look.rarity(e.rarity), 0.3))
	end
end
function NEWS.gone(_e)
	if chasing() then
		Toasts.show("It got away! What a run, though.", Palette.Blue)
	end
end
function NEWS.party(e)
	local money = e.what == "money"
	local for_ = "For " .. Short.time(math.max(0, e.to - Workspace:GetServerTimeNow())) .. "."
	local title = e.times .. (if money then "x money!" else "x luck!")
	big(title, (if money then "Every pet earns more. " else "Golden and Starlit pets turn up more. ") .. for_, if money then Palette.Gold else Palette.Purple, { icon = if money then "Coin" else "Star" }, title .. " " .. for_)
end
function NEWS.storm(e)
	if not fresh() then
		local title = Config.Storm.name .. "!"
		local for_ = "Two great cocoons in every round for " .. math.max(1, math.floor((e.to - Workspace:GetServerTimeNow()) / 60 + 0.5)) .. " minutes!"
		big(title, for_, Palette.Blue, { cocoon = "Legendary" }, title .. " " .. for_)
	end
end
-- Somebody's called one for the whole server.
function NEWS.called(e)
	if not fresh() then
		local title = (if e.who == player.UserId then "You" else e.name) .. " started a Cocoon Storm!"
		local for_ = "Two great cocoons in every round for " .. math.max(1, math.floor((e.to - Workspace:GetServerTimeNow()) / 60 + 0.5)) .. " minutes, for everyone here!"
		big(title, for_, Palette.Blue, { cocoon = "Legendary" }, title)
	end
end
function NEWS.drop(e)
	if Config.Rarities[e.rarity] then
		local title = "Next round: " .. (if string.find(e.rarity, "^[AEIOU]") then "an " else "a ") .. e.rarity .. " cocoon!"
		big(title, "One is in the arena for whoever can hold on to it.", Look.rarity(e.rarity), { cocoon = e.rarity }, title)
	end
end
-- One of the owner's shows, on its way or on.
function NEWS.show(e)
	local about = Config.Shows.List[e.id]
	if not about then
		return
	end
	local wait = e.at - Workspace:GetServerTimeNow()
	local opens = Shows.first(e.id)
	local first = if opens then Config.Shows.Acts[opens] else nil
	local colour = about.colour or (if first then first.colour else Palette.Gold)
	if wait > 5 then
		local title = about.name .. " in " .. (if wait > 90 then math.floor(wait / 60 + 0.5) .. " minutes!" else "a minute!")
		big(title, about.line or (if first then first.line else ""), colour, { icon = "Star" }, title)
	elseif not Home.atHome() then
		Toasts.show(about.name .. " is starting. Look up!", Palette.shade(colour, 0.3), nil, 6)
	end
end
-- Something from it has landed on a pet, theirs or somebody else's.
function NEWS.struck(e)
	if Home.atHome() then
		ShowView.struck(e.sky, e.base, HomeView.stand(e.base, tostring(e.uid)), os.clock())
	end
end
function NEWS.say(e)
	-- (Wherever they are, on the card that's only the owner's.)
	Herald.show({ title = e.name, line = e.text, colour = Palette.Gold, life = 4.5, first = true, say = { who = Config.Owner.userId, name = e.name, text = e.text } })
	-- (And if they're here, they go up in gold as they say it.)
	for _, p in Players:GetPlayers() do
		local model = p.Character
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if p:GetAttribute("Owner") and p:GetAttribute("Place") == "home" and p:GetAttribute("Hidden") ~= true and Home.atHome() and root and root:IsA("BasePart") then
			AuraView.burst(p.UserId, "Royal", 9)
			local foot = root.CFrame.Position - Vector3.new(0, 2.7, 0)
			Effects.ring(foot, Palette.Gold, 60, 0.8)
			Effects.ring(foot, Palette.White, 38, 0.5)
			Effects.dome(foot, Palette.Gold, 26, 0.45)
			Effects.shake(0.5)
		end
	end
end
function NEWS.here(e)
	if e.who ~= player.UserId then
		big(e.name .. " is here!", "The owner just joined your server.", Palette.Gold, { icon = "Crown" }, e.name .. ", the owner, is here!")
	end
end
function NEWS.vespera(e)
	-- (Opened by the owner: Orin does it, and it says so itself. Anybody busy hears of it the usual way.)
	if e.what == "open" and e.owner and Home.atHome() and not Court.inDomain() then
		ShowScene.gate(function()
			Court.news(e, big)
		end)
		return
	end
	Court.news(e, big)
	if Home.atHome() then
		Orin.news(e)
	end
end
Home.NEWS = NEWS

local function onYou(y: any)
	if type(y) ~= "table" then
		return
	end
	local first = you == nil
	if y.part and you then
		-- (Only the money: the rest is as it was.)
		for name, value in y.save do
			you.save[name] = value
		end
		y.save = you.save
	elseif y.part then
		ask("all") -- (the rest never arrived)
		return
	end
	you = y
	if not y.part then
		spare = Economy.spares(y.save)
	end
	if first then
		apply(y.save.settings)
	end
	Menus.me, Menus.income = player.UserId, y.income
	Dress.me = player.UserId
	Menus.set(y.save)
	Goodbye.save = y.save
end

---------------------------------------------------------------------------------------------------
-- What's nearby
---------------------------------------------------------------------------------------------------
local function flat(a: Vector3, b: Vector3): number
	return if math.abs(a.Y - b.Y) > 14 then math.huge else Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- What it costs to have every cocoon ready now: nil if it's not on offer, or there's hardly a wait.
local function rush(y: You, serverNow: number): string?
	local item = Products.byId.Hatch
	local left = Economy.longest(y.save.hatching, serverNow)
	if y.save.rush > 0 then
		return if left >= Config.Rush.use then "Use it" else nil
	elseif left < Config.Rush.least then
		return nil
	elseif item.product <= 0 or player:GetAttribute("Rush") ~= true then
		return nil
	end
	local price = Menus.robux(item.product)
	return if price then tostring(price) else "Buy"
end

-- The Luck button by a cocoon that's ready: the best booster they have, or that there are some.
local function lucky(save: any): string
	local best = LuckMenu.best(save)
	return if best then "Luck " .. LuckMenu.times(best) else "Luck Boosters"
end
local function look(y: You, at: Vector3, serverNow: number)
	here = nil
	local best = 9.5
	local frame = Plot.frame(y.base)
	local s = y.save
	-- (The back row's looked at over the front one, and what's ready comes before what isn't.)
	local nearest = math.huge
	for _, h in s.hatching do
		local ready = h.opens <= serverNow
		local far = flat(at, frame * Plot.Nests[h.nest]) - (if Plot.raised(h.nest) then 6 else 0)
		local mind = far - (if ready then 7 else 0)
		if far < 9.5 and mind < nearest then
			nearest, best = mind, math.max(0, far)
			here = {
				title = if ready then "Open " .. h.rarity .. " cocoon" else h.rarity .. " cocoon",
				note = if ready then "" else Short.time(h.opens - serverNow),
				ready = ready,
				rush = if ready then nil else rush(y, serverNow),
				own = s.rush > 0,
				nest = h.nest,
				luck = if ready and s.step == 0 and Menus.lucky() then lucky(s) else nil,
				act = function()
					ask("open", h.nest)
				end,
			}
		end
	end
	for _, station in Plot.Stations do
		local far = flat(at, frame * station.at)
		if far < best then
			best = far
			local price = Economy.trainPrice(s.levels[station.kind])
			here = {
				title = if price then "Train " .. Home.TRAINS[station.kind] else "Top level",
				train = station.kind,
				price = price,
				ready = price ~= nil,
				act = function()
					ask("train", station.kind)
				end,
			}
		end
	end
	for _, shop in Plot.Shops do
		if shop.menu then
			local far = flat(at, Plot.around(shop.turn, shop.far) * Vector3.new(0, 0, 5))
			if far < best + 3 then
				best = far
				here = {
					title = shop.ask or shop.title,
					ready = true,
					act = function()
						Menus.open(shop.menu :: string)
					end,
				}
			end
		end
	end
	local gate = Court.prompt(at, s)
	if gate then
		here = {
			title = gate.title,
			note = gate.note,
			ready = gate.ready,
			act = function()
				Menus.open("Vespera")
			end,
		}
	end
	-- (Orin, unless there's something else right here, or they've his five stars to be getting on with.)
	local orin = if here or s.step ~= 0 then nil else Orin.prompt(at)
	if orin then
		here = { title = orin.title, note = orin.note, ready = true, act = function()
			saw("talked")
			Orin.talk()
		end }
	end
	local lift = flat(at, Plot.CENTRE)
	if lift < 26 and First.locked(s) then
		here = { title = "Battles", note = "Get your cocoon back", ready = false, act = function() end }
	elseif lift < 26 then
		local fare = Economy.ride(s.rides, s.money)
		here = { title = "Ride to the arena", price = if fare > 0 then fare else nil, note = if fare > 0 then nil else "Free", ready = true, act = play }
	end
end

---------------------------------------------------------------------------------------------------
-- What's next
---------------------------------------------------------------------------------------------------
-- The way from here to somewhere: out through the front door, or in by it.
local function way(frame: CFrame, at: Vector3, to: Vector3): { Vector3 }
	local a, b = frame:PointToObjectSpace(at), frame:PointToObjectSpace(to)
	local inside = a.Z < Plot.HALL.front and a.Z > Plot.HALL.back and math.abs(a.X) < Plot.HALL.right + 4
	local going = b.Z < Plot.HALL.front and b.Z > Plot.HALL.back and math.abs(b.X) < Plot.HALL.right + 4
	local door, step = frame * Vector3.new(0, Plot.FLOOR, Plot.HALL.front - 3), frame * Vector3.new(0, 0, Plot.HALL.front + 9)
	-- (In the doorway already? Then never a step back to the middle of it first.)
	local middle = math.abs(a.X) < 8
	if inside and not going then
		return if middle and a.Z > Plot.HALL.front - 6 then { step, to } else { door, step, to }
	elseif going and not inside then
		return if middle and a.Z < Plot.HALL.front + 12 then { door, to } else { step, door, to }
	end
	return { to }
end

-- Round the elevator, not through it: with one more stop off to the side, if it's in the way.
local ROUND = 44
local function around(stops: { Vector3 }, at: Vector3): { Vector3 }
	local out: { Vector3 } = {}
	local from = at
	for _, stop in stops do
		local a, b = (from - Plot.CENTRE) * Vector3.new(1, 0, 1), (stop - Plot.CENTRE) * Vector3.new(1, 0, 1)
		local along = b - a
		local far = along.Magnitude
		if far > 1 then
			local near = a + along * math.clamp(-a:Dot(along) / (far * far), 0, 1)
			if near.Magnitude < ROUND - 6 and a.Magnitude > ROUND and b.Magnitude > ROUND then
				local side = if near.Magnitude > 0.5 then near.Unit else Vector3.new(-along.Z, 0, along.X).Unit
				table.insert(out, Plot.CENTRE + side * ROUND)
			end
		end
		table.insert(out, stop)
		from = stop
	end
	return out
end

-- The way to something out on the island. To a stand: in to the plaza, and round to the front of it. Past the
-- shops (`deep`): along the road that runs by every base, and up the avenue, so it's never through a wall.
local AVENUE = Plot.CENTRE + Plot.out(0) * 98
local function out(frame: CFrame, at: Vector3, to: Vector3, deep: boolean): { Vector3 }
	local from = (at - Plot.CENTRE) * Vector3.new(1, 0, 1)
	local stops: { Vector3 } = {}
	local function on(more: { Vector3 }): { Vector3 }
		return table.move(more, 1, #more, #stops + 1, stops)
	end
	if from.Magnitude < 66 then
		return if deep then on(around({ Plot.CENTRE + Plot.out(0) * 58, AVENUE, to }, at)) else around({ to }, at)
	end
	local turn = math.deg(math.atan2(from.X, from.Z))
	if not deep then
		-- (In between two of the stands, straight ahead of a base: there's always a gap there.)
		local gap = Plot.out(math.round(turn / 40) * 40)
		local plaza = Plot.CENTRE + gap * 58
		local road = Plot.CENTRE + gap * 98
		if from.Magnitude > 108 then
			on(way(frame, at, road))
		elseif from.Magnitude > 80 and (from - gap * from:Dot(gap)).Magnitude > 8 then
			on({ road })
		end
		on({ plaza })
		return on(around({ to }, plaza))
	elseif from.Z > 118 and math.abs(from.X) < 56 + math.max(0, from.Z - 126) * 0.8 then
		return { to } -- (on the grass either side of the avenue, as far as the walls of the bases)
	elseif from.Z > 90 and math.abs(from.X) < 40 then
		return { Plot.CENTRE + Vector3.new(math.clamp(from.X, -30, 30), 0, 122), to } -- (up it, and never back a step)
	end
	local side = if turn < 0 then -1 else 1
	for k = 0, math.floor(math.abs(turn) / 30) do
		local spot = Plot.CENTRE + Plot.out(turn - side * k * 30) * 98
		if k > 0 then
			on({ spot })
		elseif from.Magnitude > 108 then
			on(way(frame, at, spot))
		end
	end
	return on({ AVENUE, to })
end

-- What Orin goes by when he thinks of something they could do (Shared/Ideas).
local onPad = 0 -- how much there is on the pad just now
local whereabouts: Vector3? = nil -- and where they are
local ideas_: Ideas.Now = { now = 0, me = player.UserId, income = 0, pad = 0, day = nil, storm = false, starts = nil, friends = 0, invite = false }
local function ideas(y: You, serverNow: number): Ideas.Now
	local round = Home.waiting(serverNow)
	local c = ideas_
	c.now, c.income, c.pad, c.day = serverNow, y.income, onPad, Court.today(y.save)
	c.storm = Storm.ends(serverNow) ~= nil
	c.starts = if round and not round.on then round.left else nil
	c.friends = (player:GetAttribute("Friends") :: any) or 0
	c.invite = inviting
	local at = whereabouts
	c.near = at ~= nil and flat(at, Plot.frame(y.base) * Vector3.new(0, 0, -36)) < 52
	c.sight = if at then Ideas.sight(y.save, at, been, Body.how.cross > 0.25) else nil
	-- (Who else is here: somebody who's been at it for ages, and somebody who hasn't. Shared/Ideas, "mentor".)
	c.old, c.young = nil, nil
	for _, p in Players:GetPlayers() do
		local stats = if p ~= player then p:FindFirstChild("leaderstats") else nil
		local won = stats and stats:FindFirstChild("Won")
		if won and won:IsA("IntValue") then
			local n = won.Value
			if n >= Ideas.OLD and (c.old == nil or n > c.old.won) then
				c.old = { name = p.DisplayName, won = n }
			elseif n <= Ideas.YOUNG then
				c.young = p.DisplayName
			end
		end
	end
	return c
end

-- Which of the shops may be mentioned just now, if any (Ideas.shelves): one of them each time they're home from a
-- battle, for a little while, unless they've been in there since; and each only every few battles. Not at all to
-- somebody who has shown they'd sooner be left to it.
local SHELF, SHELF_AGAIN = 22, 4
local shelf_: Ideas.Shelf? = nil
local shelfRide, shelfUntil = -1, 0
local shelved: { [string]: number } = {}
local function shelfFor(s: any, serverNow: number): Ideas.Shelf?
	local y = you
	if not y or s.settings.tips == false or First.fresh(s) or Body.how.cross > 0.25 then
		return nil -- (nobody who's just been robbed wants to hear about a shop)
	end
	if shelfRide ~= s.rides then
		shelfRide, shelf_ = s.rides, nil
		local gap = if s.mind then Mind.gap(s.mind, s.rides) else 1
		for _, one in Ideas.shelves(s, ideas(y, serverNow)) do
			if gap < 2.6 and (shelved[one.id] == nil or s.rides - shelved[one.id] >= SHELF_AGAIN * gap) then
				shelf_, shelfUntil = one, os.clock() + SHELF
				shelved[one.id] = s.rides
				Sense.said({ "trick", "weapon", "stand" }) -- (once is plenty: Orin talks about something else)
				break
			end
		end
	end
	local up = shelf_
	if up and (os.clock() > shelfUntil or Panel.current() == up.menu) then
		shelf_ = nil
	end
	return shelf_
end

-- Not everybody does as they're told, and that's fine by us. Somebody who's had PLAY in front of them for a while
-- and would sooner not (`passed`) is shown the rest of the island: it'll still be there. And somebody's very first
-- cocoon doesn't wait for ever to be opened (`ripe`): what's in it is what all of this is about.
local passed, ripe = 0, 0
local wasAt, movedAt = Vector3.zero, -math.huge
local function patient(y: You, dt: number, at: Vector3?, serverNow: number, calm: boolean)
	local F, s = Config.First, y.save
	-- (In and out of the menus is something to be doing as well.)
	local menu = Panel.current() ~= nil
	if at and (menu or flat(at, wasAt) > 1) then
		wasAt, movedAt = at, os.clock()
	end
	if not (calm or menu) or First.locked(s) then
		return
	end
	if s.rides == 0 then
		if os.clock() - movedAt > 8 then
			return -- (put down for a minute: it would all be for nobody)
		end
		local was = passed
		passed += dt
		for n, at in F.nudges do
			if was < at and passed >= at then
				Orin.nudge(n)
			end
		end
	end
	Orin.passed = s.rides == 0 and passed >= F.passed
	if menu then
		return
	end
	local first = s.hatching[1]
	if s.opened > 1 or not first or first.opens > serverNow or s.rides == 0 then
		ripe = 0
		return
	end
	ripe += dt
	if ripe >= F.ripens[math.clamp(s.rides, 1, #F.ripens)] then
		ripe -= 3 -- (asked again, if nothing came of it)
		ask("open", first.nest)
	end
end

local function goal(y: You, at: Vector3?, serverNow: number): (string?, { Vector3 }, (() -> ())?)
	local frame, s = Plot.frame(y.base), y.save
	pressing = nil
	local ready = nil
	for _, h in s.hatching do
		-- (Back from their first battle: what they won, and Orin's present after it. The best comes last.)
		if h.opens <= serverNow and (not ready or s.rides == 1) then
			ready = h
		end
	end
	local function to(spot: Vector3): { Vector3 }
		return if at then way(frame, at, frame * spot) else {}
	end
	-- (Shown the way, and there: that's the end of being shown it. Or it was a while ago.)
	local gate = Plot.around(Domain.GATE.turn, Domain.GATE.far) * Vector3.new(0, 0, 22)
	if (showMe == "nest" and not ready) or (showMe == "pad" and at and flat(at, frame * Plot.Pad) < 6) or (showMe == "gate" and at and flat(at, gate) < 22) or os.clock() - showAt > SHOWN then
		showMe = nil
	end
	local sight = if showMe then SIGHT[showMe] else nil
	if sight and been[sight.id] and at and flat(at, sight.at) < sight.near then
		showMe, sight = nil, nil
	end
	for _, station in Plot.Stations do
		-- (By that very one: from between two of them it's the other that lights up.)
		if showMe == station.kind and here and here.train == showMe then
			showMe = nil
		end
	end
	local loose = if fresh() or not has("Runaway") then nil else Runaway.on(serverNow)
	local led = First.led(s) -- (they're shown the way without asking)
	if Bandit.on() then
		local spot = Bandit.spot()
		pressing = if at and Bandit.near(at) then "Use" else nil
		return if spot then "Catch him! He's got your cocoon!" else "Your cocoon's back!", if spot and at and not Bandit.near(at) then { spot } else {}
	elseif First.set(s) and not Orin.passed then
		-- (Straight up to their first battle: the rest makes more sense with something won. But if they'd sooner
		-- not, then what their pet has made is what comes next.)
		if at and flat(at, Plot.CENTRE) < 26 then
			pressing = "Use"
			return "Ride up to your first battle!", {}
		end
		pressing = "Play"
		return "Press PLAY and win more cocoons!", if at then way(frame, at, Plot.CENTRE + Plot.out(Plot.turnOf(y.base)) * 24) else {}
	elseif s.step == First.OPEN or (s.step ~= 0 and s.step ~= First.FIGHT and s.rides > 0 and ready) then
		-- (Home with one they've won: that before anything.)
		local first = ready or s.hatching[1]
		if first then
			local close = ready ~= nil and here ~= nil and here.ready and string.sub(here.title, 1, 5) == "Open "
			pressing = if close then "Use" else nil
			return if ready then "Open your cocoon!" else "Your cocoon opens in " .. Short.time(first.opens - serverNow), to(Plot.Nests[first.nest])
		end
	elseif sight and not loose then
		return "This way to " .. Ideas.SIGHTS[sight.id].name .. "!", if at then out(frame, at, sight.at, sight.deep) else {}
	elseif s.step == First.PAD then
		return "Your pet made money! Step on the pad!", to(Plot.Pad)
	elseif s.step == First.TRAIN then
		-- (The punching bag, for choice: what it does shows a moment later, on the raccoon.)
		local kind: string?, price = "power", Economy.trainPrice(s.levels.power)
		if not price or s.money < price then
			kind, price = Economy.easiest(s.levels)
		end
		if price and s.money < price then
			-- (They've spent it on something else: there's more on the way.)
			return "Your pet's making money for training. Get it at the pad!", to(Plot.Pad)
		end
		for _, station in Plot.Stations do
			if station.kind == kind then
				-- (By this one, not by the one next to it.)
				pressing = if here and here.price and here.train == kind then "Use" else nil
				return if kind == "power" then "Get stronger! Go to the punching bag!" else "Get stronger! Use a training machine!", to(station.at + Vector3.new(4, 0, 0))
			end
		end
	elseif s.step == First.FIGHT then
		-- (It's in the hall that he comes back: Controllers/Practice.)
		if at and not Practice.indoors(frame, at) then
			return "What was that noise? Get back inside!", to(Vector3.new(0, Plot.FLOOR, -38))
		end
		return nil, {}
	elseif loose then
		-- (While it lasts it comes first: everything else will still be there in a minute.)
		local where = RunawayView.where
		return string.format("Tag the runaway cocoon! %s  %s", if loose.left == 1 then "Last tag!" else loose.left .. " tags left", Short.time(loose.ends - serverNow)), if at and where and flat(at, where) > 14 then way(frame, at, where) else {}
	elseif showMe == "gate" then
		return "This way to the boss!", if at then out(frame, at, gate, true) else {}
	elseif showMe == "pad" then
		return "Your money's on the pad!", to(Plot.Pad)
	elseif showMe and Home.TRAINS[showMe] then
		for _, station in Plot.Stations do
			if station.kind == showMe then
				return "Train " .. Home.TRAINS[showMe] .. "!", to(station.at + Vector3.new(4, 0, 0))
			end
		end
	elseif ready then
		-- (GO: home, and the way to its nest.)
		local spot = Plot.Nests[ready.nest]
		if led and here and here.ready and string.sub(here.title, 1, 5) == "Open " then
			pressing = "Use"
		end
		return "Open your " .. ready.rarity .. " cocoon!", if showMe == "nest" or led then to(spot) else {}, if led then nil else function()
			lead("nest")
		end
	elseif led then
		-- (Only been up the once: round again, and that's all the guide there is.)
		pressing = "Play"
		return if s.rides == 0 then "Press PLAY and win a cocoon!" else "Press PLAY for battle number 2!", {}
	end
	-- (The first time there are five to spare: what can be done with them. Once they've done it, they know.)
	if not (s.counts and s.counts.Trade) and spare then
		return "Five spare pets? Trade them up!", {}, function()
			Menus.open("Pets")
			Menus.tab("Trade")
		end
	end
	-- (A round with something special, once they've had a few with what they've got. Said for a while each
	-- visit, and then it's only in the shop.)
	local lend = Try.offer(s)
	offeredAt = offeredAt or (if lend then os.clock() else nil)
	if lend and offeredAt and os.clock() - offeredAt < OFFER and Body.how.cross <= 0.25 then
		return "Free try, if you like: " .. Try.name(lend) .. ", for one round", {}, function()
			Menus.open("Shop")
			Menus.tab("Mine")
		end
	end
	-- (Just home: there may be a shop worth a look. For a moment, and only that there is one: what's in it, and
	-- whether they care, is for them to find out.)
	local shelf = shelfFor(s, serverNow)
	if shelf then
		local menu = shelf.menu
		return shelf.line, {}, function()
			Menus.open(menu)
		end
	end
	-- (And then what's next on the day's road, which is there for playing and nothing else.)
	local stop, steps, what = road(y)
	if stop then
		local n = stop.at - steps
		-- (A round is a step, so that's where it takes them.)
		return string.format("%s: %s", if n == 1 then "1 more round" else n .. " more rounds", if stop.cocoon then Short.one(what) else what), {}, play
	end
	showMe = nil
	return nil, {}
end

---------------------------------------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------------------------------------
-- (A light on a new player's way goes out as they run through it, each a note higher than the last.)
Trail.pop = function(at: Vector3, k: number)
	Sounds.play("pop", { pitch = 0.9 + math.min(k, 12) * 0.08 })
	Effects.sparkle(at, Palette.Yellow, 7, 9, 0.45)
end

local function mount(screen: Vector2, touch: boolean)
	local parent = player:WaitForChild("PlayerGui")
	HomeHud.unmount()
	HomeHud.mount(parent, touch, screen)
	Panel.mount(parent, screen)
	Reveal.mount(parent, screen)
	Toasts.mount(parent, screen)
	Herald.mount(parent, screen)
	Doors.mount(parent)
	Goodbye.mount(parent)
	Handset.mount(parent, screen, touch)
	Billing.mount(parent, screen)
	HuntView.mount(parent, screen)
	Cue.mount(parent, screen)
end
-- The window has another size: the same screens again, to fit it, with the same menu open.
function Home.fit(screen: Vector2, touch: boolean)
	local open = Panel.current()
	mount(screen, touch)
	Court.fit(screen, touch)
	Orin.fit(screen, touch)
	Tour.fit(player:WaitForChild("PlayerGui"), touch, screen)
	if open then
		Menus.again(open)
	end
end
-- Is nothing going on that would be cut off by that?
function Home.calm(): boolean
	return not Doors.shutting() and not Doors.covered() and not Reveal.running() and not Bandit.filming() and not Practice.on() and not ShowScene.filming() and not Orin.chatting() and not Court.inDomain()
end
-- A new player's practice fight has the screen, and the keys (Controllers/Practice).
function Home.fighting(): boolean
	return Practice.fighting() and Panel.current() == nil and not Doors.covered()
end
-- One of the storm's has come down near them: off their feet, and up.
local THROWN = 13 -- studs from the middle of it
Strikes.onLand = function(at: Vector3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or root.Anchored or Effects.calm or not Home.atHome() or not Home.calm() or Panel.current() or Handset.on() or training() or player:GetAttribute("Fly") then
		return
	end
	local gap = root.CFrame.Position - at
	local out = Vector3.new(gap.X, 0, gap.Z)
	-- (On the same floor as them: not through the roof of their base.)
	if out.Magnitude < THROWN and math.abs(gap.Y) < 9 then
		local much = 1 - out.Magnitude / THROWN * 0.45
		local away = if out.Magnitude > 0.3 then out.Unit else Vector3.new(0, 0, 1)
		Push.fling(root, away * 9 * much + Vector3.new(0, 74 * much * (if Workspace.Gravity < 150 then 0.7 else 1), 0), 0.65)
		Billing.lines(0.4, Palette.White, 0.35)
		Effects.punch(0.8)
		Sounds.play("hop", { volume = 0.9 })
	end
end
local skyTo = 0 -- (until when they're floating down from the last of these)
-- Thrown by one of the owner's pokes: straight up, so fast. (With something over their heads, only a hop.)
PokeKit.onThrow = function(up: number)
	local root = rootOf()
	if not root or root.Anchored or not Home.atHome() or not Home.calm() or Panel.current() or Handset.on() or training() or player:GetAttribute("Fly") then
		return
	end
	local over = RaycastParams.new()
	over.FilterDescendantsInstances = { player.Character :: Instance }
	over.RespectCanCollide = true
	local low = Workspace:Raycast(root.CFrame.Position, Vector3.new(0, 45, 0), over) ~= nil
	local much = (if low then math.min(up, 34) else up) * (if Effects.calm then 0.5 else 1)
	if much > 80 then
		skyTo = os.clock() + 4.4
	end
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, much * (if Workspace.Gravity < 150 and much < 80 then 0.7 else 1)), v.Z)
	Billing.lines(math.min(0.7, much / 120), Palette.White, 0.3)
end
-- Under the galaxy (and whatever else has that twist) everybody weighs next to nothing.
local GRAVITY = Workspace.Gravity
local MOON = Config.Shows.Twists.moon
local FLOAT, HOP = MOON.gravity or 1, MOON.hop or 0
local floating, hopped = false, false
local function float(on: boolean, root: BasePart?)
	if on ~= floating then
		floating = on
		Workspace.Gravity = if on then GRAVITY * FLOAT else GRAVITY
	end
	if not on or not root then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local up = humanoid ~= nil and humanoid:GetState() == Enum.HumanoidStateType.Jumping
	if up and not hopped then
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, HOP), v.Z)
		Effects.ring(root.CFrame.Position - Vector3.new(0, 2.6, 0), Palette.Mutation.Cosmic.glow, 12, 0.5)
	end
	hopped = up
end
-- What's to be playing at home: a show has its own.
function Home.music(): string
	if Practice.on() then
		return "rush"
	end
	local plan, t = Shows.now(Workspace:GetServerTimeNow())
	local kind = if plan and t >= Config.Shows.beat and t < plan.ends and not Court.inDomain() then ShowView.kind(plan, t) else nil
	if not kind and PokeView.dancing() then
		return "dance"
	end
	return if kind and Skies[kind] then Skies[kind].tune else "base"
end
-- Is something open that reaches into the corners?
function Home.reading(): boolean
	return Panel.current() ~= nil or Orin.chatting() or Court.ended() or (Handset.on() and math.min(Look.room.X, Look.room.Y) < 500)
end

function Home.start(screen: Vector2, touch: boolean)
	local parent = player:WaitForChild("PlayerGui")
	AuraView.most = if touch then 5 else 10
	mount(screen, touch)
	Doors.onOpen = function()
		Sounds.play("ding")
	end
	-- (Shut while the base loads, before anything that waits for the world; they open on it.)
	Doors.begin("STEAL A COCOON", if player.UserId == Config.Owner.userId then "Update: " .. Config.Update else nil)
	Court.start(screen, touch)
	Orin.start(parent, touch, screen, ask)
	Body.start()
	Orin.tour = Tour.begin
	Tour.start(parent, touch, screen, noted)
	task.spawn(invites)
	Menus.touch = touch
	Reveal.onStart = function(e)
		-- (And whatever's in the front row steps aside: the camera's in front of it.)
		for n = 1, #Plot.Nests do
			HomeView.hide("nest" .. n, n == e.nest or not Plot.raised(n))
		end
		HomeView.hide(tostring(e.uid), true)
	end
	Bandit.onBack = function()
		if you then
			you.save.orin.snatched = true
			ask("orin", "snatched")
			Orin.snatched()
		end
	end
	Bandit.onOpen = function(e)
		if you then
			Reveal.first(e, Plot.frame(you.base))
		end
	end
	RarestView.onYours = function(best)
		Herald.show({ title = "The rarest pet here is yours!", line = "It's on the big stand, for everybody to see.", colour = Palette.Gold, pet = best.id, finish = best.finish, sound = "fanfare", life = 4.5 })
	end
	Practice.onStart = Orin.robbed
	Practice.onWon = function()
		ask("practice")
	end
	Reveal.stand = function(e)
		return if you then HomeView.stand(you.base, tostring(e.uid)) else nil
	end
	Reveal.onDone = function(e)
		laterAt = os.clock() + 0.6
		for n = 1, #Plot.Nests do
			HomeView.hide("nest" .. n, false)
		end
		HomeView.hide(tostring(e.uid), false)
		local coat = Pets.coat(e :: any)
		Orin.hatched(Pets.title(e.id, coat), Pets.show(e.id, coat) >= 2)
		if e.set then
			-- (The last of its kind they hadn't found.)
			Sounds.play("win")
			Toasts.show("Every " .. e.set .. " pet found! You earn " .. math.floor(Config.Economy.setLift * 100 + 0.5) .. "% more, for good.", Look.rarity(e.set), nil, 6)
		end
	end
	Net.event("You").OnClientEvent:Connect(onYou)
	Net.event("Show").OnClientEvent:Connect(function(e: any)
		local act = if type(e) == "table" then SHOW[e.kind] else nil
		if act and LATER[e.kind] and Reveal.running() then
			table.insert(later, e)
		elseif act then
			act(e)
		end
	end)
	Net.event("News").OnClientEvent:Connect(function(e: any)
		local act = if type(e) == "table" then NEWS[e.kind] else nil
		if act then
			act(e)
		end
	end)
	player:GetAttributeChangedSignal("Place"):Connect(function()
		staying = false
		if arrived then
			Doors.open()
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, taken: boolean)
		if not taken and not Practice.on() then
			Handset.key(input.KeyCode, free)
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, taken: boolean)
		if taken or not Home.atHome() or Home.fighting() then
			return -- (the fight has its own: Main)
		end
		local key = input.KeyCode
		if Orin.key(key) or Tour.key(key) then
			return
		elseif Reveal.running() then
			if key == Enum.KeyCode.E or key == Enum.KeyCode.Space or key == Enum.KeyCode.ButtonX or key == Enum.KeyCode.ButtonA then
				Reveal.skip()
			end
		elseif key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonX then
			-- (The key that opens things closes them too.)
			if Panel.current() then
				Panel.close()
			else
				-- (Heard and seen as it's pressed, like a button: what comes of it is a moment off, with the server.)
				local before = Sounds.count
				Home.use()
				HomeHud.pressed()
				if here and here.ready and Sounds.count == before then
					Sounds.play("press")
				end
			end
		elseif key == Enum.KeyCode.H then
			Home.toBase()
		elseif key == Enum.KeyCode.ButtonB or key == Enum.KeyCode.Backspace then
			Panel.close()
		end
	end)
end

local function goalsDone(save: any, now: number): { done: number, of: number }
	local list = Goals.list(save.goals, player.UserId, now)
	local done = 0
	for _, g in list do
		done += if g.paid then 1 else 0
	end
	return { done = done, of = #list }
end

-- What the owner has on, for the chip over PLAY: money first, then luck, turn about if it's both.
type On = { name: string, line: string, colour: Color3, icon: string?, cocoon: string? }
local S = Config.Shows
local function party(now: number, new: boolean): On?
	local on: { On } = {}
	local plan, t = Shows.now(now)
	if plan and t < 0 then
		return { name = plan.name, line = "Starts in " .. Short.time(-t), colour = S.List[plan.id].colour or S.Acts[plan.acts[1].kind].colour, icon = "Star" }
	elseif plan and t < plan.ends then
		local act = Shows.act(plan, t) or plan.acts[1]
		return { name = S.Acts[act.kind].name, line = Short.time(math.max(0, act.to - t)) .. " left", colour = S.Acts[act.kind].colour, icon = if act.kind == "Gold" then "Coin" else "Star" }
	end
	local money, moneyTo = Party.running("money", now)
	local luck, luckTo = Party.running("luck", now)
	if money > 1 then
		table.insert(on, { name = money .. "x money", line = Short.time(moneyTo - now) .. " left", colour = Palette.Gold, icon = "Coin" })
	end
	if luck > 1 then
		table.insert(on, { name = luck .. "x luck", line = Short.time(luckTo - now) .. " left", colour = Palette.Purple, icon = "Star" })
	end
	if not new then
		local ends, next_ = Storm.ends(now), Storm.next(now)
		-- (Before it starts it takes turns with the season.)
		if ends or (next_ - now <= Config.Storm.soon and #on == 0 and math.floor(now / 8) % 2 == 0) then
			table.insert(on, { name = Config.Storm.name, line = if ends then Short.time(ends - now) .. " left" else "In " .. Short.time(next_ - now), colour = Palette.Blue, cocoon = "Legendary" })
		end
	end
	-- (More than one: each for five seconds.)
	return on[math.floor(now / 5) % math.max(1, #on) + 1]
end

-- `phase`: the round's, so that being in for another is forgotten when it starts.
-- Where a place in the world is on the screen, as screens are laid out. nil: it isn't.
local function onScreen(camera: Camera, at: Vector3?): Vector2?
	if not at then
		return nil
	end
	local p = camera.CFrame:PointToObjectSpace(at)
	local view = camera.ViewportSize
	if p.Z > -1 or view.Y < 1 then
		return nil
	end
	local up = math.tan(math.rad(camera.FieldOfView) / 2) * -p.Z
	local x, y = p.X / (up * view.X / view.Y), p.Y / up
	return if math.abs(x) < 1 and math.abs(y) < 1 then Vector2.new((x + 1) / 2 * view.X, (1 - y) / 2 * view.Y - 58) / Look.scale else nil
end

function Home.step(now: number, dt: number, phase: string?)
	local camera = Workspace.CurrentCamera
	local serverNow = Workspace:GetServerTimeNow()
	Doors.step(dt)
	Goodbye.step(now)
	Buy.step(now)
	Dress.step(now)
	catchUp(now)
	Toasts.step(dt, Herald.foot())
	Panel.step(dt)
	CrownTag.step(dt)
	Flight.step()
	if Panel.current() == "Owner" then
		Menus.draw()
		looked += dt
		if looked > 4 then
			looked = 0
			ask("owner", { act = "look" })
		end
	end
	Herald.home = Home.atHome()
	Herald.step(dt, Reveal.running() or ShowScene.filming() or Bandit.on() or Practice.on() or Panel.current() ~= nil)
	BuddyView.step(now, dt, if camera then camera.CFrame.Position else Vector3.zero, Reveal.running())
	SidekickView.step(now, dt, if camera then camera.CFrame.Position else Vector3.zero, Reveal.running())
	if phase == "Fight" then
		staying = false
	end
	local home = Home.atHome()
	local y = you
	local root = rootOf()
	if not landed then
		landed = Workspace:FindFirstChild("Lobby") ~= nil and Workspace:FindFirstChild("Arena") ~= nil and Workspace:FindFirstChild("Cocoons") ~= nil
	elseif y and not told then
		told = true
		ask("landed")
	end
	if not arrived then
		local gone = now - began
		if (y and landed and root and player:GetAttribute("Place") ~= nil and gone > 1.2) or gone > (if y and landed then 8 else SLOWEST) then
			arrived = true
			Doors.open()
		elseif gone > 4 and not (y and landed) then
			-- (The island's still on its way; or they've just left another server, and it's still putting
			-- their things away.)
			Doors.wait(if y then "LOADING THE ISLAND" else "OPENING YOUR BASE")
		end
	end
	local running = Seasons.running(serverNow)
	-- One of the owner's shows, if there's one on: over wherever they are.
	local place = ShowAway.place()
	local plan, showT = Shows.now(serverNow, place)
	local eye = if camera then camera.CFrame else CFrame.identity
	Billing.step(dt)
	ShowView.place(place)
	Steady.run("The show", ShowView.step, now, dt, plan, showT, if root then root.CFrame.Position else nil, eye.Position)
	if Shows.hushed(place) then
		HuntView.clear()
	else
		Steady.run("The hunt", HuntView.step, now, plan, showT, if root then root.CFrame.Position else nil, eye.Position)
	end
	Steady.run("The pokes", PokeView.step, now, dt, eye)
	if home then
		ShowAway.stop()
		local sky = if plan then ShowView.kind(plan, showT) else nil
		float((PokeView.twist() == "moon" or now < skyTo) and player:GetAttribute("Fly") ~= true, root)
		Steady.run("The auras", AuraView.step, now, dt, sky, eye.Position)
		Weather.step(now, eye.Position, ShowView.air() or running.season)
	else
		AuraView.clear()
		skyTo = 0
		float(false, nil)
		Steady.run("The show from away", ShowAway.step, now, plan, showT, place, if root then root.CFrame.Position else eye.Position)
		ShowAway.weather(now, place, eye, running.season)
	end
	if not Court.inDomain() then
		Court.away(now, dt, serverNow, if ShowScene.filming() and camera then camera.CFrame.Position elseif root then root.CFrame.Position else nil, home, camera)
	end
	if y and not home and not Court.inDomain() then
		-- (Between battles: never in one, nor over how it went.)
		SeeYou.step(now, dt, serverNow, y.save, y.income, (phase == "Break" or phase == "Idle") and plan == nil and not fresh() and not Doors.shutting() and not Doors.covered() and not Panel.current(), false)
	end
	if not home or not y then
		eager = false
		Reveal.stop(camera)
		Afar.clear()
		Bandit.stop()
		Practice.stop(player.Character)
		PrizeView.step(now, dt, CFrame.identity, 0, false, false)
		RarestView.stop()
		Sense.left()
		ShowScene.stop(camera)
		HomeHud.show(false)
		RunawayView.step(now, dt, serverNow, nil)
		Tour.left()
		-- (No arrows anywhere but at home.)
		Trail.step(now, nil, {})
		Cue.edge(now, dt, camera, nil)
		Cue.tag(now, dt, nil)
		return
	end
	local at = if root then root.CFrame.Position else nil
	LobbyView.step(now)
	if eager and not training() then
		-- (Unless they've found something else to do in the meantime.)
		eager = false
		if Home.calm() and not Panel.current() then
			play()
		end
	end
	Steady.run("The runaway", RunawayView.step, now, dt, serverNow, if camera then camera.CFrame.Position else at)
	local waiting = math.min(math.max(y.padMost, y.save.pad), y.save.pad + y.income * math.max(0, serverNow - y.at))
	onPad = waiting
	HomeView.step(now, serverNow, if camera then camera.CFrame.Position else at or Vector3.zero, y.base, math.floor(waiting), at)
	Holo.step(now, if camera then camera.CFrame.Position else at or Vector3.zero, y.base)
	if not Reveal.running() then
		-- (Not while theirs is still a surprise.)
		Steady.run("The big stand", RarestView.step, now, if camera then camera.CFrame.Position else at or Vector3.zero, y.base)
	end
	Reveal.step(now, dt, camera)
	local showing = Reveal.running()
	if showing or not camera then
		Afar.clear()
	else
		Afar.step(now, camera.CFrame.Position)
	end
	if showing then
		Herald.over(FIVE) -- (they've gone and opened it)
	end
	local first = y.save.hatching[1]
	Steady.run("The raccoon", Bandit.step, {
		now = now,
		frame = Plot.frame(y.base),
		nest = if first then first.nest else nil,
		rarity = if first then first.rarity else nil,
		new = y.save.step == 1 and y.save.opened == 0 and not y.save.orin.snatched,
		ready = arrived and not Doors.shutting() and not showing,
		at = at,
		character = player.Character,
		camera = camera,
		gui = player:FindFirstChild("PlayerGui"),
	})
	showing = showing or Bandit.filming()
	-- And the raccoon again, for the last of their five stars.
	Steady.run("The practice", Practice.step, {
		now = now,
		dt = dt,
		frame = Plot.frame(y.base),
		save = y.save,
		ready = arrived and not showing and not Doors.shutting() and not Doors.covered() and not Panel.current() and not Orin.chatting() and not training() and not Handset.on() and not Bandit.on() and Cheer.settled(),
		paused = Panel.current() ~= nil or Orin.chatting() or Handset.on(),
		root = root,
		character = player.Character,
		camera = camera,
		gui = player:FindFirstChild("PlayerGui"),
		touch = Menus.touch == true,
	})
	showing = showing or Practice.filming()
	Steady.run("The prize", PrizeView.step, now, dt, Plot.frame(y.base), Cheer.lit(y.save), y.save.step ~= 0 and not Practice.took(), Practice.on(), if camera then camera.CFrame.Position else nil)
	-- (Nobody's own things are cut off by it: not a menu, a chat, a machine, or somebody's first minutes.)
	Steady.run("The show's scene", ShowScene.step, {
		now = now,
		plan = plan,
		t = showT,
		free = arrived and not showing and not Doors.shutting() and not Doors.covered() and not Panel.current() and not Orin.chatting() and not training() and not Handset.on() and not Bandit.on() and not Tour.on() and not fresh(),
		at = at,
		camera = camera,
		gui = player:FindFirstChild("PlayerGui"),
	})
	showing = showing or ShowScene.filming()
	whereabouts = at
	if at then
		sightsee(at)
	end
	Steady.run("How they move", Body.step, {
		now = now,
		at = at,
		eye = if camera and camera.CameraType ~= Enum.CameraType.Scriptable then camera.CFrame.LookVector else nil,
		rise = if root then root.AssemblyLinearVelocity.Y else nil,
		menu = Panel.current() or (if Handset.on() then "Phone" else nil),
		busy = showing or Doors.shutting() or Doors.covered() or training() or Bandit.on() or Practice.on() or Tour.on() or Orin.chatting() or showMe ~= nil,
	}, y.save.won)
	Orin.home({
		now = now,
		dt = dt,
		save = y.save,
		base = y.base,
		at = at,
		eye = if camera then camera.CFrame.Position else at or Vector3.zero,
		pad = waiting,
		ready = First.set(y.save) and not Bandit.on() and not Reveal.running(),
		busy = showing or not arrived or Doors.shutting() or Panel.current() ~= nil or Handset.on() or Practice.on(),
		away = Tour.on(),
	})
	HomeHud.show(not showing)
	if Panel.current() == "Goals" then
		noted("goals")
	elseif Handset.on() then
		noted("phone")
	end
	Steady.run("Orin's sense", Sense.step, {
		now = now,
		save = y.save,
		at = at,
		free = arrived and not showing and not Doors.shutting() and not Doors.covered() and not Panel.current() and not training() and not Handset.on() and not Tour.on() and showMe == nil and Orin.quiet() and not Herald.busy() and Runaway.on(serverNow) == nil and plan == nil,
		about = function(): Ideas.Now
			return ideas(y, serverNow)
		end,
		take = take,
		saw = saw,
		how = Body.how,
	})
	if at and showMe == nil and y.save.step == 0 and flat(at, Plot.frame(y.base).Position) > flat(Plot.CENTRE, Plot.frame(y.base).Position) + 30 then
		once("roamed") -- (past the middle, and nothing over there they've been sent to)
	end
	Tour.step({
		now = now,
		dt = dt,
		busy = showing or not arrived or Doors.shutting() or Doors.covered() or training() or Orin.chatting() or Handset.on() or not HomeHud.button("Pets"),
		quiet = Orin.quiet() and not Herald.busy(),
		from = if camera then onScreen(camera, OrinView.at()) else nil,
		-- (Not with something waiting to be opened, or picked up: that comes first.)
		new = if Practice.on() or (first ~= nil and first.opens <= serverNow) then nil else First.buttons(y.save),
	})
	if showing then
		here = nil
		Trail.step(now, nil, {})
		Cue.edge(now, dt, camera, nil)
		return
	end
	if not Panel.current() then
		Court.remind(now, y.save, big)
	end
	SeeYou.step(now, dt, serverNow, y.save, y.income, arrived and plan == nil and not fresh() and not Doors.shutting() and not Doors.covered() and not Panel.current() and not training() and not Handset.on() and not Bandit.on() and not Practice.on() and not Tour.on() and Orin.quiet() and not Herald.busy() and Runaway.on(serverNow) == nil, true)
	if at and Bandit.near(at) then
		-- (Nothing else matters just now.)
		local spot = at
		here = { title = "STEAL IT BACK!", note = "", ready = true, rush = nil, act = function()
			Bandit.snatch(spot)
		end }
	elseif Practice.on() then
		here = nil
	elseif at and not training() and not Bandit.empty(at) then
		look(y, at, serverNow)
	else
		here = nil
	end
	patient(y, dt, at, serverNow, arrived and not Doors.shutting() and not Doors.covered() and not Panel.current() and not training() and not Handset.on() and not Bandit.on() and not Practice.on() and not Orin.chatting())
	local line, stops, act = goal(y, at, serverNow)
	go = act
	if Tour.naming() then
		-- (One thing at a time: the next one's told when he's done. PLAY's there all the same.)
		line, stops, go, pressing = "Look what you've got now!", {}, nil, nil
	end
	local now_ = if plan and not fresh() then Shows.act(plan, showT) else nil
	if now_ and at and not Bandit.on() then
		-- (There's nothing better to be doing.)
		local light = ShowView.nearest(at, showT)
		local what = Config.Shows.Acts[now_.kind]
		go = nil
		if light and #now_.lights > 0 then
			local into = Config.Shows.Acts[light.kind].mutation
			line = if flat(at, light.spot) <= Config.Shows.reach then "Stay in the light!" else "Stand in a light! It makes a pet " .. tostring(into)
			stops = if flat(at, light.spot) <= Config.Shows.reach then {} else way(Plot.frame(y.base), at, light.spot)
		else
			line, stops = what.line, {}
		end
	end
	if Doors.shutting() then
		line, stops, go = nil, {}, nil -- (on their way: the next thing to do is said when they're there)
	end
	-- The way there: on the ground, over the place, and (when it's behind them) at the edge of the screen.
	local spot, high = Practice.spot()
	if Practice.on() then
		line, go = nil, nil
		stops = if spot then { spot } else {}
	end
	if Panel.current() then
		stops = {}
	end
	Trail.step(now, if at then at - Vector3.new(0, 2.6, 0) else nil, stops, { lit = y.save.step ~= 0 and not Bandit.on() and not Practice.on(), high = if spot then high else nil, bare = spot ~= nil and at ~= nil and flat(at, spot) < 12 })
	Cue.edge(now, dt, camera, if #stops > 0 and not Orin.chatting() then stops[#stops] + Vector3.new(0, 4, 0) else nil)
	-- (A cocoon that finishes while you're elsewhere says so, once.)
	local nests: { { rarity: string, left: number } } = {}
	for _, h in y.save.hatching do
		local key = h.nest .. ":" .. h.opens
		if h.opens <= serverNow and not rang[key] then
			rang[key] = true
			if y.save.step ~= First.OPEN then
				Sounds.play("notice")
			end
		end
		table.insert(nests, { rarity = h.rarity :: string, left = h.opens - serverNow :: number })
	end
	-- (Soonest first.)
	table.sort(nests, function(a, b)
		return a.left < b.left
	end)
	local p = if Panel.current() or Orin.chatting() then nil else here
	local stars = Cheer.step({
		now = now,
		save = y.save,
		at = at,
		from = if camera then onScreen(camera, at) else nil,
		free = arrived and not Doors.shutting() and not Doors.covered() and not Panel.current() and not training() and not Bandit.on() and not Practice.on(),
	})
	local new = fresh()
	HomeHud.update({
		money = math.floor(y.save.money),
		income = y.income,
		fare = Economy.ride(y.save.rides, y.save.money),
		ready = if new then nil else Home.waiting(serverNow),
		nests = nests,
		waiting = #y.save.queue,
		goal = line,
		canGo = go ~= nil,
		canSkip = y.save.step ~= 0 and not First.locked(y.save),
		stars = stars,
		simple = new,
		has = has,
		locked = First.locked(y.save) or Practice.on(),
		fight = Practice.on(),
		press = if First.led(y.save) and not Orin.chatting() and not Orin.suggesting() then pressing else nil,
		prompt = p,
		phone = has("Phone"),
		away = at ~= nil and flat(at, Plot.frame(y.base) * Vector3.new(0, 0, -44)) > 60,
		alert = alert,
		goals = goalsDone(y.save, serverNow),
		friends = if has("Friends") then (player:GetAttribute("Friends") :: any) or 0 else nil,
		boost = y.boost,
		event = if has("Vespera") then Court.chip(serverNow, y.save) else nil,
		owner = player:GetAttribute("Owner") ~= nil,
		shop = Menus.selling(),
		trying = player:GetAttribute("Trying") == true,
		party = party(serverNow, new),
		season = if has("Season") then { name = running.season.name, line = Calendar.ends(running, serverNow), cocoon = running.season.cocoon, colour = running.season.colour } else nil,
	}, dt)
	if camera and camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.FieldOfView += (70 - camera.FieldOfView) * math.min(1, dt * 7)
	end
end

-- The While You Wait phone: at home whenever they like, once the first few minutes are over; and in the arena
-- between rounds, or while there's one on that they're not in. It never stays out over anything that matters.
-- `left`: how long this phase of the round has; `playing`: they're in it.
function Home.phone(now: number, dt: number, phase: string?, left: number, playing: boolean)
	local home, y = Home.atHome(), you
	local clear = arrived and y ~= nil and not Doors.shutting() and not Doors.covered() and not Reveal.running() and not Panel.current() and not Court.inDomain()
	local wait: number? = nil
	if not y or not clear then
		free = false
	elseif home then
		free = (not fresh() or First.sitsOut(y.save)) and has("Phone") and not Orin.chatting() and not training() and not Bandit.on() and not Bandit.filming()
		local others = Home.waiting(Workspace:GetServerTimeNow())
		wait = if others and not others.on then others.left else nil
	else
		free = phase == "Break" or not playing
		wait = if phase == "Break" then left else nil
	end
	Handset.step(now, dt, { free = free, button = not home, left = wait, aside = home })
end

-- Workouts, for everyone near enough to be drawn.
function Home.poses(now: number)
	for _, p in Players:GetPlayers() do
		local character = p.Character
		local kind = character and character:GetAttribute("Training")
		if character and type(kind) == "string" then
			Poses.train(character, kind, now)
		end
	end
end

return Home
