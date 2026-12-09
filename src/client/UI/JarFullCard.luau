--!strict
-- (Build 131) The tip jar is full (server/Brainrots says so once, when it fills): a small card says
-- how much is waiting and that the squad has stopped earning until it's collected, with Collect
-- (free, right here). Once a session, if the guest hasn't the Butler and it's on sale, the card also
-- offers it at its Roblox price, said plainly: a convenience, it earns nothing the jar wouldn't.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fortune = require(ReplicatedStorage.Shared.Fortune)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local CurioState = require(script.Parent.Parent.CurioState)
local Sound = require(script.Parent.Parent.Sound)

local JarFullCard = {}

local NAME = "JarFull"
local ROBUX = utf8.char(0xE002)
local rgb = Color3.fromRGB
local offered = false

function JarFullCard.show(gilt: number, butlerPrice: number?)
	if Root.isOpen(NAME) then
		Root.close(NAME)
	end
	local offer = type(butlerPrice) == "number" and not offered
	if offer then
		offered = true
	end
	local w = Root.panelWidth(440)
	local group, content = Theme.glass(Root.panels, NAME, UDim2.fromOffset(w, 260))
	local list = Theme.list(content, 10)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	Theme.text(content, "Your tip jar", 11, "caps", { LayoutOrder = 1 })
	Theme.text(content, string.format("%s Gilt waiting", Fortune.short(gilt)), 24, "display", { LayoutOrder = 2 }).Name = "Headline"
	Theme.text(content, if offer then string.format("It's full, so your squad has stopped earning until you collect. The Butler empties it into your Gilt every minute while you play, so it never sits full. A convenience: it earns nothing more.") else "It's full, so your squad has stopped earning until you collect.", 14, "body", {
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
	-- (Three keys don't fit side by side on a phone: one under another there.)
	local stack = Root.phone() and type(butlerPrice) == "number" and offer
	local kl = Theme.list(keys, if stack then 8 else 10, not stack)
	kl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local collect = Theme.key(keys, "Collect", true, function()
		Root.close(NAME)
		task.spawn(function()
			local r = CurioState.ask({ op = "collect" })
			if type(r) == "table" and r.ok and type(r.gilt) == "number" then
				pcall(Sound.play, "coinDrop", 0.8)
				pcall(function()
					require(script.Parent.GiltBurst).fly(nil :: any, r.gilt)
				end)
				Toast.show("Tip jar", string.format("+%s Gilt", Fortune.format(r.gilt)), 3)
			elseif type(r) == "table" and r.why then
				Toast.show("Tip jar", tostring(r.why), 3)
			end
		end)
	end, if stack then 260 else 140)
	collect.Name = "Collect"
	collect.LayoutOrder = 1
	if offer then
		local k = Theme.key(keys, string.format("The Butler  ·  %s %d", ROBUX, butlerPrice :: number), false, function()
			Root.close(NAME)
			task.spawn(function()
				local r = CurioState.ask({ op = "brainrotBuy", key = "butler" })
				if type(r) == "table" and r.ok ~= true and r.why then
					Toast.show("The Butler", tostring(r.why), 3)
				end
			end)
		end, if stack then 260 else 220)
		k.Name = "Butler"
		k.LayoutOrder = 2
	end
	Theme.key(keys, "Not now", false, function()
		Root.close(NAME)
	end, if stack then 260 else 120).LayoutOrder = 3
	Theme.fitHeight(group, content)
	Root.open(NAME, group)
end

return JarFullCard
