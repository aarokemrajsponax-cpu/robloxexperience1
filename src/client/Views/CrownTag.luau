--!strict
-- A crown and the word OWNER over the owner's head, on the island. The server says who that is (the
-- player attribute "Owner"), and hides it while they're invisible.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Hud = require(script.Parent.Parent.UI.Hud)
local Look = require(script.Parent.Parent.UI.Look)

local CrownTag = {}
local wait_ = 0

function CrownTag.step(dt: number)
	wait_ += dt
	if wait_ < 0.5 then
		return
	end
	wait_ = 0
	for _, player in Players:GetPlayers() do
		local head = player.Character and player.Character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local tag = head:FindFirstChild("CrownTag")
			local on = player:GetAttribute("Owner") ~= nil and player:GetAttribute("Hidden") ~= true and player:GetAttribute("Place") == "home"
			if on and not tag then
				local g = Instance.new("BillboardGui")
				g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
				g.Name = "CrownTag"
				g.Size = UDim2.fromScale(4.4, 2.6)
				g.StudsOffsetWorldSpace = Vector3.new(0, 3.3, 0)
				g.LightInfluence = 0
				g.MaxDistance = 90
				g.Adornee = head
				g.Parent = head
				local box = Look.box(g, "Crown", UDim2.fromScale(0.42, 0.7), UDim2.fromScale(0.29, 0))
				Hud.icon(box, "Crown")
				local t = Look.text(g, "Word", 20, true, Palette.Yellow)
				t.TextScaled = true
				t.Text = "OWNER"
				t.Position = UDim2.fromScale(0, 0.68)
				t.Size = UDim2.fromScale(1, 0.32)
				Look.outline(t, 2)
			elseif tag and not on then
				tag:Destroy()
			end
		end
	end
end

return CrownTag
