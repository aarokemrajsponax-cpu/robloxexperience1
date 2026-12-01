--!strict
-- (Build 109) The holograms' life on this screen (server/World/Holograms builds them): a fine
-- line of light that scans slowly down each panel, and its glass breathing very faintly brighter
-- and back. Tweens only (no per-frame work), and nothing at all for a guest whose Movement
-- setting is Still.

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local State = require(script.Parent.Parent.State)

local HologramMotion = {}

local function animate(screen: Instance)
	if State.get("movement") == "Still" then
		return
	end
	local gui = screen:FindFirstChild("Display")
	local glass = gui and gui:FindFirstChild("Glass")
	if not glass or not glass:IsA("Frame") or glass:FindFirstChild("Scan") then
		return
	end
	local scan = Instance.new("Frame")
	scan.Name = "Scan"
	scan.BorderSizePixel = 0
	scan.BackgroundColor3 = Color3.fromRGB(255, 244, 220)
	scan.BackgroundTransparency = 0.55
	scan.AnchorPoint = Vector2.new(0, 0.5)
	scan.Position = UDim2.fromScale(0, -0.05)
	scan.Size = UDim2.new(1, 0, 0, 6)
	scan.ZIndex = 5
	scan.Parent = glass
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = scan
	-- (Each its own pace, so a room's holograms never scan in step.)
	local pace = 5 + (#screen:GetFullName() % 7) * 0.4
	TweenService:Create(scan, TweenInfo.new(pace, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Position = UDim2.fromScale(0, 1.05) }):Play()
	local rest = glass.BackgroundTransparency
	TweenService:Create(glass, TweenInfo.new(3.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = math.min(1, rest + 0.06) }):Play()
end

function HologramMotion.start()
	for _, screen in CollectionService:GetTagged("MaisonHologram") do
		task.spawn(animate, screen)
	end
	CollectionService:GetInstanceAddedSignal("MaisonHologram"):Connect(function(screen: Instance)
		-- (Its display arrives just after it.)
		task.delay(0.5, animate, screen)
	end)
end

return HologramMotion
