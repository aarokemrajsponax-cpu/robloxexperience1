--!strict
-- Somebody else on the island opening a fine one (Controllers/Reveal), as everybody else there sees it: a pillar
-- of light over their base, and what came out of it standing there as big as the house, for a moment. It's all
-- made here, out of what the server tells everybody anyway; and there's never more than one of them up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Plot = require(ReplicatedStorage.Shared.Plot)
local Roll = require(ReplicatedStorage.Shared.Roll)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local PetView = require(script.Parent.PetView)
local Shaft = require(script.Parent.Shaft)
local Swell = require(script.Parent.Swell)

local Afar = {}

local FINE = 34 -- as tall as a base: a Legendary, and anything finer
local AFTER = 5 -- about when it comes out for them: word of it gets here as they start
local LIFE = 3.6
local GROW, GO = 0.45, 0.5
local FAR = 520 -- (from further off than this there'd be nothing to see)

type Sight = { at: CFrame, id: string, finish: string?, high: number, due: number }
local waiting: Sight? = nil
type Giant = { sight: Sight, view: PetView.View, body: Swell.Swell, shaft: Shaft.Shaft, home: Folder, from: number, roared: boolean }
local up: Giant? = nil

-- Whose base is which (Server/Bases puts it there for all to see).
local function baseOf(who: number): number?
	local shelf = ReplicatedStorage:FindFirstChild("Homes")
	for k = 1, Plot.COUNT do
		local f = shelf and shelf:FindFirstChild("Home" .. k)
		if f and f:GetAttribute("Owner") == who then
			return k
		end
	end
	return nil
end

function Afar.tell(who: number, id: string, finish: string?, now: number)
	local pet, base = Pets.byId[id], baseOf(who)
	if not pet or not base then
		return
	end
	local high = Roll.plan(pet.rarity, id, finish).high
	if high >= FINE then
		waiting = { at = Plot.frame(base) * CFrame.new(0, 0, 11) * CFrame.Angles(0, math.pi, 0), id = id, finish = finish, high = high, due = now + AFTER }
	end
end

function Afar.clear()
	waiting = nil
	local g = up
	if g then
		up = nil
		g.home:Destroy()
	end
end

function Afar.step(now: number, eye: Vector3)
	local s = waiting
	if s and now >= s.due and not up then
		waiting = nil
		if (s.at.Position - eye).Magnitude < FAR and now - s.due < 5 then
			local home = Instance.new("Folder")
			home.Name = "Afar"
			local view = PetView.make(s.id, home, s.finish, { lit = true, plain = true })
			local shaft = Shaft.make(home, PetView.glow(s.id, s.finish), 26, 150, "strong")
			Shaft.move(shaft, (s.at * CFrame.new(0, 0, 14)).Position)
			PetView.pose(view, CFrame.new(0, -440, 0), now, 0)
			home.Parent = Workspace:FindFirstChild("HomeModels") or Workspace
			up = { sight = s, view = view, body = Swell.pet(view), shaft = shaft, home = home, from = now, roared = false }
		end
		return
	end
	local g = up
	if not g then
		return
	end
	local t = now - g.from
	if t >= LIFE then
		up = nil
		g.home:Destroy()
		return
	end
	local out = math.clamp((LIFE - t) / GO, 0, 1)
	local size = Effects.pop(math.clamp(t / GROW, 0, 1)) * out * out
	Swell.to(g.body, math.max(0.05, size * g.sight.high / (g.view.top / g.body.by)))
	PetView.pose(g.view, g.sight.at * CFrame.new(0, 0, 8), now, 0)
	if not g.roared and t >= GROW then
		g.roared = true
		local foot = (g.sight.at * CFrame.new(0, 0.6, 4)).Position
		Effects.hoop(foot, PetView.glow(g.sight.id, g.sight.finish), 80, 1)
		Sounds.play("titanRoar", { pitch = 0.95, volume = 0.6, at = foot })
	end
end

return Afar
