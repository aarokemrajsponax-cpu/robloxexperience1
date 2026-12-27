--!strict
-- One message from Roblox, some hours after they've gone, to players who asked for it: their pets have
-- been earning. (Roblox only sends these to people of 13 and over who've said yes in its own window, and
-- never more than one a day.)
--
-- Off until both of these are done, once, by the owner:
--   1. create.roblox.com, the game, Engagement, Notifications: make a notification string that says
--      Your {pet} has been earning money while you were away. Come and get it!
--      and put its Asset ID in `Config.Remind.message`.
--   2. In Studio: Toolbox, Creator Store, Packages, "Open Cloud" (Roblox's own), into ServerScriptService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Bases = require(script.Parent.Bases)
local Data = require(script.Parent.Data)

local Remind = {}
local R = Config.Remind
local cloud: any = nil

-- They've gone. (One already on its way? Then not another.)
function Remind.gone(player: Player, save: Data.Save)
	local now = Workspace:GetServerTimeNow()
	local finest = Economy.sorted(save.pets)[1]
	if not cloud or not save.remind or not finest or now < save.remindAt then
		return
	end
	local pet = Pets.byId[finest.id].name
	save.remindAt = now + R.after
	local at = DateTime.fromUnixTimestamp(math.floor(save.remindAt)):ToIsoDate()
	local id = player.UserId
	task.spawn(function()
		local ok, result = pcall(function()
			return cloud.createUserNotification(id, {
				payload = {
					messageId = R.message,
					type = "MOMENT",
					scheduleTime = at,
					parameters = { pet = { stringValue = pet } },
					analyticsData = { category = "Pets earned" },
				},
			})
		end)
		if not ok or type(result) ~= "table" or result.statusCode ~= 200 then
			-- (Most often: they turned it off since. Nothing to be done.)
			print("[Remind] A reminder wasn't taken: " .. tostring(if ok and type(result) == "table" then result.statusCode else result))
		end
	end)
end

-- `got`: Roblox's package, opened.
function Remind.open(got: any)
	cloud = got
	Bases.onGone = Remind.gone
	Workspace:SetAttribute("Remind", true) -- (the button for it can show)
end

function Remind.start()
	if R.message == "" or RunService:IsStudio() then
		return
	end
	local package = ServerScriptService:FindFirstChild("OpenCloud")
	local v2 = if package then package:FindFirstChild("V2") else nil
	local module = if v2 then v2:FindFirstChild("UserNotification") else nil
	if not module then
		warn("[Remind] Config.Remind has a message, but Roblox's Open Cloud package isn't in ServerScriptService.")
		return
	end
	local ok, got = pcall(function()
		return (require :: any)(module)
	end)
	if ok and type(got) == "table" and got.createUserNotification then
		Remind.open(got)
	else
		warn("[Remind] The Open Cloud package couldn't be opened: " .. tostring(got))
	end
end

return Remind
