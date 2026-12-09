--!strict
-- (Build 129) A streak that broke yesterday can be kept today, once, for Gems (server/Streak): a
-- small card says how long it was, what keeping it is worth and its price, with Keep it and Let it go.
-- Shown only on the day it broke; a guest who lets it go loses nothing more than the streak.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Sound = require(script.Parent.Parent.Sound)

local StreakKeep = {}

local NAME = "StreakKeep"
local rgb = Color3.fromRGB

-- Set by Main: the Gem Shop.
StreakKeep.openGems = function() end

function StreakKeep.show(count: number, price: number)
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	local w = Root.panelWidth(460)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, 300))
	local list = Theme.list(content, 10)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "Your streak", 11, "caps", { LayoutOrder = 1 })
	Theme.text(content, string.format("Keep your %d days in a row?", count), 24, "display", { LayoutOrder = 2 }).Name = "Headline"
	local boost = math.min(30, count * 5)
	Theme.text(content, string.format("You missed a day, so it started again at one. Keep it today and it goes on at %d days, your Gilt counting %d%% more. Only today: tomorrow it's gone.", count + 1, boost), 14, "body", {
		LayoutOrder = 3,
		TextColor3 = rgb(206, 200, 190),
	}).Name = "Line"
	local keys = Instance.new("Frame")
	keys.Name = "Keys"
	keys.BackgroundTransparency = 1
	keys.AutomaticSize = Enum.AutomaticSize.Y
	keys.Size = UDim2.new(1, 0, 0, 0)
	keys.LayoutOrder = 4
	keys.Parent = content
	local kl = Theme.list(keys, 10, true)
	kl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local busy = false
	local keep = Theme.key(keys, string.format("Keep it  ·  💎 %d", price), true, function()
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok, r = pcall(function()
				return Remotes.func("EmpireAsk"):InvokeServer({ op = "streakRestore" })
			end)
			busy = false
			if ok and type(r) == "table" and r.ok == true then
				Root.close(NAME)
				Sound.shimmer()
				Toast.show(string.format("🔥 %d days in a row", tonumber(r.count) or count + 1), string.format("Kept. Your Gilt counts %d%% more today.", tonumber(r.boost) or boost), 5)
			elseif ok and type(r) == "table" and type(r.short) == "number" then
				Root.close(NAME)
				Toast.show("Your streak", tostring(r.why), 4)
				StreakKeep.openGems()
			else
				Toast.show("Your streak", if ok and type(r) == "table" and r.why then tostring(r.why) else "One moment: try again.", 3)
			end
		end)
	end, 220)
	keep.Name = "Keep"
	keep.LayoutOrder = 1
	Theme.key(keys, "Let it go", false, function()
		Root.close(NAME)
	end, 140).LayoutOrder = 2
	Theme.fitHeight(group, content)
	Root.open(NAME, group)
end

return StreakKeep
