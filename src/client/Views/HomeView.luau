--!strict
-- Fills the bases in: pets on their stands, cocoons in their nests with the time left, and the money
-- waiting on your own pad. Only the bases near enough to see are filled, so a full server stays light.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Economy = require(ReplicatedStorage.Shared.Economy)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Short = require(ReplicatedStorage.Shared.Short)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Spare = require(script.Parent.Parent.Spare)
local Look = require(script.Parent.Parent.UI.Look)
local CocoonView = require(script.Parent.CocoonView)
local PetView = require(script.Parent.PetView)

local HomeView = {}

local NEAR, FAR = 150, 175 -- filled when this close, emptied when this far
local LIVELY = 75 -- and moving when this close

-- (`view`: nil until it's been made. They're made a bit at a time, so a full base is no freeze: client/Spare.)
type Nest = { view: CocoonView.View?, rarity: string, opens: number, of: number }
type Shown = { view: PetView.View?, uid: string, id: string, finish: string?, key: string, income: number }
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

local function unpet(p: Shown)
	if p.view then
		p.view.model:Destroy()
	end
end
local function unnest(n: Nest)
	if n.view then
		n.view.built.model:Destroy()
	end
end
local function empty(k: number)
	local home = homes[k]
	if home then
		for _, p in home.pets do
			unpet(p)
		end
		for _, n in home.nests do
			unnest(n)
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
				shown = { view = nil, uid = uid, id = id, finish = finish, key = key, income = 0 }
			end
			shown.income = Economy.petIncome({ uid = 0, id = id, level = level, finish = finish })
			home.pets[n] = shown
		end
		for _, p in spare do
			unpet(p)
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
				unnest(was)
				was = nil :: any
			end
			if not was then
				home.nests[n] = { view = nil, rarity = rarity, opens = opens, of = of }
			end
		end
		for n, was in home.nests do
			if not seen[n] then
				unnest(was)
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
	if label and label:IsA("TextLabel") and label.Text ~= text then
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
	for i = 0, Plot.COUNT - 1 do
		-- (Your own first: that's the one you're looking at.)
		local k = ((own or 1) - 1 + i) % Plot.COUNT + 1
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
			local view = p.view
			if not view then
				view = Spare.make("pet " .. k .. " " .. p.uid .. p.key, function(): PetView.View
					-- (Tall light only at the back, where it has no pet behind it to wash out.)
					return PetView.make(p.id, folder(), p.finish, { size = Pets.scale(p.finish, true), lit = n <= 6, shaft = if n > 13 then 11 else 5.5, soft = true, plain = n > 13 })
				end)
				p.view = view
			end
			if spot and view then
				local out = mine and hidden[p.uid] == true
				-- (Pets a long way off keep still.)
				if lively or not view.model:GetAttribute("Placed") or out then
					local at = frame * CFrame.new(spot) * CFrame.Angles(0, math.pi, 0)
					PetView.pose(view, if out then at * CFrame.new(0, -400, 0) else at, now, 0, if out then nil else face)
					view.model:SetAttribute("Placed", if out then nil else true)
				end
			end
		end
		for n, nest in home.nests do
			local left = nest.opens - serverNow
			local spot = Plot.Nests[n]
			local view = nest.view
			if not view then
				view = Spare.make("nest " .. k .. " " .. n .. nest.rarity .. nest.opens, function(): CocoonView.View
					return CocoonView.make(nest.rarity, folder(), 24)
				end)
				nest.view = view
			end
			if spot and view then
				local gone = mine and hidden["nest" .. n] == true
				-- The nearer it is to opening, the brighter it glows and the more it rocks.
				local close = 1 - math.clamp(left / math.max(1, nest.of), 0, 1)
				local ready = left <= 0
				local rock = if ready then math.max(0, math.sin(now * 2.4 + n)) ^ 6 * 0.14 else close ^ 3 * 0.05
				local at = frame * CFrame.new(spot + Vector3.new(0, 5.4 + (if ready then math.abs(math.sin(now * 2.4 + n)) * 0.25 else 0), 0))
				at *= CFrame.Angles(0, now * 0.35 + n, 0) * CFrame.Angles(math.sin(now * 31) * rock, 0, math.cos(now * 27) * rock)
				CocoonView.pose(view, if gone then at * CFrame.new(0, -400, 0) else at, now, 0.7 + close * 1.6)
				if lively then
					CocoonView.crack(view, if ready then 0.07 + math.sin(now * 5) * 0.03 else close ^ 2 * 0.05)
				end
			end
			board(k, n, if left <= 0 then "READY!" else Short.time(left), if left <= 0 then Palette.Lime else Palette.White)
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
