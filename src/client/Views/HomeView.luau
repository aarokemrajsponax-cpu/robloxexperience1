--!strict
-- Fills the bases in: pets on their stands, cocoons in their nests with the time left, and the money
-- waiting on your own pad. Only the bases near enough to see are filled, so a full server stays light.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Economy = require(ReplicatedStorage.Shared.Economy)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Short = require(ReplicatedStorage.Shared.Short)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Look = require(script.Parent.Parent.UI.Look)
local CocoonView = require(script.Parent.CocoonView)
local PetView = require(script.Parent.PetView)
local Shaft = require(script.Parent.Shaft)

local HomeView = {}

local NEAR, FAR = 150, 175 -- filled when this close, emptied when this far
local LIVELY = 75 -- and moving when this close

type Nest = { view: CocoonView.View, rarity: string, opens: number, of: number, light: Shaft.Shaft? }
type Shown = { view: PetView.View, uid: string, key: string, income: number }
type Home = { pets: { [number]: Shown }, nests: { [number]: Nest }, petsWas: string, nestsWas: string }
local homes: { [number]: Home } = {}
local stage: Folder? = nil
local hidden: { [string]: boolean } = {} -- what the reveal is showing instead
local dropAt = 0
local padGui: BillboardGui? = nil
local padText: TextLabel? = nil

local function folder(): Folder
	local known = stage
	if known and known.Parent then
		return known
	end
	local f = Instance.new("Folder")
	f.Name = "HomeModels"
	f.Parent = Workspace
	stage = f
	return f
end

local function split(text: string, by: string): { string }
	return if text == "" then {} else string.split(text, by)
end

-- A pillar of light stands on a nest from the moment it can be opened: so you see it from the door.
local function lit(nest: Nest, at: Vector3?)
	local light = nest.light
	if at and not light then
		light = Shaft.make(folder(), Look.bright(Look.rarity(nest.rarity)), 5, 17)
		nest.light = light
	elseif not at and light then
		light.part:Destroy()
		nest.light = nil
	end
	if at and light then
		Shaft.move(light, at)
	end
end

local function empty(k: number)
	local home = homes[k]
	if home then
		for _, p in home.pets do
			p.view.model:Destroy()
		end
		for _, n in home.nests do
			lit(n, nil)
			n.view.built.model:Destroy()
		end
		homes[k] = nil
	end
end

-- The attributes, turned into models: only what's different from last time is touched.
local function fill(k: number, data: Instance): Home
	local home: Home = homes[k] or { pets = {}, nests = {}, petsWas = "", nestsWas = "" }
	homes[k] = home
	local pets, nests = tostring(data:GetAttribute("Pets") or ""), tostring(data:GetAttribute("Nests") or "")
	if pets ~= home.petsWas then
		home.petsWas = pets
		local list = split(pets, ",")
		local spare: { [string]: Shown } = {}
		for _, p in home.pets do
			spare[p.uid] = p
		end
		home.pets = {}
		for n, text in list do
			local bits = string.split(text, ":")
			local uid, id, level = bits[1], bits[2], tonumber(bits[3]) or 1
			local finish = if bits[4] and bits[4] ~= "" then bits[4] else nil
			local shown = spare[uid]
			local key = id .. (finish or "")
			if shown and shown.key ~= key then
				-- (Fused, or something has fallen on it: it looks different now.)
				shown = nil :: any
			else
				spare[uid] = nil :: any
			end
			if not shown then
				-- (Tall light only at the back, where it has no pet behind it to wash out.)
				shown = { view = PetView.make(id, folder(), finish, { lit = n <= 6, shaft = if n > 13 then 11 else 5.5, soft = true, plain = n > 13 }), uid = uid, key = key, income = 0 }
			end
			shown.income = Economy.petIncome({ uid = 0, id = id, level = level, finish = finish })
			home.pets[n] = shown
		end
		for _, p in spare do
			p.view.model:Destroy()
		end
	end
	if nests ~= home.nestsWas then
		home.nestsWas = nests
		local seen: { [number]: boolean } = {}
		for _, text in split(nests, ",") do
			local bits = string.split(text, ":")
			local n, rarity, opens, of = tonumber(bits[1]) or 1, bits[2], tonumber(bits[3]) or 0, tonumber(bits[4]) or 1
			seen[n] = true
			local was = home.nests[n]
			if was and (was.rarity ~= rarity or was.opens ~= opens) then
				lit(was, nil)
				was.view.built.model:Destroy()
				was = nil :: any
			end
			if not was then
				home.nests[n] = { view = CocoonView.make(rarity, folder(), 24), rarity = rarity, opens = opens, of = of, light = nil }
			end
		end
		for n, was in home.nests do
			if not seen[n] then
				lit(was, nil)
				was.view.built.model:Destroy()
				home.nests[n] = nil
			end
		end
	end
	return home
end

local function board(k: number, n: number, text: string, colour: Color3)
	local lobby = Workspace:FindFirstChild("Lobby")
	local bases = lobby and lobby:FindFirstChild("Bases")
	local base = bases and bases:FindFirstChild("Base" .. k)
	local nest = base and base:FindFirstChild("Nest" .. n)
	local label = nest and nest:FindFirstChild("Time", true)
	if label and label:IsA("TextLabel") and (label.Text ~= text or label.TextColor3 ~= colour) then
		label.Text = text
		label.TextColor3 = colour
	end
end

-- Hides one thing in your own base while the reveal shows it: "nest1", or a pet by its number.
function HomeView.hide(what: string, on: boolean)
	hidden[what] = if on then true else nil :: any
end

-- Where in base `k` the pet with this number stands, facing out: nil if it isn't on a stand.
function HomeView.stand(k: number, uid: string): CFrame?
	local home = homes[k]
	if home then
		for n, p in home.pets do
			if p.uid == uid and Plot.Spots[n] then
				return Plot.frame(k) * CFrame.new(Plot.Spots[n]) * CFrame.Angles(0, math.pi, 0)
			end
		end
	end
	return nil
end

local function pad(own: number?, waiting: number?)
	if not own or not waiting then
		if padGui then
			padGui.Enabled = false
		end
		return
	end
	if not padGui or not padGui.Parent then
		local p = Instance.new("Part")
		p.Name = "PadSign"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.new(1, 1, 1)
		p.CFrame = Plot.frame(own) * CFrame.new(Plot.Pad + Vector3.new(0, 5.5, 0))
		p.Parent = folder()
		local gui = Instance.new("BillboardGui")
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Name = "Pad"
		gui.Size = UDim2.fromOffset(180, 60)
		gui.LightInfluence = 0
		gui.MaxDistance = 140
		gui.Adornee = p
		gui.Parent = p
		local title = Look.text(gui, "Title", 18, true)
		title.Text = "COLLECT"
		Look.outline(title, 2.5)
		local t = Look.text(gui, "Money", 30, true, Palette.Lime)
		t.Position = UDim2.fromOffset(0, 20)
		Look.outline(t, 3)
		padGui, padText = gui, t
	end
	if padGui and padText then
		padGui.Enabled = waiting >= 1
		padText.Text = Short.money(waiting)
	end
end

-- `own`: your base's number. `waiting`: the money on your pad. `you`: where you are, for the pets near you to
-- look up at.
function HomeView.step(now: number, serverNow: number, eye: Vector3, own: number?, waiting: number?, you: Vector3?)
	local shelf = ReplicatedStorage:FindFirstChild("Homes")
	if not shelf then
		return
	end
	pad(own, waiting)
	local face = if you then you + Vector3.new(0, 1.5, 0) else nil
	for k = 1, Plot.COUNT do
		local data = shelf:FindFirstChild("Home" .. k)
		local frame = Plot.frame(k)
		local far = (frame * Vector3.new(0, 6, -40) - eye).Magnitude
		if not data or data:GetAttribute("Owner") == nil or far > FAR or (far > NEAR and not homes[k]) then
			if homes[k] then
				empty(k)
				for n = 1, #Plot.Nests do
					board(k, n, "Empty", Palette.Lilac)
				end
			end
			continue
		end
		local home = fill(k, data)
		local mine = k == own
		local lively = far < LIVELY
		for n, p in home.pets do
			local spot = Plot.Spots[n]
			if spot then
				local out = mine and hidden[p.uid] == true
				-- (Pets a long way off keep still.)
				if lively or not p.view.model:GetAttribute("Placed") or out then
					local at = frame * CFrame.new(spot) * CFrame.Angles(0, math.pi, 0)
					PetView.pose(p.view, if out then at * CFrame.new(0, -400, 0) else at, now, 0, if out then nil else face)
					p.view.model:SetAttribute("Placed", if out then nil else true)
				end
			end
		end
		for n, nest in home.nests do
			local left = nest.opens - serverNow
			local spot = Plot.Nests[n]
			if spot then
				local gone = mine and hidden["nest" .. n] == true
				-- The nearer it is to opening, the brighter it glows and the more it rocks.
				local close = 1 - math.clamp(left / math.max(1, nest.of), 0, 1)
				local ready = left <= 0
				local rock = if ready then math.max(0, math.sin(now * 2.4 + n)) ^ 6 * 0.14 else close ^ 3 * 0.05
				local at = frame * CFrame.new(spot + Vector3.new(0, 5.4 + (if ready then math.abs(math.sin(now * 2.4 + n)) * 0.25 else 0), 0))
				at *= CFrame.Angles(0, now * 0.35 + n, 0) * CFrame.Angles(math.sin(now * 31) * rock, 0, math.cos(now * 27) * rock)
				CocoonView.pose(nest.view, if gone then at * CFrame.new(0, -400, 0) else at, now, 0.7 + close * 1.6)
				if lively then
					CocoonView.crack(nest.view, if ready then 0.07 + math.sin(now * 5) * 0.03 else close ^ 2 * 0.05)
				end
				lit(nest, if ready and lively and not gone then frame * (spot + Vector3.new(0, 2.6, 0)) else nil)
			end
			-- (How long's left, in its own kind's colour.)
			board(k, n, if left <= 0 then "READY!" else Short.time(left), if left <= 0 then Palette.Lime else Look.bright(Look.rarity(nest.rarity)))
		end
		for n = 1, #Plot.Nests do
			if not home.nests[n] then
				board(k, n, "Empty", Palette.Lilac)
			end
		end
		-- What they earn, now and then, over one of your pets.
		if mine and lively and now >= dropAt and #home.pets > 0 then
			dropAt = now + 1.4
			local n = math.random(1, #home.pets)
			local p, spot = home.pets[n], Plot.Spots[n]
			if p and spot and not hidden[p.uid] then
				Effects.word("+" .. Short.money(math.max(1, p.income)), frame * (spot + Vector3.new(0, 4.6, 0)), Palette.Lime, 20)
			end
		end
	end
end

return HomeView
