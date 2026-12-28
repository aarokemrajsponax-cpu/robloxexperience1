-- The owner seeing the start of the game again: on a pretend save, with everything they have kept safe.
-- lune run tests/again.luau
local Load = require("./load")
local Config = Load.module("src/shared/Config")
Config.Owner.userId = 501
-- (Somebody who's played for a while, and has asked for it.)
local MINE = 123456
do
	local save = Load.copy(Load.module("src/server/Services/Data").TEMPLATE)
	save.fresh, save.step, save.money, save.won, save.opened, save.rides, save.reached = true, 0, MINE, 40, 60, 50, 9
	save.pets = { { uid = 1, id = "lion", level = 3 } }
	save.nextPet, save.seen = 2, 5000
	Load.saves["501"] = save
end
local counted = 0
Load.services.AnalyticsService = {
	LogOnboardingFunnelStepEvent = function()
		counted += 1
	end,
	LogFunnelStepEvent = function()
		counted += 1
	end,
	LogEconomyEvent = function()
		counted += 1
	end,
	LogCustomEvent = function()
		counted += 1
	end,
}
local board = {}
Load.board = {
	SetAsync = function(_, key, won)
		board[key] = won
	end,
	GetSortedAsync = function()
		return { GetCurrentPage = function()
			return {}
		end }
	end,
}
Load.services.DataStoreService = {
	GetDataStore = function()
		error("not here")
	end,
	GetOrderedDataStore = function()
		return Load.board
	end,
}
local Play = require("./play")
local Data, Bases = Load.module("src/server/Services/Data"), Load.module("src/server/Services/Bases")
local Products = Load.module("src/shared/Products")
local Workspace = Load.dm:GetService("Workspace")
local Plot = Load.module("src/shared/Plot")
local Vector3 = Load.Vector3
local check, ava, tick, find, press, save = Load.check, Play.ava, Play.tick, Play.find, Play.press, Play.save

tick(3)
check("the owner asked to be somebody new: no money, no pets, and the raccoon's off with their cocoon", Data.trying(ava) and save().money == 0 and #save().pets == 0 and Workspace:FindFirstChild("Bandit") ~= nil)
check("...and it says so, and that their own save is safe", find("Home/Trying").Visible and find("Home/Owner").Visible)
check("they snatch it back, like anybody", Play.snatch() and save().orin.snatched == true)
Play.stand(Plot.Nests[1] + Vector3.new(-4, -0.6, 0))
tick(6)
Play.use()
tick(7)
press("Reveal/Next")
tick(2)
check("...and there's their first pet", #save().pets == 1)

-- What's done on it counts nowhere else.
save().won = 3
tick(95)
check("the pretend one's wins aren't put on the board over their own", board["501"] == nil, board["501"])
check("...nor its first steps counted", counted == 0, counted)
do
	local item = Products.byId.Velvet
	Load.prompts, Load.sent = {}, {}
	Bases.ask(ava, "buy", "Velvet")
	tick(0.5)
	check("nothing can be paid for on it", item.product > 0 and #Load.prompts == 0)
	local answer = Load.services.MarketplaceService.ProcessReceipt({ PlayerId = 501, ProductId = item.product, PurchaseId = "x-1" })
	check("...and what was paid for before waits for their own", answer.Name == "NotProcessedYet" and save().styles.Velvet == nil)
end

-- Once more, from the button.
tick(1)
press("Home/Owner")
tick(0.6)
press("Panel/Shade/Window/Body/PagePowers")
tick(0.6)
check("the panel knows which one they're on", string.find(find("Panel/Shade/Window/Body/Page/Foot").Text, "pretend save", 1, true) ~= nil, find("Panel/Shade/Window/Body/Page/Foot").Text)
press("Panel/Shade/Window/Body/Page/fresh/Pick2")
tick(0.8)
check("asked for again: it says what to do", string.find(find("Panel/Shade/Window/Body/Page/Foot").Text, "press Play again", 1, true) ~= nil and Data.isNext(ava))
local function quit()
	table.remove(Load.players, table.find(Load.players, ava))
	Load.left:Fire(ava)
	tick(1)
end
local function back()
	table.insert(Load.players, ava)
	Load.joined:Fire(ava)
	tick(1)
end
quit()
local own = Load.saves["501"]
check("their own save is just as it was", own.money == MINE and #own.pets == 1 and own.pets[1].id == "lion" and own.won == 40 and own.step == 0 and own.fresh == true, own.money)
check("...let go of, for the next server", Load.profiles["501"].live == false)
back()
check("back: somebody new once more, from the very start", Data.trying(ava) and save().opened == 0 and #save().pets == 0)
quit()
back()
check("...and the time after that, themselves again, with everything", not Data.trying(ava) and ava:GetAttribute("Trying") == nil and save().money >= MINE and save().pets[1].id == "lion" and save().won == 40)
tick(95)
check("...whose wins are on the board", board["501"] == 40, board["501"])
quit()
check("nobody can ask but the owner", (function()
	Config.Owner.userId = 1
	back()
	Bases.ask(ava, "owner", { act = "fresh", value = true })
	tick(0.5)
	return not Data.isNext(ava)
end)())
Load.done()
