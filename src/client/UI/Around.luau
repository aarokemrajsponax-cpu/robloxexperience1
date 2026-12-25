--!strict
-- Roblox's own things on the screen, moved out from under the game's. Left alone, the chat opens over
-- the money and the menus, and the list of players over PLAY.

local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local Around = {}

local OURS = 214 -- on a computer, the buttons on the right come this far below the middle
local BAR = 64 -- the box they type in, under what's been said

-- How much of its usual height the chat has room for, in the corner under those buttons.
function Around.high(screen: number, usual: number): number
	return math.clamp((screen / 2 - OURS - BAR) / math.max(1, usual), 0.3, 1)
end

local function off(kind: Enum.CoreGuiType)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(kind, false)
	end)
end

function Around.start(touch: boolean)
	-- (Wins are over people's heads and on the island's board; health has a bar of its own.)
	off(Enum.CoreGuiType.PlayerList)
	off(Enum.CoreGuiType.Health)
	off(Enum.CoreGuiType.Backpack)
	task.spawn(function()
		if touch then
			-- (No room for it to stay open: the chat button at the top brings it back.)
			for _ = 1, 10 do
				-- (Roblox may still be putting its own things up.)
				local done = pcall(function()
					StarterGui:SetCore("ChatActive", false)
				end)
				if done then
					return
				end
				task.wait(0.5)
			end
			return
		end
		local window = TextChatService:WaitForChild("ChatWindowConfiguration", 20)
		if not window or not window:IsA("ChatWindowConfiguration") then
			return
		end
		window.HorizontalAlignment = Enum.HorizontalAlignment.Right
		window.VerticalAlignment = Enum.VerticalAlignment.Bottom
		window.WidthScale = 0.8
		local usual: number? = nil
		local function fit()
			local camera = Workspace.CurrentCamera
			local now = window.AbsoluteSize.Y
			if camera and now > 0 then
				local whole = usual or now / window.HeightScale
				usual = whole
				local want = Around.high(camera.ViewportSize.Y, whole)
				if math.abs(want - window.HeightScale) > 0.02 then
					window.HeightScale = want
				end
			end
		end
		window.HeightScale = 0.5
		window:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			usual = nil
			fit()
		end)
		fit()
	end)
end

-- The chat's drawn over everything of ours, and takes the clicks: so it's away while something that
-- reaches its corner (a menu, Orin talking) is open.
local hushed = false
function Around.quiet(on: boolean)
	if hushed == on then
		return
	end
	hushed = on
	for _, name in { "ChatWindowConfiguration", "ChatInputBarConfiguration" } do
		local part = TextChatService:FindFirstChild(name) :: any
		if part then
			part.Enabled = not on
		end
	end
end

return Around
