--!strict
-- One folder of remotes. The server creates them; clients wait for them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local FOLDER = "MaisonRemotes"

Remotes.Events = {
	"Table", -- server -> client table state; client -> server table actions
	"Dialogue", -- server -> client lines and choices
	"DialogueChoice", -- client -> server
	"Guest", -- server -> client profile / settings / season
	"Setting", -- client -> server setting change
	"Funnel", -- client -> server first-evening funnel steps that only the client can see
	"Board", -- server -> client leaderboard refresh
	"Shop", -- server -> client: what you own and wear, Gilt, the Ledger, gifts
	"Curio", -- server -> client: a curio found or given, your Gems, a trade's state
	"Salute", -- server -> client: a salute for the whole house; the owner's events
	"Errors", -- server -> the owner's screen: anything that broke on the server
	"Tour", -- server -> client: the Concierge's tour starts; client -> server: it started, it ended
	"Purchase", -- server -> client: perks and credits, decrees, rains, revive results
	"PianoNote", -- client -> server: a note played at the Foyer's piano; server -> clients: play it
	"Holiday", -- server -> client: the holiday games (a door answered, a turkey caught, a gift loaded...)
	"Race", -- the Grand Prix: client -> server (race, leave, reset, hello); server -> client (the race)
	"Travel", -- client -> server: go to a place in the house; server -> client: arrived, or why not
	"Empire", -- server -> client: a feat told to the house, a new wealth rank, an objective's progress
	"Attraction", -- server -> client: Steal a Luxe, the Maison Basement, the Executive Suite (what happens in them)
	"AttractionFire", -- client -> server: the Executive Suite's sidearm (where it was aimed; the server decides the rest)
	"Satchel", -- client -> server: flex what's in your hand; server -> clients near: someone flexed
	"LightsOut", -- Lights Out on the dance floor: client -> server (join, leave, shove, open now); server -> client (the show)
	"Emote", -- client -> server: play the money move you wear; server -> clients near: draw its effect
	"Fests", -- (Build 116) the season's currency: server -> client ({ op = "earned" })
	"Living", -- (Build 139) server -> client: a hunt piece found or shared, a stamp, the week's prize, the House Fund
}

Remotes.Functions = {
	"GetBoard",
	"QuickSit",
	"ShopAsk", -- client -> server: the Boutique's shelves, choosing, equipping, the Ledger
	"AdminAsk", -- client -> server: the owner's House controls (checked on the server every time)
	"PerkAsk", -- client -> server: perks (prompt by product key, write a decree, start a rain)
	"PianoAsk", -- client -> server: the Foyer's piano (sit, get up, buy time)
	"SitAsk", -- client -> server: sit on a seat in the house or your Suite, or get up
	"BarAsk", -- client -> server: the Terrace bar (the menu, order a treat, put it down)
	"CurioAsk", -- client -> server: your curios, stars, the Cabinet (curios for Gems), Gem packs
	"TradeAsk", -- client -> server: trading curios with another guest
	"SpectacleAsk", -- client -> server: Suite spectacles (the list, buy one, play one)
	"SuiteAsk", -- client -> server: your friends' Suites (the list, visit one, go home)
	"ElevatorAsk", -- client -> server: the elevator's floors, and a ride to one (Build 102)
	"GemAsk", -- client -> server: the Gem Shop (auras, titles, Surges, Gilt for Gems, the Cabinet)
	"BadgeAsk", -- client -> server: your Badge Book
	"AbuseGiftAsk", -- client -> server: open the owner's gift during Admin Abuse
	"HolidayAsk", -- client -> server: the holiday games (go there, go home, board the sleigh, open a gift)
	"CalendarAsk", -- client -> server: the Evening Calendar (what's waiting, open today's present)
	"HourlyDropAsk", -- client -> server: the Hourly Drop (this hour's case: opened yet, the pieces held)
	"EmpireAsk", -- client -> server: your Fortune and the Wealthiest boards, the objectives, the Concierge's answers
	"AttractionAsk", -- client -> server: the attractions (go in, go home, pick up, bank, a checkpoint, train, upgrade)
	"AuctionAsk", -- client -> server: the Grand Auction (the lots, a bid)
	"RacingAsk", -- client -> server: the racing card (the boards, your bests and your friends'), join the next race
	"ShowcaseAsk", -- client -> server: the Vault's and the Suite's displays (featured, arrangement, privacy, themes, invitations)
	"CodeAsk", -- client -> server: redeem a code (Build 107: the house's codes, Config.Codes)
	"WelcomeGiftAsk", -- client -> server: the house's welcome gift (choose your first brainrot)
	"PlayGiftAsk", -- (Build 129) client -> server: the house's gifts for time played (the ladder, open one)
	"LivingAsk", -- (Build 139) client -> server: what's on today (the hunt, the House Rule, the week's card, the Fund), friends compared
}

local folder: Folder? = nil

local function getFolder(): Folder
	local cached = folder
	if cached then
		return cached
	end
	local result: Folder
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER)
		if existing and existing:IsA("Folder") then
			result = existing
		else
			result = Instance.new("Folder")
			result.Name = FOLDER
			result.Parent = ReplicatedStorage
		end
		for _, name in Remotes.Events do
			if not result:FindFirstChild(name) then
				local e = Instance.new("RemoteEvent")
				e.Name = name
				e.Parent = result
			end
		end
		for _, name in Remotes.Functions do
			if not result:FindFirstChild(name) then
				local f = Instance.new("RemoteFunction")
				f.Name = name
				f.Parent = result
			end
		end
	else
		result = ReplicatedStorage:WaitForChild(FOLDER) :: Folder
	end
	folder = result
	return result
end

function Remotes.event(name: string): RemoteEvent
	local f = getFolder()
	return f:WaitForChild(name) :: RemoteEvent
end

function Remotes.func(name: string): RemoteFunction
	local f = getFolder()
	return f:WaitForChild(name) :: RemoteFunction
end

return Remotes
