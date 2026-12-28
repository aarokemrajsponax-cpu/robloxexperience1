--!strict
-- Anyone knocked out is wound up in silk until they're back: a wobbling white cocoon with two eyes
-- looking out of it. Not until the blow has been seen to land.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Ragdoll = require(script.Parent.Ragdoll)
local Rig = require(script.Parent.Rig)

local WrapView = {}
local wraps: { [Model]: { model: Model, root: BasePart, seed: number, born: number } } = {}
local since: { [Model]: number } = {}
local BEAT = 0.84 -- (off their feet, and down)
local UP = 0.4 -- and then it rolls upright, a little too far, and back

local function build(): (Model, BasePart)
	local m = Kit.model(nil, "Wrap")
	local at = CFrame.new()
	local core = Kit.egg(m, "Core", Vector3.new(3.6, 6.2, 3.6), at, Palette.Cream)
	for k, y in { -2, -1.1, -0.2, 1.5, 2.2 } do
		local r = 3.9 * math.sqrt(math.max(0.1, 1 - (y / 3.3) ^ 2))
		Kit.egg(m, "Silk", Vector3.new(r, 1.1, r), at * CFrame.new(0, y, 0) * CFrame.Angles(0, k, math.rad(if k % 2 == 0 then 12 else -12)), if k % 2 == 0 then Palette.White else Palette.Cloud)
	end
	for _, s in { -1, 1 } do
		Kit.egg(m, "Eye", Vector3.new(0.5, 0.72, 0.3), at * CFrame.new(s * 0.52, 0.72, -1.72), Palette.Ink)
		Kit.egg(m, "Glint", Vector3.new(0.18, 0.22, 0.16), at * CFrame.new(s * 0.52 + 0.1, 0.9, -1.86), Palette.White, { material = Enum.Material.Neon })
	end
	return m, core
end

function WrapView.step(now: number, fighters: { Model })
	for character, w in wraps do
		if not character.Parent or character:GetAttribute("Out") ~= true then
			w.model:Destroy()
			wraps[character] = nil
		end
	end
	for character in since do
		if not character.Parent or character:GetAttribute("Out") ~= true then
			since[character] = nil
		end
	end
	for _, character in fighters do
		local root = character:FindFirstChild("HumanoidRootPart")
		if character:GetAttribute("Out") == true and root and root:IsA("BasePart") then
			local w = wraps[character]
			local from = since[character] or now
			since[character] = from
			if not w then
				if now - from < BEAT or Ragdoll.on(character) then
					continue
				end
				Effects.sparkle(root.CFrame.Position, Palette.White, 18, 14, 0.5)
				local model, core = build()
				Rig.bind(model, core, nil)
				model.Parent = Workspace
				w = { model = model, root = core, seed = math.random() * 6, born = now }
				wraps[character] = w
			end
			local t = (now + w.seed) * 5
			local x = math.min(1, (now - w.born) / UP)
			local lying = (1 - x) ^ 2 * math.cos(x * 5)
			w.root.CFrame = root.CFrame * CFrame.new(0, 0.2 + math.abs(math.sin(t)) * 0.35 * x - 1.4 * math.max(0, lying), 0) * CFrame.Angles(lying * 1.3, 0, math.sin(t) * 0.14)
		end
	end
end

return WrapView
