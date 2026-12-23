--!strict
-- Every tunable number lives here. The server may overlay values from Roblox Configs
-- (see server/LiveConfig) and mirrors the result to clients; the code defaults below
-- are what ships when no override exists.

local Config = {}

export type RoomTuning = {
	firstDeal: number,
	dealGrowth: number,
	maxDeal: number,
	casesRound1: number,
	lookalike: number,
	clockBase: number?, -- nil = no clock
	clockPerPiece: number?,
	clockRefund: number?,
	clockPenalty: number?,
	clockStartsOnLift: boolean,
	guide: "full" | "delayed" | "none",
	guideDelay: number,
	names: boolean,
	multiplier: number,
	rareRate: number,
	mythicChance: number, -- 1 in N per piece dealt; 0 = never
	unlock: { room: string, round: number }?,
}

local defaults = {
	Rooms = {
		salon = {
			firstDeal = 8, dealGrowth = 1.3, maxDeal = 17, casesRound1 = 4, lookalike = 0,
			clockBase = nil, clockPerPiece = nil, clockRefund = nil, clockPenalty = nil, clockStartsOnLift = false,
			guide = "full", guideDelay = 0, names = true, multiplier = 1.0, rareRate = 0.012,
			mythicChance = 40000, unlock = nil,
		} :: RoomTuning,
		velvet = {
			firstDeal = 10, dealGrowth = 1.6, maxDeal = 20, casesRound1 = 5, lookalike = 0.25,
			clockBase = 14, clockPerPiece = 3.2, clockRefund = 0.8, clockPenalty = 1.5, clockStartsOnLift = true,
			guide = "full", guideDelay = 0, names = true, multiplier = 1.3, rareRate = 0.015,
			mythicChance = 30000, unlock = nil,
		} :: RoomTuning,
		obsidian = {
			firstDeal = 12, dealGrowth = 2.0, maxDeal = 24, casesRound1 = 6, lookalike = 0.55,
			clockBase = 10, clockPerPiece = 2.5, clockRefund = 0.6, clockPenalty = 2.5, clockStartsOnLift = false,
			guide = "delayed", guideDelay = 0.8, names = true, multiplier = 1.7, rareRate = 0.018,
			mythicChance = 22000, unlock = nil,
		} :: RoomTuning,
		midnight = {
			firstDeal = 14, dealGrowth = 2.4, maxDeal = 28, casesRound1 = 6, lookalike = 0.80,
			clockBase = 8, clockPerPiece = 2.0, clockRefund = 0.45, clockPenalty = 3.5, clockStartsOnLift = false,
			guide = "none", guideDelay = 0, names = false, multiplier = 2.4, rareRate = 0.020,
			mythicChance = 15000, unlock = { room = "obsidian", round = 4 },
		} :: RoomTuning,
	},

	Deal = {
		repeatCap = 2, -- no single piece more than twice in a deal
		repeatCapLargeDeal = 3, -- three times if the deal is over 18
		largeDealFrom = 19,
		seasonalShare = 0.18,
		seasonalMin = 1,
		seasonalMax = 4,
	},

	Rare = {
		base = 0.05,
		cap = 0.20,
		highValueBonus = 0.10,
		highValueFrom = 170,
	},

	Scoring = {
		streakPerStep = 2, -- multiplier = 1 + floor(streak / 2)
		maxMultiplier = 10,
		rareFactor = 2,
		seasonalFactor = 1.35,
		setBonusFrom = 3,
		setBonusCap = 6,
		setBonusPer = 40,
		perfectBase = 500,
		perfectPerRound = 100,
		bestStreakPer = 25,
		secondsLeftPer = 15,
		wrongBase = 60,
		wrongPerRound = 20,
		gradePower = 1.4,
		runStreakFloor = 6,
		mythicValue = 200, -- scored as a gilded piece of this value
	},

	Grades = { Flawless = 95, Immaculate = 84, Polished = 68, Steady = 48 },

	-- Tête-à-Tête in the Library (Appendix H2).
	Library = {
		handsToWin = 3,
		pieces = { 14, 17, 20, 23, 26 }, -- per hand
		cases = { 4, 5, 6, 6, 6 },
		lookalike = { 0.30, 0.40, 0.50, 0.60, 0.70 },
		guideDelay = 0.8,
		fumble = 0.8, -- seconds a wrong case stops your hand
		parcelRunFrom = 3, -- a same-case run this long starts sending parcels
		parcelRunMax = 3, -- at most this many parcels per run
		streakParcelAt6 = 6,
		streakParcelAt10 = 10,
		streakParcelAt15 = 15,
		parcelFuse = 2.0,
		handCap = 60,
		betweenHands = 4,
		ratingStart = 1500,
		ratingDeviation = 350,
		ratingVolatility = 0.06,
		ratingTau = 0.5,
		placementMatches = 5,
		queueWindow = 100,
		queueWiden = 50,
		queueWidenEvery = 5,
		queueWindowMax = 400,
		standInAt = 25,
		disconnectGrace = 20,
		rankedAccountDays = 3,
		standInSlowSeconds = 1.8, -- a Stand-in at rating 1000
		standInFastSeconds = 0.55, -- a Stand-in at rating 2100
		standInLowAccuracy = 0.78,
		standInHighAccuracy = 0.97,
		giltWin = 60,
		giltLoss = 25,
	},

	-- Lights Out in the Ballroom (Appendix H3). Seconds unless noted.
	Ballroom = {
		-- (Build 94) One ballroom: the old Ballroom room (its twenty tables and Gallery) isn't built;
		-- its doorway off the Club hall is the Grand Ballroom's doors, and Lights Out is played on
		-- the Grand Ballroom's dance floor. True brings the old room back (its tests use it).
		room = false,
		tables = 20,
		-- Lights Out on the dance floor (Build 81, server/FloorShow): party games inside the ring of
		-- tables, each guest's lamp lit at a table and put out when they're out. `enabled` false
		-- brings back the sorting evening (server/BallroomService) instead.
		floor = {
			enabled = true,
			most = 20, -- guests in one show (a lamp each)
			fill = 6, -- stand-ins make a show at least this many (they never take the pot)
			countdown = 60, -- seconds from the first guest joining to the start
			intro = 3, -- seconds a round's name shows before it starts
			musicMin = 6, -- the Chairs: the music plays between these many seconds...
			musicMax = 11,
			scramble = 4.5, -- ...then this long to stand on a seat (one guest a seat)
			seatRadius = 4.5,
			seatShare = 0.72, -- seats for this share of the guests (always at least one fewer)
			lightsWarn = 2, -- Lights Out: the circles show this long, then the dark...
			lightsDark = 4.5, -- ...this long; outside a circle at the end, you're out
			circleRadius = 8,
			circlesPer = 3.5, -- a circle for every this many guests
			duelAt = 3, -- with this many lamps lit (all real guests), the Spinner's duels
			ring = 13, -- the duel ring's radius
			duelSeconds = 15,
			shoveReach = 9,
			shoveGap = 0.55, -- seconds between one guest's shoves
			shovePower = 72,
			result = 2.5, -- seconds after each round before the next
			-- The pot (low on the Gilt ladder: a party game): base, more for each real guest, most.
			-- (Build 116: sixteen times what it was, with the Grand Ballroom's other games.)
			pot = { base = 2400, perGuest = 960, most = 24000 },
		},
		-- The Ballroom keeps hours: it opens for `openSeconds`, and an evening starts `countdown`
		-- seconds after the first guest sits (others may join until then, never after). If nobody
		-- sits while it's open, or once an evening ends, it closes for `closedSeconds`. (Open it now:
		-- the Robux product, or the owner's power.)
		openSeconds = 300,
		closedSeconds = 1200,
		countdown = 100,
		gatherSeconds = 100, -- (the countdown's old name, still read by older tools)
		-- One winner, the last lamp lit, takes the pot: `potBase` and `potPerGuest` for every real
		-- guest who sat down (Stand-ins add nothing). Nobody else is paid Gilt.
		-- (Build 116: sixteen times what it was, with the Grand Ballroom's other games.)
		potBase = 4800,
		potPerGuest = 4000,
		-- Sabotage, bought with Robux during an evening by guests watching (never by anyone
		-- playing that evening), aimed at a table: a Parcel Bomb (`bombPieces` lookalikes after `bombFuse` s), a Blackout (`blackout`
		-- s of a dark felt), Butterfingers (no filing for `freeze` s); a Shield stops the next one
		-- aimed at its table (every table starts with one, free). A table can't be hit again within `gap` s; each guest at most `perEvening`.
		sabotage = { gap = 8, perEvening = 6, bombPieces = 6, bombFuse = 2, blackout = 6, freeze = 4 },
		minRealForRecords = 8, -- an evening counts for records only with this many real guests
		capacity = 16, -- pieces a felt holds
		overSeconds = 3.0, -- over capacity this long and the lamp goes out
		openingDeal = 6,
		casesOpen = 5,
		sixthCaseAt = 60,
		paceStart = 1.6, -- seconds between arrivals
		paceStep = 0.10,
		paceEvery = 20,
		paceMin = 0.60,
		closingAt = 300, -- Closing Time
		closingStep = 0.05,
		closingEvery = 10,
		closingMin = 0.35,
		lookalikeStart = 0.35,
		lookalikeStep = 0.05,
		lookalikeEvery = 30,
		lookalikeMax = 0.75,
		guideDelay = 0.6,
		fumble = 0.6,
		parcelRunMax = 4,
		parcelFuse = 2.5,
		keyWindow = 5, -- a parcel that landed this recently puts the lamp out
		keyBonus = { { 2, 0.25 }, { 4, 0.50 }, { 8, 0.75 }, { 16, 1.00 } }, -- { keys, extra parcels }
		points = { 100, 70, 55, 45, 40, 25, 25, 25, 25, 25, 10, 10, 10, 10, 10, 0, 0, 0, 0, 0 }, -- by place
		pointsPerKey = 8,
		-- (Build 116: sixteen times what it was, with the Grand Ballroom's other games.)
		giltBase = 320, -- Gilt for an evening: 320 + 64 × (21 − your place), 1,600 for the last lamp
		giltPerPlace = 64,
		afterEvening = 20, -- the winner's moment (and everyone's result) before the Ballroom closes
		standInSlow = 1.35, -- a Stand-in's seconds per filing, slowest and fastest
		standInFast = 0.62,
		standInLowAccuracy = 0.82,
		standInHighAccuracy = 0.96,
	},

	-- The Ledger (Appendix I2): tune so ~30 minutes on four nights a week finishes around week 9.
	Ledger = {
		pages = 50,
		pointsPerPage = 1000,
		freeGilt = 100, -- the free row's Gilt pages
		points = {
			filing = 3, -- per correct filing, four rooms and the Nightly
			nightly = 300,
			evening = 400, -- the Evening Commission
			week = 1500, -- the Week's Commission
			library = 150, -- per Library match
			libraryWin = 100,
			ballroom = 150, -- per Ballroom evening
			ballroomPerPlace = 10, -- for each place above 11th
		},
	},

	-- (Build 142) The lean store (ProductConfig.Launch / ProductConfig.Held): true holds that
	-- product back (never offered or sold; receipts and credits still honoured). False sells it.
	Store = {
		hold = {
			ballroomBomb = true,
			ballroomBlackout = true,
			ballroomFreeze = true,
			ballroomShield = true,
			luxeMidwaySteal = true,
			basementPush = true,
			chronosDefiance = true,
			reviveVelvet = true,
			reviveObsidian = true,
			reviveMidnight = true,
			playGiftsAll = true,
		},
	},

	-- Developer products and passes (Appendix I3). Developer products are found by their names
	-- (ProductConfig), so 0 is fine for them; an id here (or in Roblox Configs) overrides that.
	-- Game passes can't be found by name: paste their ids. Prices are always read live.
	Products = {
		tier49 = 3730507439, tier79 = 3730507512, tier99 = 3730507573, tier149 = 3730507620, tier199 = 3730507815,
		tier249 = 3730507898, tier299 = 3730507946, tier399 = 3730508014, tier499 = 3730508074, tier599 = 3730508163,
		introduction = 3718631594, -- once per account, first 7 days, only in the Boutique
		ledger = 3730506949, -- the Leather-Bound Ledger, per Term
		season = 3730507079, -- a season collection
		goldKey = 2089628601, -- The Gold Key game pass
		goldKeyGift = 3730507218, -- a developer product at the Gold Key's price: the Gold Key, for another guest
		blackCard = "", -- the Black Card subscription's id ("EXP-..."); "" means it isn't offered
		-- Salutes: one developer product each (suggested prices in Salutes.luau).
		salute_goldLeaf = 3717087684,
		salute_encore = 3717087721,
		salute_chandelier = 3717087770,
		salute_fireworks = 3717087849,
		salute_grand = 3717088010,
		salute_finale = 3717088065,
		-- (Build 132) Builds 129-131's products: found by name, or paste the id from Creator Hub
		-- here (needed if Roblox's filter shows a product's name as #s).
		playGiftsAll = 0, -- Open Every Gift Now
		wheelSpins5 = 0, -- Gilded Wheel Pack (made as "Five Wheel Spins" before)
		butler = 0, -- The Butler
		-- More of what guests buy (developer products, found by their names in ProductConfig).
		-- AJKR's developer products (Creator Hub ids, pasted so nothing depends on names).
		giltPurse1 = 3716215371, -- Gilt Purse
		giltPurse2 = 3716215587, -- Gilt Chest
		giltPurse3 = 3716215695, -- Gilt Vault
		doubleGilt = 3716211503, -- Double Gilt (named "Double Glit" in Creator Hub)
		goldenHour = 3716216027, -- Golden Hour for Everyone
		goldKeyProduct = 3716216232, -- The Gold Key, as a developer product
		-- The five new products (ProductConfig). A developer product with no id here is found by
		-- its name; the VIP Velocity Elite game pass needs its id pasted here.
		velocityElite = 2081486302, -- the VIP Velocity Elite game pass
		velocityEliteProduct = 0, -- the same perk as a developer product, if there's no game pass
		chronosDefiance = 3716216641, -- Chronos Defiance
		emperorsDecree = 3716216786, -- Emperor's Decree
		godModeLuck = 3716216448, -- Luck Booster
		megalodonRainmaker = 3716216867, -- Megalodon Rainmaker
		-- Time at the Foyer's grand piano (found by name until their ids are pasted here).
		pianoSession1 = 3716256340, -- Piano Session 1 Minute
		pianoSession3 = 3716256520, -- Piano Session 3 Minutes
		pianoSession5 = 3716257177, -- Piano Session 5 Minutes
		pianoSession10 = 3716257665, -- Piano Session 10 Minutes
		saluteQueue = 4, -- salutes waiting their turn in one house, at most
		benefactorMinutes = 30, -- the giver's nameplate carries a gold star this long
		choiceSeconds = 3600, -- a Boutique piece chosen (or a gift) waits this long for its purchase
		-- Pasted from Creator Hub (12 Nov): every developer product AJKR made, by id.
		ballroomBlackout = 3718440835,
		ballroomBomb = 3718440744,
		ballroomFreeze = 3718440911,
		ballroomOpen = 3718440668,
		ballroomShield = 3718441057,
		barGoldSpritz = 3716945110,
		barGrandPlatter = 3716945216,
		barMacaronTower = 3716945159,
		basementSkip = 3730510576,
		brainrotFeast = 3730510464,
		brainrotPenthouse = 3730510391,
		gems1 = 3716945551,
		gems2 = 3716945633,
		gems3 = 3716945745,
		grandPrixGarage = 3730510730,
		grandPrixOpen = 3730510658,
		jetAurora = 3730510159,
		jetSovereign = 3730510266,
		salute_sleigh = 3718034943,
		sleighRide = 3718435461,
		sleighSeason = 3730508809,
		spectacleFireworks = 3716945273,
		spectacleGolden = 3716945392,
		spectacleMemes = 3716945343,
		turkeyHunter = 3718435597,
		turkeyMore = 3718435559,
	},

	-- Products' names, prices, rewards and rules: Shared/ProductConfig (the game finds each
	-- developer product by its Name there, so no ids need copying).

	-- The offers (Boutique → Offers, the Shop key, and the card after a run).
	-- (What each offer gives is in ProductConfig.)
	Offers = {
		upsellAfterRuns = 2, -- the "Double Gilt would have paid..." card, after this many banked runs
	},

	-- The Founding Term's id (for example "2026-autumn"): set it at launch; guests who play in it
	-- get the Founding Term badge and its dated rewards.
	FoundingTerm = "2026-autumn",

	-- The Soirée (Appendix H5).
	Soiree = {
		libraryWin = 30,
		libraryLoss = 5,
		ballroomBest = 5, -- best evenings that count
		libraryBest = 15, -- best matches that count
		medalTop = 0.01,
		invitationTop = 0.10,
		stampPlays = 3,
	},

	Staff = {
		lostAfter = 25, -- seconds a new guest lingers in the Foyer before the Concierge offers the walk
	},

	-- Every message a guest's screen sends is rate-limited (server RemoteGuard): a bucket per guest
	-- per remote that refills `rate` times a second and holds at most `burst`.
	RemoteLimits = {
		default = { rate = 4, burst = 8 },
		shopAsk = { rate = 8, burst = 16 },
		perkAsk = { rate = 3, burst = 6 },
		table = { rate = 30, burst = 45 }, -- sorting is fast: a filing and a lift per piece
		duel = { rate = 30, burst = 45 },
		ballroom = { rate = 30, burst = 45 },
		dialogueChoice = { rate = 3, burst = 6 },
		setting = { rate = 8, burst = 20 },
		funnel = { rate = 2, burst = 6 },
		quickSit = { rate = 0.5, burst = 3 },
		getBoard = { rate = 1, burst = 4 },
		tour = { rate = 1, burst = 4 },
		salute = { rate = 1, burst = 3 },
		adminAsk = { rate = 6, burst = 12 },
		pianoAsk = { rate = 3, burst = 6 },
		pianoNote = { rate = 16, burst = 24 }, -- a pianist's notes: quick runs and chords, never a flood
		sitAsk = { rate = 2, burst = 5 },
		barAsk = { rate = 3, burst = 6 }, -- (a bite each click: never faster than biteGap anyway)
		curioAsk = { rate = 3, burst = 8 },
		tradeAsk = { rate = 3, burst = 8 },
		spectacleAsk = { rate = 2, burst = 5 },
		suiteAsk = { rate = 1, burst = 4 },
		gemAsk = { rate = 3, burst = 8 },
		badgeAsk = { rate = 1, burst = 4 },
		abuseGift = { rate = 1, burst = 3 },
		holidayAsk = { rate = 4, burst = 10 },
		calendarAsk = { rate = 1, burst = 4 },
		hourlyDrop = { rate = 1, burst = 4 },
		welcomeGift = { rate = 1, burst = 3 }, -- (Build 93)
		race = { rate = 3, burst = 8 },
		travel = { rate = 1, burst = 3 },
		empireAsk = { rate = 3, burst = 8 },
		racingAsk = { rate = 1, burst = 4 }, -- the racing card reads the boards: never a flood
		showcaseAsk = { rate = 3, burst = 8 }, -- the Vault's and the Suite's displays
		attractionAsk = { rate = 8, burst = 16 }, -- a pickup, a checkpoint, a shot: quick, never a flood
		attraction = { rate = 12, burst = 24 },
		attractionFire = { rate = 5, burst = 8 }, -- the sidearm: a few shots a second at most
		satchel = { rate = 1, burst = 3 }, -- a flex every few seconds (the Satchel waits three anyway)
		lightsOut = { rate = 6, burst = 10 }, -- Lights Out on the floor: joining, leaving, a shove or two a second
		auctionAsk = { rate = 3, burst = 8 },
		livingAsk = { rate = 2, burst = 6 }, -- (Build 139) the TODAY card and friends compared
	},

	-- Levels (Shared/Levels has the curve): XP for each thing the server sees happen.
	Levels = {
		filing = 1, -- each piece put away correctly
		round = { Flawless = 40, Immaculate = 28, Polished = 18, Steady = 12, Cleared = 8 }, -- a round, by grade
		nightly = 60, -- the Nightly, finished
		library = 25, -- a match in the Library
		libraryWin = 40, -- and a win, on top
		ballroom = 30, -- an evening in the Ballroom
		lastLamp = 120, -- keeping the last lamp, on top
		topFive = 50, -- a top-five finish, on top
		pickup = 5, -- a coin, key, meme or holiday find at an event
		daily = 50, -- the first visit of the day
		surge = 2, -- an XP Surge (the Gem Shop) multiplies XP this much
		rewardScale = 100, -- (Build 122) the Gilt for reaching a level, this many times its base
		announceEvery = 10, -- every guest in the house hears when someone reaches a level this round
		-- (Build 88) XP for what's done all over the house, for each one counted (server/Progress:
		-- the counts the badges keep, each seen by the server). Never anything bought.
		stats = {
			luxeHauls = 40, -- a haul banked at the getaway car
			luxeObjectives = 25, -- a side job done
			crownJewels = 80, -- a crown jewel carried out
			luxeTaken = 3, -- a piece lifted
			basementCheckpoints = 8, -- a checkpoint reached (new ones only)
			basementSecrets = 50, -- a secret found
			basementClears = 250, -- the Treasury reached
			executiveWins = 300, -- the Executive beaten
			executiveChallenges = 120, -- (Build 90) a run's challenge met
			hourlyDrops = 60, -- (Build 91) an Hourly Drop opened
			showtimes = 60, -- (Build 93) a round played at Showtime
			executiveExtractions = 60, -- a clean getaway
			races = 25, -- a Grand Prix finished
			podiums = 40, -- on the podium
			raceWins = 80, -- and won
			trialLaps = 6, -- a time-trial lap
			pearls = 15, -- a pearl from the lagoon
			sunsets = 20, -- a sunset toast on the Island
			flights = 10, -- a flight to the Island
			arenaWins = 60, -- the Daily Arena won
			auctionWins = 100, -- a lot won at the Grand Auction
			stride = 15, -- a level of Speed trained
			trades = 10, -- a trade completed
		},
		dailyCap = 1500, -- the most XP any one of those gives in a day
	},

	-- The Grand Prix (server/GrandPrixService, Shared/GrandPrix): races round the circuit on the
	-- street, in the house's cars (any car may be driven at any time). Races keep hours, like the
	-- Ballroom: open for `openSeconds`; the first driver to press Race starts a `gather`-second
	-- countdown (others may join until it ends, never after); then closed for `closedSeconds`,
	-- after a race or when nobody raced. (Open it now: the Robux product, or the owner's power.)
	-- A race counts down, runs `laps` laps; the house's chauffeurs fill the grid up to `field`.
	-- Prizes by place (Gilt, under the day's usual soft cap). Never Gems: those come only from
	-- Robux, the owner's gift or a trade.
	GrandPrix = {
		laps = 3,
		openSeconds = 300,
		closedSeconds = 600,
		gather = 50,
		ownerStart = 5, -- the owner's "Start now": the countdown cut to this
		countdown = 4,
		maxRace = 120, -- no race runs longer
		afterFirst = 25, -- once the first driver is home, the rest have this long
		field = 4,
		maxDrivers = 6,
		returnAfter = 8, -- a car left empty goes back to its bay after this long
		resetEvery = 3,
		results = 8,
		-- (Build 113: about six times what they were: the 20-guest playtest found a race paid a
		-- sixteenth of the Basement a minute.)
		-- (Build 116: four times that, the owner's call: a race pays well, under the attractions; the
		-- Grand Prix also pays a few of the season's Fests: shared/Fests.)
		prizes = { 6000, 3200, 2000 }, -- Gilt for first, second, third
		finishGilt = 1000, -- every other driver who finishes
	},

	-- The Concierge's walking tour (each guest's own guide, drawn on their screen).
	Tour = {
		-- (Build 81: the house grew and guests walk at 30, so the Concierge walks at 27 and keeps up
		-- with the guest's own pace, quicker when they're ahead: UI/World/Tour.)
		speed = 27, -- studs a second the Concierge walks at the least
		-- (Build 121) Finishing the tour (its last card) pays this once (at the house's Gilt scale)
		-- with the Gilded Tour aura; a tour shorter than giftMinSeconds isn't a finished one.
		giftGilt = 2500,
		giftMinSeconds = 40,
		waitBeyond = 26, -- a guest further behind than this: the Concierge stops and waits
		resumeWithin = 18, -- and walks on once they're this close
		arriveWithin = 24, -- at a stop, the card shows once the guest is this close
		lostBeyond = 140, -- a guest this far away for lostAfter seconds has left the tour
		lostAfter = 40,
		-- (Build 87: never stuck.)
		fetchAfter = 3, -- a guest hanging back this long: he walks back the way he came for them
		holdAfterFetch = 6, -- and once he's with them, he waits beside them this long (or till they move)
		cardAfter = 6, -- at a stop, the card shows after this long even if the guest isn't close
		homeWithin = 25, -- after the tour, his walk back to the lectern takes no longer than this
	},

	-- Circles (§9.7, Appendix H7): clubs of up to twenty. One switch turns them off.
	Circles = {
		enabled = true,
		maxMembers = 20,
		minMembers = 2, -- a Circle hangs on the boards once it has this many
		foundGilt = 2000,
		best = 5, -- a Circle's week is its five best members' points
		libraryWin = 10,
		boardTop = 5,
		refreshSeconds = 120,
		inviteSeconds = 90, -- an invitation or a request waits this long for an answer
		storeName = "MaisonNoir_Circles",
		-- (Build 144) The living house counts for a Circle too (points each)...
		huntPoints = 2, -- a piece of the day's hunt
		stampPoints = 5, -- a stamp on the week's card
		fundPoints = 5, -- a House Fund filled with you in it
		visitPoints = 3, -- the first visit of a day
		-- ...and the Circle's week together: goalPerMember for each member who put in goalActiveMin
		-- (two at the least); when it fills, each of them is paid goalHours of their own earning.
		goalPerMember = 60,
		goalActiveMin = 10,
		goalHours = 1,
		goalFloor = 1000,
	},

	-- Notifications (§13): Roblox experience notifications, for opted-in guests aged 13+. Asked
	-- for only after a first Nightly; at most one a day. Sent through Open Cloud with an API key kept
	-- in the experience's secrets (never in code), using message templates made on the Creator
	-- Dashboard. With no template id set, that kind isn't sent.
	Notifications = {
		enabled = true,
		secret = "OpenCloudNotifications", -- the secret's name in the experience's secrets store
		messages = { rivalPassed = "", soiree = "", termEnding = "" }, -- template ids
		recentDays = 14, -- guests seen this recently hear about the Soirée and the Term's end
		maxBatch = 500, -- per Soirée or Term, from the one server that claims the job
		checkSeconds = 600,
	},

	-- The Black Card (§12, Appendix I): a monthly subscription. The Leather-Bound Ledger while it's
	-- held, one cardholder look each month to keep, and a black-lacquer nameplate while active.
	BlackCard = {
		quietMinutes = 10, -- a guest's first minutes in the house: the card on the lectern stays hidden
	},

	-- A Private Evening (a private server, §12): the owner's house for friends. Nothing played
	-- there counts for records; the owner sets the Ballroom's pace and whether Stand-ins sit in.
	Private = {
		paces = { gentle = 1.3, house = 1.0, brisk = 0.8 }, -- × seconds between arrivals
		inStudio = false, -- true makes a Studio playtest behave as a Private Evening (for testing)
	},

	-- Music (§14). Every space has its own track (Assets.Music), crossfading as you move.
	Music = {
		level = 0.6, -- a track's volume before the guest's own Music level
		crossfade = 2.5, -- seconds
		gap = 1.5, -- seconds of quiet between one song in a playlist and the next
		intensityBase = 0.25, -- the run builds: intensity = min(1, base + round × perRound)
		intensityPerRound = 0.12,
		bandBassAt = 10, -- the Ballroom band: the whole band above this many lamps, bass and brushes down to it
		bandPianoAt = 2, -- and a single piano and a ticking clock for the final two
		pianoReach = 150, -- studs the Foyer piano carries (it leaks through the street door)
		pianoNear = 20, -- studs from the piano its music is heard at full strength
		muffled = -18, -- dB taken off the piano's highs when heard from another space
		soireeBrighter = 3, -- dB added to the piano's highs on a Soirée weekend
	},

	-- The Terrace bar (BarMenu has the menu and its prices).
	Bar = {
		reach = 16, -- studs from the bar a guest may order from
		sipSeconds = 0, -- a sip or a bite on its own this often (0: only when the guest clicks to eat)
		biteGap = 0.8, -- the quickest a guest can take another bite (seconds)
		idleSeconds = 300, -- a treat left untouched this long is set down
		shareRadius = 24, -- the Grand Platter hands a sweet to guests this close
		shareMax = 12, -- to at most this many
		goldKeyPour = true, -- Gold Key holders have one everyday drink on the house each day (UTC)
	},

	-- The Foyer's grand piano, played by a guest (time is bought in ProductConfig's piano sessions,
	-- and only runs while they sit at the keys).
	Piano = {
		lowest = 48, -- the lowest key, as a MIDI note (C3)
		keys = 37, -- C3 to C6: three octaves and the top C
		reach = 14, -- studs from the bench a guest may sit down from
		volume = 1.2, -- each note's volume
		heard = 130, -- studs a note carries from the piano (the Foyer, and faintly the street and stair)
		near = 16, -- studs from the piano a note is heard at full strength
		retrySeconds = 20, -- a recording that failed to load is fetched again after this long
		loadWait = 1.5, -- a key's first note waits this long at most for its recording (seconds)
		fetchAfter = 6, -- seconds after arriving the piano's recordings are fetched (so the first note is ready)
		maxSeconds = 3600, -- the most piano time the house offers to hold at once (a purchase is never cut)
		-- Seconds anyone may play free each day (UTC). 0: the piano is pay-only (AJKR's call).
		taste = 0,
		-- Whether the owner (and anyone, in Studio) plays free. Off: the piano is pay-only for
		-- everyone. (In Studio, buying is a test purchase that charges nothing, so it can still be tried.)
		ownerFree = false,
		ownerSeconds = 1800, -- how long one free sitting lasts before the owner gets up
	},

	-- The fireworks (World/Fireworks): the Salutes' show over the house, and the Suite's.
	Fireworks = {
		threeActsFrom = 55, -- a show this many seconds or longer plays all three acts (Hanabi, Liberty, Majesty)
		barrage = 2.4, -- how much faster than the act's own pace the finale's barrage fires
		closingWillows = 9, -- great gold willows in a row to close
		heightMin = 50, -- studs above the highest roof a shell bursts, at the least
		heightMax = 150, -- ...and at the most
		roofCap = 110, -- (the highest roof the show looks for)
		margin = 60, -- studs past the house's footprint shells may go up from
		stageHalfWidth = 170, -- studs either side of the front doors that shells burst over
		stageDepth = 0.5, -- how far back over the house they burst (share of its depth)
		maxLive = 80, -- shells in the sky at once, at most (kinder to slower computers)
		maxComets = 220, -- comets with tails (palms, willows, kamuro) at once, at most
		density = 1, -- how many stars every shell throws (1: as designed; fewer on slower graphics settings)
		size = 2.6, -- how big every shell is (1: a town's show; 2.6: a Japanese festival's great shells)
		shapeRadius = 30, -- how big the shapes drawn in the sky are (hearts, stars, the monogram)
		brightness = 3, -- how brightly the stars glow (ParticleEmitter.Brightness)
		screenGlow = 0.05, -- how much a big burst lights the whole screen (even from indoors)
		clearDensity = 0.06, -- the night air thins to this while a show is on
		watchDistance = 100, -- studs in front of the house the watching camera stands (over the street)
		hearing = 900, -- studs off at which a burst is heard at its quietest
		whistleChance = 0.3, -- the share of rockets that whistle as they climb
		searchlights = 6, -- beams sweeping the sky in the grand finale
		-- The score, an act at a time (APM Music, in Roblox's licensed library): taiko drums
		-- (Tairitsu), Sousa's Stars and Stripes Forever, Handel's Music for the Royal Fireworks (La
		-- Rejouissance), and the 1812 Overture's last chords to close.
		score = {
			hanabi = "rbxassetid://9038221669",
			liberty = "rbxassetid://1840328560",
			majesty = "rbxassetid://1837626514",
			close = "rbxassetid://9045751375",
		},
		scoreVolume = 0.8,
	},

	-- The holidays on every screen (World/HolidayFX, World/HolidaySets): where their great pieces
	-- stand (in the grown house's studs, as { x, y, z }), and how many of the things that move.
	Holidays = {
		street = 0.06, -- the pavement's top
		swags = { 32, 57.6, 83.2 }, -- lights hung under the street front's three cornices (heights)
		frontZ = -18.8, -- just clear of the window frames on the street front
		frontHalf = 30, -- how far either side of the door the lights run
		-- The Foyer's four columns (lights, leaves or flowers wound up them), their radius and how
		-- high the winding goes.
		columns = { { -35.2, 0, 12.8 }, { 35.2, 0, 12.8 }, { -35.2, 0, 44.8 }, { 35.2, 0, 44.8 } },
		columnRadius = 1.9,
		columnFrom = 7,
		columnTo = 45,
		-- Christmas: the great tree on the pavement and the Foyer's own (clear of the carpet, the
		-- columns and the stair), and how often the sleigh crosses the sky (seconds).
		streetTree = { -54, 0.06, -34 },
		streetTreeHeight = 46,
		foyerTree = { -22, 4.8, 28 },
		foyerTreeHeight = 26,
		sleighEvery = 50,
		-- All Hallows': candles floating under the Foyer's ceiling, in this box.
		candles = 28,
		candlesFrom = { -40, 28, -6 },
		candlesTo = { 40, 40, 62 },
		-- Valentine's: heart lanterns rising from the street (from this box, into the night); hearts
		-- and clovers floating in the Foyer.
		lanterns = 36,
		lanternsFrom = { -70, 2, -100 },
		lanternsTo = { 70, 2, -20 },
		floaters = 22,
		-- New Year: the glitter ball over the street, and a burst of gold in the sky this often.
		glitterBall = { 0, 44, -50 },
		burstEvery = 9,
		-- Easter: butterflies about the front.
		butterflies = 14,
	},

	-- The holiday games (server/Holidays, World/HolidayGames, shared/HolidayGames): what guests
	-- do on the holidays. Free to play, open for each holiday's days and whenever its holiday event
	-- is on. The server decides and pays every reward, all of it in Gilt (and the holidays'
	-- curios): never Gems.
	HolidayGames = {
		-- (Build 116: no longer read. Each game is open for its festive season's days on the house's
		-- one festive calendar, shared/Fests. Kept for the record.)
		windows = {
			halloween = { lead = 7, linger = 1 }, -- 24 October to 1 November
			thanksgiving = { lead = 3, linger = 0 }, -- the Monday of Thanksgiving week to Thanksgiving itself
			christmas = { lead = 28, linger = 3 }, -- (Build 107) 27 November to 28 December: Christmas from the day after Thanksgiving
			easter = { lead = 2, linger = 1 }, -- Good Friday to Easter Monday
			stPatrick = { lead = 3, linger = 1 }, -- 14 to 18 March
		},
		travelGap = 2.5, -- seconds between one trip (out to a game, or home) and the next
		-- Hallows Lane (All Hallows'): a street of grand houses away from the Maison; a host in
		-- costume at every door gives a treat.
		lane = {
			origin = { -3000, 0, 0 },
			gilt = 25, -- each door's treat
			minuitGilt = 80, -- the great house at the end of the Lane gives more
			fullBagGilt = 420, -- every door on the Lane in one round
			roundMinutes = 20, -- every door opens to a guest again after this long
			reach = 16, -- studs from a door a guest may knock
			knockGap = 1.5, -- seconds between knocks
		},
		-- The Harvest Field (Thanksgiving): turkeys loose in a fenced field away from the Maison.
		field = {
			origin = { 3000, 0, 0 },
			turkeys = 12, -- in the field at once
			gilt = 20,
			goldenGilt = 4000, -- the golden turkey (luck: near the top of the ladder)
			goldenEvery = 90, -- seconds before a new golden turkey walks out after one is caught
			-- (Slower than a guest walks, 17, so a turkey can always be run down: they dodge, and tire
			-- after a sprint. The golden one is quicker: hold Shift to run, 28.)
			speed = 17, -- studs a second a turkey runs (slower than a guest walks, 24)
			goldenSpeed = 23,
			fear = 16, -- a turkey runs from a guest this close
			catch = 7, -- close enough to catch one by running into it
			reach = 13, -- close enough to catch one with its Catch key (E, or tap it)
			tireAfter = 2.5, -- seconds of running before a turkey is out of puff
			tired = 1.8, -- seconds it runs at half speed then
			back = 6, -- seconds before a caught turkey's place is filled
			catchGap = 0.6, -- seconds between catches
			-- Free catches on each visit to the field; after them, more for Robux (Turkey Round-Up:
			-- 10 More, or the Turkey Hunter Pass for the rest of the holiday). Coming back to the
			-- field within `visitGap` seconds is the same visit.
			freeCatches = 5,
			visitGap = 900,
			moreCatches = 10, -- what one "10 More" gives
		},
		-- The North Pole (Christmas): Santa's sleigh from the kerb, gifts in the snow.
		pole = {
			origin = { 0, 0, 3200 },
			seats = 8,
			boarding = 15, -- seconds the sleigh waits for more riders once someone sits down
			flight = 16, -- seconds a flight takes
			stay = 90, -- seconds at the North Pole before it flies home
			gifts = 40, -- gifts lying in the snow at once
			-- One ride to the North Pole free each Christmas; after that a ride is bought (Another
			-- Sleigh Ride), or every ride is free with Santa's Season Pass. Home is always free.
			freeRides = 1,
			carry = 5, -- the most a guest carries at once
			tripMost = 15, -- the most one guest loads in one trip
			dayMost = 45, -- the most one guest loads in a day
			reach = 5, -- close enough to pick up a gift
			loadReach = 18, -- close enough to the sleigh to load
			-- What a gift holds (the server chooses; the odds are shown when it's opened): weights,
			-- and the amounts (from, to).
			odds = { gilt = 70, moreGilt = 28, trove = 2 },
			gilt = { 20, 45 },
			moreGilt = { 80, 160 },
			trove = { 500, 750 },
		},
		-- The Great Egg Hunt (Easter): painted eggs hidden all over the house.
		eggs = {
			count = 30,
			gilt = 20,
			goldenGilt = 4000, -- the golden egg (luck: near the top of the ladder)
			again = 60, -- seconds after the last egg is found before more are hidden
			reach = 5,
		},
		-- The luck of the Irish (St Patrick's): never a score, only the odds of finding things.
		luck = {
			mythic = 5, -- Mythics this much likelier at the tables (with Lucky Hour too, the greater)
			curioFind = 1.5, -- a curio among the pieces this much more often
			curioRare = 3, -- and the rarer curios this much likelier among them
		},
	},

	-- The Golden Transformation, the Midas touch (World/Midas).
	Midas = {
		speed = 14, -- studs a second the ring of gold runs through the Suite
		wallReach = 46, -- studs the wall of golden light runs out before it fades
		reflectance = 0.22, -- how much gold shines
		confetti = 150, -- slips of gold confetti falling at once
		coins = 150, -- gold coins that rain down
		coinRadius = 18, -- studs round the guest they land
		shafts = 7, -- shafts of light from the ceiling, gold dust flowing down each
		dust = 36, -- twinkles of gold dust in the air, a second
		fountains = 4, -- fountains of gold sparks in the room's corners (up to 4)
		sparkMachines = 8, -- cold-spark fountains in a ring round the guest at the crowning
		statue = true, -- the guest's likeness cast in gold, rising on a plinth
		statueScale = 1.25, -- how much bigger than life
		cape = true, -- a royal cape with the crown
		-- (Fewer sparks on slower graphics settings; the camera's two film shots and the quake
		-- keep still with the movement setting turned down.)
		choir = "rbxassetid://9114792221", -- a heavenly choir (Pro Sound Effects), 52 s long
		choirVolume = 0.7,
	},

	-- Suite spectacles drawn on the buyer's screen (World/MemeTakeover).
	Spectacles = {
		memeSeconds = 90, -- the Meme Takeover's length
		memeCast = 48, -- memes the portal spews
		memeRain = 160, -- little memes raining from the ceiling, at most
		bossSize = 15, -- studs across, the giant boss meme
		-- Its score from the portal on, in every edition: Swing With Me, an electro swing (APM
		-- Music). The lights, the floor and the beams keep its beat: 130 to the minute, the first
		-- beat 0.44 s in (measured from the recording).
		memeMusic = "rbxassetid://1838645022",
		memeMusicVolume = 0.8,
		memeBpm = 130,
		memeBeatOffset = 0.44,
		memeFloor = true, -- a dance floor of light under the show
		memeBeams = 6, -- beams of light sweeping the room from the ceiling
		memeBloom = 0.9, -- how much the lights bloom (0 = off)
	},

	-- Commissions (Appendix I1): Gilt for the Evening's and the Week's.
	-- Live Operations (the owner's calendar, server/AdminService and shared/LiveCalendar): the
	-- house's reference time zone (one of LiveCalendar.ZONES: daylight saving is worked out), and
	-- which regions' holidays it keeps besides everyone's.
	LiveOps = {
		timezone = "America/New_York",
		regions = { "global", "US" },
	},

	Commissions = {
		eveningGilt = 150,
		weekGilt = 600,
		seasonGilt = 5000, -- the Season's Commission (a quarter of the year)
		-- (Build 128) ...or, if more, this many hours of the guest's own earning (shared/Income):
		-- a commission keeps its worth as a guest grows richer.
		eveningHours = 0.5,
		weekHours = 3,
		seasonHours = 10,
		-- (Build 129) Three Evening Commissions a day; all three done pays this many hours more.
		trioHours = 1,
		trioGilt = 1000, -- ...or this, at the house's scale, if more
	},

	-- (Build 128) The brainrot squad's economy (shared/Brainrots, server/Brainrots).
	Brainrots = {
		-- Every brainrot earns this many times its base figure an hour (at the house's Gilt scale
		-- too): a squad is a real income, the heart of the climb, not a few coins beside a haul.
		-- (Before Build 128 a Legendary earned 20,000 an hour while a good hour's play made
		-- 1.5 million: the squad was 0.3% of a guest's Gilt in the 20-guest playtest.)
		rateScale = 20,
		-- Places bought with Gilt, after the three everyone has (and the Penthouse's three): each
		-- dearer than the last, for good. Exactly these Gilt prices.
		placePrices = { 400000, 1200000, 3500000, 9000000, 22000000, 55000000 },
	},

	-- (Build 128) A guest's own earning (shared/Income, server/Income): what their squad earns an
	-- hour, plus what their play has earned an hour lately (over five-minute spells that earned).
	Income = {
		-- Robux Gilt purses pay this many hours of the guest's own earning, if that's more than the
		-- purse's own figure: shown, exactly, before buying.
		purseHours = { giltPurse1 = 1, giltPurse2 = 4, giltPurse3 = 12 },
		spellSeconds = 300, -- play is measured in spells this long
		weight = 0.25, -- how much each spell that earned moves the measure (the rest is the past)
	},

	-- Badges on guests' Roblox profiles: each key is a Badge Book badge (shared/BadgeBook). Make
	-- the badge in Creator Hub (Monetization → Badges, with its picture from marketing/badges and
	-- its name and description from README "Roblox badges"), then paste its id here, or set it
	-- live in Roblox Configs. 0 = not on Roblox yet (still earned in the game). Guests who earned
	-- one before its id was set are given it the next time they come in.
	-- (Build 107) Codes: typed in at the Codes key under the dock, once each per guest, while open.
	-- Times are UTC. The server checks every one; a screen only sends what was typed.
	Codes = {
		RICHMAS = {
			gilt = 50000, -- exactly this much Gilt, outside the day's soft cap
			from = { 2026, 11, 27, 0 }, -- year, month, day, hour (UTC)
			to = { 2026, 12, 26, 5 }, -- the end of Christmas Day in New York
			title = "Merry Richmas",
		},
	},

	Badges = {
		-- The first five (free to make: Roblox lets a game make a few each day at no cost).
		nights_1 = 3237541883464793, -- Welcome to the Maison: every guest's first evening (made on Roblox with assets/badge-icons/nights_1.png)
		firstRound = 0,
		firstFlawless = 0,
		midnight = 0,
		metOwner = 3889940543120376, -- Met the Owner
		-- Then these.
		firstNightly = 0,
		firstLibraryWin = 0,
		firstLastLamp = 0,
		mythic = 0,
		level_10 = 0,
		level_25 = 0,
		level_50 = 0,
		level_100 = 0,
		nights_7 = 0,
		nights_30 = 0,
		rounds_1000 = 0,
		flawless_midnight = 0,
		abuseNight = 0,
		giveawayWinner = 0,
		friendHere = 0,
		holiday_halloween = 0,
		holiday_thanksgiving = 3768501191006796, -- Turkey Catcher: catch a turkey in the Harvest Field
		holiday_christmas = 0,
		holiday_easter = 0,
		goldenTurkeyCaught = 0,
		santasHelper = 0,
		basementSecrets = 2281422215983983, -- Every Secret: all eight of the Basement's secrets
		-- (Build 94) Made on Roblox by the owner.
		megaAbuse = 1086526592362510, -- Mega Abuse!: in the house for a Mega Abuse
		islandKey = 1585966535492327, -- The Island Key: Luxury Island unlocked at the Jet Lounge
		executiveBoss = 613835960793843, -- The Corner Office: beat the Executive in his own office
		-- (Build 97) The next five to make on Roblox (assets/badge-icons/MAPPING.md): 0 until made.
		crownJewel = 3887118597788168, -- The Crown Jewel
		basementClear = 2616355407488179, -- The Treasury
		gilt_1000000 = 1206729836334210, -- Millionaire
		firstFlight = 4136600814938099, -- Wheels Up
		register50 = 0,
		seasonSet = 0,
		foundingTerm = 0,
		-- (Older keys, kept so a pasted id still works.)
		register10 = 0,
		register25 = 0,
		mark = 0,
	},

	Rivals = {
		activeDays = 14, -- a rival must have been here within this many days
		connectionsChecked = 20, -- connections looked up when choosing a rival (once a week)
		cardEverySeconds = 120, -- how often a guest's public card is written while they play
	},

	-- Marks: the ranked tiers (Appendix H4). Rating below each threshold is the tier before it.
	Marks = {
		silver = 1200,
		gold = 1400,
		platinum = 1600,
		diamond = 1800,
		onyx = 2000,
		termCompress = 0.6, -- at a Term's end: 1500 + (rating - 1500) * 0.6
		termMinDeviation = 150,
		noirTop = 100,
		noirMinMatches = 20,
	},

	-- House Standing thresholds (§11). Member opens ranked play. Tune in playtest.
	Standing = {
		memberNights = 3,
		memberRounds = 20,
		patronNights = 14,
		patronRounds = 150,
		connoisseurNights = 40,
		connoisseurRounds = 600,
		custodianNights = 100,
		custodianRounds = 2000,
		keeperNights = 250,
		keeperRounds = 6000,
	},

	-- The Nightly (Appendix H1). Rules by UTC weekday.
	Nightly = {
		rounds = 5,
		gilt = 150,
		boardTop = 100,
		boardHours = 72, -- how long a night's board is kept in memory
		connectionsChecked = 50,
		sunday = "obsidian",
		monday = "velvet",
		tuesday = "obsidian",
		wednesday = "velvet",
		thursday = "obsidian",
		friday = "midnight",
		saturday = "velvet",
	},

	Clock = {
		lowAt = 10, -- seconds left when the clock turns to its low state
		refundBoostFromMultiplier = 4,
		refundBoost = 1.5,
	},

	FairPlay = {
		-- The least time between two filings the server takes. Filings that land closer together
		-- (sorted quickly, or a burst after a lag spike) wait their turn rather than bounce back.
		minGap = 0.12,
		flagAverage = 0.30,
		flagAverageAfter = 40,
		flagRatePerSecond = 3,
		flagRateOver = 20,
	},

	-- Fortune (shared/Fortune, server/Fortune): everything a guest owns, in Gilt. The house's aim:
	-- build your fortune, master the Maison, become the wealthiest.
	Fortune = {
		gemWorth = 400, -- a Gem's worth in a Fortune (the Gem Shop's own rate at the house's Gilt scale: 25 Gems, 10,000 Gilt)
		mythicWorth = 2500, -- a Mythic piece in the Vault
		cashShare = 0.2, -- the part of a haul's worth paid in Gilt when it's banked (the rest is Estate)
		syncSeconds = 2, -- how often each guest's Fortune is worked out again
		boardSeconds = 90, -- how often the Wealthiest boards are read, and each guest's place offered
		boardSize = 25,
		announceFrom = 4, -- the first wealth rank (its number) the whole house is told of
		store = "Wealthiest_v1",
	},

	-- The attractions (shared/Attractions, server/Attractions): each in its own place, well away from
	-- the Maison (out of sight across the night air), reached through its room off the Foyer.
	Attractions = {
		travelGap = 2, -- seconds between one trip (in, or home) and the next
		-- (Build 82) Steal a Luxe, the Basement and the Executive Suite: a guest stands still on
		-- arrival for loadIn seconds while their screen makes the place ready (its parts, its
		-- textures, its sounds), and until their screen says it is ready, or loadInMost at most.
		loadIn = 6.5,
		loadInMost = 15,
		-- (Build 150) The Luxe Row (server/Attractions/Row, shared/LuxeRow has its rules).
		row = {
			origin = { 3000, 0, 3000 },
		},
		-- Steal a Luxe (server/Attractions/Luxe): the residence, its guards and the getaway car.
		luxe = {
			origin = { -3000, 0, -3000 },
			-- The bag: how many pieces it carries at each level, and the Gilt to reach that level.
			bag = { 3, 4, 5, 6, 8, 10 },
			bagPrice = { 0, 1500, 4000, 10000, 25000, 60000 },
			-- Quiet shoes: how far a guard sees you (times his own reach), and the Gilt for each pair.
			quiet = { 1, 0.85, 0.72, 0.6 },
			quietPrice = { 0, 2500, 7500, 20000 },
			-- The banker's cut: a bonus on everything banked, and the Gilt for each.
			banker = { 0, 0.1, 0.2, 0.3 },
			bankerPrice = { 0, 5000, 15000, 40000 },
			-- Stride (the treadmills in the Luxe Lounge): points to reach each level, and how much
			-- faster each level makes you in the residence (and nowhere else).
			stride = { 0, 40, 100, 180, 300, 460, 660, 920, 1250, 1650, 2200 },
			stridePerLevel = 0.035,
			stridePerSecond = 1, -- on an ordinary treadmill (the golden one: twice)
			-- The weight of the bag: each piece carried slows you this much, never below `slowest`.
			weight = 0.035,
			slowest = 0.7,
			-- The guards.
			seeRange = 36, -- studs (a deeper wing's guards see further: the wing's `sharp`)
			seeAngle = 55, -- degrees either side of where he looks
			noticeSeconds = 1.1, -- in sight this long (at the edge of his reach) and he gives chase
			patrolSpeed = 11,
			chaseSpeed = 21, -- a touch slower than an unladen walk: a heavy bag is what gets you caught
			chaseGiveUp = 5, -- seconds out of his sight before he gives up
			catchReach = 4.5,
			caughtGrace = 6, -- seconds after being shown out before anyone notices you again
			-- (Build 133) Caught this many times in a row without banking: guards and cameras take
			-- `secondWind` times as long to notice that guest until they next bank.
			secondWindAfter = 2,
			secondWind = 1.6,
			respawn = 300, -- seconds before a piece taken is back on its own plinth (each its own timer)
			dropBack = 20, -- seconds before the pieces a caught guest dropped are back on their plinths
			reach = 11, -- how close a guest must stand to take a piece
			-- Lifting a piece (Build 78): held for its size, its grade and its worth, plus a little for
			-- every stud of reach past `near`; Quick Hands (bought at the Lounge's board) shortens it.
			hold = {
				size = { tiny = 0.25, small = 0.45, medium = 0.75, large = 1.15, huge = 1.7 },
				rarity = { Common = 0, Uncommon = 0.08, Rare = 0.2, Epic = 0.35, Legendary = 0.55, Exclusive = 0.9, Limited = 0.45 },
				valuePer = 40000, -- a piece's worth adds worth / valuePer seconds...
				valueMost = 0.35, -- ...at most this much
				near = 4, -- studs within which reaching adds nothing
				perStud = 0.07, -- seconds a stud past `near`
				least = 0.25,
				most = 3.5,
				slack = 0.75, -- the server lets a lift through at this share of its hold (the network's lag)
			},
			hands = { 1, 0.85, 0.72, 0.6 },
			handsPrice = { 0, 3000, 9000, 22000 },
			massSlow = 0.004, -- each kilogram in the bag slows a guest this much more (never below `slowest`)
			-- Security (Build 78).
			cameraRange = 38,
			cameraAngle = 24, -- degrees either side of where a camera points
			cameraSeconds = 0.9, -- seen this long by a camera: spotted
			alertFor = 25, -- seconds a wing stays on Alert after the last sighting
			lockdownFor = 30, -- seconds a lockdown lasts
			alertSight = 1.2, -- on Alert (and in a lockdown) the wing's guards see this much further...
			alertSpeed = 1.15, -- ...and walk this much faster
			searchSeconds = 4, -- how long a guard looks round where someone was seen
			reinforcements = 2, -- extra guards in a wing while it's locked down
			wakeStart = 2, -- (Build 82) seconds' start a guest gets on the guard sent after them when they lift a piece
			-- (Build 89) The night staff asleep beside the pieces (shared/Luxe Sleepers).
			sleep = {
				seconds = 3, -- standing right beside one this long, moving, wakes them (a deep sleeper takes longer)
				still = 0.3, -- ...standing still stirs them this much as fast
				carrying = 1.4, -- ...and a guest with something in the bag this much faster
				stir = 0.45, -- stirred this far, they mutter and turn over
				settle = 0.3, -- ...and settle again below this
				fade = 0.12, -- how fast a stir fades with nobody near (of the whole, per second)
				lift = 0.35, -- a lift within earshot stirs them this much at once (quiet shoes soften it)
				waking = 1.6, -- seconds to sit up, stretch and get up
				awake = 10, -- seconds awake with nobody near before they doze off again
				dozing = 2.4, -- seconds to settle back down to sleep
			},
			objectives = 3, -- side jobs given at the start of each run
			goldenGems = 150, -- the golden treadmill (double Stride), for good
			greatHaul = 8000, -- a haul worth this much is told to the whole house
			pieceGiltLeast = 120, -- (Build 113) the least Gilt a piece pays (before the x10 scale)
		},
		-- The Maison Basement (server/Attractions/Basement): the obby under the house.
		basement = {
			origin = { 3000, 0, -5200 }, -- (Build 89: further out, for thirty-two stages)
			skipGems = 25, -- skipping the first stage, for Gems (a skipped run is never timed for the boards)
			skipGemsStep = 15, -- ...and this much more for each stage deeper (stage 15: 235, stage 31: 475)
			chestGilt = 800, -- the Treasury's chest, the first clear of the day
			chestGiltAgain = 250, -- and each clear after it that day
			-- (Build 82: the course is over twice as long, so its times are too.)
			-- (Build 89: thirty-two stages, twice the sixteen, so twice the times again.)
			quick = 960, -- seconds: the Under Sixteen Minutes badge
			heraldUnder = 720, -- a record under twelve minutes is told to the house
			fallGrace = 1.5, -- seconds back at a checkpoint before anything can send you back again
			boardSeconds = 120,
			store = "Basement_v3", -- (Build 89: the thirty-two stage course's own boards; the sixteen's stay in Basement_v2, the first course's in Basement_v1)
			secretGilt = 300, -- each of the four courses' secrets, the first time it's found (once, for good)
			-- (Build 112) Each checkpoint's Gilt (before the house's scale, x10): `base` + `perStage`
			-- for each stage deeper. Was 15 + 5 a stage (stage 1: 200 Gilt, stage 32: 1,750; a whole
			-- run 31,200); now stage 1: 850 Gilt, stage 32: 8,600, a whole run 151,200, the purses
			-- on top. A stage skipped with Gems or Robux still pays only the old small sum.
			stageGilt = { base = 60, perStage = 25 },
		},
		-- (Build 115) The Executive Suite (server/Attractions/Executive): THE HOURLY HEIST. Open to
		-- everyone: joining opens five minutes before the top of each hour, up to `capacity` guests a
		-- copy of the Suite (`copies` at most at once), no invitation, no group, no line. Its layout,
		-- clues, treasury, toolkit and reward figures are in shared/Executive.
		executive = {
			origin = { 0, 0, -3400 },
			enabled = true,
			offsetMinutes = 0, -- the heist starts this many minutes past the hour
			capacity = 20,
			copies = 3, -- copies of the Suite at once (twenty guests each)
			skipRideAfter = 1, -- heists finished before the ride can be skipped on a guest's screen
		},
		-- Luxury Island (server/Attractions/Island): the private island, by the jet from the Jet
		-- Lounge on the Terrace. The Island Key: a wealth rank reached, then Gilt or Gems.
		island = {
			-- (Build 98) While true: closed, "Coming soon" on its card, the jet and the key not
			-- offered, and the server refuses the way in. (Build 103) Open: the whole loop works (the
			-- key, the flight, the pearls, the summit path and the toast, the postcards, the
			-- Exchange, Island Standing, home). Set true to close it again; nothing else changes.
			-- (Build 105) Closed again, coming soon, while it's finished: set false to open it.
			comingSoon = true,
			origin = { 0, 0, 4200 },
			keyRank = 6, -- Tycoon (shared/Fortune's ranks)
			keyGilt = 25000,
			keyGems = 250,
			-- The island's rewards: fixed sums, each limited by design, paid in full exactly as the
			-- Jet Lounge's card shows them (server/Attractions/Island).
			pearlGilt = 250, -- each of the day's five pearls
			pearlSetGilt = 100, -- all five in a day
			toastGilt = 300, -- the sunset toast, once a day
			toastFriendGilt = 50, -- each friend toasting together (for both of them; four at most)
			postcardsGilt = 1000, -- every postcard spot, once ever
		},
		-- The Grand Ballroom (server/Attractions/Gala): the hall of entertainments through the
		-- great doors at the far end of the Ballroom. Every reward is shared/Gala's REWARDS unless
		-- set here (dailyGilt: all its Gilt in a day; danceMinute, triviaCorrect, triviaWin,
		-- runwayWalk, runwayWin, runwayVote, arenaTakePart, arenaPoint, arenaWin, photoSet).
		gala = {
			origin = { -3000, 0, 3000 },
			trackSeconds = 150, -- each jukebox record, before the most-voted goes on
			hallStore = "MaisonHall_v1", -- the Hall of Fame's ordered data stores (one a board)
			hallSeconds = 120, -- how often the Hall of Fame is read
		},
	},

	-- The house's herald (server/Herald): feats told to everyone in the house. Each guest's feats
	-- of one kind are told at most once in `kindGap` seconds, and the house hears at most one feat
	-- every `gap` seconds (the rest wait their turn, `queue` at most; older ones are let go).
	Herald = {
		farGap = 30, -- the greatest feats, told in every server: at most one from a server in this long
		gap = 6,
		kindGap = 45,
		queue = 6,
		seconds = 5, -- how long a feat stays on every screen
	},

	-- (Build 91) The Hourly Drop (server/HourlyDrop): on the hour, every hour (the same moment in
	-- every server, by the clock), a courier's case comes down onto its plinth in the Foyer and stays
	-- open for `openMinutes`. Each guest opens it once an hour, in person: Gilt (the quick-pickup end
	-- of the ladder) and, the first time, that hour's piece (shared/HourlyDrop: six, in turn, each
	-- back every six hours). Free, never random, never sold.
	HourlyDrop = {
		enabled = true,
		openMinutes = 15,
		gilt = 250,
		reach = 14, -- studs from the case (in the Grand house) a guest opens it from
	},

	-- (Build 93) Showtime (shared/Showtime, server/Showtime): every half hour, at twenty past and ten
	-- to, one of the Grand Ballroom's party games is called for eight minutes (Luxury Trivia, the
	-- Runway, the Daily Arena, in turn), with a banner on every screen and a key that takes guests
	-- there. A round of it played while it's on pays `gilt`, once each Showtime (outside the
	-- Ballroom's own daily cap). Free; nothing is sold.
	Showtime = {
		enabled = true,
		gilt = 400,
	},

	-- (Build 111) The Christmas Calendar (shared/Advent): from the first of December to Twelfth
	-- Night the daily calendar is twenty-five Christmas gifts. Set false to keep the evenings.
	Advent = {
		enabled = true,
	},

	-- (Build 113) The Hot Spot (shared/HotSpot): every `minutes` one game pays `bonus` times the
	-- Gilt earned there. Set enabled = false to turn it off. (The Grand Tour's stamps, which came
	-- with it, are gone: Build 118.)
	HotSpot = {
		enabled = true,
		bonus = 1.5,
		minutes = 20,
	},

	-- (Build 139) The living house (shared/LivingHouse; the weeks themselves are in
	-- shared/WeeklyContent): a daily hunt, a House Rule each day, the week's card and its prize, the
	-- week's spotlight brainrot and each server's House Fund. Rewards are hours of the guest's own
	-- earning (shared/Income), never less than their floor at the house's scale.
	Living = {
		enabled = true,
		huntPieces = 6, -- hidden each day (UTC), in rooms chosen by the date
		huntReach = 6, -- studs: how close a guest walks to find one
		pieceHours = 0.08, -- each piece found
		pieceFloor = 60,
		huntHours = 1, -- all of today's found
		huntFloor = 800,
		shareReach = 60, -- studs: a friend this near shares a find (both are paid for it)
		togetherShares = 3, -- shared finds in a day for the card's "Found together" stamp
		ruleMinute = 30, -- the day's House Rule runs from this minute of every hour...
		ruleMinutes = 8, -- ...for this many minutes
		stampsNeeded = 6, -- stamps on the week's card for its prize
		prizeHours = 3, -- Gilt that comes with the prize
		prizeFloor = 3000,
		spotlightBoost = 1.25, -- the week's spotlight brainrot earns this much more in a squad
		fundBase = 24, -- a server's House Fund for one guest...
		fundPerGuest = 12, -- ...and this much more for each further guest
		fundHours = 0.5, -- paid to everyone who put something in, when it fills
		fundFloor = 400,
		-- What each thing done puts into the Fund (shared/Commissions kinds, a hunt find, a
		-- commission finished).
		fundPoints = { hunt = 3, commission = 5, luxeBank = 2, luxeJob = 1, luxeEscape = 2, basementClear = 3, executiveWin = 3, stride = 1, race = 2, raceWin = 1, trivia = 1, runway = 1, arena = 1, ballroom = 1, nightly = 1, rounds = 1 },
		pin = "", -- a week's id (shared/WeeklyContent) to show it every week, "" for the rotation
	},

	-- (Build 143) The House Regulars (shared/Regulars): a regular week is this many days played in a
	-- week (Monday to Monday, UTC); each one banks a rest day for the daily streak, up to restMost.
	-- The ladder's Gilt and pieces are in shared/Regulars.
	Regulars = {
		enabled = true,
		daysForWeek = 4,
		restMost = 2,
	},

	-- (Build 144) Gifts between friends, across servers (server/FriendMail): a free gift a day to each
	-- of up to sendDaily Roblox friends who play here. It waits in the friend's mailbox (storeName)
	-- until they're in the house, in any server, and pays giftHours of their own earning (at least
	-- giftFloor). A guest opens at most receiveDaily a day; the rest wait, never lost (the mailbox
	-- keeps the newest `keep`). A sender's account must be minAccountAgeDays old. friendsChecked:
	-- how many of a guest's Roblox friends are looked at.
	FriendMail = {
		enabled = true,
		sendDaily = 5,
		receiveDaily = 10,
		giftHours = 0.1,
		giftFloor = 100,
		keep = 30,
		friendsChecked = 50,
		minAccountAgeDays = 7,
		pollSeconds = 300,
		storeName = "MaisonNoir_FriendMail_v1",
	},

	-- (Build 112) Steal a Luxe: as a piece is lifted, a man's voice says its name (Roblox's
	-- text-to-speech, AudioTextToSpeech). `voiceId` is Roblox's voice: "3" is its first United
	-- States male voice, "1" its British male, "5" its second US male. Set enabled = false for no
	-- voice (the words on the screen and the glitch stay).
	StealVoice = {
		enabled = true,
		voiceId = "3",
		volume = 16, -- (Build 122: ten times louder than it was, 1.6)
	},

	Gilt = {
		-- The Gilt ladder (Build 81), lowest to highest: quick pickups (Admin Abuse's coins, tiles
		-- and gifts, the holidays' finds); the Grand Ballroom's games; sorting and the Grand Prix;
		-- Steal a Luxe and the Maison Basement; the Executive Suite; and, above them all, luck and
		-- great feats: a Legendary, Mythic or Secret find, a holiday's golden prize. Quests pay by
		-- how hard they are (Commissions). The day's soft cap sits high enough that the ladder holds
		-- through a good evening's play.
		-- (Build 104) The house's Gilt scale: every Gilt reward for playing (and every prize, and
		-- the day's soft cap with them) is this many times its base figure below and in each
		-- attraction's own plan. What a screen shows before a reward is earned is scaled the same
		-- way (shared/Fortune.scaled), so the Gilt shown is still the Gilt paid. Robux-priced
		-- pieces bought with Gilt are scaled too (perRobux), so they keep their worth.
		payoutScale = 10,
		-- (Build 116) Steal a Luxe's and the Basement's Gilt, three times what it was (the owner's
		-- call): the Executive Suite pays the most, these two next, the social games after them.
		-- Applied to their Gilt only (Luxe.pieceGilt, Basement.stageRaw and its chest and
		-- secrets), never to the worth a haul adds to the Estate.
		-- (Build 118: the Executive Suite doubled, so it pays clearly the most per minute again.)
		-- (Build 133) The Salon's tables (the house's first game) were paid at the plain scale: at most
		-- 4,000 Gilt a banked run, about a twentieth of Steal a Luxe a minute, so the 75-minute playtest's
		-- table players earned almost nothing. Eight times: a strong run pays up to 32,000, a good
		-- player about 8,000 a minute, below the action games and above nothing.
		gameScale = { luxe = 3, basement = 3, executive = 2, tables = 8 },
		-- (Build 120) The owner's call: the daily calendar's gifts, the Hourly Drop and everything
		-- Admin Abuse and Mega Abuse pay out (coins, keys, the Parade, the Gold Tile, the Piñata,
		-- the owner's gifts and the Crown's bonus, Mega Abuse's giveaways, golden pieces) are this
		-- many times what they were. Only the multiplied part is paid outside the day's soft cap,
		-- so one big gift never cuts the rest of a guest's day.
		eventBoost = { calendar = 100, hourlyDrop = 100, abuse = 100 },
		runDivisor = 40,
		runMax = 400,
		-- (Build 105: from 12,000, so a good evening's play reaches the pricier ladder. Build 113: from
		-- 18,000: with the Basement paying five times as much, the 20-guest playtest saw seven of
		-- twenty reach the cap inside an hour; now a strong player reaches it in about an hour and a half.)
		-- (Build 116: tripled with Steal a Luxe and the Basement, so the raise isn't swallowed.)
		-- (Build 128) From 150,000 at a quarter: a long evening's play should keep paying. The
		-- endless sinks (Ascension, squad places) take the Gilt back out.
		dailySoftCap = 400000,
		softCapRate = 0.5,
		goldKeyBonus = 0.2, -- the Gold Key: +20% on all Gilt
		-- Every Boutique piece on the shelves can also be bought with Gilt: this many Gilt for
		-- each Robux of its price (a 249 piece is 9,960 Gilt).
		perRobux = 40,
		-- (Build 110) Everything sold for Gilt is this much dearer than its base figure
		-- (shared/Fortune.price); a Robux piece's Gilt price too.
		priceUplift = 1.25,
		-- (Build 117) ...and everything sold for Gilt 7.5 times dearer again (shared/Fortune.raise):
		-- the owner's call, now that guests make millions.
		priceRaise = 7.5,
	},

	-- Friend invitations (server/Referral, Roblox's friend referrals). Both are thanked once, in
	-- Gilt only; the thanks for inviting are capped, and paid only for friends whose Roblox account
	-- is at least this many days old.
	Referral = {
		welcomeGilt = 100, -- the invited friend, on their first visit
		thankGilt = 150, -- the guest who invited them, if they're in the house when the friend arrives
		dailyThanks = 5,
		lifetimeThanks = 50,
		minAccountAgeDays = 7,
	},

	FirstMinute = {
		target = 60, -- seconds from Play to the first filing
		straightToTableOfferSeconds = 12,
	},

	-- A guest's welcome as they arrive, on their own screen only (nobody else sees it): WELCOME and
	-- their name, WELCOME BACK for a returning guest; and on a first evening a gold arrow to the
	-- Concierge, who shows new guests round and teaches them the game (UI/Welcome,
	-- World/ConciergeGuide). Not for the owner, who has their own welcome.
	Welcome = {
		enabled = true,
		seconds = 4.6, -- how long the welcome stays on a first evening
		backSeconds = 3.2, -- ...and for a returning guest
		returning = true, -- welcome a returning guest back too
		heightAt = 0.42, -- where it sits down the screen (0 the top, 1 the bottom), clear of the keys along the top
		guide = true, -- the gold arrow to the Concierge, on a first evening
		guideMinutes = 20, -- the arrow goes by itself after this long (it ends sooner: the tour, a seat)
		guideNearStuds = 16, -- this close to the Concierge, the floor arrows go and "Press E to talk" shows
	},

	-- The owner's panel (House controls) and the owner's powers. Only AJKR has them: nobody else,
	-- ever. In Studio, testing with Studio's pretend players (Player1, Player2), the first one in
	-- stands in for the owner; a real account that isn't AJKR's never does.
	Admin = {
		-- The owner: the Roblox account XxxXxxX_77797 (display name AJKR), and nobody else. Every
		-- owner's power checks this UserId on the server, never a name (checked with Roblox's users
		-- service, October 2026). 0 = nobody: the powers stay locked.
		ownerUserId = 8722595934,
		-- The owner's name in the house: everything the owner does shows as this (headlines,
		-- giveaways, gifts, the nameplate, chat, boards), never the Roblox username; and no other
		-- guest can pass for it (shared/Names).
		ownerName = "AJKR",
		-- Co-owners (Build 87): accounts with the owner's panel and every owner's power as well as the
		-- owner of the experience on Roblox. Checked on the server by UserId only (never a name), set
		-- here in the code and never changeable live (LOCKED below). Each goes by their house name.
		-- TylerJefferyEvander (display name Tyler7): UserId checked with Roblox's users service,
		-- November 2026.
		coOwners = {
			{ userId = 11988396018, name = "Tyler", username = "TylerJefferyEvander" },
		},
		-- (Build 91) The name the house's events are presented under: everything started from the
		-- owner's panel or the Owner Remote (Admin Abuse, Mega Abuse, the effects, headlines,
		-- giveaways, the token, countdowns) says it's from Tyler, whichever owner pressed it. The
		-- audit log still keeps who really did. Empty: each owner's own house name.
		hostName = "Tyler",
		studioFirstPlayer = true, -- Studio only: the first pretend test player (no real account) counts as the owner
		announceOwner = true, -- a headline in the owner's server when they arrive ("the owner is here!")
		consoleOnJoin = true, -- the Owner Console opens by itself when the owner joins
		-- The Owner Remote (outside the game): Open Cloud messages on this topic reach every server.
		remoteTopic = "MaisonRemote",
		headlineSeconds = 6, -- how long a headline stays across the top of every screen
		countdowns = { 10, 30, 60 }, -- the countdowns offered (seconds)
		countdownAbuseMinutes = 15, -- how long Admin Abuse Night runs when a countdown starts it
		giveawayGilt = { 250, 1000, 5000 }, -- a giveaway: one guest in each house wins this
		tokenDay = true, -- the Owner's Token: once a day for each guest
		-- Mega Abuse: the night's surprises and more, faster, and a giveaway every few minutes.
		-- (Which night, which surprises and how often: shared/AbuseNights.)
		megaGiveawaySeconds = 150,
		megaGiveawayGilt = 500,
		doubleXP = 2, -- Double XP: how much more XP
		-- The holidays' hunts: how many pickups, the Gilt each, the curio for finding any (once per
		-- hunt), and the one golden prize. `moves`: they run (the Turkey Trot).
		hunts = {
			halloween = { glyph = "🎃", count = 24, gilt = 15, curio = "jackOLantern", jackpot = "goldenPumpkin", jackpotGilt = 4000 },
			thanksgiving = { glyph = "🦃", count = 14, gilt = 20, curio = "goldenWishbone", jackpot = "goldenTurkey", jackpotGilt = 4000, moves = true },
			christmas = { glyph = "🎁", count = 26, gilt = 15, curio = "housePresent", jackpot = "goldenBell", jackpotGilt = 4000 },
			valentine = { glyph = "💌", count = 22, gilt = 15, curio = "redRose", jackpot = "heartOfGold", jackpotGilt = 4000 },
			stPatrick = { glyph = "🍀", count = 24, gilt = 15, curio = "fourLeafClover", jackpot = "potOfGold", jackpotGilt = 4000 },
			easter = { glyph = "🥚", count = 26, gilt = 15, curio = "paintedEgg", jackpot = "goldenEgg", jackpotGilt = 4000 },
		},
		turkeySpeed = 11, -- studs a second a turkey runs from a guest who comes near
		newYearGilt = 200, -- every guest in the house when the New Year arrives
		-- On the real holiday the house starts its own hunt for the first minutes of every hour.
		holidayAuto = { enabled = true, minutes = 10 },
		flySpeed = 70, -- studs a second the owner flies
		speeds = { 1, 2, 3, 5 }, -- the owner's walking speed, times normal
		speedCap = 170, -- the owner's top speed (guests' cap is Movement.maxSpeed)
		jumps = { 1, 2, 4 }, -- the owner's jump, times normal
		sizes = { 0.5, 1, 2, 4 }, -- the owner's size, times a guest's
		freezeSeconds = 30, -- a freeze thaws by itself after this long
		tinyScale = 0.45, -- A Night of Small Things: every guest this size
		-- Effects for everyone (HouseEvents.Effects), and how long each lasts (seconds).
		fxSeconds = { launch = 6, dance = 20, storm = 25, memeRain = 25, confetti = 10, shockwave = 4, spin = 6, intro = 6, meteor = 18, blackHole = 12, aurora = 40, galaxy = 40, ufo = 12, blizzard = 25, earthquake = 8, rainbow = 20, bubbles = 20, goldWave = 8, fireIce = 20, blackout = 10, tornado = 12, fireworks = 20, titan = 14, zeroG = 10, ownerArmy = 20 },
		-- Effects switched on from the Owner Console stay on until switched off. The ones that
		-- move guests come in waves (`on` seconds of it, then `rest` seconds to walk and sort);
		-- every other effect simply stays.
		fxWaves = {
			launch = { on = 5, rest = 10 },
			shockwave = { on = 3, rest = 9 },
			spin = { on = 5, rest = 8 },
			blackHole = { on = 12, rest = 10 },
			ufo = { on = 12, rest = 10 },
			tornado = { on = 12, rest = 10 },
			earthquake = { on = 6, rest = 8 },
			goldWave = { on = 6, rest = 6 },
			confetti = { on = 10, rest = 2 },
			titan = { on = 18, rest = 6 },
			fireworks = { on = 30, rest = 0 },
		},
		-- While Admin Abuse, Mega Abuse or an effect is on, the sorting tables join in: golden
		-- pieces in every deal (the server picks them; filing one in its right case pays this much
		-- Gilt, multiplied like all Gilt), and Mega Abuse makes all Gilt triple.
		table = {
			golden = { abuse = 2, mega = 3, effect = 1 }, -- golden pieces in each deal
			goldenGilt = 20, -- what one pays (before Gilt's multipliers)
			megaGilt = 3, -- all Gilt during Mega Abuse (Admin Abuse's Golden Hour doubles it)
		},
		-- Servers that open while something is on everywhere join in: they look this often (s).
		liveCheck = 30,
		-- Admin Abuse's party games in the Foyer (server/AbuseParty, World/AbuseParty), while the
		-- house dances. The Gold Tile: every `tileEvery` seconds one tile of the marble floor turns
		-- gold for `tileWindow` seconds; everyone standing on it when the time's up gets `tileGilt`.
		-- The Piñata: one hangs under the chandelier every `pinataEvery` seconds (the first
		-- `pinataFirst` seconds in); it takes `hits.base` hits and `hits.perGuest` more for each
		-- guest in the house (at most `hits.most`), at most `hitRate` a second from each guest
		-- within `reach` studs; when it bursts, everyone who hit it gets `pinataGilt` (the last hit
		-- `pinataFinal` more). Unbroken after `pinataSeconds`, it floats away. (All Gilt is
		-- multiplied like any other: Admin Abuse's Golden Hour doubles it.)
		party = {
			tileFirst = 20,
			tileEvery = { abuse = 40, mega = 25 },
			tileWindow = 8,
			tileGilt = 30,
			pinataFirst = 50,
			pinataEvery = { abuse = 150, mega = 90 },
			pinataSeconds = 70,
			hits = { base = 24, perGuest = 8, most = 200 },
			hitRate = 6,
			reach = 24,
			pinataGilt = 60,
			pinataFinal = 40,
		},
		-- Admin Abuse as a show (server/AbuseShow, World/AbuseShow, World/OwnerCameo).
		show = {
			-- The opening on every screen: letterbox, the transmission, the riser; at `dropAt`
			-- seconds the drop (a flash, the title, the impact, the music); `seconds` in all.
			dropAt = 3.75,
			seconds = 8,
			-- The owner's own avatar, a giant standing over the house all night (`scale` times a
			-- guest; where its feet are, in the house's drawn numbers: behind it, facing the street).
			colossus = { scale = 56, x = 0, y = 0, z = 232, turn = 0 },
			-- The owner's gifts: one on every guest's screen every so often, theirs to open while it
			-- lasts; each pays `gilt` (before Gilt's multipliers); the `crownAfter`th opened in one
			-- night gives the Admin's Crown (once ever), or `crownBonus` Gilt to one who has it.
			giftEvery = { abuse = 75, mega = 45 },
			giftWindow = 25,
			giftGilt = 20,
			crownAfter = 3,
			crownBonus = 75,
			-- The realms (World/AbuseShow draws them): every night has its own (shared/AbuseNights);
			-- Mega Abuse goes on from it through these, in an order of the night's own, each for
			-- about `realmSeconds` (less on a wild night, more on a calm one). `abuseRealm`: the
			-- realm when there's no night (never, in the house as it is).
			realms = { "cosmos", "candy", "midas", "neon", "abyss", "frost", "inferno", "heaven", "matrix", "sakura", "synthwave", "jungle", "thunder", "desert" },
			abuseRealm = "gilded",
			realmSeconds = 90,
			-- AJKR's own avatar (the giant over the house, AJKR's army): "rare" shows it only on the
			-- few nights made for it, "never" not at all, "always" every night. It's rebuilt from
			-- AJKR's look as it is (what they're wearing in the server, else their Roblox avatar) at
			-- every night's start and every `avatarRefreshSeconds`, so it's never out of date.
			giant = "rare",
			avatarRefreshSeconds = 300,
			-- The finale when it ends: the owner's goodbye, fireworks and each guest's haul.
			finaleSeconds = 9,
		},
		shockwaveRadius = 80, -- studs from the owner a shockwave reaches
		launchSpeed = 150, -- how hard a rocket launch throws a guest up (studs a second)
		-- The time of day the owner can set (the house's own is midnight).
		clocks = { midnight = 0.2, dawn = 6.3, noon = 12.5, sunset = 17.9 },
		minutes = { 5, 15, 30 }, -- the event lengths offered
		goldenHourGilt = 2,
		luckyHourMythic = 10,
		pageTurnerLedger = 2,
		giantsScale = 1.6,
		quickstepSpeed = 1.5,
		featherGravity = 70,
		coins = 30, -- gold coins per Gold Rain
		coinGilt = 10,
		coinSeconds = 90, -- how long the coins lie there
		keys = 5, -- golden keys per Treasure Hunt
		keyGilt = 120,
		memes = 18, -- meme curios loose in the house during the Brainrot Parade
		memeGilt = 15,
		curioHourFind = 2, -- the Night of Curios: how much likelier a find is (never above 0.95)
		giftGilt = { 100, 500, 1000 }, -- what the owner can give
		giftGems = { 10, 50, 250 }, -- and in Gems (to a guest, or to themselves to try the Gem Shop)
		summonMinutes = 5, -- how long a summons to the owner's house stays open
		-- (Admin Abuse Night's events: its boosts, its night's twist and hunts: shared/AbuseNights.)
		abuseMinutes = { 15, 30, 60 },
		-- Scheduled events (set in the panel, kept in a DataStore, run by every server on time).
		scheduleCheck = 30, -- seconds between each server's look at the schedule
		scheduleNotice = 60, -- minutes before a scheduled event that every screen counts down to it
		scheduleMax = 20, -- events kept on the schedule at once
	},

	-- A new guest's welcome (server/Newcomer): every Gilt earned counts this many times over for
	-- their first minutes of play (only while they're here; it waits if they leave).
	Newcomer = {
		minutes = 30,
		gilt = 2,
	},

	-- Friends on Roblox in the house together (server Friends): they may visit each other's
	-- Suites, and both earn more Gilt while together.
	-- The Friend Booster: friends on Roblox in the house together both earn more, and more again
	-- for each friend who joins them (the card in the bottom-right corner shows it).
	Friends = {
		giltBoost = 1.25, -- every Gilt earned, while a friend is in the house (+25%)
		perFriend = 0.1, -- +10% more for each further friend here...
		maxBoost = 1.55, -- ...up to +55% (four friends or more)
		xpBoost = 1.1, -- XP too, while a friend is in the house (+10%)
		studioFriends = true, -- in Studio only: test players count as friends, to try visits and the boost
	},

	-- Testing in Studio (never affects the live game).
	Studio = {
		skipTitle = false, -- true: Play in Studio skips the Home Screen, straight into your own character
		-- true: Play in Studio reads Roblox Configs (Creator Hub → Configs) too. Off, the Output stays
		-- readable: Studio writes a "Config value not found" line for every setting not made there.
		readConfigs = false,
	},

	-- The Home Screen (Build 80): WELCOME TO MAISON NOIR over a walk through the house, with Play,
	-- the Shop, How to play and the guest's Gilt and Gems. Off: every guest is their own character
	-- from the first second, and the intro plays over the live house (any key skips it).
	Title = {
		show = true, -- the Home Screen on joining (UI/Title): Play, the Shop, How to play, Gilt and Gems
		cutscene = true, -- (Build 121) five seconds of TYLER'S VAULT PRESENTS / BECOME THE RICHEST GUEST first
	},

	Movement = {
		-- (The Grand house is twice the size it was drawn (Layout.SCALE), so guests walk briskly:
		-- 17 felt like a snail, and phones have no Shift key to run with. Build 68: 24. Build 79:
		-- the house grew from 1.6 to 2, and its pace with it, so a room takes no longer to cross.)
		walkSpeed = 30,
		runSpeed = 42,
		maxSpeed = 63, -- no combination of events and perks moves a guest faster than this
		-- The attractions whose guards, gaps and timings were set for a guest's pace keep it there
		-- (Speed.resolve): Steal a Luxe, the Basement's obby and the Executive Suite. The island,
		-- the Grand Ballroom and the holiday games are walked at the house's own pace.
		tuned = { luxe = true, basement = true, executive = true },
		tunedWalkSpeed = 24,
		tunedRunSpeed = 34,
		tunedMaxSpeed = 51,
		trainedMaxSpeed = 62, -- in Steal a Luxe, with Stride from the treadmills
		npcWalkSpeed = 22, -- (Build 79: from 18, with the house: the Concierge's tour keeps its pace)
		-- Guests and staff are drawn at this size: a touch under Roblox's own, the size the
		-- furniture was made for. (The rooms themselves are grand: Layout.SCALE.)
		guestScale = 0.8,
		-- How far the camera may pull back from a guest (the Grand rooms are worth seeing whole).
		cameraMaxZoom = 64,
		-- Where guests appear: "foyer" (lit, in the middle of everything) or "street" (a first
		-- visit starts outside the doors at night).
		firstArrival = "foyer",
	},

	-- The server's watch on how guests move (server/Integrity): a step further than anyone could
	-- go, a run faster than anyone can, a rise higher than any jump. The margins are wide (lag,
	-- slopes, a shove): only an exploit tool's moves are caught.
	Integrity = {
		slack = 1.5, -- a step may seem this much faster than their fastest...
		extra = 10, -- ...plus this many studs a second
		teleport = 30, -- studs past that in one step: a teleport (put back at once)
		window = 1.5, -- seconds a run is measured over
		windowSlack = 1.3, -- how much further than their fastest a run may go over the window...
		windowExtra = 8, -- ...plus these studs
		rise = 30, -- studs a guest may rise over the window at the least (stairs, a jump)
		suspectFor = 3, -- seconds a guest caught finds nothing
		grace = 1.5, -- seconds a guest the house moved moves freely
		spawnGrace = 2, -- seconds a new character moves freely
		effectGrace = 3, -- seconds after an effect's own length that everyone moves freely
		lowGravity = 150, -- below this gravity (zero-G, Featherlight) everyone moves freely
		rubberBand = true, -- a guest caught is put back where they were
	},

	-- How sorting feels at the table: the camera, the hand, and what a filing says back.
	Sorting = {
		cameraFov = 46, -- the sorting camera's field of view
		wideFovExtra = 4, -- more for the Library's wide shot of both halves
		frameFill = 0.9, -- how much of the screen the table may fill (1 = edge to edge)
		enterSeconds = 1.05, -- the swing from walking into the sorting camera
		leaveSeconds = 0.95, -- and back down behind you when you stand
		focusBlur = 0.2, -- the room behind the table softly out of focus (0 = off)
		dragFollow = 26, -- how tightly a dragged piece follows the finger or mouse
		dragTilt = 14, -- the most (degrees) a dragged piece leans into its movement
		dragLift = 0.9, -- studs a held piece rises off the felt
		fileSeconds = 0.3, -- a piece's arc into its case
		returnSeconds = 0.42, -- a wrong piece's way back to its place
		punch = 0.9, -- degrees the camera leans in on a correct filing (0 = off)
		shake = 0.07, -- studs the camera shakes on a wrong case (0 = off)
		verdictSeconds = 0.95, -- how long "Correct" and "Wrong case" stay up
		streakMoments = { 3, 5, 8, 12, 16, 20, 30, 50 }, -- streaks the house calls out
		feverAt = 12, -- a streak this long sets the cloth on fire (a gold glow) till it breaks
		hintFilings = 3, -- the first-seating hint goes after this many correct filings
	},

	Profiles = {
		storeName = "MaisonNoir_Profiles",
		schemaVersion = 1,
		autosaveSeconds = 60,
		lockSeconds = 90,
		loadRetries = 6,
	},

	Boards = {
		storePrefix = "MaisonNoir_Board_",
		refreshSeconds = 60,
		top = 10,
	},

	Analytics = { enabled = true },

	-- Asset ids. 0 or "" means "not set yet"; the code then plays nothing / uses a placeholder.
	Assets = {
		-- The house's own sounds and music are in the repo, ready to upload once each (assets/audio,
		-- see the README): the sound sheet and three tracks. Paste each id as "rbxassetid://<id>".
		-- Until the sheet is set the table plays Roblox's built-in stand-ins, softened.
		SoundSheet = "", -- assets/audio/maison-sounds.ogg: every table sound, several takes of each
		-- A sound set here replaces the sheet's takes for that one name ("" = use the sheet).
		Sounds = {
			chime = "", -- pitched up a step with each correct filing in a streak
			pickup = "",
			place = "", -- a piece settling into its case
			drop = "",
			deal = "",
			slide = "", -- a piece dragged quickly over the felt
			hover = "", -- a held piece over a case
			wrong = "",
			streakLost = "",
			combo = "", -- a streak called out
			shimmer = "", -- a gilded piece filed
			round = "",
			complete = "",
			low = "", -- the clock's last ten seconds
			enter = "", -- sitting down to sort
			leave = "",
			chair = "",
			door = "",
			click = "", -- a key pressed
			tick = "", -- a key under the pointer
			reward = "",
			-- Chimes sold in the Boutique. A chime is sold once its sound is set here or the sheet is.
			chimes = { harp = "", musicBox = "", celesta = "", glass = "" },
		},
		-- Until the sheet is set, the table plays real recordings from Roblox's licensed sound library
		-- (Pro Sound Effects, and Roblox's own UI set; free in any experience), each take with the
		-- pitch and level that suit it (levels measured to an even peak). Roblox's built-in sounds
		-- are the last resort.
		LibrarySounds = {
			-- The fireworks (Pro Sound Effects, free in any experience): deep booms, crackle, a barrage.
			-- Eating and drinking at the Terrace (Pro Sound Effects).
			eatBite = { { id = "rbxassetid://9113138343", pitch = 1, volume = 1.6 }, { id = "rbxassetid://9113660664", pitch = 1.1, volume = 1.4 } },
			drinkSip = { { id = "rbxassetid://9114172109", pitch = 1, volume = 1.4 }, { id = "rbxassetid://9114171855", pitch = 1, volume = 1.4 }, { id = "rbxassetid://9114171960", pitch = 1, volume = 1.4 } },
			fireworkBoom = { { id = "rbxassetid://9125484367", pitch = 1, volume = 2.6 }, { id = "rbxassetid://9125484511", pitch = 1, volume = 2.6 }, { id = "rbxassetid://9125484743", pitch = 1, volume = 2.6 }, { id = "rbxassetid://9125484526", pitch = 1, volume = 2.6 } },
			fireworkCrackle = { { id = "rbxassetid://9114447505", pitch = 1, volume = 1.8 }, { id = "rbxassetid://9114447096", pitch = 1, volume = 1.6 }, { id = "rbxassetid://9114447104", pitch = 1, volume = 1.6 } },
			fireworkBarrage = { { id = "rbxassetid://9114447178", pitch = 1, volume = 1.8 }, { id = "rbxassetid://9112780898", pitch = 1, volume = 1.8 } },
			-- The lift charge's thump, a salute's sharp report and its rumble, a rocket's whistle,
			-- glitter fizzing as it hangs, the hiss of fountains, the opening taiko.
			fireworkLaunch = { { id = "rbxassetid://9116973350", pitch = 1, volume = 1.2 }, { id = "rbxassetid://9116973611", pitch = 1, volume = 1.2 }, { id = "rbxassetid://9116973607", pitch = 1, volume = 1.2 } },
			fireworkReport = { { id = "rbxassetid://9116973348", pitch = 1, volume = 2.8 }, { id = "rbxassetid://9116973593", pitch = 1, volume = 2.8 }, { id = "rbxassetid://9116973852", pitch = 1, volume = 2.8 } },
			fireworkRumble = { { id = "rbxassetid://9120018172", pitch = 1, volume = 2.2 }, { id = "rbxassetid://9113169432", pitch = 1, volume = 2.2 } },
			fireworkWhistle = { { id = "rbxassetid://9126009936", pitch = 1, volume = 1.4 }, { id = "rbxassetid://9126009951", pitch = 1, volume = 1.4 }, { id = "rbxassetid://9126010171", pitch = 1, volume = 1.4 } },
			fireworkGlitter = { { id = "rbxassetid://9119380593", pitch = 1, volume = 1.2, from = 0, to = 5 }, { id = "rbxassetid://9119380767", pitch = 1, volume = 1.2, from = 2, to = 7 } },
			fireworkHiss = { { id = "rbxassetid://9112780680", pitch = 1, volume = 1.4, from = 0, to = 9 } },
			fireworkTaiko = { { id = "rbxassetid://9046413546", pitch = 1, volume = 2 } },
			-- Salutes and the Golden Transformation: a shimmer as gold falls, crystal ringing as the
			-- chandeliers flare, the countdown's bell and midnight's chimes, a temple gong, coins
			-- landing, a regal fanfare, a bell tree. (`fade`: seconds the end of a slice fades over,
			-- so a cut never sounds cut.)
			shimmerFall = { { id = "rbxassetid://9116418234", pitch = 1, volume = 1.4, from = 0.2, to = 3.4, fade = 1.0 }, { id = "rbxassetid://9116418291", pitch = 1, volume = 1.4, from = 0.4, to = 3.6, fade = 1.0 } },
			crystal = { { id = "rbxassetid://9125741828", pitch = 1, volume = 1.6 }, { id = "rbxassetid://9125740740", pitch = 1, volume = 1.6 } },
			-- A celebration, short and bright (a streak, a gift, a finale): a cluster of chimes, a
			-- bell tree, a sparkling pass; about two seconds, fading (Pro Sound Effects). It took the
			-- place of a crowd cheering for twelve seconds.
			celebrate = {
				{ id = "rbxassetid://9116395085", pitch = 1, volume = 3.2, from = 0, to = 2.6, fade = 0.9 }, -- Magic Glows Soft Clusters Of Chiming Hits 5
				{ id = "rbxassetid://9119447936", pitch = 1.04, volume = 1.7, from = 0.1, to = 2.8, fade = 1.0 }, -- Sparkle Bell Tree Wind Chimes 1
				{ id = "rbxassetid://9125635667", pitch = 1, volume = 0.9, from = 0.1, to = 2.4, fade = 0.8 }, -- Magical Exit Sparkling Pass Bys
			},
			bellStrike = { { id = "rbxassetid://9125440445", pitch = 1, volume = 1.8, from = 0.85, to = 2.75 } },
			-- The Grand Prix: tyres squealing through a bend taken too fast, a boost pad's rush
			-- (Pro Sound Effects).
			skid = { { id = "rbxassetid://9120079044", pitch = 1, volume = 1.1 }, { id = "rbxassetid://9120079072", pitch = 1, volume = 1.1 } },
			boost = { { id = "rbxassetid://9126229255", pitch = 1, volume = 1.5 } },
			midnightChime = { { id = "rbxassetid://9113816347", pitch = 1, volume = 2, from = 0.25, to = 5 } },
			gong = { { id = "rbxassetid://9125585534", pitch = 1, volume = 2, from = 0, to = 4.5, fade = 1.5 } },
			coinDrop = { { id = "rbxassetid://9113704038", pitch = 1, volume = 1.4 }, { id = "rbxassetid://9113704199", pitch = 1, volume = 1.4 }, { id = "rbxassetid://9113849445", pitch = 1, volume = 1.4 } },
			regalFanfare = { { id = "rbxassetid://1845463480", pitch = 1, volume = 1.4, from = 0, to = 3.4, fade = 1.1 } }, -- its opening flourish only
			-- (Build 103) A level up: the fanfare's whole first phrase (it rests at about 9.8 s), let
			-- go of gently, never cut mid-note.
			levelFanfare = { { id = "rbxassetid://1845463480", pitch = 1, volume = 1.4, from = 0, to = 10.2, fade = 2.4 } },
			bellTree = { { id = "rbxassetid://9119447936", pitch = 1, volume = 1.6 }, { id = "rbxassetid://9119448154", pitch = 1, volume = 1.6 } },
			-- The Meme Takeover: the air horn, a record scratch, a slide whistle, a kazoo fanfare and
			-- party horns (Pro Sound Effects).
			airHorn = { { id = "rbxassetid://9113071895", pitch = 1, volume = 1.4, from = 0, to = 2.5 }, { id = "rbxassetid://9113072263", pitch = 1, volume = 1.4, from = 0, to = 2.5 }, { id = "rbxassetid://9113071765", pitch = 1, volume = 1.4, from = 0, to = 2.5 } },
			recordScratch = { { id = "rbxassetid://9118086936", pitch = 1, volume = 1.6 }, { id = "rbxassetid://9118087291", pitch = 1, volume = 1.6, from = 0, to = 2 } },
			slideWhistle = { { id = "rbxassetid://9119197913", pitch = 1, volume = 1.5 }, { id = "rbxassetid://9119198132", pitch = 1, volume = 1.5 } },
			kazoo = { { id = "rbxassetid://9114897890", pitch = 1, volume = 1.6 }, { id = "rbxassetid://9114898327", pitch = 1, volume = 1.6 } },
			partyHorn = { { id = "rbxassetid://9117240379", pitch = 1, volume = 1.4 }, { id = "rbxassetid://9117240781", pitch = 1, volume = 1.4 } },
			chime = { { id = "rbxassetid://9119802003", pitch = 1, volume = 4.00 }, { id = "rbxassetid://9119802009", pitch = 1, volume = 4.00 } }, -- the correct chime, climbing a step with each one in a streak
			combo = { { id = "rbxassetid://9116394876", pitch = 1, volume = 4.00 } }, -- a streak called out
			shimmer = { { id = "rbxassetid://9116394876", pitch = 1.1, volume = 4.00 }, { id = "rbxassetid://9116395089", pitch = 1, volume = 4.00 } }, -- a gilded piece filed
			round = { { id = "rbxassetid://9116394756", pitch = 1, volume = 4.00 } }, -- a round begins
			complete = { { id = "rbxassetid://9116395089", pitch = 0.9, volume = 4.00 } }, -- a run banked
			reward = { { id = "rbxassetid://127645268874265", pitch = 1, volume = 0.56 } },
			pickup = { { id = "rbxassetid://9114072437", pitch = 1.3, volume = 3.24 }, { id = "rbxassetid://9114072359", pitch = 1.4, volume = 0.75 } }, -- a piece lifted off the felt
			place = { { id = "rbxassetid://9114072359", pitch = 1, volume = 0.75 }, { id = "rbxassetid://9114072437", pitch = 0.95, volume = 3.24 } }, -- a piece settling into its case
			drop = { { id = "rbxassetid://9114072359", pitch = 0.9, volume = 0.75 } }, -- a piece set back down
			deal = { { id = "rbxassetid://9114072437", pitch = 1.5, volume = 3.24 }, { id = "rbxassetid://9114072359", pitch = 1.6, volume = 0.75 } }, -- the pieces being set down
			slide = { { id = "rbxassetid://15675012262", pitch = 1.2, volume = 0.99 } },
			hover = { { id = "rbxassetid://15675059323", pitch = 1.4, volume = 0.99 } }, -- a held piece over a case
			wrong = { { id = "rbxassetid://9125654847", pitch = 1, volume = 1.00 }, { id = "rbxassetid://9125654847", pitch = 0.92, volume = 1.00 } }, -- a dull knock on the case
			streakLost = { { id = "rbxassetid://9126267420", pitch = 1, volume = 0.76 } },
			low = { { id = "rbxassetid://9119982044", pitch = 1, volume = 1.57 } }, -- the clock's last ten seconds
			enter = { { id = "rbxassetid://9116248762", pitch = 1, volume = 3.67 } }, -- sitting down on leather
			chair = { { id = "rbxassetid://9116248762", pitch = 1.05, volume = 3.67 } },
			leave = { { id = "rbxassetid://9120806410", pitch = 1, volume = 4.00 } },
			click = { { id = "rbxassetid://15675032796", pitch = 1, volume = 1.00 } },
			-- A message from AJKR arriving: one short synth blip (Pro Sound Effects), played twice,
			-- rising, like a phone's notification (UI/Headline).
			notify = { { id = "rbxassetid://9125397583", pitch = 1, volume = 0.9 }, { id = "rbxassetid://9125397359", pitch = 1, volume = 0.9 } },
			tick = { { id = "rbxassetid://15675032796", pitch = 1.35, volume = 1.00 } },
			-- Admin Abuse's show (Pro Sound Effects; measured: each levelled to about -16 dBFS, and
			-- where its hit falls). The riser climbs to its peak 3.75 s in; the build-up's impact
			-- lands 2.75 s in; so started 1 s apart, both meet the drop.
			showRiser = { { id = "rbxassetid://9117297566", pitch = 1, volume = 4.5, from = 0, to = 4.4 } }, -- Phasey Synth Power Up High Pitched Rise
			showBuild = { { id = "rbxassetid://9125934722", pitch = 1, volume = 2.6, from = 0, to = 7 } }, -- Shockwave Impact Huge Whooshing In Build Up
			showDrop = { { id = "rbxassetid://9113435763", pitch = 1, volume = 2.2, from = 0, to = 8 } }, -- Big Low-End Impacts
			sonicBoom = { { id = "rbxassetid://9119382258", pitch = 1, volume = 1.0 }, { id = "rbxassetid://9120769331", pitch = 1, volume = 1.2 } },
			warpBurst = { { id = "rbxassetid://9120057087", pitch = 1, volume = 0.8 } }, -- Time Warp Build Up Boomy Explosion
			warpBuild = { { id = "rbxassetid://9126102694", pitch = 1, volume = 1.0 } }, -- Time Warp Build Up Large Suck Rumble
			riseWhoosh = { { id = "rbxassetid://9125805781", pitch = 1, volume = 3.2 } },
			magicZoom = { { id = "rbxassetid://9125648149", pitch = 1, volume = 1.6 } },
			subHit = { { id = "rbxassetid://9126009571", pitch = 1, volume = 0.9 } },
			glitch = { { id = "rbxassetid://9126160908", pitch = 1, volume = 2.4, from = 0, to = 1.2 }, { id = "rbxassetid://9126160908", pitch = 1.1, volume = 2.4, from = 6, to = 7 } },
			heavenly = { { id = "rbxassetid://9114791989", pitch = 1, volume = 1.6, from = 0, to = 6, fade = 2 } }, -- Heavenly Presence choir pad
			sparklePass = { { id = "rbxassetid://9125635650", pitch = 1, volume = 1.3 } },
			fairyDust = { { id = "rbxassetid://9114369623", pitch = 1, volume = 4.5 } },
			stinger = { { id = "rbxassetid://9125641284", pitch = 1, volume = 5 } }, -- Magic Synth Stinger
			kaching = { { id = "rbxassetid://9113728042", pitch = 1, volume = 1.7 } }, -- a cash register
			lowHit = { { id = "rbxassetid://9116329674", pitch = 1, volume = 1.2 } },
		},
		-- The Foyer's grand piano when a guest plays it. Roblox only lets an experience play audio
		-- its owner uploaded, or Roblox's own licensed library (APM Music, Pro Sound Effects): piano
		-- notes uploaded by other creators are refused (tested: every one on the Creator Store
		-- answers "authentication required"), which is why the piano was silent. So each key plays
		-- a slice of a licensed APM recording: one clean, sustained piano note found inside it
		-- (measured: its pitch, where it starts, how long it rings), retuned to the key from the
		-- nearest slice. `note` is the slice's pitch as a MIDI number, `start`/`length` seconds.
		PianoSlices = {
			{ id = "rbxassetid://1847254302", note = 52.97, start = 0.775, length = 2.5, gain = 1.6 }, -- F3, "Piano Short 120 B" (APM)
			{ id = "rbxassetid://1848319257", note = 72.08, start = 0.952, length = 3.0, gain = 1.3 }, -- C5, "Upright Evolution - Mnemonic" (APM)
		},
		-- Your own piano recordings, one per key from C3 (Config.Piano.lowest): upload them to your
		-- account (Creator Hub -> Development Items -> Audio) and paste their ids here; each plays
		-- once it has loaded, in place of the slices.
		PianoNotes = {},
		-- A middle-C recording of your own, retuned to every key, if the slices are ever withdrawn.
		PianoFallback = {},
		-- The house's music: three playlists of real recordings from Roblox's licensed library (APM
		-- Music, uploaded by APMOfficial, free in any experience), so the house has music the moment
		-- it opens, with nothing to upload. Each list plays through in a shuffled order, a breath
		-- between songs; `gain` evens out their loudness (measured, to about -19 dBFS).
		--   lounge: the Foyer's grand piano (solo piano): the lobby, and only the lobby
		--   ballroom: the Ballroom's Lights Out evenings (trap, bass house, future bass)
		--   street: every other room (the Salon and the Library too), the street and Luxury Island
		--           (lo-fi, trip hop, downtempo)
		Playlists = {
			-- The attractions' own (Build 78; each mood is described just above AbuseMusic, below).
			luxe = {
				{ id = "rbxassetid://1842229516", gain = 1.55 }, -- Jazz Graphics (No. 4), 2:26
				{ id = "rbxassetid://9044545570", gain = 0.54 }, -- Night Run (drum and bass), 3:03
				{ id = "rbxassetid://1842229501", gain = 1.55 }, -- Jazz Graphics (No. 3), 2:45
			},
			luxeAlarm = {
				{ id = "rbxassetid://1842754581", gain = 1.08 }, -- Enemy Escape, 2:08
				{ id = "rbxassetid://9038275152", gain = 0.59 }, -- Electric Shock (dubstep), 3:19
			},
			basement = {
				{ id = "rbxassetid://9038274387", gain = 0.60 }, -- Next Level (dubstep, electro), 3:15
				{ id = "rbxassetid://1837088784", gain = 0.72 }, -- Digital Dawn (dance), 2:20
				{ id = "rbxassetid://1839931160", gain = 0.65 }, -- 8 Bit Dubstep, 2:25
				{ id = "rbxassetid://1846368080", gain = 0.79 }, -- Stadium Rave (A), 2:34
			},
			-- (Build 87) The Suite's search for the codes: mysterious, cinematic tension (the old
			-- Barren Planet and Galactron's buzzing drone is gone). Same library, levels measured.
			executive = {
				{ id = "rbxassetid://121885898352841", gain = 1.46 }, -- Cinematic Tension 5 B · Cinematic Tension Vol.1, 3:14
				{ id = "rbxassetid://119650156685164", gain = 2.00 }, -- Cinematic Tension 1 F · Cinematic Tension Vol.1, 3:12
			},
			-- The Executive himself (Build 82): the beats that played in the Salon, which never suited
			-- the Salon, saved for the fight in his office.
			executiveBoss = {
				{ id = "rbxassetid://9044976005", gain = 0.97 }, -- Smooth and Open (underscore) · Red Line (Chill Hop), 1:57
				{ id = "rbxassetid://9044975007", gain = 1.04 }, -- Get Your Thoughts Right · Red Line (Chill Hop), 1:46
				{ id = "rbxassetid://9043887612", gain = 0.72 }, -- In Paradise C · Hip Hop Shop (CHILL HOP VIBES), 2:16
				{ id = "rbxassetid://9043887865", gain = 1.22 }, -- Coy C · Hip Hop Shop (CHILL HOP VIBES), 2:30
				{ id = "rbxassetid://1837091288", gain = 0.79 }, -- Tailspin · Bibliotheque (DOWNTEMPO BEATS), 2:19
				{ id = "rbxassetid://1842668036", gain = 0.62 }, -- Nostalgic · Hans Hummer (URBAN GROOVES), 2:18
				{ id = "rbxassetid://1842696910", gain = 0.57 }, -- Snowglide · Hans Hummer (URBAN GROOVES), 2:42
				{ id = "rbxassetid://9048155463", gain = 0.98 }, -- Casting Shadows (c) · River Police (Downtempo), 2:33
			},
			lounge = {
				{ id = "rbxassetid://106960476637326", gain = 1.22 }, -- Late Night Classics · Alan Hawkshaw (Cocktail Time (BRS4)), 3:18
				{ id = "rbxassetid://72188165880204", gain = 1.41 }, -- After Hours · Alan Hawkshaw (Cocktail Time (BRS4)), 2:10
				{ id = "rbxassetid://88841226226927", gain = 1.38 }, -- Rhapsody · Alan Hawkshaw (Cocktail Time (BRS4)), 2:07
				{ id = "rbxassetid://100737560354437", gain = 1.50 }, -- Piano Music · Alan Hawkshaw (Cocktail Time (BRS4)), 4:42
				{ id = "rbxassetid://102141489095839", gain = 2.00 }, -- Quiet Impromptu · Alan Hawkshaw (Cocktail Time (BRS4)), 2:22
				{ id = "rbxassetid://76320727965632", gain = 1.40 }, -- Blues Impromptu · Alan Hawkshaw (Cocktail Time (BRS4)), 3:35
				{ id = "rbxassetid://1842182242", gain = 1.55 }, -- Piano Bar Rendezvous · KPM - FTV Media (Piano Solos), 1:46
			},
			-- Build 80: piano is the Foyer's alone. The rest of the house plays street luxury, from the
			-- same licensed library (APM Music; every id checked: APMOfficial, music, no piano in its
			-- title, tags or notes), each evened to the house's level (`gain`, measured).
			-- The Ballroom's Lights Out evenings: trap, bass house and future bass, with some weight.
			ballroom = {
				{ id = "rbxassetid://1842661606", gain = 0.67 }, -- Late Night Pipe · Hamilton Birch (TRAP BEATS), 2:32
				{ id = "rbxassetid://1842661542", gain = 0.51 }, -- Rollin Hard · Hamilton Birch (TRAP BEATS), 2:35
				{ id = "rbxassetid://9045801272", gain = 0.97 }, -- Swagger Ting (a) · KPM Main Series (Cool and Quirky Horns and Beats), 2:04
				{ id = "rbxassetid://1842062821", gain = 0.54 }, -- Lets Go (a) · Glenn Herweijer (FUTURE BASS), 2:38
				{ id = "rbxassetid://1842046618", gain = 0.78 }, -- After Party (b) · Glenn Herweijer (FUTURE BASS), 2:33
				{ id = "rbxassetid://1837681287", gain = 0.60 }, -- Untouchable · Richard Brown (FASHION FUNK 3), 3:10
				{ id = "rbxassetid://9043997901", gain = 0.58 }, -- High-end Lifestyle A · Sonoton Vanguard (NU CATWALK FASHION), 2:50
				{ id = "rbxassetid://1842713154", gain = 0.63 }, -- LDN Street Theme · Alex Christopher Mui Cho Khoo (URBAN GROOVES), 2:45
			},
			-- (Build 87) Calm rooms of their own, from the same licensed library (APM Music, uploaded by
			-- APMOfficial; no piano: piano is the Foyer's), each evened to the house's level (measured,
			-- about -16.7 dBFS). The street-luxury beats below now play at the Executive Suite's door
			-- and the lounges, never here.
			-- The Salon: a gentle jazz guitar trio, swinging softly.
			salon = {
				{ id = "rbxassetid://9046232509", gain = 0.74 }, -- It Is What It Is A · JAZZ LOUNGE - Alvin Dyers Trio, 3:22
				{ id = "rbxassetid://9046232704", gain = 0.72 }, -- Jazz Lounge A · JAZZ LOUNGE - Alvin Dyers Trio, 2:31
				{ id = "rbxassetid://9046232766", gain = 0.76 }, -- Jazz Lounge B · JAZZ LOUNGE - Alvin Dyers Trio, 1:43
			},
			-- The Luxe Lounge (the treadmills, before Steal a Luxe): smooth, stylish, relaxed.
			luxeLounge = {
				{ id = "rbxassetid://9042293112", gain = 0.63 }, -- Feelings of Time · SUNRISE: Chill Ambient Electronic Vibes, 3:03
				{ id = "rbxassetid://9044564329", gain = 0.94 }, -- Softest Touch (a) · Chill Hop, 2:12
				{ id = "rbxassetid://9047104336", gain = 0.51 }, -- Sunday In Bed · LOFI HIP HOP, 2:50
			},
			-- The Basement Stair (before the course): calm and atmospheric.
			cellarDoor = {
				{ id = "rbxassetid://9042293396", gain = 0.92 }, -- Feelings of Time (Underscore Version) · SUNRISE, 3:03
				{ id = "rbxassetid://1837111186", gain = 0.86 }, -- Mars in Orbit · ANALOGUE UNDERSCORES: INVESTIGATION, 3:26
				{ id = "rbxassetid://9042294697", gain = 0.54 }, -- Fragments of Reflection (Underscore Version) · SUNRISE, 2:31
			},
			-- The lounges (the Suite, the Vault, the Terrace, the Boutique, the Club Floor, the street
			-- outside and Luxury Island): late-night lo-fi, trip hop and chrome-plated downtempo.
			street = {
				{ id = "rbxassetid://9040103925", gain = 0.80 }, -- Noir · JW Media Music (Lo-Fi Hip Hop), 2:15
				{ id = "rbxassetid://9040103736", gain = 0.81 }, -- Cloud 9 · JW Media Music (Lo-Fi Hip Hop), 2:40
				{ id = "rbxassetid://9044974638", gain = 0.90 }, -- Straight Chill Hopper (underscore) · Red Line (Chill Hop), 2:30
				{ id = "rbxassetid://9043886697", gain = 0.91 }, -- Bravta A · Hip Hop Shop (CHILL HOP VIBES), 2:10
				{ id = "rbxassetid://9043888346", gain = 1.06 }, -- Pressure Makes Diamonds A · Hip Hop Shop (CHILL HOP VIBES), 3:20
				{ id = "rbxassetid://92594538412272", gain = 0.71 }, -- A Chrome Reverie · Leland Jackness (ASTROGROOVES: High-End Downtempo), 3:11
				{ id = "rbxassetid://9042940674", gain = 0.50 }, -- Neon · Montmorency Records (Fashion & Luxury Pop), 3:00
				{ id = "rbxassetid://1843564781", gain = 0.64 }, -- DJ Set · Marco Cimino (LUXURY AND CHILL), 3:13
			},
			-- (Build 136) The house's own soundtrack, chosen by the owner for "a luxury city at
			-- night": 144 of the 150 recordings they picked (the five that aren't shared for use in
			-- other experiences, and one remix of another game's music, are left out), every one
			-- checked as audio on Roblox (APM Music or DistroKid's licensed catalogue) and evened to the
			-- house's level (`gain`, measured, to about -16.7 dBFS; the quietest held at 2.5). Three
			-- moods, each a list a guest's room plays in turn, starting at one of the owner's own
			-- favourites (`pick`); `name` is what the "now playing" line shows. A recording Roblox
			-- won't load is skipped and not tried again (client/Sound).
			--   house  luxury house and electronic: the Club hall, the Boutique, the Luxe Lounge
			--   jazz   jazz, soul and lounge: the Salon, the Library, your Suite
			--   night  dreamy late-night chill: the street, the Terrace, the Vault, Luxury Island
			house = {
				{ id = "rbxassetid://136737694222129", gain = 1.01, name = "Eiffel Disco Synthwave" }, -- #1, 3:33
				{ id = "rbxassetid://1836105293", gain = 0.46, name = "Tender Tropical House" }, -- #2, 2:31
				{ id = "rbxassetid://85837065623863", gain = 0.47, name = "Electronic EDM Rhythm" }, -- #3, 4:27
				{ id = "rbxassetid://122920514853213", gain = 0.69, name = "Carry-On Clouds" }, -- #4, 4:13
				{ id = "rbxassetid://125586394550795", gain = 0.71, name = "Deep Hotel Lobby", pick = true }, -- #5, 2:14
				{ id = "rbxassetid://140140406558084", gain = 0.84, name = "Chill Deep House Ibiza", pick = true }, -- #6, 3:10
				{ id = "rbxassetid://137929086677171", gain = 1.08, name = "House Trained" }, -- #7, 2:07
				{ id = "rbxassetid://131436821410072", gain = 1.01, name = "Retro Synthwave Disco Beat" }, -- #8, 3:40
				{ id = "rbxassetid://80225919436233", gain = 0.58, name = "Deep House Techno Pulse" }, -- #9, 5:00
				{ id = "rbxassetid://88958650370122", gain = 0.69, name = "Floating Monolith" }, -- #10, 4:04
				{ id = "rbxassetid://127647930646291", gain = 0.57, name = "Albanian Electronic Heritage" }, -- #11, 2:15
				{ id = "rbxassetid://1836042433", gain = 0.47, name = "Beach Rave" }, -- #12, 2:28
				{ id = "rbxassetid://75572650043316", gain = 0.74, name = "Summer Afro House Party" }, -- #13, 2:14
				{ id = "rbxassetid://97872745063952", gain = 0.89, name = "Synthetic Waves" }, -- #14, 4:05
				{ id = "rbxassetid://91933639695889", gain = 0.71, name = "Quiet Terminal Lights" }, -- #15, 4:17
				{ id = "rbxassetid://140375910918676", gain = 2.50, name = "Rhythm of My Life" }, -- #16, 2:05
				{ id = "rbxassetid://128285936198049", gain = 0.81, name = "Ibiza Sunset Deep House", pick = true }, -- #17, 4:11
				{ id = "rbxassetid://1836798379", gain = 0.60, name = "Until Sunrise" }, -- #18, 2:57
				{ id = "rbxassetid://1836800628", gain = 0.68, name = "London Loves" }, -- #19, 4:14
				{ id = "rbxassetid://133244468349763", gain = 0.80, name = "Brutalist Peace" }, -- #20, 3:55
				{ id = "rbxassetid://102643557966618", gain = 0.72, name = "Elevator to the Blue" }, -- #21, 4:02
				{ id = "rbxassetid://137105458548171", gain = 0.98, name = "Funky Beach Party Vibes", pick = true }, -- #22, 2:50
				{ id = "rbxassetid://134424016297034", gain = 0.84, name = "Momentum Core" }, -- #23, 4:13
				{ id = "rbxassetid://83386931295181", gain = 0.81, name = "Zero Gravity" }, -- #24, 4:14
				{ id = "rbxassetid://104439502290763", gain = 0.60, name = "Bright Heart House" }, -- #25, 2:22
				{ id = "rbxassetid://106683131320210", gain = 0.63, name = "Electronic House Basslines" }, -- #26, 2:06
				{ id = "rbxassetid://114110603823378", gain = 0.71, name = "Aquarium in the Lobby" }, -- #27, 4:31
				{ id = "rbxassetid://84101845752150", gain = 0.46, name = "Gozalo Bailalo" }, -- #28, 2:55
				{ id = "rbxassetid://94280190682991", gain = 0.52, name = "Dream Simulator" }, -- #29, 4:27
				{ id = "rbxassetid://73182362541595", gain = 0.78, name = "Summer Air Chill House" }, -- #30, 3:14
				{ id = "rbxassetid://99303089615134", gain = 0.83, name = "Power On" }, -- #31, 3:22
				{ id = "rbxassetid://99410272158017", gain = 0.76, name = "Clean Finish" }, -- #32, 3:04
				{ id = "rbxassetid://1835983198", gain = 0.47, name = "Models On Runway" }, -- #33, 2:06
				{ id = "rbxassetid://136135836898726", gain = 0.79, name = "The Jungle Club Awakens" }, -- #34, 3:45
				{ id = "rbxassetid://105921642556219", gain = 1.17, name = "SATISFY" }, -- #35, 3:27
				{ id = "rbxassetid://101048309929837", gain = 0.91, name = "Shinjuku Sweep" }, -- #36, 3:09
				{ id = "rbxassetid://110492474571322", gain = 0.77, name = "Eco Brutalism" }, -- #37, 4:00
				{ id = "rbxassetid://70453269727401", gain = 0.80, name = "Luxury Sunset Piano House", pick = true }, -- #38, 2:46
				{ id = "rbxassetid://111066375253683", gain = 0.60, name = "Heartbeat of a Calm House" }, -- #39, 3:09
				{ id = "rbxassetid://135619371803579", gain = 0.69, name = "Window Seat Weather" }, -- #40, 4:43
				{ id = "rbxassetid://127270758460375", gain = 0.77, name = "Cloud Corridor" }, -- #41, 4:10
				{ id = "rbxassetid://76920308266125", gain = 0.72, name = "Golden Sun" }, -- #42, 2:30
				{ id = "rbxassetid://125811485497985", gain = 0.81, name = "Salt on Your Skin" }, -- #43, 4:27
				{ id = "rbxassetid://87072328694282", gain = 0.71, name = "Blue Ticket Weather" }, -- #44, 4:00
				{ id = "rbxassetid://1839744286", gain = 0.64, name = "Tropical Summer" }, -- #45, 2:10
				{ id = "rbxassetid://91451144650355", gain = 0.90, name = "Concrete Canopy" }, -- #46, 3:39
				{ id = "rbxassetid://86425849459763", gain = 0.73, name = "Blue Hour Checkout" }, -- #47, 4:38
				{ id = "rbxassetid://105564854522103", gain = 0.75, name = "Lobby Lounge", pick = true }, -- #48, 2:19
				{ id = "rbxassetid://120130206787120", gain = 0.69, name = "Streetlights Melt" }, -- #49, 5:08
				{ id = "rbxassetid://114058082224465", gain = 0.72, name = "Keycard to the Quiet" }, -- #50, 4:27
			},
			jazz = {
				{ id = "rbxassetid://1845341094", gain = 1.24, name = "Chill Jazz" }, -- #51, 2:33
				{ id = "rbxassetid://140349625136896", gain = 0.99, name = "Coffee Shop Jazz Hour" }, -- #53, 2:52
				{ id = "rbxassetid://112264709514001", gain = 0.92, name = "Bossa Breeze" }, -- #54, 3:54
				{ id = "rbxassetid://140451602298798", gain = 1.00, name = "Peaceful Jazz Instrumental" }, -- #55, 3:19
				{ id = "rbxassetid://135242814447458", gain = 0.95, name = "Uptown Stroll" }, -- #56, 5:19
				{ id = "rbxassetid://115115619185822", gain = 0.94, name = "Relaxing Elevator Jazz" }, -- #57, 1:22
				{ id = "rbxassetid://101443293051695", gain = 0.94, name = "Smooth Ambient Jazz Piano & Trumpet" }, -- #58, 3:13
				{ id = "rbxassetid://105647451905847", gain = 0.98, name = "City Lights Swing" }, -- #59, 4:14
				{ id = "rbxassetid://116784539951494", gain = 1.04, name = "Ambient Clarity" }, -- #61, 3:03
				{ id = "rbxassetid://121615455804057", gain = 0.98, name = "Warm Elevator Jazz" }, -- #62, 2:07
				{ id = "rbxassetid://138532500892337", gain = 1.04, name = "Soft Jazz of the Espresso Machine" }, -- #63, 2:18
				{ id = "rbxassetid://79463407625396", gain = 0.93, name = "Easy Listening Positive Jazz" }, -- #64, 3:37
				{ id = "rbxassetid://114380952258590", gain = 0.98, name = "Skyline Blue", pick = true }, -- #65, 2:53
				{ id = "rbxassetid://136687089974030", gain = 0.93, name = "Rainy Day Work Piano" }, -- #66, 2:54
				{ id = "rbxassetid://125114204214284", gain = 0.98, name = "Golden Beach Jazz" }, -- #67, 2:32
				{ id = "rbxassetid://1841979451", gain = 1.22, name = "Piano Bar Jazz" }, -- #68, 2:30
				{ id = "rbxassetid://1837196544", gain = 1.08, name = "Palm Beach" }, -- #69, 2:30
				{ id = "rbxassetid://140669874804098", gain = 1.17, name = "Peaceful Nature Walk" }, -- #70, 3:26
				{ id = "rbxassetid://137573587477809", gain = 0.73, name = "Hot Tub Heat" }, -- #71, 2:22
				{ id = "rbxassetid://138532985066732", gain = 0.71, name = "Island Smooth Waves" }, -- #72, 2:34
				{ id = "rbxassetid://88120440731435", gain = 0.97, name = "Sunset Chill Jazz" }, -- #74, 2:49
				{ id = "rbxassetid://140566103832758", gain = 1.15, name = "Dreams Above the Rain" }, -- #75, 4:27
				{ id = "rbxassetid://96586444307813", gain = 1.06, name = "Upbeat Lounge Elevator Jazz" }, -- #76, 2:08
				{ id = "rbxassetid://140464228692903", gain = 0.68, name = "Smooth Jazz Nights" }, -- #77, 4:00
				{ id = "rbxassetid://136228570470406", gain = 0.94, name = "Apartment Windows with Modern Chill Jazz", pick = true }, -- #78, 2:18
				{ id = "rbxassetid://140515672182827", gain = 1.01, name = "Quiet Streets at 2AM" }, -- #79, 2:58
				{ id = "rbxassetid://72625866394623", gain = 1.01, name = "Chill Elevator Jazz Muzak" }, -- #81, 2:58
				{ id = "rbxassetid://128746954935989", gain = 0.87, name = "Midnight Lobby Sway", pick = true }, -- #82, 2:18
				{ id = "rbxassetid://100144377856927", gain = 1.07, name = "Blues in Silk" }, -- #83, 3:44
				{ id = "rbxassetid://140073352616820", gain = 0.91, name = "Wah-Wah Funky Smooth Jazz" }, -- #84, 2:51
				{ id = "rbxassetid://80900515881139", gain = 1.00, name = "Moonlight Through the Restaurant Window" }, -- #85, 1:41
				{ id = "rbxassetid://127066705522583", gain = 1.12, name = "Snowy Cafe Silence" }, -- #86, 3:34
				{ id = "rbxassetid://79793174450412", gain = 0.86, name = "Golden Hour Groove" }, -- #87, 5:42
				{ id = "rbxassetid://138524894251708", gain = 0.73, name = "Lobby in Slow Time" }, -- #88, 3:31
				{ id = "rbxassetid://112151685473264", gain = 1.15, name = "Cafe Candlelight" }, -- #89, 4:30
				{ id = "rbxassetid://104748407843789", gain = 1.04, name = "1930s Jazz Vibes" }, -- #90, 1:40
				{ id = "rbxassetid://1840434123", gain = 2.50, name = "Hotel Deluxe" }, -- #91, 3:03
				{ id = "rbxassetid://1835375761", gain = 0.99, name = "Tender Jazz" }, -- #92, 3:05
				{ id = "rbxassetid://138070778335004", gain = 1.02, name = "Coffee Shop Music" }, -- #94, 2:46
				{ id = "rbxassetid://73877786945623", gain = 0.88, name = "Horizon Glow" }, -- #95, 3:30
				{ id = "rbxassetid://130475108326363", gain = 0.87, name = "First Light Reflections" }, -- #96, 5:00
				{ id = "rbxassetid://102819340393732", gain = 0.98, name = "After Midnight Silence" }, -- #97, 2:53
				{ id = "rbxassetid://138093550740219", gain = 0.54, name = "Relaxing Jazz Bossa Evening" }, -- #98, 2:28
				{ id = "rbxassetid://83241783099960", gain = 0.67, name = "Slowly Sax Jazz" }, -- #99, 2:54
				{ id = "rbxassetid://129607382254614", gain = 0.85, name = "Rio Elegance", pick = true }, -- #100, 4:26
			},
			night = {
				{ id = "rbxassetid://140722099430139", gain = 0.71, name = "Morning" }, -- #101, 2:23
				{ id = "rbxassetid://9043887091", gain = 0.56, name = "Lo-fi Chill A" }, -- #102, 2:17
				{ id = "rbxassetid://140653696800228", gain = 0.51, name = "Speak No Evil" }, -- #103, 2:46
				{ id = "rbxassetid://140683966043041", gain = 0.91, name = "Chill Zone Here" }, -- #104, 2:54
				{ id = "rbxassetid://128057321669015", gain = 0.72, name = "Ambient Lobby" }, -- #105, 2:47
				{ id = "rbxassetid://140658234151287", gain = 0.58, name = "Time" }, -- #106, 3:12
				{ id = "rbxassetid://124321587092109", gain = 0.51, name = "Summer Chill Darkness" }, -- #107, 2:16
				{ id = "rbxassetid://87430596091033", gain = 0.75, name = "Deep Space" }, -- #108, 6:59
				{ id = "rbxassetid://125032085440264", gain = 1.00, name = "Quiet Interlude" }, -- #109, 2:32
				{ id = "rbxassetid://140628387917926", gain = 0.62, name = "Deadlines" }, -- #110, 1:49
				{ id = "rbxassetid://130730123384100", gain = 0.54, name = "Hotel Lobby Ambience" }, -- #111, 2:43
				{ id = "rbxassetid://140439107589392", gain = 0.95, name = "Chillout Indie Guitar" }, -- #112, 2:45
				{ id = "rbxassetid://9046863253", gain = 0.65, name = "Poolside", pick = true }, -- #113, 2:45
				{ id = "rbxassetid://1836098504", gain = 0.59, name = "Tender Chillstep" }, -- #114, 2:36
				{ id = "rbxassetid://140653878167561", gain = 0.74, name = "Cant" }, -- #115, 2:19
				{ id = "rbxassetid://9046862941", gain = 0.76, name = "Sunset Chill (Bed Version)" }, -- #116, 2:14
				{ id = "rbxassetid://82061470648013", gain = 0.79, name = "Hidden Lotus Pond" }, -- #117, 3:53
				{ id = "rbxassetid://140509927635162", gain = 1.02, name = "Peaceful Piano Chill" }, -- #118, 3:51
				{ id = "rbxassetid://137341728178216", gain = 0.97, name = "Background Beats for Deep Work" }, -- #119, 2:25
				{ id = "rbxassetid://105015132623623", gain = 0.93, name = "Tranquil Textures" }, -- #120, 2:43
				{ id = "rbxassetid://140544086011379", gain = 1.06, name = "Grand Rising Lofi Chillhop" }, -- #122, 2:25
				{ id = "rbxassetid://105207989327304", gain = 0.71, name = "AFK Ambient Drift" }, -- #123, 3:47
				{ id = "rbxassetid://9046863579", gain = 0.59, name = "City Lights" }, -- #124, 2:00
				{ id = "rbxassetid://114017097350400", gain = 0.74, name = "Last Train Home" }, -- #125, 2:55
				{ id = "rbxassetid://108033952936438", gain = 0.60, name = "Park Walk" }, -- #126, 3:57
				{ id = "rbxassetid://9046864489", gain = 0.68, name = "Violet Clouds" }, -- #127, 2:16
				{ id = "rbxassetid://131741385469437", gain = 0.97, name = "Nordic Neighborhood" }, -- #128, 2:21
				{ id = "rbxassetid://73438711008002", gain = 0.79, name = "Neon Rain", pick = true }, -- #129, 3:07
				{ id = "rbxassetid://9042666762", gain = 0.65, name = "Chillin at Home" }, -- #130, 2:34
				{ id = "rbxassetid://103242337793681", gain = 0.65, name = "The Morning Feels Like Magic" }, -- #131, 3:05
				{ id = "rbxassetid://114854851606017", gain = 0.94, name = "LoFi Relaxing Background Music" }, -- #132, 3:33
				{ id = "rbxassetid://9046865270", gain = 0.71, name = "Glowing Light" }, -- #133, 3:09
				{ id = "rbxassetid://123329423547981", gain = 0.84, name = "Lo-fi Chillhop Beat & Saxophone" }, -- #134, 2:20
				{ id = "rbxassetid://139915816319200", gain = 1.05, name = "Cozumel Waves Lo-Fi Tropical Chill" }, -- #135, 2:13
				{ id = "rbxassetid://138099443718294", gain = 0.89, name = "Ocean Latte" }, -- #136, 3:35
				{ id = "rbxassetid://9042295159", gain = 0.60, name = "Spirit Warmth", pick = true }, -- #137, 2:12
				{ id = "rbxassetid://138228842409204", gain = 0.72, name = "Orbital Dawn" }, -- #138, 4:10
				{ id = "rbxassetid://136419664364400", gain = 0.52, name = "Infinite Focus Loop" }, -- #139, 2:01
				{ id = "rbxassetid://133196628871645", gain = 0.95, name = "Desert Planet" }, -- #140, 2:33
				{ id = "rbxassetid://119721983234750", gain = 0.97, name = "Neon Sidewalks", pick = true }, -- #141, 2:44
				{ id = "rbxassetid://97206150860652", gain = 0.72, name = "Chill Hip-Hop Vibe" }, -- #142, 2:01
				{ id = "rbxassetid://82171845607879", gain = 0.91, name = "Ambient Prestige" }, -- #143, 2:27
				{ id = "rbxassetid://140628946712823", gain = 1.41, name = "Falling Into Chill" }, -- #144, 5:19
				{ id = "rbxassetid://95270108291201", gain = 1.00, name = "Cozy Lounge" }, -- #145, 2:38
				{ id = "rbxassetid://1839746621", gain = 0.59, name = "Chill" }, -- #146, 3:20
				{ id = "rbxassetid://130565436067109", gain = 0.91, name = "Nebula Shimmer" }, -- #147, 4:21
				{ id = "rbxassetid://78972962223923", gain = 1.08, name = "Autumn Leaves" }, -- #148, 2:43
				{ id = "rbxassetid://140319470451829", gain = 1.07, name = "Easy Flow" }, -- #149, 2:35
				{ id = "rbxassetid://140498366624472", gain = 0.95, name = "Dusk's Gentle Groove" }, -- #150, 2:35
			},
		},
		-- Music for Admin Abuse and the owner's effects (World/AbuseMusic), from the same licensed
		-- library (APM Music, uploaded by APMOfficial): it takes over from the house's music while
		-- Admin Abuse or a switched-on effect is on, and the house's music comes back after. `gain`
		-- evens their loudness (measured, to about -17 dBFS: a little above the house's music).
		-- The attractions' own scores (Build 78), from Roblox's licensed music library (free in any
		-- experience), chosen for each one's mood. Swap in your own ids here.
		--   luxe           a heist: spy jazz and a drum-and-bass chase, tense and stylish
		--   luxeAlarm      the residence in lockdown: harder, faster
		--   basement       the course: fast electronic, made for jumping to
		--   executive      the Executive Suite: dark, quiet, watchful
		--   executiveBoss  the Executive himself: the beats that used to play in the Salon
		AbuseMusic = {
			-- A Grand Prix race, for the drivers in it: driving music, from the lights to the flag
			-- (World/AbuseMusic). Swap in your own ids here.
			race = {
				{ id = "rbxassetid://1840612557", gain = 0.5 }, -- Speed Rush, 3:00
				{ id = "rbxassetid://1846697990", gain = 0.74 }, -- Pole Position A, 3:02
				{ id = "rbxassetid://9046228484", gain = 0.54 }, -- Auto Racing A, 2:50
				{ id = "rbxassetid://1837773620", gain = 0.65 }, -- Drive and Conquer (a), 2:30
				{ id = "rbxassetid://1842179803", gain = 1.0 }, -- Fast 'n' Furious, 2:29
			},
			abuse = {
				{ id = "rbxassetid://1837110785", gain = 0.52, bpm = 125, beat = 0.39 }, -- Feeling (dance), 3:45
				{ id = "rbxassetid://1837110694", gain = 0.70, bpm = 128, beat = 0.44 }, -- Skyhook (dance), 2:48
				{ id = "rbxassetid://1846368080", gain = 0.79, bpm = 125.03, beat = 0.305 }, -- Stadium Rave (A), 2:34
				{ id = "rbxassetid://9038367768", gain = 0.48, bpm = 125.51, beat = 0.235 }, -- Funky Disco Beats, 3:20
				{ id = "rbxassetid://1837088784", gain = 0.72, bpm = 130, beat = 0.115 }, -- Digital Dawn (dance), 2:20
				{ id = "rbxassetid://1837088576", gain = 0.65, bpm = 109.64, beat = 0.22 }, -- Bang On ! (electro pop), 3:01
			},
			mega = {
				{ id = "rbxassetid://9038275152", gain = 0.59, bpm = 140, beat = 0.175 }, -- Electric Shock (dubstep), 3:19
				{ id = "rbxassetid://9038274387", gain = 0.60, bpm = 147.66, beat = 0.135 }, -- Next Level (dubstep, electro), 3:15
				{ id = "rbxassetid://1839931160", gain = 0.65, bpm = 140, beat = 0.375 }, -- 8 Bit Dubstep, 2:25
				{ id = "rbxassetid://9044545570", gain = 0.54, bpm = 173, beat = 0.175 }, -- Night Run (drum and bass), 3:03
				{ id = "rbxassetid://1837111002", gain = 0.59, bpm = 120, beat = 0.47 }, -- Squad (dance), 3:12
			},
			cosmic = {
				{ id = "rbxassetid://1841460294", gain = 1.17 }, -- Celestial Aurora, 3:02
				{ id = "rbxassetid://1841460391", gain = 1.22 }, -- Stellar Dendrites, 3:06
			},
			scifi = {
				{ id = "rbxassetid://9045959116", gain = 1.33 }, -- Galactron, 2:57
				{ id = "rbxassetid://74182710760944", gain = 0.61 }, -- Barren Planet, 2:16
			},
			epic = {
				{ id = "rbxassetid://1842754581", gain = 1.08 }, -- Enemy Escape, 2:08
				{ id = "rbxassetid://118322552504405", gain = 0.99 }, -- Heroes Theme, 1:44
				{ id = "rbxassetid://1839459610", gain = 1.16 }, -- Grand Overture, 1:22
			},
			hero = {
				{ id = "rbxassetid://118322552504405", gain = 0.99 }, -- Heroes Theme, 1:44
				{ id = "rbxassetid://1839459610", gain = 1.16 }, -- Grand Overture, 1:22
			},
			party = {
				{ id = "rbxassetid://1835725225", gain = 0.67, bpm = 122, beat = 0.235 }, -- Disco Sapiens, 2:35
				{ id = "rbxassetid://9038367768", gain = 0.48, bpm = 125.51, beat = 0.235 }, -- Funky Disco Beats, 3:20
				{ id = "rbxassetid://1837088576", gain = 0.65, bpm = 109.64, beat = 0.22 }, -- Bang On !, 3:01
			},
			winter = {
				{ id = "rbxassetid://1841460670", gain = 1.07 }, -- Frost Flowers, 1:01
				{ id = "rbxassetid://1841460294", gain = 1.17 }, -- Celestial Aurora, 3:02
			},
			gold = {
				{ id = "rbxassetid://1839902859", gain = 0.63 }, -- Victory Fanfare (brass band), 1:01
			},
			spy = {
				{ id = "rbxassetid://1842229516", gain = 1.55 }, -- Jazz Graphics (No. 4), 2:26
				{ id = "rbxassetid://1842229501", gain = 1.55 }, -- Jazz Graphics (No. 3), 2:45
			},
			fireworks = {
				{ id = "rbxassetid://9038221669", gain = 0.9 }, -- Tairitsu (taiko), the fireworks' own
			},
		},
		-- Which music each effect plays while it's switched on.
		AbuseThemes = {
			galaxy = "cosmic", aurora = "cosmic", zeroG = "cosmic", ufo = "scifi",
			meteor = "epic", blackHole = "epic", earthquake = "epic", tornado = "epic", storm = "epic", fireIce = "epic",
			titan = "hero", launch = "hero", shockwave = "hero",
			dance = "party", confetti = "party", rainbow = "party", bubbles = "party", memeRain = "party", spin = "party", ownerArmy = "party",
			blizzard = "winter", goldWave = "gold", blackout = "spy", fireworks = "fireworks",
		},
		AbuseMusicVolume = 0.85,
		-- Each holiday's own music while it's on (World/AbuseMusic; Admin Abuse and the owner's
		-- effects take over while they're on), from the same licensed library (APM Music). `gain`
		-- evens their loudness the same way (to about -17 dBFS, the quietest held under their peaks).
		HolidayMusic = {
			halloween = {
				{ id = "rbxassetid://1841601281", gain = 1.02 }, -- Waltz in a Graveyard (Kids' Horror), 2:30
				{ id = "rbxassetid://1836009626", gain = 1.45 }, -- Halloween Horrors Waltz, 1:54
			},
			thanksgiving = {
				{ id = "rbxassetid://1837523379", gain = 0.86 }, -- Sir Henry's Barn Dance, 2:41
				{ id = "rbxassetid://1842158095", gain = 2.5 }, -- Vivaldi: The Four Seasons, Autumn (3rd mvt), 3:37
			},
			christmas = {
				{ id = "rbxassetid://1839287871", gain = 1.09 }, -- Jingle Bells (soft piano), 1:34
				{ id = "rbxassetid://9041733206", gain = 1.84 }, -- O Christmas Tree (string quartet), 1:48
				{ id = "rbxassetid://85297174440725", gain = 2.43 }, -- Dance of the Sugar Plum Fairy, 1:44
				{ id = "rbxassetid://1841545380", gain = 1.1 }, -- Snowman Waltz, 2:00
				{ id = "rbxassetid://1836686862", gain = 1.04 }, -- Xmas Winter (swing), 2:00
			},
			newYear = {
				{ id = "rbxassetid://1842447444", gain = 1.39 }, -- Gala Premiere, 2:49
				{ id = "rbxassetid://1840279456", gain = 2.89 }, -- Midnight Waltz, 3:51
				{ id = "rbxassetid://9041733512", gain = 1.92 }, -- Auld Lang Syne (string quartet), 2:32
			},
			valentine = {
				{ id = "rbxassetid://1837379560", gain = 0.72 }, -- Fall in Love, 2:37
				{ id = "rbxassetid://106851772803412", gain = 0.92 }, -- Moonlight Romance, 2:48
				{ id = "rbxassetid://1847187714", gain = 1.22 }, -- Sweet First Love (string quartet), 2:02
			},
			stPatrick = {
				{ id = "rbxassetid://1840254519", gain = 1.24 }, -- Irish Jig, 1:03
				{ id = "rbxassetid://1840355838", gain = 2.26 }, -- Celtic Reel (A), 1:42
				{ id = "rbxassetid://1840355872", gain = 2.89 }, -- Celtic Reel (B), 1:41
			},
			easter = {
				{ id = "rbxassetid://9045766074", gain = 2.25 }, -- Vivaldi: Spring (piano), 2:24
				{ id = "rbxassetid://9048201494", gain = 1.25 }, -- In Spring (harp), 2:21
				{ id = "rbxassetid://9042454553", gain = 1.06 }, -- Meadow Sweet, 3:18
			},
		},
		HolidayMusicVolume = 0.72,
		-- One track of your own in place of a playlist ("rbxassetid://<id>"), e.g. the house's own
		-- composed loops in assets/audio. "" plays the playlist. (A track named maison-lounge,
		-- maison-table or maison-ballroom in SoundService is used if a playlist is emptied.)
		Tracks = {
			lounge = "",
			street = "",
			ballroom = "",
		},
		Music = { street = "", foyer = "", salon = "", velvet = "", obsidian = "", midnight = "", club = "", library = "", ballroom = "", boutique = "", vault = "", suite = "", terrace = "" },
		-- A fuller layer for each room that rises as the run builds (optional).
		MusicLayers = { salon = "", velvet = "", obsidian = "", midnight = "", library = "" },
		-- The Ballroom band in stems, so it thins as lamps go out. Unset stems fall back to Music.ballroom.
		Band = { full = "", bass = "", piano = "", clock = "" },
		Ambience = { street = "", foyer = "", salon = "", velvet = "", obsidian = "", midnight = "", club = "", library = "", ballroom = "", terrace = "" },
		-- Sounds that go on where they are, from Roblox's licensed library (Pro Sound Effects): the
		-- crackle of the Suite's fire.
		-- (carEngine: a Formula One car held at speed, Pro Sound Effects; the Grand Prix's cars pitch
		-- it up and down with their speed.)
		Loops = { hearth = "rbxassetid://9112780193", carEngine = "rbxassetid://9112782186" },
		-- A seasonal layer under the ambience, by season id: rain on glass, a fire, crickets.
		SeasonAmbience = { frost = "", yule = "", summer = "", harvest = "", longtable = "", bloom = "" },
		Animations = {
			idle = "rbxassetid://507766666",
			walk = "rbxassetid://507777826",
			bow = "",
			gesture = "",
			applause = "",
			tipHat = "",
			term = "",
			pianist = "", -- the Pianist playing (looped); with none set they sway at the keys
		},
		-- The owner's avatar in Admin Abuse's show (World/OwnerCameo): Roblox's own R15 emotes, the
		-- same ones every avatar has.
		OwnerEmotes = {
			idle = "rbxassetid://507766666",
			wave = "rbxassetid://507770239",
			point = "rbxassetid://507770453",
			cheer = "rbxassetid://507770677",
			laugh = "rbxassetid://507770818",
			dance = "rbxassetid://507771019",
			dance2 = "rbxassetid://507776043",
			dance3 = "rbxassetid://507777268",
		},
		-- House looks: clothing for each outfit (Shirt and Pants template ids, accessory ids
		-- comma-separated). A look is only sold once its clothing is set.
		Looks = {
			velvet = { shirt = 0, pants = 0, accessories = "" },
			gown = { shirt = 0, pants = 0, accessories = "" },
			tux = { shirt = 0, pants = 0, accessories = "" },
			cape = { shirt = 0, pants = 0, accessories = "" },
			goldKey1 = { shirt = 0, pants = 0, accessories = "" },
			goldKey2 = { shirt = 0, pants = 0, accessories = "" },
			goldKey3 = { shirt = 0, pants = 0, accessories = "" },
			patron = { shirt = 0, pants = 0, accessories = "" },
			connoisseur = { shirt = 0, pants = 0, accessories = "" },
			custodian = { shirt = 0, pants = 0, accessories = "" },
			keeper = { shirt = 0, pants = 0, accessories = "" },
			term = { shirt = 0, pants = 0, accessories = "" },
			-- The Black Card's cardholder looks, one each month in turn.
			card1 = { shirt = 0, pants = 0, accessories = "" },
			card2 = { shirt = 0, pants = 0, accessories = "" },
			card3 = { shirt = 0, pants = 0, accessories = "" },
			card4 = { shirt = 0, pants = 0, accessories = "" },
			card5 = { shirt = 0, pants = 0, accessories = "" },
			card6 = { shirt = 0, pants = 0, accessories = "" },
		},
		Concierge = { shirt = 0, pants = 0, accessories = "" },
		Doorman = { shirt = 0, pants = 0, accessories = "" },
		Pianist = { shirt = 0, pants = 0, accessories = "" },
	},
	-- AFK mode (client AfkMode, server Afk): after this many seconds without a touch, the AFK card
	-- shows what the brainrots are earning; every `rejoinMinutes` of it, the guest is rejoined to
	-- this same server (a fresh one if it's full) so Roblox's 20-minute idle kick never comes.
	-- The pause-menu note ("You earn Gilt offline with brainrots") shows at most every
	-- `menuNoteMinutes`.
	Afk = {
		after = 120,
		rejoin = true,
		rejoinMinutes = 18,
		menuNoteMinutes = 15,
	},
}

Config.data = defaults

-- What no Config on the dashboard may change: who the owner is. The owner's powers belong to
-- AJKR's account alone, set here in the code, whoever may one day help run the experience.
local LOCKED: { [string]: boolean } = {
	["Admin.ownerUserId"] = true,
	["Admin.studioFirstPlayer"] = true,
}

-- Flattens the defaults into "A.b.c" paths so LiveConfig knows which keys to look up.
local function flatten(tree: { [string]: any }, prefix: string, out: { string })
	for key, value in tree do
		local path = if prefix == "" then key else prefix .. "." .. key
		if type(value) == "table" then
			flatten(value, path, out)
		elseif not LOCKED[path] then
			table.insert(out, path)
		end
	end
end

function Config.paths(): { string }
	local out = {}
	flatten(defaults, "", out)
	table.sort(out)
	return out
end

function Config.get(path: string): any
	local node: any = defaults
	for segment in string.gmatch(path, "[^%.]+") do
		if type(node) ~= "table" then
			return nil
		end
		node = node[tonumber(segment) or segment]
	end
	return node
end

-- Sets one value by path. Only existing leaves can be overridden, the type must match, and who
-- the owner is can't be (LOCKED).
function Config.set(path: string, value: any): boolean
	if LOCKED[path] or string.sub(path, 1, 15) == "Admin.coOwners." or path == "Admin.coOwners" then
		return false
	end
	local node: any = defaults
	local segments = {}
	for segment in string.gmatch(path, "[^%.]+") do
		table.insert(segments, segment)
	end
	for i = 1, #segments - 1 do
		node = node[tonumber(segments[i]) or segments[i]]
		if type(node) ~= "table" then
			return false
		end
	end
	local leaf: any = segments[#segments]
	leaf = tonumber(leaf) or leaf
	local current = node[leaf]
	if current == nil or type(current) == "table" then
		return false
	end
	if type(current) ~= type(value) then
		return false
	end
	node[leaf] = value
	return true
end

function Config.applyOverrides(overrides: { [string]: any }): number
	local applied = 0
	for path, value in overrides do
		if Config.set(path, value) then
			applied += 1
		end
	end
	return applied
end

return Config
