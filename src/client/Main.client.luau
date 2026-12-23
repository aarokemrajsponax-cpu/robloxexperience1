--!strict
-- Maison Noir: client boot. Intro → title over the street → Play → the walk in → the table.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Build = require(ReplicatedStorage.Shared.Build)
local Config = require(ReplicatedStorage.Shared.Config)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Speed = require(ReplicatedStorage.Shared.Speed)
local Voice = require(ReplicatedStorage.Shared.Voice)

local State = require(script.Parent.State)
local Root = require(script.Parent.UI.Root)
local Theme = require(script.Parent.UI.Theme)
local Sound = require(script.Parent.Sound)
local CameraRig = require(script.Parent.Camera)
local Intro = require(script.Parent.UI.Intro)
local Title = require(script.Parent.UI.Title)
local Dialogue = require(script.Parent.UI.Dialogue)
local Prompts = require(script.Parent.UI.Prompts)
local Hud = require(script.Parent.UI.Hud)
local Objective = require(script.Parent.UI.Objective)
local Toast = require(script.Parent.UI.Toast)
local SettingsPanel = require(script.Parent.UI.SettingsPanel)
local BoardPanel = require(script.Parent.UI.BoardPanel)
local HowToPlay = require(script.Parent.UI.HowToPlay)
local Invite = require(script.Parent.UI.Invite)
local Closet = require(script.Parent.Closet)
local BoutiquePanel = require(script.Parent.UI.BoutiquePanel)
local BlackCardPanel = require(script.Parent.UI.BlackCardPanel)
local SuitePanel = require(script.Parent.UI.SuitePanel)
local CirclePanel = require(script.Parent.UI.CirclePanel)
local SuiteView = require(script.Parent.World.SuiteView)
local SaluteView = require(script.Parent.World.SaluteView)
local EventBanner = require(script.Parent.UI.EventBanner)
local SortScreen = require(script.Parent.Table.SortScreen)
local AdmireCard = require(script.Parent.UI.AdmireCard)
local GuestBookPanel = require(script.Parent.UI.GuestBookPanel)
local RegularPlates = require(script.Parent.World.RegularPlates)
local AdminPanel = require(script.Parent.UI.AdminPanel)
local WardrobePanel = require(script.Parent.UI.WardrobePanel)
local LedgerPanel = require(script.Parent.UI.LedgerPanel)
local GiftPanel = require(script.Parent.UI.GiftPanel)
local Acquired = require(script.Parent.UI.Acquired)
local XmasCalendar = require(game:GetService("ReplicatedStorage").Shared.Advent)
local ProductArt = require(script.Parent.UI.ProductArt)
local RegisterPanel = require(script.Parent.UI.RegisterPanel)
local VaultView = require(script.Parent.World.VaultView)
local StaffLife = require(script.Parent.World.StaffLife)
local Counter = require(script.Parent.Table.Counter)
local TableClient = require(script.Parent.Table.TableClient)
local Ambient = require(script.Parent.World.Ambient)
local BallroomView = require(script.Parent.Table.BallroomView)
local Tour = require(script.Parent.World.Tour)
local Perks = require(script.Parent.Perks)
local Controls = require(script.Parent.Controls)
local PerkChips = require(script.Parent.UI.PerkChips)
local DecreePanel = require(script.Parent.UI.DecreePanel)
local CurioState = require(script.Parent.CurioState)
local CurioReveal = require(script.Parent.UI.CurioReveal)
local CuriosPanel = require(script.Parent.UI.CuriosPanel)
local BrainrotSquad = require(script.Parent.UI.BrainrotSquad)
local MenuPanel = require(script.Parent.UI.MenuPanel)
local TradePanel = require(script.Parent.UI.TradePanel)
local PianoPanel = require(script.Parent.UI.PianoPanel)
local DecreeBanner = require(script.Parent.UI.DecreeBanner)
local RainView = require(script.Parent.World.RainView)
local OwnerConsole = require(script.Parent.UI.OwnerConsole)
local Headline = require(script.Parent.UI.Headline)
local GiltBar = require(script.Parent.UI.GiltBar)
local Welcome = require(script.Parent.UI.Welcome)
local FriendBooster = require(script.Parent.UI.FriendBooster)
local ConciergeGuide = require(script.Parent.World.ConciergeGuide)
local Names = require(ReplicatedStorage.Shared.Names)
local BadgeBookPanel = require(script.Parent.UI.BadgeBookPanel)
local CalendarPanel = require(script.Parent.UI.CalendarPanel)
local WelcomeBack = require(script.Parent.UI.WelcomeBack)
-- (What the brainrots earned while the guest was away, as the server said on arrival.)
local awayGilt = 0
local GemShopPanel = require(script.Parent.UI.GemShopPanel)
local Celebrate = require(script.Parent.UI.Celebrate)
local ScreenFX = require(script.Parent.UI.ScreenFX)

local player = Players.LocalPlayer

-- No selection box on a touch screen or with a mouse (only a controller's own, in gold).
Theme.keepSelectionToControllers(player:FindFirstChild("PlayerGui"))

-- First of all: for the owner, anything that breaks shows on screen.
pcall(function()
	require(script.Parent.UI.ErrorNotice).start()
end)

-- Roblox's own chat stays. No health bar, and no player list in the top-right corner (it sat
-- over the house's own keys; the boards show who's here). The inventory, the hotbar, starts put
-- away: the Satchel shows it once the guest is in play (and away from the tables).
for _, kind in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList } do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(kind, false)
	end)
end

State.watch("movement", function(value)
	Ease.motionScale = if value == "Still" then 0 elseif value == "Calm" then 0.6 else 1
end)
Theme.onClick(Sound.ui)
Theme.onHover(Sound.hover)
Root.onDip(Sound.dip)
Sound.preload()
-- (In an attraction: its own music.)
local function attractionMusic()
	local id = Players.LocalPlayer:GetAttribute("Attraction")
	Sound.setAttraction(if type(id) == "string" then id else nil)
end
Players.LocalPlayer:GetAttributeChangedSignal("Attraction"):Connect(attractionMusic)
attractionMusic()
Theme.preloadFonts()

Closet.start()
pcall(function()
	require(script.Parent.NotifyAsk).start()
end)
Sound.wornChime = function()
	local style = Closet.style("chime")
	return if style then style.sound else nil
end
Closet.Message:Connect(function(op: string, m: any)
	if op == "open" then
		if m.panel == "boutique" then
			BoutiquePanel.open()
		elseif m.panel == "wardrobe" then
			-- (Build 127) The mirror opens the Dressing Room: what you own, on you in 3D.
			require(script.Parent.UI.DressingRoom).open()
		elseif m.panel == "ledger" then
			LedgerPanel.open()
		elseif m.panel == "register" then
			RegisterPanel.open()
		elseif m.panel == "blackCard" then
			BlackCardPanel.open()
		elseif m.panel == "suite" then
			-- In a friend's Suite, their bell is theirs: your own is in your Suite.
			local v = SuiteView.visiting()
			if v then
				Toast.show(v.name .. "'s Suite", "Only " .. v.name .. " furnishes it. Your own bell is in your Suite (the Suites key takes you there).", 5)
			else
				SuitePanel.open()
			end
		elseif m.panel == "circles" then
			CirclePanel.open()
		elseif m.panel == "salutes" then
			BoutiquePanel.open("salutes")
		elseif m.panel == "guestBook" then
			GuestBookPanel.open()
		elseif m.panel == "showcase" then
			require(script.Parent.UI.ShowcasePanel).open()
		end
	elseif op == "gift" and type(m.item) == "table" then
		task.delay(2.5, GiftPanel.show, tostring(m.from), m.item)
	elseif op == "acquired" and type(m.item) == "table" then
		local item = m.item
		Acquired.show({
			title = tostring(item.name or "Yours"),
			line = string.upper(tostring(item.kindName or "")) .. "  ·  Permanent: yours for good",
			art = function(holder: Frame, px: number)
				local a = ProductArt.draw(holder, item.kind, item.style, px)
				a.AnchorPoint = Vector2.new(0.5, 0.5)
				a.Position = UDim2.fromScale(0.5, 0.5)
			end,
		})
	elseif op == "pages" and type(m.pages) == "table" then
		local last = m.pages[#m.pages]
		Toast.show("The Ledger", string.format("Page %d turned.", last or 0), 2.5)
	elseif op == "circleOffer" then
		CirclePanel.offer(m)
	elseif op == "notice" then
		Toast.show(tostring(m.title), tostring(m.line), 4)
	elseif op == "levelUp" and type(m.level) == "number" then
		Celebrate.levelUp(m.level, tostring(m.title or ""), if type(m.gilt) == "number" then m.gilt else 0, if type(m.piece) == "string" then m.piece else nil)
	elseif op == "badge" and type(m.name) == "string" then
		Celebrate.badge(m)
	end
end)
-- Every part of the house on this screen starts on its own: one that fails is reported and the
-- rest carry on, so a guest can always walk in and play.
local function start(name: string, fn: () -> ()): boolean
	local message = ""
	local ok = xpcall(fn, function(e: any)
		message = debug.traceback(tostring(e))
	end)
	if not ok then
		warn(string.format("[Maison] %s didn't start on this screen: %s", name, message))
	end
	return ok
end
-- How much the shows may draw on this screen (the graphics level, Glow and sparks, the frame rate).
start("Quality", require(script.Parent.Quality).start)
start("Dialogue", Dialogue.start)
if not start("Prompts", Prompts.start) then
	-- Without the house's own prompts, Roblox's standard ones: every Sit and Speak still works.
	local function plain(p: Instance)
		if p:IsA("ProximityPrompt") then
			p.Style = Enum.ProximityPromptStyle.Default
		end
	end
	for _, d in Workspace:GetDescendants() do
		plain(d)
	end
	Workspace.DescendantAdded:Connect(plain)
end
start("The Black Card", BlackCardPanel.start)
start("The counter", Counter.start)
start("Tables", TableClient.start)
start("The house around you", Ambient.start)
-- (Build 125) A room's title as you step into it, once a visit (UI/RoomTitle).
start("Room titles", function()
	local RoomTitle = require(script.Parent.UI.RoomTitle)
	local FirstStepsR = require(script.Parent.UI.FirstSteps)
	local TitleR = require(script.Parent.UI.Title)
	local PhotoModeR = require(script.Parent.UI.PhotoMode)
	RoomTitle.isBusy = function(): boolean
		local inside = Players.LocalPlayer:GetAttribute("Attraction")
		-- (Build 126: nor in photo mode, whose shot keeps the toasts' layer.)
		return (type(inside) == "string" and inside ~= "")
			or TableClient.isSeated()
			or TitleR.isShowing()
			or Tour.active()
			or PhotoModeR.isActive()
			or not FirstStepsR.settled()
	end
	Ambient.ZoneChanged:Connect(function(zone: string)
		RoomTitle.show(zone)
	end)
end)
-- (Build 113) Each game's own colour and air on this screen (World/AreaMood).
start("Each game's own air", require(script.Parent.World.AreaMood).start)
start("The Grand Ballroom", BallroomView.start)
-- Lights Out on the dance floor (Build 81): its own screen, when it's the Ballroom's evening.
start("Lights Out on the floor", function()
	local floor = (require(ReplicatedStorage.Shared.Config).data :: any).Ballroom.floor
	if floor and floor.enabled == true then
		require(script.Parent.UI.FloorShow).start()
	end
end)
-- The Executive Suite's eyes (Build 115): the cameras' light on the maze's floor, the laser gates,
-- the toolkit's cues and his scan, drawn here for this guest; the heist's screen keeps it told.
start("The Suite's eyes", function()
	local ExecutiveSight = require(script.Parent.World.ExecutiveSight)
	require(script.Parent.UI.ExecutiveHud).sight = ExecutiveSight
	ExecutiveSight.start()
end)
-- The holidays inside the attractions (World/HolidayFX dresses the house itself).
start("Holidays in the attractions", require(script.Parent.World.AttractionDress).start)
start("The Vault", function()
	-- (The display's card sets the domes again as soon as it changes; its photograph is photo mode.)
	local ShowcasePanel = require(script.Parent.UI.ShowcasePanel)
	ShowcasePanel.changed = function(v: { [string]: any })
		VaultView.featured(if type(v.featured) == "table" then v.featured else {})
		SuiteView.retheme()
	end
	ShowcasePanel.photo = function()
		require(script.Parent.UI.PhotoMode).enter()
	end
	-- (The first time ever in the Vault: how a collection is kept, on a card of its own.)
	VaultView.entered = function()
		require(script.Parent.UI.FirstVisit).room("vault")
	end
	VaultView.start()
end)
-- The Grand Auction's "how bidding works", the first time at the rostrum (the server's note).
require(script.Parent.UI.AuctionPanel).firstTime = function(): boolean
	return require(script.Parent.UI.FirstVisit).firstAt("auction")
end
start("The Suite", function()
	SuiteView.playPiano = PianoPanel.private
	SuiteView.start()
end)
start("Seats", require(script.Parent.World.Seating).start)
-- (Build 122) The treadmills: E to run, Get off to step down (Speed for Steal a Luxe).
start("Treadmills", require(script.Parent.World.Exercise).start)
start("AFK mode", require(script.Parent.UI.AfkMode).start)
start("Luxe Lucky Boxes", function()
	require(script.Parent.UI.LuckyBoxPanel).start()
	require(script.Parent.World.LuckyShowroom).start()
end)
-- The owner's flight (switched on only by the server, only for the owner), and the House Party.
start("The owner's flight", require(script.Parent.World.AdminFly).start)
start("The House Party", require(script.Parent.World.DiscoHouse).start)
-- Effects for everyone (the owner's, and Admin Abuse Night's surprises); never moves a guest who
-- is sorting at a table.
start("Effects for everyone", function()
	local AbuseFX = require(script.Parent.World.AbuseFX)
	AbuseFX.isBusy = function(): boolean
		return TableClient.isSeated()
	end
	AbuseFX.start()
end)
-- The owner's headlines, countdowns and giveaways (on every screen); the holidays' looks; auras.
start("Headlines", Headline.start)
start("The herald", function()
	local Herald = require(script.Parent.UI.Herald)
	Herald.busy = function(): boolean
		-- (Build 109: and never over a haul's own moment.)
		local ok, haul = pcall(function()
			return require(script.Parent.UI.Celebrate).showing()
		end)
		return Headline.showing() or State.phase ~= "play" or (ok and haul == true)
	end
	Herald.sound = function(own: boolean)
		Sound.play(if own then "reward" else "chime")
	end
	Herald.start()
end)
-- Maison Prestige in the house: rings of light at the feet of the highest laurels.
start("The laurels", require(script.Parent.World.Laurels).start)
-- (Build 109) The holograms at the Quartermaster's desk and the Basement Stair: their scan and breath.
start("The holograms", require(script.Parent.World.HologramMotion).start)
-- Luxury Island on this screen: its light, the day's pearls, the jets in their liveries.
start("The island", require(script.Parent.World.IslandView).start)
-- The attractions: each one's own screen while (and only while) a guest is in it.
start("The attractions", require(script.Parent.UI.Attraction).start)
start("The Basement's machinery", require(script.Parent.World.BasementMotion).start)
start("Steal a Luxe's night staff", require(script.Parent.World.LuxeSleepers).start)
start("Steal a Luxe's pieces on show", require(script.Parent.World.LuxeShowcase).start)
-- (Build 91) The Hourly Drop in the Foyer: its sign, the case coming down, its lid lifting.
start("The Hourly Drop", function()
	local HourlyDropView = require(script.Parent.World.HourlyDropView)
	HourlyDropView.toast = function(title: string, line: string)
		Toast.show(title, line, 4)
	end
	HourlyDropView.start()
end)
-- The Grand Auction's notices (outbid, a lot won).
start("The Grand Auction", require(script.Parent.UI.AuctionPanel).start)
start("The Grand Auction's stage", require(script.Parent.World.AuctionStage).start)
start("The Boutique's showroom", require(script.Parent.World.MarketShowroom).start)
-- The Concierge's way to a place: gold arrows on the floor, walking.
start("The way about the house", require(script.Parent.World.Wayfinder).start)
start("Holidays", require(script.Parent.World.HolidayFX).start)
start("Auras", require(script.Parent.World.Auras).start)
-- (Build 110) Trails behind guests as they move, and the outfits the house draws on them.
start("Wearables", require(script.Parent.World.Wearables).start)
start("PlateShine", require(script.Parent.World.PlateShine).start)
start("EmoteFX", require(script.Parent.World.EmoteFX).start)
start("Companions", require(script.Parent.World.Companions).start)
start("BrainrotWalkers", require(script.Parent.World.BrainrotWalkers).start)
-- Admin Abuse and the owner's effects drawn on the screen too (over the house as you walk; the
-- sorting screen has its own), and their music.
local walkFX: ScreenFX.FX? = nil
start("Screen effects", function()
	ScreenFX.start()
	walkFX = ScreenFX.walkLayer()
end)
start("Abuse music", require(script.Parent.World.AbuseMusic).start)
start("Now playing", require(script.Parent.UI.NowPlaying).start)
-- The chat: the owner speaks as AJKR (and nobody else can).
start("Chat names", require(script.Parent.UI.ChatNames).start)
-- Admin Abuse as a show: the opening, the owner's hologram and the giant, the realms, the owner's
-- gifts and the finale (the camera only moves for a guest who isn't at a table).
start("Admin Abuse's show", function()
	local AbuseShow = require(script.Parent.World.AbuseShow)
	AbuseShow.isBusy = function(): boolean
		return TableClient.isSeated()
	end
	AbuseShow.cameraMoment = CameraRig.moment
	AbuseShow.cameraShake = CameraRig.shake
	TableClient.onGolden = AbuseShow.noteGolden
	AbuseShow.start()
end)
-- Tips at the foot of the screen, one at a time and never often (UI/Hints).
start("Tips", function()
	local Hints = require(script.Parent.UI.Hints)
	local AbuseShow = require(script.Parent.World.AbuseShow)
	-- (Build 124) Never over a new guest's first steps (the gift, the first Gilt): one thing at a time.
	local FirstStepsT = require(script.Parent.UI.FirstSteps)
	Hints.isBusy = function(): boolean
		-- (Build 148) Not over a notice or the gold hand either: on a phone, a new guest's first goal
		-- had the "First Gilt collected" notice, the hand's card and a tip all up at once.
		local GuideHandT = require(script.Parent.UI.GuideHand)
		return TableClient.isSeated() or AbuseShow.openingUp() or AbuseShow.cardUp() or not FirstStepsT.settled() or Toast.showing() or GuideHandT.active() or CurioReveal.showing()
	end
	Hints.giveWay = CurioReveal.showing
	TableClient.Seated.Event:Connect(Hints.noteSat)
	Hints.start()
end)
-- And its party: the house dancing to the beat (the floor, the stair, the ceiling, the brainrots),
-- the Gold Tile and the Piñata; at a table, the sorting screen dances instead.
start("Admin Abuse's party", function()
	local AbuseParty = require(script.Parent.World.AbuseParty)
	AbuseParty.isBusy = function(): boolean
		return TableClient.isSeated()
	end
	AbuseParty.tableBeat = function(b: number, colour: Color3, mega: boolean)
		SortScreen.partyBeat(b, colour, mega)
	end
	AbuseParty.tableStop = SortScreen.partyStop
	AbuseParty.toast = function(title: string, line: string)
		Toast.show(title, line, 3.5)
	end
	AbuseParty.shake = CameraRig.shake
	AbuseParty.start()
end)
GemShopPanel.getGems = function()
	CuriosPanel.open("gems")
end
OwnerConsole.openClassic = function(page: string?)
	AdminPanel.open(page)
end
-- Curios, Gems, trading, and the Menu's tiles.
start("Curios", function()
	CurioState.start()
	TradePanel.start()
	CurioState.Message:Connect(function(op: string, m: any)
		if op == "found" and type(m.id) == "string" then
			CurioReveal.show(m.id, tostring(m.line or ""), if type(m.gilt) == "number" then m.gilt else 0, if type(m.mut) == "string" then m.mut else nil)
		elseif op == "mutated" and type(m.id) == "string" and type(m.mut) == "string" then
			-- (Build 112) A brainrot walking with this guest caught a mutation in Admin Abuse.
			local info = (require(ReplicatedStorage.Shared.Brainrots) :: any).Mutations[m.mut]
			if info then
				CurioReveal.show(m.id, string.format("%s turned it %s", tostring(m.why or "Admin Abuse"), info.name), 0, m.mut, true)
			end
		elseif op == "welcomeGift" then
			-- (Build 93) The house's welcome gift: choose your first brainrot.
			-- (Build 123: the first of a new guest's first steps, UI/FirstSteps.)
			require(script.Parent.UI.FirstSteps).offered()
			require(script.Parent.UI.WelcomeGiftPanel).offer(m)
		elseif op == "tutorial" then
			-- (Build 146) A brand-new guest: how the house works in three cards, then the gift
			-- (its last card's key, or a skip, opens it). The first steps wait for it as for the gift.
			require(script.Parent.UI.FirstSteps).offered()
			require(script.Parent.UI.Tutorial).start(m)
		elseif op == "firstGilt" and type(m.gilt) == "number" then
			-- (Build 145) The house paid the gift's first jar in (the safety net under the first Gilt).
			require(script.Parent.UI.FirstSteps).paidIn(m.gilt)
		elseif op == "luckyBox" and type(m.result) == "table" then
			require(script.Parent.UI.LuckyBoxPanel).reveal(m.result)
		elseif op == "luckyPull" then
			require(script.Parent.UI.LuckyBoxPanel).pulled(m)
		elseif op == "gems" and type(m.amount) == "number" then
			Acquired.show({ kicker = "Gems added", title = string.format("+%d Gems", m.amount), line = string.format("You hold %d. Thank you.", CurioState.gems), glyph = "💎", tone = Color3.fromRGB(150, 200, 255) })
		-- The brainrot squad: what it earned while you were away, a full jar, a Feast, the Penthouse.
		elseif op == "away" and type(m.gilt) == "number" then
			-- (Told on the Welcome back card, with its Collect key; a toast only if no card comes.)
			awayGilt = math.max(awayGilt, math.floor(m.gilt))
			WelcomeBack.noteAway(m.gilt, tonumber(m.offline), tonumber(m.seconds), tonumber(m.offlineRate))
		elseif op == "jarFull" and type(m.gilt) == "number" then
			-- (Build 131) A card with Collect (and, once a session, the Butler), unless at a table.
			if require(script.Parent.UI.QuickDock).isSorting() then
				Toast.show("Tip jar full", string.format("%s Gilt waiting. Collect it so your squad keeps earning.", BrainrotSquad.commas(m.gilt)), 6)
			else
				require(script.Parent.UI.JarFullCard).show(m.gilt, if type(m.butler) == "number" then m.butler else nil)
			end
		elseif op == "feast" and type(m.gilt) == "number" then
			Toast.show("Brainrot Feast", string.format("+%s Gilt, eight hours of your squad at once.", BrainrotSquad.commas(m.gilt)), 5)
		elseif op == "penthouse" then
			Toast.show("Brainrot Penthouse", "Six places in your squad now, for good.", 5)
		elseif op == "frenzy" and type(m.seconds) == "number" then
			Toast.show(if m.overtime then "Squad Overtime" else "Meme Frenzy", string.format("Your squad earns ×%d for the next %d minutes.", if type(m.mult) == "number" then m.mult else 2, math.floor(m.seconds / 60 + 0.5)), 6)
		end
	end)
	AdmireCard.trade = TradePanel.invite
	-- The quick dock: Collection, Trade, Wardrobe, Gems and Invite, one tap away (C, T, V).
	local QuickDock = require(script.Parent.UI.QuickDock)
	-- (Build 102) HOUSE TOUR: the optional walk round the house with the Concierge.
	QuickDock.houseTour = function()
		HowToPlay.tour()
	end
	-- (Build 102) The quiet guide: one next step at a time, each once ever (UI/Guidance).
	do
		local Guidance = require(script.Parent.UI.Guidance)
		Guidance.targets = {
			play = Hud.playTarget,
			suites = QuickDock.suitesTarget,
			shop = Hud.shopTarget,
			collection = QuickDock.collectionTarget,
		}
		Guidance.busy = function(): boolean
			local ok, busy = pcall(function()
				return Tour.active() or require(script.Parent.UI.Elevator).riding() or require(script.Parent.UI.LoadIn).active() or Title.isShowing() or Intro.playing()
			end)
			return not ok or busy == true
		end
		Guidance.start()
		-- (After an Admin Abuse night, a newcomer is shown the rest of the house, once.)
		require(script.Parent.World.AbuseShow).ended = Guidance.afterEvent
	end
	QuickDock.openCollection = function()
		-- (Build 87: opening it is what the guiding hand asked for: noted as done.)
		pcall(require(script.Parent.UI.CollectionHint).opened)
		CuriosPanel.open("squad")
	end
	QuickDock.openTrades = function()
		CuriosPanel.open("trades")
	end
	QuickDock.openWardrobe = function()
		require(script.Parent.UI.DressingRoom).open()
	end
	-- (Build 127) The rest of the wardrobe (tables, lamps... and what's still to find).
	require(script.Parent.UI.DressingRoom).openFull = WardrobePanel.open
	QuickDock.openCodes = function()
		require(script.Parent.UI.CodesPanel).open()
	end
	-- (Build 111) The Calendar key, and its pip whenever today's gift is waiting: looked at on
	-- arrival, whenever a panel closes (a gift just unwrapped), and every ten minutes (the day
	-- turns at midnight UTC).
	QuickDock.openCalendar = CalendarPanel.open
	task.spawn(function()
		local last = 0
		local function look()
			if os.clock() - last < 5 then
				return
			end
			last = os.clock()
			local st = CalendarPanel.state()
			pcall(QuickDock.setGiftReady, type(st) == "table" and st.ready == true)
		end
		task.wait(3)
		look()
		local Root = require(script.Parent.UI.Root)
		Root.PanelsChanged:Connect(function()
			if not Root.isOpen() then
				task.delay(0.5, look)
			end
		end)
		while true do
			task.wait(600)
			look()
		end
	end)
	QuickDock.openGems = function()
		GemShopPanel.open()
	end
	require(script.Parent.UI.StreakKeep).openGems = function()
		GemShopPanel.open()
	end
	QuickDock.invite = TradePanel.invite
	QuickDock.inviteFriend = require(script.Parent.UI.Invite).house
	QuickDock.say = function(title: string, line: string)
		Toast.show(title, line, 3.5)
	end
	QuickDock.isSeated = function(): boolean
		return TableClient.isSeated() or Root.isOpen()
	end
	QuickDock.isSorting = function(): boolean
		-- (Away under the Home Screen too: it has the guest's keys of its own.)
		return TableClient.isSeated() or SortScreen.isOpen() or Title.isShowing()
	end
	QuickDock.start()
	-- The Satchel: the hotbar (the Suite's pistol and decoy, the squad, starred curios), put away
	-- at the tables, under the Home Screen and while a panel is open (so it never sits over one).
	pcall(function()
		local Satchel = require(script.Parent.Satchel)
		Satchel.hidden = function(): boolean
			-- (Build 87: and under an attraction's loading screen.)
			return QuickDock.isSorting() or Root.isOpen() or require(script.Parent.UI.LoadIn).active()
		end
		Satchel.start()
	end)
	-- The key to watch a fireworks show stands at the foot of the dock, under Invite.
	local Fireworks = require(script.Parent.World.Fireworks)
	QuickDock.watchPressed = function()
		Fireworks.watch(not Fireworks.isWatching())
	end
	Fireworks.dockKey = QuickDock.setWatch
	TableClient.Seated.Event:Connect(function()
		QuickDock.setSeated(true)
	end)
	TableClient.Left.Event:Connect(function()
		QuickDock.setSeated(false)
	end)
	for _, tile in {
		{ id = "directory", title = "Every game", line = "Every game, and the way there.", glyph = "🎲", open = function()
			require(script.Parent.UI.DirectoryPanel).open()
		end },
		{ id = "today", title = "Today in the house", line = "The day's hunt, the House Rule, the week's card.", glyph = "🔎", open = function()
			require(script.Parent.UI.TodayPanel).open()
		end },
		{ id = "daily", title = if XmasCalendar.active() then "The Christmas Calendar" else "The Evening Calendar", line = if XmasCalendar.active() then "A gift a day: twenty-five to unwrap." else "A present for every day you come.", glyph = if XmasCalendar.active() then "🎁" else "🗓️", open = CalendarPanel.open },
		{ id = "collection", title = "Your Collection", line = "Your brainrots, their tip jar, every curio.", glyph = "🏺", open = function()
			CuriosPanel.open("squad")
		end },
		{ id = "trading", title = "Trading", line = "Trade curios with other guests.", glyph = "🤝", open = function()
			CuriosPanel.open("trades")
		end },
		{ id = "gems", title = "Gems", line = "Gem packs, and what Gems buy.", glyph = "💎", open = function()
			CuriosPanel.open("gems")
		end },
		{ id = "gemShop", title = "The Gem Shop", line = "Auras, titles and Surges, for Gems.", glyph = "✨", open = function()
			GemShopPanel.open()
		end },
		{ id = "wheel", title = "The Gilded Wheel", line = "A free spin a day. Odds on the wheel.", glyph = "🎡", open = function()
			require(script.Parent.UI.WheelPanel).open()
		end },
		{ id = "ascension", title = "Ascension", line = "Spend Gilt to earn more, for good.", glyph = "✦", open = function()
			require(script.Parent.UI.AscensionPanel).open()
		end },
		{ id = "badges", title = "The Badge Book", line = "Every badge, and how far along you are.", glyph = "🏅", open = function()
			BadgeBookPanel.open()
		end },
		{ id = "boutique", title = "The Boutique", line = "Looks everyone sees, brainrots, boosts.", glyph = "🛍️", open = function()
			BoutiquePanel.open()
		end },
		{ id = "wardrobe", title = "The Dressing Room", line = "Try on your looks in 3D, and wear them.", glyph = "👔", open = function()
			require(script.Parent.UI.DressingRoom).open()
		end },
		{ id = "ledger", title = "The Ledger", line = "This term's rewards, page by page.", glyph = "📖", open = LedgerPanel.open },
		{ id = "register", title = "The Register", line = "The house's badges and your records.", glyph = "🏅", open = RegisterPanel.open },
		{ id = "guestbook", title = "The Livre d'Or", line = "Sign the guest book, and read who came.", glyph = "✒️", open = GuestBookPanel.open },
		{ id = "circle", title = "Your Circle", line = "Your club of friends in the house.", glyph = "⭕", open = CirclePanel.open },
		{ id = "help", title = "How to play", line = "The tables, the cases, and the house.", glyph = "❔", open = function()
			HowToPlay.open()
		end },
		{ id = "settings", title = "Settings", line = "Sound, camera, motion, and your perks.", glyph = "⚙️", open = SettingsPanel.open },
	} do
		MenuPanel.add(tile :: any)
	end
end)
-- The holiday games: Trick or Treat on Hallows Lane, the Turkey Round-Up in the Harvest Field,
-- Santa's sleigh to the North Pole (and the gifts it brings home), the Great Egg Hunt. Their key
-- stands at the foot of the dock while one is on; the objective card says what to do next.
start("The holiday games", function()
	local HolidayPlay = require(script.Parent.World.HolidayPlay)
	local GiftOpening = require(script.Parent.UI.GiftOpening)
	local QuickDock = require(script.Parent.UI.QuickDock)
	HolidayPlay.dockKey = QuickDock.setHoliday
	QuickDock.holidayPressed = HolidayPlay.press
	HolidayPlay.say = function(title: string, line: string)
		Toast.show(title, line, 4)
	end
	HolidayPlay.openGifts = GiftOpening.open
	GiftOpening.changed = HolidayPlay.setPending
	GiftOpening.ride = HolidayPlay.ride
	HolidayPlay.goalChanged = function()
		Objective.refresh()
	end
	Objective.holiday = HolidayPlay.goal
	HolidayPlay.start()
end)
start("Event effects", require(script.Parent.World.EventFX).start)
start("The Terrace Bar", function()
	require(script.Parent.UI.BarPanel).start()
	require(script.Parent.World.Treats).start()
end)
start("Salutes", SaluteView.start)
start("The lift", require(script.Parent.World.LiftView).start)
-- (Build 102) The elevator to the private floors, and only the wings that matter drawn here.
start("The elevator", require(script.Parent.UI.Elevator).start)
start("The private wings", require(script.Parent.World.WingView).start)
-- (Build 102) No hard cuts: a long move fades up softly instead of the camera snapping.
do
	local Smooth = require(script.Parent.World.Smooth)
	Smooth.covered = function(): boolean
		return require(script.Parent.UI.Elevator).riding() or require(script.Parent.UI.LoadIn).active() or Title.isShowing() or Intro.playing()
	end
	start("Smooth moves", Smooth.start)
end
-- (Build 102) How much this screen draws, scaled to the device (UI/Quality).
start("Quality", require(script.Parent.UI.Quality).start)
start("Events", EventBanner.start)
-- (Build 113) The Hot Spot: a pill at the top, and its card.
start("Tonight", function()
	local HotSpotCard = require(script.Parent.UI.HotSpotCard)
	local FirstStepsHS = require(script.Parent.UI.FirstSteps)
	-- (Build 126) Not behind the WELCOME banner, and not during a new guest's first steps.
	HotSpotCard.isBusy = function(): boolean
		return Welcome.showing() or not FirstStepsHS.settled()
	end
	HotSpotCard.go = function(place: string)
		if place == "grandprix" then
			Remotes.event("Travel"):FireServer({ op = "go", place = "grandPrix" })
		else
			Tour.tryNow(place)
		end
	end
	HotSpotCard.start()
end)
-- (Build 129) The house's gifts for time played: the chip bottom left, the ladder behind it.
-- (Build 130) Ascension: its moment when a guest rises, and a word (once a level) when they
-- first have the Gilt to.
start("Ascension", function()
	local LocalPlayer = game:GetService("Players").LocalPlayer
	local AscensionPanel = require(script.Parent.UI.AscensionPanel)
	local AscRules = require(ReplicatedStorage.Shared.Ascension)
	AscensionPanel.celebrate = function(level: number)
		require(script.Parent.UI.Celebrate).ascension(AscRules.numeral(level), AscRules.colour(level), AscRules.multText(AscRules.mult(level)))
	end
	local told = -1
	local function check()
		local level = tonumber(LocalPlayer:GetAttribute("Ascension")) or 0
		local price = tonumber(LocalPlayer:GetAttribute("AscendNext"))
		local gilt = tonumber(LocalPlayer:GetAttribute("Gilt")) or 0
		if price and gilt >= price and told ~= level then
			told = level
			Toast.show("You can Ascend", string.format("Ascension %s: everything you earn %s, for good. Menu → Ascension.", AscRules.numeral(level + 1), AscRules.multText(AscRules.mult(level + 1))), 6)
		end
	end
	LocalPlayer:GetAttributeChangedSignal("Gilt"):Connect(check)
	LocalPlayer:GetAttributeChangedSignal("AscendNext"):Connect(check)
end)
start("Play gifts", function()
	local PlayGiftsPanel = require(script.Parent.UI.PlayGiftsPanel)
	local FirstStepsPG = require(script.Parent.UI.FirstSteps)
	PlayGiftsPanel.hidden = function(): boolean
		return require(script.Parent.UI.QuickDock).isSorting() or Welcome.showing() or not FirstStepsPG.settled()
	end
	PlayGiftsPanel.dock = function()
		local QD = require(script.Parent.UI.QuickDock)
		return QD.bottom(), QD.right()
	end
	PlayGiftsPanel.reveal = function(r: { [string]: any })
		if type(r.id) == "string" then
			CurioReveal.show(r.id, "A gift from the house, for your time here", nil, if type(r.mut) == "string" then r.mut else nil)
		end
	end
	PlayGiftsPanel.start()
end)
-- (Build 139) The living house: the day's hunt drawn here (found pieces hidden), the TODAY chip
-- beside the wheel's (or the play gifts'), its panel, and what the server says (finds, stamps, the
-- week's prize, the House Fund).
start("The living house", function()
	local TodayPanel = require(script.Parent.UI.TodayPanel)
	local LivingHunt = require(script.Parent.World.LivingHunt)
	local FirstStepsT = require(script.Parent.UI.FirstSteps)
	LivingHunt.start()
	TodayPanel.hidden = function(): boolean
		return require(script.Parent.UI.QuickDock).isSorting() or Welcome.showing() or not FirstStepsT.settled()
	end
	TodayPanel.beside = function()
		local wheel = require(script.Parent.UI.WheelPanel).chip()
		if wheel and wheel.Parent and wheel.Visible then
			return wheel
		end
		local gifts = require(script.Parent.UI.PlayGiftsPanel).chip()
		return if gifts and gifts.Parent and gifts.Visible then gifts else nil
	end
	TodayPanel.invite = Invite.hunt
	TodayPanel.gilt = function(n: number)
		if n > 0 then
			require(script.Parent.UI.GiltBurst).fly(nil, n)
		end
	end
	TodayPanel.burst = LivingHunt.burst
	TodayPanel.prize = function(item: { [string]: any })
		Acquired.show({
			kicker = "The week's card: filled",
			title = tostring(item.name or "Yours"),
			line = string.upper(tostring(item.kindName or "")) .. "  ·  Never sold: yours for good",
			art = function(holder: Frame, px: number)
				local a = ProductArt.draw(holder, item.kind, item.style, px)
				a.AnchorPoint = Vector2.new(0.5, 0.5)
				a.Position = UDim2.fromScale(0.5, 0.5)
			end,
		})
	end
	TodayPanel.start()
	Remotes.event("Living").OnClientEvent:Connect(function(m: any)
		if type(m) == "table" then
			TodayPanel.heard(m)
		end
	end)
end)
-- (Build 131) The Gilded Wheel: its chip beside the play gifts' while a spin waits, its card.
start("The Gilded Wheel", function()
	local WheelPanel = require(script.Parent.UI.WheelPanel)
	local PlayGiftsPanel = require(script.Parent.UI.PlayGiftsPanel)
	local FirstStepsW = require(script.Parent.UI.FirstSteps)
	WheelPanel.hidden = function(): boolean
		return require(script.Parent.UI.QuickDock).isSorting() or Welcome.showing() or not FirstStepsW.settled()
	end
	WheelPanel.beside = function()
		return PlayGiftsPanel.chip()
	end
	WheelPanel.reveal = function(r: { [string]: any })
		if type(r.id) == "string" then
			CurioReveal.show(r.id, "Won on the Gilded Wheel", nil, if type(r.mut) == "string" then r.mut else nil)
		end
	end
	WheelPanel.start()
end)
-- Purchases: the perks this guest holds, and what the whole house sees (decrees, rains).
start("Perks", function()
	Perks.Message:Connect(function(op: string, m: any)
		if op == "notice" then
			Toast.show(tostring(m.title), tostring(m.line), 4)
		elseif op == "decree" then
			DecreeBanner.decree(m)
		elseif op == "rain" then
			RainView.rain(m)
		elseif op == "rainShare" then
			RainView.share(m)
		elseif op == "spectacle" and type(m.key) == "string" then
			require(script.Parent.World.SuiteSpectacle).play(m.key, m.seconds, m.variant)
		elseif op == "pianoOffer" then
			PianoPanel.offer()
		elseif op == "pianoEnd" then
			PianoPanel.ended(m)
		end
	end)
	Perks.start()
	PerkChips.openDecree = DecreePanel.open
	PerkChips.openPiano = PianoPanel.offer
	PianoPanel.zone = function(): string
		return Ambient.zone
	end
	PianoPanel.start()
	-- (The keys run the width of the screen: the dock steps aside while they're up.)
	PianoPanel.onPlaying = function(on: boolean)
		require(script.Parent.UI.QuickDock).setPiano(on)
	end
	PerkChips.start()
	-- (Build 88) The brainrots' boosters, as the server last said.
	local function boostsNow()
		local sq = CurioState.squad
		PerkChips.setBoosts(if type(sq) == "table" then sq.boosts else nil)
	end
	CurioState.Changed:Connect(boostsNow)
	boostsNow()
end)
-- At a table the sorting screen is the whole picture: the strip of events, the Gilt bar and the
-- perk chips step aside (and come back on leaving). On its own, so nothing that fails to start
-- above can leave them lying across the cloth; each step on its own too.
start("At the table", function()
	EventBanner.onSeatedLine = SortScreen.setEvent
	local function seated(on: boolean)
		pcall(EventBanner.setSeated, on)
		pcall(function()
			require(script.Parent.UI.HotSpotCard).hide(on)
		end)
		pcall(GiltBar.setSeated, on)
		pcall(PerkChips.setHidden, on)
		pcall(FriendBooster.setSeated, on)
		if walkFX then
			pcall(ScreenFX.setEnabled, walkFX, not on)
		end
	end
	TableClient.Seated.Event:Connect(function()
		seated(true)
	end)
	TableClient.Left.Event:Connect(function()
		seated(false)
	end)
end)
AdmireCard.openBoutique = function(tab, forGuest)
	BoutiquePanel.open(tab, forGuest)
end
AdmireCard.isSeated = TableClient.isSeated
start("Admire", AdmireCard.start)
require(script.Parent.UI.BallroomPanel).openSalutes = function()
	BoutiquePanel.open("salutes")
end
start("Usual tables", RegularPlates.start)
start("Staff", StaffLife.start)

-- The player's own controls (Roblox's): taken away only at a table, in photo mode, or under the
-- optional title screen. (Client/Controls never waits for Roblox's PlayerModule: it can come late,
-- or not at all, and the house's start must never stop for it.)
local function setControls(on: boolean)
	Controls.set(on)
end

-- Walk by default; hold Shift (or click the left stick) to run.
local running = false
local function applySpeed()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		-- One speed from every effect (Shared/Speed): the house's Quickstep event and VIP Velocity
		-- Elite (the server sets "SpeedPerk" only for a guest who owns it and hasn't switched it off).
		humanoid.WalkSpeed = Speed.resolve(running, Workspace:GetAttribute("SpeedBoost"), Speed.perkOf(player), player:GetAttribute("AdminSpeed"), player:GetAttribute("SpeedTrained"), player:GetAttribute("Attraction"))
	end
end
-- In or out of an attraction: the few with their own pace keep it (Shared/Speed).
player:GetAttributeChangedSignal("Attraction"):Connect(function()
	applySpeed()
end)
-- Steal a Luxe's Stride and the weight of the bag (only the server sets it, only in the residence).
player:GetAttributeChangedSignal("SpeedTrained"):Connect(function()
	applySpeed()
end)
Workspace:GetAttributeChangedSignal("SpeedBoost"):Connect(function()
	applySpeed()
end)
player:GetAttributeChangedSignal("SpeedPerk"):Connect(function()
	applySpeed()
end)
-- The owner's own speed (only the server sets it, only for the owner).
player:GetAttributeChangedSignal("AdminSpeed"):Connect(function()
	applySpeed()
end)
ContextActionService:BindAction("MaisonRun", function(_, state, input)
	if input.KeyCode == Enum.KeyCode.ButtonL3 then
		if state == Enum.UserInputState.Begin then
			running = not running
		end
	else
		running = state == Enum.UserInputState.Begin
	end
	applySpeed()
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)

local function quickSit(mode: string?)
	if TableClient.isSeated() then
		return
	end
	task.spawn(function()
		local ok, seated = pcall(function()
			return Remotes.func("QuickSit"):InvokeServer(mode or "room")
		end)
		if not ok or not seated then
			Toast.show(if mode == "nightly" then "Tonight's table" else "The Salon", "Every table is taken. One will be free shortly.", 4)
		end
	end)
end

local hudStarted = false
local ownerKeyShown = false
local function startHud()
	if hudStarted then
		return
	end
	hudStarted = true
	start("The keys", function()
		Hud.start(SettingsPanel.open, TableClient.leave)
		Hud.setShopKey(function()
			BoutiquePanel.open()
		end)
		-- (Build 96: the first haul's celebration has a key to the Boutique's front page.)
		require(script.Parent.UI.Celebrate).openBoutique = function()
			BoutiquePanel.open("featured")
		end
		Hud.setHelpKey(HowToPlay.open)
		Hud.setMenuKey(MenuPanel.open)
		-- (The Maison Directory: every game in the house on a card, first in the row.)
		Hud.setPlayKey(function()
			require(script.Parent.UI.DirectoryPanel).open()
		end)
		ContextActionService:BindAction("MaisonMenu", function(_, state)
			if state == Enum.UserInputState.Begin and not TableClient.isSeated() then
				MenuPanel.open()
			end
			return Enum.ContextActionResult.Pass
		end, false, Enum.KeyCode.M)
	end)
	-- The live Gilt bar (Gilt, Gems, level), out of the way at a table or under a panel.
	start("The Gilt bar", function()
		GiltBar.openGems = function()
			GemShopPanel.open()
		end
		GiltBar.openGilt = function()
			BoutiquePanel.open("buyGilt")
		end
		GiltBar.openBadges = BadgeBookPanel.open
		-- (Build 116) The season's currency in the bar opens its stall.
		local FestStall = require(script.Parent.UI.FestStall)
		GiltBar.openFests = FestStall.open
		FestStall.start()
		-- (Build 88: the level beside the Fortune opens the same Badge Book.)
		require(script.Parent.UI.FortunePlaque).openLevel = BadgeBookPanel.open
		GiltBar.isBusy = function(): boolean
			return TableClient.isSeated() or State.phase ~= "play"
		end
		GiltBar.start()
	end)
	-- The Fortune plaque under it (what the house is about: build your fortune), and the herald
	-- (feats told to the whole house).
	start("The Fortune plaque", function()
		local FortunePlaque = require(script.Parent.UI.FortunePlaque)
		FortunePlaque.open = require(script.Parent.UI.FortunePanel).open
		FortunePlaque.start()
	end)
	-- The Friend Booster, in the bottom-right corner (out of the way at a table or under a panel).
	start("The Friend Booster", function()
		FriendBooster.setSeated(TableClient.isSeated())
		FriendBooster.start()
	end)
	-- The Owner Console: a key only the owner sees (the server checks every request), opened by
	-- itself, with a welcome, when they arrive.
	local function ownerKey()
		-- (The owner, or an admin the owner appointed: the server checks every request either way.)
		if (player:GetAttribute("MaisonAdmin") == true or player:GetAttribute("MaisonStaff") == true) and not ownerKeyShown then
			ownerKeyShown = true
			Hud.setOwnerKey(function()
				OwnerConsole.open()
			end)
			ContextActionService:BindAction("MaisonHouseControls", function(_, state)
				if state == Enum.UserInputState.Begin then
					OwnerConsole.toggle()
				end
				return Enum.ContextActionResult.Sink
			end, false, Enum.KeyCode.Semicolon)
			if Config.data.Admin.consoleOnJoin then
				task.delay(1.5, function()
					if not TableClient.isSeated() then
						OwnerConsole.welcome()
					end
				end)
			end
		end
	end
	ownerKey()
	player:GetAttributeChangedSignal("MaisonAdmin"):Connect(ownerKey)
	player:GetAttributeChangedSignal("MaisonStaff"):Connect(ownerKey)
	-- What to do next, under the keys while you walk (stepping aside while something bigger holds
	-- the screen: the Meme Takeover, the Golden Transformation, a holiday's title, an effect's big
	-- words, Admin Abuse's arrival card and gifts, a headline, a badge coming in, the sleigh ride).
	start("Objective", function()
		local MemeTakeover = require(script.Parent.World.MemeTakeover)
		local AbuseFX = require(script.Parent.World.AbuseFX)
		local AbuseShow = require(script.Parent.World.AbuseShow)
		local Midas = require(script.Parent.World.Midas)
		local Stagecraft = require(script.Parent.World.Stagecraft)
		local SleighRide = require(script.Parent.World.SleighRide)
		Objective.isBusy = function(): boolean
			-- (Build 117: nor while the Concierge walks a new guest round; he says where to go.)
			-- (Build 123: nor over a curio's reveal: the first Gilt's card comes after the gift's.)
			return MemeTakeover.isRunning() or Midas.isRunning() or Stagecraft.titleUp() or AbuseFX.bannerUp() or AbuseShow.cardUp() or AbuseShow.openingUp() or Headline.showing() or Celebrate.badgeUp() or SleighRide.riding() or Tour.active() or CurioReveal.showing()
		end
		-- (Build 123) A brand-new guest's first steps: the gift, the first Gilt, the first game.
		local FirstSteps = require(script.Parent.UI.FirstSteps)
		Objective.first = FirstSteps.goal
		-- (Build 125) While the gift waits to be answered, no "next" card beside it.
		Objective.holding = function(): boolean
			return not FirstSteps.settled() and FirstSteps.goal() == nil
		end
		FirstSteps.refresh = function()
			task.defer(Objective.refresh)
		end
		-- (Build 149) Heist first: the goal's key goes straight into Steal a Luxe; the calm HUD lifts
		-- once the first haul is claimed; the heist's screen says when a haul is banked, and its
		-- results say when they're claimed (the funnel's "reward claimed").
		FirstSteps.go = function()
			Tour.tryNow("luxe")
		end
		FirstSteps.heistChanged = function()
			Root.setCalm(FirstSteps.calm())
		end
		local LuxeHudM = require(script.Parent.UI.LuxeHud)
		LuxeHudM.onBanked = function(m: { [string]: any })
			if m.first == true then
				FirstSteps.banked()
			end
			-- (The goal card knows a haul is in: the first-upgrade goal comes next.)
			local guest = State.guest
			if guest then
				if type(guest.luxe) ~= "table" then
					guest.luxe = { hauls = 0, upgraded = false }
				end
				local had = tonumber(guest.luxe.hauls) or 0
				guest.luxe.hauls = math.max(1, if m.first == true then had else had + 1)
			end
		end
		local HaulResultsM = require(script.Parent.UI.HaulResults)
		HaulResultsM.claimed = function(first: boolean)
			pcall(State.funnel, 4)
			if first then
				FirstSteps.rewardClaimed()
			end
			task.defer(Objective.refresh)
		end
		HaulResultsM.purse = function(): number
			local g = player:GetAttribute("Gilt")
			return if type(g) == "number" then g else 0
		end
		FirstSteps.keyTarget = Objective.keyTarget
		FirstSteps.isBusy = function(): boolean
			return CurioReveal.showing() or Welcome.showing() or Root.isOpen("WelcomeGift") or Root.isOpen("Tutorial")
		end
		-- (Build 146) The introduction's cards: after the WELCOME banner; the gold hand on the
		-- Fortune plaque and the Gilt bar; its last card opens the gift.
		local Tutorial = require(script.Parent.UI.Tutorial)
		Tutorial.isBusy = function(): boolean
			return Welcome.showing() or Title.isShowing() or CurioReveal.showing()
		end
		Tutorial.targets = function(): { [string]: GuiObject? }
			local bar = Root.hud:FindFirstChild("GiltBar")
			local slot = if bar then bar:FindFirstChild("Gilt") else nil
			local gilt: GuiObject? = nil
			if slot and slot:IsA("GuiObject") and bar and bar:IsA("GuiObject") and bar.Visible then
				gilt = slot
			else
				local mini = Root.hud:FindFirstChild("GiltMini")
				gilt = if mini and mini:IsA("GuiObject") and mini.Visible then mini else nil
			end
			return { fortune = require(script.Parent.UI.FortunePlaque).target(), gilt = gilt }
		end
		Tutorial.point = function(target: GuiObject)
			-- (The hand alone, with no card of its own: the introduction's card says what it is.)
			require(script.Parent.UI.GuideHand).point(target, "", "")
		end
		Tutorial.unpoint = function()
			local GuideHand = require(script.Parent.UI.GuideHand)
			if GuideHand.active() then
				GuideHand.clear()
			end
		end
		Tutorial.offerGift = function(m: { [string]: any })
			require(script.Parent.UI.WelcomeGiftPanel).offer(m)
		end
		FirstSteps.toast = function(title: string, line: string, seconds: number)
			Toast.show(title, line, seconds)
		end
		FirstSteps.point = function(target: GuiObject, title: string, line: string)
			local GuideHand = require(script.Parent.UI.GuideHand)
			if GuideHand.active() then
				return
			end
			GuideHand.point(target, title, line)
			task.delay(12, function()
				if GuideHand.target() == target then
					GuideHand.clear()
				end
			end)
		end
		-- (Build 127) The first-upgrade goal: its key opens Steal a Luxe's Upgrades; a purchase there
		-- crosses it off.
		Objective.openUpgrades = function()
			require(script.Parent.UI.LuxePanel).open()
		end
		require(script.Parent.UI.LuxePanel).bought = Objective.upgraded
		Objective.start(function(mode: string)
			if string.sub(mode, 1, 4) == "try:" then
				-- (Build 95: a game still to try: to its room and straight in, as the tour's Try it
				-- now does; the server checks each step. It used to stop at the room's door.)
				Tour.tryNow(string.sub(mode, 5))
				return
			elseif string.sub(mode, 1, 6) == "place:" then
				-- (To one of the house's games: the house takes you to its room.)
				Remotes.event("Travel"):FireServer({ op = "go", place = string.sub(mode, 7) })
				return
			elseif mode == "ballroom" then
				-- (Build 94: to the Grand Ballroom's doors in the Club hall, where Lights Out is played.)
				Remotes.event("Travel"):FireServer({ op = "go", place = "ballroom" })
				return
			end
			quickSit(mode)
		end)
	end)
end

local function waitForCharacter(): Model
	local character = player.Character
	while not character or not character:FindFirstChild("HumanoidRootPart") do
		task.wait(0.1)
		character = player.Character
	end
	return character :: Model
end

-- A welcome on the guest's own screen as they arrive (WELCOME and their name; WELCOME BACK for a
-- returning guest), and on a first evening a gold arrow to the Concierge, who shows new guests
-- round. Not for the owner (who has their own welcome), not over the intro, Admin Abuse's arrival
-- card or a table.
ConciergeGuide.isBusy = function(): boolean
	return TableClient.isSeated() or Tour.active()
end
-- (Build 149) A brand-new guest's first heist: the calm house HUD (UI/Root.setCalm: their Gilt, their
-- rank, the one goal and the top keys) and the gold marker to Steal a Luxe (World/HeistGuide). Both
-- go once the first haul's results are claimed, or by the clock (FirstSteps.HOLD_SECONDS).
local firstHeistStarted = false
-- (Build 150) A new guest's first win on the Luxe Row (a piece bought off the runway, or one stolen
-- home) counts as their first haul: the house HUD unfolds and the welcome gift comes.
do
	local RowHud = require(script.Parent.UI.RowHud)
	RowHud.firstWin = function(_kind: string)
		require(script.Parent.UI.FirstSteps).rowWon()
	end
end

local function firstHeist()
	local FirstSteps = require(script.Parent.UI.FirstSteps)
	if firstHeistStarted or not FirstSteps.isNew() or FirstSteps.heistDone() then
		return
	end
	firstHeistStarted = true
	if FirstSteps.calm() then
		Root.setCalm(true)
	end
	local HeistGuide = require(script.Parent.World.HeistGuide)
	HeistGuide.isBusy = function(): boolean
		return Tour.active() or TableClient.isSeated() or Title.isShowing()
	end
	HeistGuide.isDone = FirstSteps.heistDone
	HeistGuide.start()
	task.spawn(function()
		while Root.calm() do
			task.wait(0.5)
			if not FirstSteps.calm() then
				Root.setCalm(false)
			else
				Root.sweepCalm()
			end
		end
	end)
end

local function welcome()
	local guest = State.waitForWelcome(10)
	local first = guest ~= nil and State.isFirstVisit()
	pcall(firstHeist) -- (Build 149: in case the house said who they are only after Play)
	-- (Build 98: new means a first visit only. Start here, the arrow to the Concierge and the
	-- calendar's long wait are for brand-new guests; everyone else gets tonight's present at once.)
	local new = first
	-- (Build 94: waits for the guest to press Play however long they stay on the Home Screen, not
	-- twelve seconds: the calendar and what AFK mode earned were otherwise missed behind it.)
	local limit = os.clock() + 900
	local function clear(): boolean
		local gui = player:FindFirstChild("PlayerGui")
		local show = gui and gui:FindFirstChild("MaisonAbuseShow")
		return not Intro.playing() and not Title.isShowing() and not (show and show:FindFirstChild("Arrival"))
	end
	while not clear() and os.clock() < limit do
		task.wait(0.2)
	end
	task.wait(0.3)
	-- (Checked last: in Studio the stand-in owner's mark can arrive a moment after the character.)
	if TableClient.isSeated() then
		return
	end
	-- (Build 94) The owner has their own welcome, so no WELCOME card; but tonight's present and what
	-- their brainrots earned while they were away are theirs like anyone's.
	-- (Build 121) A returning guest's welcome is the Welcome back card itself (what they earned
	-- away, today's gift): no WELCOME banner in front of it, so it comes up at once.
	if not Names.isOwner(player) and new then
		start("The welcome", function()
			Welcome.show(Names.of(player), first)
		end)
	end
	-- The Evening Calendar: tonight's present, offered once the welcome has had its moment (after
	-- the Concierge's walk, for a first visit). It waits if anything else is on the screen.
	CalendarPanel.isBusy = function(): boolean
		return TableClient.isSeated() or Tour.active() or Welcome.showing() or Title.isShowing()
	end
	-- (A returning guest: one Welcome back card instead, with tonight's present on it, what
	-- their brainrots earned while they were away, and what's new in the house.)
	-- (Build 121) Straight after Play: a returning guest's earnings and today's gift in the first
	-- seconds; a new guest's calendar just after the welcome (and their brainrot pick, if open).
	-- (Build 123) A new guest's first steps come first (the gift, the first Gilt, the first goal:
	-- UI/FirstSteps); the calendar waits for them, a minute and a quarter at most.
	local FirstSteps = require(script.Parent.UI.FirstSteps)
	local function afterFirstSteps(extra: number)
		local since = os.clock()
		while not FirstSteps.settled() and os.clock() - since < FirstSteps.HOLD_SECONDS + 5 do
			task.wait(0.5)
		end
		task.wait(extra)
	end
	task.delay(if new then 0 else 1, function()
		if new then
			afterFirstSteps(4)
			start("The Evening Calendar", CalendarPanel.offer)
			if awayGilt > 0 then
				Toast.show("Your brainrots", string.format("Earned %s Gilt while you were away. Collection → Brainrots to collect it.", BrainrotSquad.commas(awayGilt)), 6)
			end
			return
		end
		start("Welcome back", function()
			WelcomeBack.isBusy = function(): boolean
				return TableClient.isSeated() or Tour.active() or Welcome.showing() or Title.isShowing()
			end
			WelcomeBack.openCalendar = CalendarPanel.open
			WelcomeBack.calendar = CalendarPanel.state
			WelcomeBack.offer(guest ~= nil and guest.news == true, if guest and type(guest.nights) == "number" then guest.nights else 0, function()
				-- (No card: the calendar and the jar as before.)
				CalendarPanel.offer()
				if awayGilt > 0 then
					Toast.show("Your brainrots", string.format("Earned %s Gilt while you were away. Collection → Brainrots to collect it.", BrainrotSquad.commas(awayGilt)), 6)
				end
			end)
		end)
	end)
	-- (Build 121) Don't miss: the Grand Auction's star lot and the season's limited brainrot, once
	-- a visit, after the welcome cards (it waits for a clear screen).
	start("Don't miss", function()
		local DropsCard = require(script.Parent.UI.DropsCard)
		DropsCard.openAuction = require(script.Parent.UI.AuctionPanel).open
		DropsCard.openFests = require(script.Parent.UI.FestStall).open
		DropsCard.isBusy = function(): boolean
			return TableClient.isSeated() or Tour.active() or Welcome.showing() or Title.isShowing() or require(script.Parent.UI.LoadIn).active() or not FirstSteps.settled()
		end
		DropsCard.offer(if new then 45 else 20)
	end)
	-- (Build 87: when the Concierge is about to start the tour himself, a brand-new guest's first
	-- evening, neither the arrow to him nor Start here; they're for a guest still new otherwise.)
	if new then
		task.delay(120, function()
			if not Tour.active() then
				require(script.Parent.UI.CollectionHint).offer()
			end
		end)
		-- (Build 90) The rest of the hand's hints, after the Collection's.
		task.delay(170, function()
			require(script.Parent.UI.HandHints).offer({ "hint_fortune", "hint_play", "hint_level" })
		end)
	end
	-- (Build 102) No Start here, no arrow to the Concierge, no forced tour: the old onboarding is
	-- gone for everyone. The HOUSE TOUR key (down the left) is there for anyone who wants it; a
	-- brand-new guest's first visit gets the gold hand pointing at it for exactly 14 seconds,
	-- once, when the screen is clear. (A first visit is the server's saved count: never again.)
	if new then
		task.spawn(function()
			-- (Build 123) After the first steps, and after the gold hand on the first goal is done.
			afterFirstSteps(3)
			local GuideHandNow = require(script.Parent.UI.GuideHand)
			for _ = 1, 30 do
				if not GuideHandNow.active() then
					break
				end
				task.wait(0.5)
			end
			task.wait(1)
			for _ = 1, 40 do
				if not TableClient.isSeated() and not Tour.active() and not Root.isOpen() and not Welcome.showing() and not Title.isShowing() then
					local target = require(script.Parent.UI.QuickDock).tourTarget()
					if target and target.Visible then
						local GuideHand = require(script.Parent.UI.GuideHand)
						GuideHand.point(target, Voice.HouseTour.handTitle, Voice.HouseTour.handLine)
						task.delay(Voice.HouseTour.handSeconds, function()
							if GuideHand.target() == target then
								GuideHand.clear()
							end
						end)
					end
					return
				end
				task.wait(1.5)
			end
		end)
	end
end

local playing = false
local function onPlay(fromTitle: boolean?)
	if playing then
		return
	end
	playing = true
	pcall(function()
		require(script.Parent.UI.FirstSteps).begin()
	end)
	pcall(firstHeist)
	-- (Each step on its own: one that fails is named in the Output and the rest still happen, so
	-- a guest is never left without their keys, their Gilt or their camera.)
	start("Hiding the title", Title.hide)
	-- (The dock comes back now the Home Screen has gone.)
	pcall(function()
		require(script.Parent.UI.QuickDock).setSeated(TableClient.isSeated())
	end)
	pcall(State.funnel, 2)
	waitForCharacter()
	start("The camera", function()
		if fromTitle then
			State.setPhase("handoff")
			CameraRig.handoff(1.6)
		else
			CameraRig.follow()
		end
	end)
	start("Speed", applySpeed)
	-- (Roblox's controls on their own thread: on a slow phone the PlayerModule can take a while to
	-- load, and the keys never wait on it.)
	task.spawn(start, "Controls", function()
		setControls(true)
	end)
	State.setPhase("play")
	pcall(State.funnel, 3)
	startHud()
	local guest = State.guest
	local launch = if guest and type(guest.launch) == "string" then guest.launch else ""
	if launch == "nightly" then
		-- Arrived from a friend's Nightly invite: straight to tonight's table.
		task.delay(0.6, quickSit, "nightly")
	elseif launch == "salon" then
		-- A friend shared a Flawless round: straight to a Salon table.
		task.delay(0.6, quickSit, "room")
	elseif launch == "ballroom" then
		-- Arrived to watch a friend's evening: straight up to the Gallery.
		task.delay(0.6, quickSit, "ballroom")
	elseif launch == "soiree" then
		-- A Soirée notification: this weekend's format, straight to it.
		local format = game:GetService("Workspace"):GetAttribute("SoireeFormat")
		task.delay(0.6, quickSit, if format == "library" then "library" else "ballroom")
	elseif launch == "ledger" then
		-- The Term ends in three days: the Ledger, open.
		task.delay(0.8, LedgerPanel.open)
	elseif launch == "grandPrix" then
		-- A friend's invite to race: out to the street, by the cars.
		task.delay(0.8, function()
			Remotes.event("Travel"):FireServer({ op = "go", place = "grandPrix" })
		end)
	elseif string.sub(launch, 1, 7) == "library" then
		-- Arrived from an invite to the Library: shown up to the friend's table.
		task.delay(0.6, quickSit, launch)
	end
	-- (A first evening used to get a floating "Show me the attractions" key here: it crowded the
	-- screen. Play, top right, and the Concierge both open the attractions.)
	if launch == "" then
		task.spawn(welcome)
		-- (Build 150) Steal a Luxe is the game: Play takes every guest straight to their own vault
		-- on the Luxe Row (the server gives them one; its screen says what to do there).
		task.delay(0.8, function()
			local AttractionList = require(ReplicatedStorage.Shared.Attractions)
			if Players.LocalPlayer:GetAttribute(AttractionList.ATTRIBUTE) == nil and not TableClient.isSeated() then
				pcall(function()
					Remotes.func("AttractionAsk"):InvokeServer({ op = "go", id = "row" })
				end)
			end
		end)
	end
end

-- The Concierge's tour: the last card's "Show me the attractions" (the Directory), and it steps
-- aside at a table.
Tour.toTable = function()
	quickSit("room")
end
Tour.toDirectory = function()
	require(script.Parent.UI.DirectoryPanel).open()
end
-- (Build 94) A tour card's "Try it now": to the attraction's room, then straight in (the server
-- checks each step, as for the Directory's own keys).
Tour.tryNow = function(id: string)
	local AttractionList = require(ReplicatedStorage.Shared.Attractions)
	local LayoutM = require(ReplicatedStorage.Shared.Layout)
	local def = AttractionList.byId[id]
	if not def then
		return
	end
	local function zone(): string?
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return if root and root:IsA("BasePart") then LayoutM.zoneAt(root.Position) else nil
	end
	local DirectoryPanel = require(script.Parent.UI.DirectoryPanel)
	if zone() == def.room then
		DirectoryPanel.enter(id)
		return
	end
	Remotes.event("Travel"):FireServer({ op = "go", place = if def.room == "club" then "ballroom" else def.room })
	task.spawn(function()
		for _ = 1, 40 do
			task.wait(0.25)
			if zone() == def.room then
				task.wait(0.4)
				DirectoryPanel.enter(id)
				return
			end
		end
	end)
end
-- (Build 94) What's true right now for a tour card (shared/Voice.TourLive), or nil.
Tour.liveLine = function(key: string): string?
	local L = Voice.TourLive
	if key ~= "ballroom" then
		return nil
	end
	local parts = {}
	if Workspace:GetAttribute("ShowtimeOpen") == true then
		table.insert(parts, L.showtime)
	end
	local state = Workspace:GetAttribute("BallroomState")
	if state == "open" then
		table.insert(parts, L.ballroomOpen)
	elseif state == "gathering" then
		table.insert(parts, L.ballroomGathering)
	elseif state == "playing" or state == "round" then
		table.insert(parts, L.ballroomPlaying)
	elseif state == "closed" then
		local at = Workspace:GetAttribute("BallroomAt")
		if type(at) == "number" and at > Workspace:GetServerTimeNow() then
			local t = math.ceil(at - Workspace:GetServerTimeNow())
			table.insert(parts, Voice.fill(L.ballroomClosed, { t = string.format("%d:%02d", t // 60, t % 60) }))
		end
	end
	return if #parts > 0 then table.concat(parts, " ") else nil
end
-- (A guest shown the house is new no longer: the Concierge's key says Speak again.)
Tour.ended = function()
	local wasNew = State.guest ~= nil and (State.guest.guide == true or State.guest.autoTour == true or State.isFirstVisit())
	if State.guest then
		State.guest.guide = false
	end
	Objective.refresh()
	if wasNew then
		task.delay(2, function()
			require(script.Parent.UI.CollectionHint).offer()
		end)
		task.delay(40, function()
			require(script.Parent.UI.HandHints).offer({ "hint_fortune", "hint_play", "hint_level" })
		end)
	end
end
-- While the gold arrow leads a new guest, the card under the keys says so; the Concierge's key
-- says what to pick ("Show me the house").
Objective.guiding = ConciergeGuide.active
ConciergeGuide.changed = function()
	Objective.refresh()
end
-- (Build 102: his key says what it always says; nothing pushes a tour.)
Prompts.actionFor = function(_prompt: ProximityPrompt): string?
	return nil
end
-- (Build 102) A Steal a Luxe piece names the exact Gilt it pays: the same sum the server locks
-- in when it's lifted (its worth with the guest's banker's bonus, its Gilt share, every boost).
Prompts.objectFor = function(prompt: ProximityPrompt): string?
	if prompt.Name ~= "Take" then
		return nil
	end
	local m = prompt:FindFirstAncestorWhichIsA("Model")
	local worth = m and m:GetAttribute("Worth")
	if not m or type(worth) ~= "number" or not game:GetService("CollectionService"):HasTag(m, "LuxePiece") then
		return nil
	end
	local Rules = require(ReplicatedStorage.Shared.Fortune)
	local bonus = require(script.Parent.UI.LuxeHud).bankerBonus()
	local gilt = Rules.quoteFor(player, require(ReplicatedStorage.Shared.Luxe).pieceGilt(math.floor(worth * (1 + bonus) + 0.5)))
	local rarity = m:GetAttribute("Rarity")
	return string.format("%s  ·  REWARD +%s GILT", if type(rarity) == "string" then rarity else "", Rules.format(gilt))
end
Tour.isSeated = function(): boolean
	return TableClient.isSeated()
end
-- (The tour begins once the title, the intro and the welcome have had their moment.)
Tour.isClear = function(): boolean
	return not Intro.playing() and not Title.isShowing() and not Welcome.showing()
end
-- (Build 87) The guiding hand at the Collection key: on the tour's Collection card, and once for
-- a guest new to the house after the tour (or a couple of minutes in, without it).
do
	local CollectionHint = require(script.Parent.UI.CollectionHint)
	CollectionHint.isBusy = function(): boolean
		return Tour.active() or TableClient.isSeated() or Welcome.showing() or Title.isShowing()
	end
	Tour.pointAt = function(what: string?)
		if what == "collection" then
			CollectionHint.point()
		else
			CollectionHint.clear()
		end
	end
end
-- (Build 90) The guiding hand round the rest of the screen: the Fortune, the Play key, the level,
-- and a brainrot's Boost the first time the squad is open; each once, saved in the guest's record.
do
	local HandHints = require(script.Parent.UI.HandHints)
	local FortunePlaqueM = require(script.Parent.UI.FortunePlaque)
	local V = require(ReplicatedStorage.Shared.Voice).GuideHand
	local FirstStepsH = require(script.Parent.UI.FirstSteps)
	HandHints.isBusy = function(): boolean
		return Tour.active() or TableClient.isSeated() or Welcome.showing() or Title.isShowing() or not FirstStepsH.settled()
	end
	HandHints.add({ id = "hint_fortune", title = V.fortune.title, line = V.fortune.line, target = FortunePlaqueM.target })
	HandHints.add({ id = "hint_play", title = V.play.title, line = V.play.line, target = Hud.playTarget })
	HandHints.add({ id = "hint_level", title = V.level.title, line = V.level.line, target = FortunePlaqueM.levelTarget })
	HandHints.add({ id = "hint_boost", title = V.boost.title, line = V.boost.line, target = function(): GuiObject?
		return BrainrotSquad.lastBoost
	end, ready = function(): boolean
		local b = BrainrotSquad.lastBoost
		return b ~= nil and b.Parent ~= nil
	end })
	BrainrotSquad.drawn = function()
		if BrainrotSquad.lastBoost then
			HandHints.offer({ "hint_boost" })
		end
	end
	MenuPanel.add({ id = "showRound", title = V.menuTitle, line = V.menuLine, glyph = "👉", open = HandHints.replay } :: any)
end
start("Tour", Tour.listen)
-- The Grand Prix: the house's cars out front, and races round the circuit (an extra, like the
-- brainrots: the tables are the game).
local CarDrive = require(script.Parent.World.CarDrive)
CarDrive.isBusy = function()
	return TableClient.isSeated()
end
CarDrive.openCard = function()
	require(script.Parent.UI.RacingPanel).open()
end
start("The Grand Prix", CarDrive.start)
-- (Build 104) Luxury Island's rides: at the helm of a jet ski, the Day Yacht or the helicopter.
start("The island's rides", require(script.Parent.World.CraftDrive).start)
-- Its music: for a driver on the grid or racing.
require(script.Parent.World.AbuseMusic).racing = function(): boolean
	local r = CarDrive.race()
	return CarDrive.isDriving() and r.mine and (r.state == "countdown" or r.state == "racing")
end
-- Its night dressing: the cars' looks and engines, the circuit's lights, pads, boards and tower.
start("The Grand Prix's dressing", require(script.Parent.World.CircuitDress).start)

-- How to play's Go keys: the server takes the guest there (never from a table or a seat).
local travelEvent = Remotes.event("Travel")
HowToPlay.go = function(place: string)
	travelEvent:FireServer({ op = "go", place = place })
end
-- (Build 98) Show me the house, from How to play or Start here: to the Concierge, and the tour
-- starts by itself (no need to find him and ask again).
HowToPlay.tour = function()
	HowToPlay.go("concierge")
	task.delay(1.2, function()
		pcall(function()
			require(script.Parent.World.ConciergeGuide).stop("tour")
		end)
		Tour.start()
	end)
end
HowToPlay.tonight = function()
	quickSit("nightly")
end
HowToPlay.shop = function()
	BoutiquePanel.open()
end
HowToPlay.directory = function()
	require(script.Parent.UI.DirectoryPanel).open()
end
-- The Maison Directory's ways there: by the house (Travel "go"), walking with the Concierge's gold
-- arrows (Travel "way"), or straight in from the room its way in is in (AttractionAsk "go").
do
	local DirectoryPanel = require(script.Parent.UI.DirectoryPanel)
	DirectoryPanel.go = HowToPlay.go
	DirectoryPanel.walk = function(place: string)
		travelEvent:FireServer({ op = "way", place = place })
	end
	DirectoryPanel.enter = function(id: string)
		task.spawn(function()
			local ok, r = pcall(function()
				return Remotes.func("AttractionAsk"):InvokeServer({ op = "go", id = id })
			end)
			if not ok or type(r) ~= "table" then
				Toast.show("Not just now", "The house couldn't answer. Try again in a moment.", 3)
			elseif r.ok ~= true then
				Toast.show("Not just now", tostring(r.why or "Not just now."), 3)
			end
		end)
	end
	DirectoryPanel.isSeated = function(): boolean
		return TableClient.isSeated()
	end
end
-- (Build 93) Showtime's call: a card at the top of every screen as one of the Grand Ballroom's
-- party games is called, with a key straight there: into the Grand Ballroom from the Ballroom, or
-- to the Ballroom first from anywhere else in the house (the server checks each step).
-- (Build 94) Inside Steal a Luxe, the Basement and the Executive Suite: a key to call the brainrot
-- (and companion) back in for the visit.
start("The companion key", function()
	require(script.Parent.UI.CompanionKey).start()
end)
start("Showtime", function()
	local ShowtimeBanner = require(script.Parent.UI.ShowtimeBanner)
	local AttractionList = require(ReplicatedStorage.Shared.Attractions)
	local Layout = require(ReplicatedStorage.Shared.Layout)
	local DirectoryPanel = require(script.Parent.UI.DirectoryPanel)
	local function inside(): string?
		local a = Players.LocalPlayer:GetAttribute(AttractionList.ATTRIBUTE)
		return if type(a) == "string" and a ~= "" then a else nil
	end
	local function zone(): string?
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return if root and root:IsA("BasePart") then Layout.zoneAt(root.Position) else nil
	end
	ShowtimeBanner.inBallroom = function(): boolean
		return inside() == "gala"
	end
	ShowtimeBanner.take = function()
		local def = AttractionList.byId.gala
		local now = inside()
		if now == "gala" then
			return
		elseif now ~= nil then
			Toast.show("Showtime", "Finish up here first, then head for the Grand Ballroom.", 4)
			return
		elseif TableClient.isSeated() then
			Toast.show("Showtime", "Leave your table first, then head for the Grand Ballroom.", 4)
			return
		end
		if zone() == def.room then
			DirectoryPanel.enter("gala")
			return
		end
		-- To its doors in the Club hall first (Build 94), then in through them as soon as they're there.
		HowToPlay.go("ballroom")
		task.spawn(function()
			for _ = 1, 40 do
				task.wait(0.25)
				if zone() == def.room then
					task.wait(0.4)
					DirectoryPanel.enter("gala")
					return
				end
			end
		end)
	end
	ShowtimeBanner.start()
	-- (Build 115) The hourly heist: its call at the top of every screen when joining opens, the
	-- pill with its clock, and the way to its lift (to the Anteroom first, then in).
	local HeistBoard = require(script.Parent.UI.HeistBoard)
	local ExecutivePanel = require(script.Parent.UI.ExecutivePanel)
	local function toHeist()
		local exec = AttractionList.byId.executive
		local here = inside()
		if here == "executive" then
			return
		elseif here ~= nil then
			Toast.show("The Executive Suite", "Finish up here first, then head for the Executive's Anteroom.", 4)
			return
		elseif TableClient.isSeated() then
			Toast.show("The Executive Suite", "Leave your table first, then head for the Executive's Anteroom.", 4)
			return
		end
		if zone() == exec.room then
			DirectoryPanel.enter("executive")
			return
		end
		HowToPlay.go(exec.room)
		task.spawn(function()
			for _ = 1, 40 do
				task.wait(0.25)
				if zone() == exec.room then
					task.wait(0.4)
					DirectoryPanel.enter("executive")
					return
				end
			end
		end)
	end
	HeistBoard.take = toHeist
	ExecutivePanel.join = toHeist
	HeistBoard.start()
end)
travelEvent.OnClientEvent:Connect(function(message: any)
	if type(message) ~= "table" then
		return
	end
	if message.op == "arrived" then
		if message.place == "concierge" then
			local S = Voice.StartHere
			Toast.show(S.promptAction, S.arrowNear[State.inputKind()] or S.arrowNear.mouse, 4)
		else
			Toast.show(Voice.Guide.arrived, tostring(message.name or ""), 2.5)
		end
	elseif message.op == "refused" then
		Toast.show("Not just now", tostring(message.why or "Not just now."), 2.5)
	end
end)

HowToPlay.onFinish = function()
	if TableClient.isSeated() then
		return
	end
	if not playing then
		task.spawn(onPlay)
		task.wait(1.8)
	end
	quickSit("room")
end

TableClient.Seated.Event:Connect(function()
	Hud.hideStraight()
end)
TableClient.Banked.Event:Connect(function(gilt: number)
	pcall(function()
		local Offer = require(script.Parent.UI.OfferCard)
		Offer.openIntroduction = function()
			BoutiquePanel.open("introduction")
		end
		Offer.afterRun(gilt)
	end)
end)

Remotes.event("Guest").OnClientEvent:Connect(function(message: any)
	if type(message) == "table" and message.op == "howto" then
		HowToPlay.open()
	elseif type(message) == "table" and message.op == "ask" then
		-- (Build 87: the Concierge's question book, searchable.)
		require(script.Parent.UI.AskPanel).open(message)
	elseif type(message) == "table" and message.op == "directory" then
		-- (The Concierge's "Show me every game".)
		local DirectoryPanel = require(script.Parent.UI.DirectoryPanel)
		if not DirectoryPanel.isOpen() then
			DirectoryPanel.open()
		end
	elseif type(message) == "table" and message.op == "clubHowTo" then
		-- (On the Concierge's tour, the Club Floor is being explained already.)
		if not Tour.active() then
			task.delay(1, HowToPlay.open, true)
		end
	elseif type(message) == "table" and message.op == "inviteLibrary" then
		Invite.library()
	end
end)

-- A gesture from the Wardrobe: G, or up on the D-pad, while walking (and in photo mode).
local function playGesture(): boolean
	local style = Closet.style("gesture")
	-- (Build 96) A money move: Roblox's own emote, and the server asked to show its effect to
	-- everyone near (it checks the guest owns and wears it).
	local base = if style and type(style.base) == "string" then (Config.data.Assets.OwnerEmotes :: any)[style.base] else nil
	if style and type(style.fx) == "string" then
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local an = h and h:FindFirstChildOfClass("Animator")
		if type(base) == "string" and base ~= "" and an then
			local anim = Instance.new("Animation")
			anim.AnimationId = base
			local ok, track = pcall(function()
				return an:LoadAnimation(anim)
			end)
			if ok and track then
				track:Play(0.15)
				task.delay(math.max(2, tonumber(style.seconds) or 4), function()
					track:Stop(0.3)
				end)
			end
		end
		Remotes.event("Emote"):FireServer({ op = "play" })
		return true
	end
	local id = if style then (Config.data.Assets.Animations :: any)[style.animation] else nil
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if type(id) ~= "string" or id == "" or not animator then
		return false
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	if ok and track then
		track:Play(0.2)
	end
	return true
end
ContextActionService:BindAction("MaisonGesture", function(_, state)
	if state ~= Enum.UserInputState.Begin or TableClient.isSeated() or Root.isOpen() then
		return Enum.ContextActionResult.Pass
	end
	return if playGesture() then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.G, Enum.KeyCode.DPadUp)
-- (Build 96) On a phone, a money move worn gets its own touch key (Roblox's, beside Jump); with
-- none worn there's no key at all.
do
	local bound = false
	local lastWorn = Closet.equipped.gesture
	local function bindEmote()
		local style = Closet.style("gesture")
		-- (A money move just put on: said once how to play it.)
		local worn = Closet.equipped.gesture
		if worn ~= lastWorn then
			lastWorn = worn
			local item = Closet.wearing("gesture")
			if item and type(item.style.fx) == "string" then
				Toast.show(item.name .. " is ready", if game:GetService("UserInputService").TouchEnabled then "Tap the Emote key to play it. Everyone near sees it." else "Press G to play it. Everyone near sees it.", 5)
			end
		end
		local want = game:GetService("UserInputService").TouchEnabled and style ~= nil and type(style.fx) == "string"
		if want and not bound then
			bound = true
			ContextActionService:BindAction("MaisonEmote", function(_, state)
				if state ~= Enum.UserInputState.Begin or TableClient.isSeated() or Root.isOpen() then
					return Enum.ContextActionResult.Pass
				end
				return if playGesture() then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
			end, true)
			ContextActionService:SetTitle("MaisonEmote", "Emote")
			ContextActionService:SetPosition("MaisonEmote", UDim2.new(1, -170, 1, -60))
		elseif not want and bound then
			bound = false
			ContextActionService:UnbindAction("MaisonEmote")
		end
	end
	Closet.Changed:Connect(bindEmote)
	bindEmote()
end

-- (Build 147) The thumbnail studio: staged shots for the game's page, in Studio only (F7).
require(script.Parent.UI.ShotKit).init()

-- Photo mode (from Settings): the character stands still while the camera roams.
local PhotoMode = require(script.Parent.UI.PhotoMode)
PhotoMode.canEnter = function()
	return not TableClient.isSeated()
end
-- (The Friend Booster steps aside for the title and for photo mode too.)
FriendBooster.isBusy = function(): boolean
	-- (Build 125) Not over a brand-new guest's gift either: it comes once that's answered.
	return State.phase ~= "play"
		or PhotoMode.isActive()
		or TableClient.isSeated()
		or SortScreen.isOpen()
		or not require(script.Parent.UI.FirstSteps).settled()
end
PhotoMode.onEnter = function()
	setControls(false)
end
PhotoMode.onExit = function()
	CameraRig.follow()
	setControls(true)
	applySpeed()
end
PhotoMode.gesture = function()
	if not playGesture() then
		Toast.show("Photo", "Gestures come from the Boutique and the Ledger; wear one in the Wardrobe.", 3)
	end
end

-- Respawns never replay the intro; they hand straight back to the follow camera.
player.CharacterAdded:Connect(function()
	if playing then
		task.wait(0.2)
		if not TableClient.isSeated() then
			CameraRig.follow()
			setControls(true)
			applySpeed()
		end
	end
end)

-- The title keeps its composed shot even if Roblox resets the camera when the avatar appears.
local function guardTitleCamera()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	camera:GetPropertyChangedSignal("CameraType"):Connect(function()
		if (State.phase == "intro" or State.phase == "title") and camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
	end)
end

-- On the title, walking counts as Play: anyone who reaches for W, A, S, D or the arrows is
-- taken straight into the house with their own character.
local function walkToPlay()
	ContextActionService:BindAction("MaisonWalkToPlay", function(_, state)
		if state == Enum.UserInputState.Begin and State.phase == "title" and not Root.isOpen() then
			ContextActionService:UnbindAction("MaisonWalkToPlay")
			task.spawn(onPlay, true)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Space)
end

-- Boot. The client has started; a separate safety script (Failsafe) stands down.
player:SetAttribute("MaisonClient", "ready")
print(string.format("[Maison] %s (client)", Build.label))
if RunService:IsStudio() then
	-- In Studio, the build in the corner, to see at a glance that Studio has the latest code.
	pcall(function()
		local stamp = Instance.new("TextLabel")
		stamp.Name = "Build"
		stamp.BackgroundTransparency = 1
		stamp.AnchorPoint = Vector2.new(0, 1)
		stamp.Position = UDim2.new(0, 8, 1, -6)
		stamp.Size = UDim2.fromOffset(420, 16)
		stamp.TextXAlignment = Enum.TextXAlignment.Left
		stamp.TextSize = 12
		stamp.TextColor3 = Color3.fromRGB(200, 190, 160)
		stamp.TextTransparency = 0.3
		-- (Build 91) The build and its date only, ending in "…" if it's still too long: the whole
			-- line is in Studio's Output. The corner never runs into anything beside it.
			stamp.TextTruncate = Enum.TextTruncate.AtEnd
			stamp.Size = UDim2.fromOffset(200, 16)
			stamp.Text = (string.match(Build.label, "^(Build %d+ · [^·]+)") or Build.label):gsub("%s+$", "")
		stamp.Parent = Root.hud
		-- (Build 101) Studio not saving: every Play is a first visit (Start here, the tour). Said
		-- plainly, so it's never mistaken for the returning-guest welcome not working.
		task.spawn(function()
			local g = State.waitForWelcome(30)
			if g and g.saved == false then
				stamp.Size = UDim2.fromOffset(420, 16)
				stamp.Text ..= "  ·  NOT SAVING (every Play = new player)"
				task.delay(8, function()
					Toast.show("Studio isn't saving", "So every Play here counts as a first visit. Game Settings → Security → Enable Studio Access to API Services, then test again.", 12)
				end)
			end
		end)
		-- For the owner, in Studio: say so plainly when the music hasn't been brought in yet.
		task.delay(6, function()
			if not Sound.hasMusic() then
				Toast.show("No music", "The playlists in Config.Assets.Playlists are empty and no track is set.", 12)
			end
		end)
		-- Out of the way while sorting.
		TableClient.Seated.Event:Connect(function()
			stamp.Visible = false
		end)
		TableClient.Left.Event:Connect(function()
			stamp.Visible = true
		end)
	end)
end
if RunService:IsStudio() and Config.data.Studio.skipTitle then
	-- Testing in Studio: no intro, no title; straight into your own character and camera.
	Intro.clear()
	State.setPhase("play")
	task.spawn(onPlay, false)
elseif not Config.data.Title.show then
	-- The live game: you are your own character from the first second, with Roblox's camera and
	-- controls. The intro plays over the live house and any key, click or tap skips it.
	task.spawn(function()
		local ok = pcall(function()
			Intro.play(function()
				State.funnel(1)
			end)
		end)
		if not ok then
			pcall(Intro.clear)
		end
	end)
	State.setPhase("play")
	task.spawn(onPlay, false)
else
	-- The Home Screen (Config.Title.show): WELCOME TO MAISON NOIR over a slow walk through the
	-- house, the guest's Gilt, Gems and level, and Play (into the Foyer, by the Concierge), the Shop,
	-- How to play and the Leaderboard. It comes up at once (the guest's figures fill in as they
	-- arrive), and while it's up the Foyer is sent ahead, lamps and all.
	setControls(false)
	-- (Build 121) The five-second Tyler's Vault cutscene first, over the Home Screen as it comes up
	-- beneath it (Config.Title.cutscene); without it, the intro's cover simply comes down.
	if Config.data.Title.cutscene ~= false then
		-- (Build 123) The Home Screen's words wait for it, then come up over the same moving shot.
		Title.holdWhile = Intro.playing
		task.spawn(function()
			local ok = pcall(Intro.cutscene)
			if not ok then
				pcall(Intro.clear)
			end
		end)
	else
		pcall(Intro.clear)
	end
	pcall(State.funnel, 1)
	guardTitleCamera()
	if not playing then
		State.setPhase("title")
		local okTitle, err = pcall(function()
			Title.show({
				play = function()
					onPlay(true)
				end,
				how = HowToPlay.open,
				board = BoardPanel.open,
				shop = BoutiquePanel.open,
			})
		end)
		if okTitle then
			walkToPlay()
		else
			-- Never leave a guest stuck behind a broken title: hand them their character.
			warn("[Maison] The title failed; playing straight away:", err)
			task.spawn(onPlay, true)
		end
	end
end
-- A guard for the keys and the Gilt bar. Play brings them up the moment the guest's character is
-- in; in Studio that can take a while (the house is built and the profile loaded first), and a
-- slow character is no fault, so the clock only starts once it has arrived. Still not up a few
-- seconds after that (a step that stalled): bring them up anyway and say so in the Output. No
-- character at all after half a minute (the server's own Failsafe spawns one by then): bring them
-- up too, quietly. (While the intro or the title is up, the keys wait for them.)
task.spawn(function()
	local began = os.clock()
	local arrived: number? = nil
	while not hudStarted do
		task.wait(0.5)
		if hudStarted then
			break
		end
		if Title.isShowing() or State.phase == "intro" or State.phase == "title" then
			began = os.clock()
			arrived = nil
			continue
		end
		local character = player.Character
		if arrived == nil and character and character:FindFirstChild("HumanoidRootPart") then
			arrived = os.clock()
		end
		local since = arrived
		local stalled = since ~= nil and os.clock() - since > 6
		if stalled or (since == nil and os.clock() - began > 30) then
			if stalled then
				warn("[Maison] The keys weren't up 6 seconds after the character arrived; starting them now.")
			else
				print("[Maison] No character yet after 30 seconds; the keys come up meanwhile.")
			end
			if State.phase ~= "play" then
				State.setPhase("play")
			end
			startHud()
		end
	end
end)
-- A last guard: if a guest is somehow still without their character after a minute (a title
-- that never drew, a panel stuck over it), give them the house anyway.
task.delay(60, function()
	if not playing and not Title.isShowing() then
		warn("[Maison] Still not playing after a minute; handing over the character.")
		onPlay(true)
	end
end)
