--!strict
-- (Build 149) HEIST FIRST. A brand-new guest's first minutes are now:
--   1. the WELCOME banner and the Concierge's one line ("Your first heist is ready");
--   2. YOUR FIRST HEIST: the goal card's Take me there (and the gold marker over the Luxe Lounge's
--      door, World/HeistGuide) into Steal a Luxe, where its screen says "Lift 3 treasures", then
--      "Bank them at the getaway car" (UI/LuxeHud);
--   3. the haul's results (UI/HaulResults): CLAIM YOUR FORTUNE;
--   4. then the house's welcome gift, as a reward for that first haul (choose your first brainrot:
--      it earns while you're away), and its jar's Collect, as before.
-- The house HUD stays calm until the first haul is claimed (UI/Root.calm). Builds 123 to 148 put
-- the gift (and from 146 three cards of how the house works) before any play; the brief that
-- followed a playtest asked for the game to teach by letting them play.
--
-- (Build 123) A brand-new guest's first minute, one thing at a time. New players were given
-- everything at once (a welcome banner, the gift, a hand on House Tour, the calendar, a Don't miss
-- card) and nothing said what to do after the gift. Now:
--   1. the WELCOME banner, short;
--   2. the house's welcome gift: choose a brainrot (its 3D reveal plays);
--   3. their first Gilt, at once: the gift's tip jar starts with an hour of its earnings (the
--      server's, once a guest), and the what-to-do-next card says Collect, with what Gilt is;
--      collecting sends the coins flying into the Gilt bar;
--   4. the first goal: Steal a Luxe, with the gold hand on its Take me there key.
-- Only then do the calendar, the Don't-miss card and the hand on House Tour come up (or after a
-- minute and a quarter, whatever happens, so nothing is held back for ever). A returning guest's
-- first moments are unchanged (their Welcome back card first). Nothing here moves Gilt: Collect
-- asks the server, as the Collection's own Collect key does.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Voice = require(ReplicatedStorage.Shared.Voice)
local CurioState = require(script.Parent.Parent.CurioState)
local State = require(script.Parent.Parent.State)

local FirstSteps = {}

local V = Voice.FirstSteps

-- Set by Main: the goal card (refreshed as a step changes), the gold hand, and a toast.
FirstSteps.refresh = function() end
FirstSteps.point = function(_target: GuiObject, _title: string, _line: string) end
FirstSteps.toast = function(_title: string, _line: string, _seconds: number) end
-- Set by Main: whether something bigger holds the screen (the gift's reveal, the banner).
FirstSteps.isBusy = function(): boolean
	return false
end
-- Set by Main: the goal card's key now, and the goal it belongs to.
FirstSteps.keyTarget = function(): (GuiObject?, string?)
	return nil, nil
end

-- How long the first steps may hold the rest back, at most (from the moment Play is pressed).
-- (Build 146: 75 seconds to 100, for the introduction's three cards before the gift. Build 149:
-- five minutes, for a first heist and its results; a guest who never goes in isn't held for ever.)
FirstSteps.HOLD_SECONDS = 300
-- (Build 149) After Play, how long before the first heist's card may come up: the WELCOME banner
-- comes up a moment after Play, and the card waits for it (one thing at a time).
FirstSteps.WELCOME_GAP = 1.2
-- Set by Main (Build 149): into Steal a Luxe (Tour.tryNow "luxe": to the Lounge and straight in).
FirstSteps.go = function() end
-- Set by Main (Build 149): told when the first heist's haul is in (the house HUD unfolds).
FirstSteps.heistChanged = function() end

local began: number? = nil -- when Play was pressed, for a new guest
local offered = false -- the server offered the welcome gift
local declined = false -- "Not now"
local claimed = false -- chosen
local collected = false -- the first Gilt collected (or nothing to collect)
local collecting = false
local pointed = false -- the gold hand has been shown on the first goal
local heisted = false -- (Build 149) a first haul banked this visit
local rewarded = false -- (Build 149) its results claimed (the gift may come now)

local function new(): boolean
	return State.guest ~= nil and State.isFirstVisit()
end

-- Whether this guest is on their first visit (their first steps are theirs).
function FirstSteps.isNew(): boolean
	return new()
end

-- (Build 149) Whether this guest has banked a haul in Steal a Luxe: this visit, or ever (the
-- server's count on arrival).
function FirstSteps.heistDone(): boolean
	if heisted then
		return true
	end
	local guest = State.guest
	local luxe = if guest then guest.luxe else nil
	return type(luxe) == "table" and (tonumber(luxe.hauls) or 0) >= 1
end

-- (Build 149) Whether the house HUD should stay calm: a brand-new guest before their first haul is
-- claimed (and at most HOLD_SECONDS from Play).
function FirstSteps.calm(): boolean
	if not new() or rewarded then
		return false
	end
	if FirstSteps.heistDone() and not heisted then
		return false -- (banked on an earlier visit today: nothing to wait for)
	end
	local b = began
	return not (b and os.clock() - b > FirstSteps.HOLD_SECONDS)
end

-- Play was pressed (Main): the clock for the first steps starts.
function FirstSteps.begin()
	if began == nil then
		began = os.clock()
		-- (Build 125) What waits on the first steps hears when the wait runs out by the clock.
		task.delay(8.2, function()
			FirstSteps.refresh()
		end)
		-- (Build 149) ...and the first seconds, a few times, so the heist's card follows the WELCOME
		-- banner in and out.
		task.spawn(function()
			for _ = 1, 24 do
				task.wait(0.5)
				FirstSteps.refresh()
			end
		end)
		task.delay(FirstSteps.HOLD_SECONDS + 0.2, function()
			FirstSteps.refresh()
		end)
	end
end

-- The server offered the gift / the guest chose one / put it off.
function FirstSteps.offered()
	offered = true
	FirstSteps.refresh()
end
function FirstSteps.claimed()
	claimed = true
	declined = false
	FirstSteps.refresh()
end
function FirstSteps.declined()
	declined = true
	FirstSteps.refresh()
end

-- Whether the first steps are done with (or never were): the rest of the welcome may come up.
-- (Build 149: not before the first heist's results are claimed, and then the gift as before.)
function FirstSteps.settled(): boolean
	if not new() then
		return true
	end
	if collected then
		return true
	end
	local b = began
	if b and os.clock() - b > FirstSteps.HOLD_SECONDS then
		return true
	end
	if not rewarded and not (FirstSteps.heistDone() and not heisted) then
		return false
	end
	-- (No gift at all, or put off: nothing to wait for.)
	if not offered or declined then
		return true
	end
	return false
end

local function reopenGift()
	task.spawn(function()
		local ok, r = pcall(function()
			return Remotes.func("WelcomeGiftAsk"):InvokeServer({ op = "state" })
		end)
		if ok and type(r) == "table" and r.ok and r.eligible and type(r.choices) == "table" then
			-- (Build 149: also the first haul's reward, offered here for the first time.)
			offered = true
			declined = false
			require(script.Parent.WelcomeGiftPanel).offer({ choices = r.choices })
		else
			declined = false
			offered = false
			FirstSteps.refresh()
		end
	end)
end

-- (Build 149) The first haul is banked (UI/LuxeHud's "banked", first = true).
function FirstSteps.banked()
	if heisted or not new() then
		return
	end
	heisted = true
	local guest = State.guest
	if guest then
		if type(guest.luxe) ~= "table" then
			guest.luxe = { hauls = 0, upgraded = false }
		end
		guest.luxe.hauls = math.max(1, tonumber(guest.luxe.hauls) or 0)
	end
	FirstSteps.refresh()
end

-- (Build 150) A first win on the Luxe Row (a piece bought off the runway, or one stolen home): as
-- good as a first haul claimed. The house HUD unfolds and the welcome gift comes.
function FirstSteps.rowWon()
	if rewarded or not new() then
		return
	end
	heisted = true
	FirstSteps.rewardClaimed()
end

-- (Build 149) Its results claimed: the house HUD unfolds, and the welcome gift comes as the first
-- haul's reward (the server decides whether this guest may have it; nothing if not).
function FirstSteps.rewardClaimed()
	if rewarded then
		return
	end
	rewarded = true
	pcall(FirstSteps.heistChanged)
	if new() then
		task.delay(0.8, reopenGift)
	end
	FirstSteps.refresh()
end

-- After the first Gilt: the gold hand on the next goal's key (Steal a Luxe), once.
local function pointNext()
	if pointed then
		return
	end
	task.spawn(function()
		for _ = 1, 20 do
			task.wait(0.4)
			local key, goal = FirstSteps.keyTarget()
			if key and goal and string.sub(goal, 1, 6) ~= "first:" then
				pointed = true
				FirstSteps.point(key, V.nextTitle, V.nextLine)
				return
			end
		end
	end)
end

-- Collect: the server pays the jar into the purse; the coins fly from the key into the bar.
function FirstSteps.collect(from: GuiObject?)
	if collecting then
		return
	end
	collecting = true
	task.spawn(function()
		local r = CurioState.ask({ op = "collect" })
		collecting = false
		if type(r) == "table" and r.ok and type(r.gilt) == "number" then
			collected = true
			pcall(function()
				require(script.Parent.GiltBurst).fly(from, r.gilt)
			end)
			FirstSteps.toast(V.collectedTitle, V.collected, 6)
			FirstSteps.refresh()
			pointNext()
		elseif type(r) == "table" and not r.ok then
			-- (Nothing in the jar after all: on to the next step rather than a key that does nothing.)
			collected = true
			FirstSteps.refresh()
		end
	end)
end

-- (Build 145) The house paid the first jar in (server/WelcomeGift's safety net, 45 seconds after the
-- gift with the Collect key still unpressed): the same coins into the Gilt bar, and a line that
-- says it was paid in and that the next jar is theirs to collect. The step is done.
function FirstSteps.paidIn(gilt: number)
	if type(gilt) ~= "number" or gilt <= 0 then
		return
	end
	local from = FirstSteps.keyTarget()
	collected = true
	pcall(function()
		require(script.Parent.GiltBurst).fly(from, gilt)
	end)
	local amount = tostring(math.floor(gilt))
	while true do
		local k, n = string.gsub(amount, "^(%d+)(%d%d%d)", "%1,%2")
		amount = k
		if n == 0 then
			break
		end
	end
	FirstSteps.toast(V.paidInTitle, string.format(V.paidIn, amount), 7)
	FirstSteps.refresh()
	pointNext()
end

-- The goal card's first steps, while there are any (Objective.first).
function FirstSteps.goal(): any
	if not new() or collected then
		return nil
	end
	local busy = false
	pcall(function()
		busy = FirstSteps.isBusy()
	end)
	-- (Build 149) Before anything else, the first heist: one goal, one key, straight in (after the
	-- WELCOME banner: one thing at a time; it comes up a moment after Play, so the card waits that
	-- moment too).
	if not FirstSteps.heistDone() then
		local b = began
		if busy or b == nil or os.clock() - b < FirstSteps.WELCOME_GAP then
			return nil
		end
		return { key = "first:heist", title = V.heistTitle, line = V.heist, how = V.heistHow, keyText = V.heistKey, act = function()
			FirstSteps.go()
		end }
	end
	if offered and declined and not claimed then
		return { key = "first:gift", title = V.giftTitle, line = V.gift, how = V.giftHow, keyText = V.giftKey, act = reopenGift }
	end
	if busy then
		return nil
	end
	-- (The gift chosen this visit: its jar holds the starter hour, the first Gilt.)
	if claimed then
		local goal: { [string]: any } = { key = "first:collect", title = V.collectTitle, line = V.collect, how = V.collectHow, keyText = V.collectKey }
		goal.act = function()
			local key = FirstSteps.keyTarget()
			FirstSteps.collect(key)
		end
		return goal
	end
	return nil
end

-- What the tests read.
function FirstSteps.state(): { [string]: any }
	return { offered = offered, declined = declined, claimed = claimed, collected = collected, pointed = pointed, began = began ~= nil, heisted = heisted, rewarded = rewarded }
end

-- (Tests) back to a brand-new guest's first minute. `heistDone`: with their first heist already
-- banked and claimed (the gift's own steps, which follow it).
function FirstSteps.reset(heistDone: boolean?)
	began, offered, declined, claimed, collected, collecting, pointed = nil, false, false, false, false, false, false
	heisted, rewarded = heistDone == true, heistDone == true
end

return FirstSteps
