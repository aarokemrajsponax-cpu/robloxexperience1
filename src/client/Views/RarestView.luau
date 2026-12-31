--!strict
-- What's on the big stand at the back of the plaza: the rarest pet anybody on this server has out, several times
-- its size, turning in the light, and on the sign its name and whose it is. Every screen works it out from what
-- the bases show, so they all agree and nothing's sent for it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Short = require(ReplicatedStorage.Shared.Short)
local Look = require(script.Parent.Parent.UI.Look)
local Spare = require(script.Parent.Parent.Spare)
local PetView = require(script.Parent.PetView)

local RarestView = {}

export type Best = { k: number, owner: number, whose: string, id: string, finish: string?, no: number?, worth: number }

local FAR = 330 -- further off than this there's nothing on it
local LOOK = 0.7 -- how often it's worked out

-- Set by Home: this player has just taken the stand from somebody else.
RarestView.onYours = function(_best: Best) end

local view: PetView.View? = nil
local shown, key = nil :: Best?, ""
local lookAt = 0

-- The rarest kind; then what earns most; then the lowest number.
local function finer(a: Best, b: Best?): boolean
	if not b then
		return true
	end
	local x, y = Config.Rarities[Pets.byId[a.id].rarity].order, Config.Rarities[Pets.byId[b.id].rarity].order
	if x ~= y then
		return x > y
	elseif a.worth ~= b.worth then
		return a.worth > b.worth
	end
	return (a.no or math.huge) < (b.no or math.huge)
end

-- The one, out of everything the bases show; and how many bases have anything to show.
function RarestView.best(homes: Instance?): (Best?, number)
	local best: Best?, some = nil, 0
	for k = 1, Plot.COUNT do
		local data = homes and homes:FindFirstChild("Home" .. k)
		local owner = data and data:GetAttribute("Owner")
		local pets = if data then tostring(data:GetAttribute("Pets") or "") else ""
		if data and type(owner) == "number" and pets ~= "" then
			some += 1
			for _, text in string.split(pets, ",") do
				local bits = string.split(text, ":")
				local id, coat = bits[2], if bits[4] and bits[4] ~= "" then bits[4] else nil
				if Pets.byId[id] then
					local one: Best = { k = k, owner = owner, whose = tostring(data:GetAttribute("OwnerName") or ""), id = id, finish = coat, no = tonumber(bits[5]), worth = Economy.petIncome({ uid = 0, id = id, level = 1, finish = coat }) }
					best = if finer(one, best) then one else best
				end
			end
		end
	end
	return best, some
end

local function word(name: string, text: string, colour: Color3?)
	local lobby = Workspace:FindFirstChild("Lobby")
	local stand = lobby and lobby:FindFirstChild("Rarest")
	local board = stand and stand:FindFirstChild("Board")
	local label = board and board:FindFirstChild(name, true)
	if label and label:IsA("TextLabel") then
		label.Text = text
		label.TextColor3 = colour or label.TextColor3
	end
end

local function clear()
	if view then
		view.model:Destroy()
		view = nil
	end
end

-- `own`: this player's base.
function RarestView.step(now: number, eye: Vector3, own: number?)
	if now - lookAt > LOOK or now < lookAt then
		lookAt = now
		local best, some = RarestView.best(ReplicatedStorage:FindFirstChild("Homes"))
		local is = if best then string.format("%d|%s|%s|%s", best.owner, best.id, best.finish or "", tostring(best.no or "")) else ""
		if is ~= key then
			local was = shown
			if not (was and best and was.owner == best.owner and was.id == best.id and was.finish == best.finish) then
				clear()
			end
			key, shown = is, best
			local pet = if best then Pets.byId[best.id] else nil
			word("Pet", if best and pet then Pets.title(best.id, best.finish) .. (if best.no then " #" .. Short.exact(best.no) else "") else "Could be yours", if pet then Look.bright(Look.rarity(pet.rarity)) else Look.WHITE)
			word("Whose", if best then (if best.k == own then "It's yours!" else best.whose .. "'s") else "")
			-- (Only when it's taken from somebody, not for being the only one here.)
			if best and was and best.k == own and was.owner ~= best.owner and some > 1 then
				RarestView.onYours(best)
			end
		end
	end
	local R = Plot.Rarest
	local at = Plot.around(R.turn, R.far) * CFrame.new(0, R.high + 0.1, 0) * CFrame.Angles(0, math.pi, 0)
	local best = shown
	if not best or (at.Position - eye).Magnitude > FAR then
		clear()
		return
	end
	local v = view
	if not v then
		v = Spare.make("rarest " .. key, function(): PetView.View
			local folder = Workspace:FindFirstChild("BigStand") or Instance.new("Folder")
			folder.Name = "BigStand"
			folder.Parent = Workspace
			return PetView.make(best.id, folder, best.finish, { lit = true, shaft = 26, soft = true, size = R.size })
		end)
		view = v
	end
	if v then
		PetView.pose(v, at * CFrame.Angles(0, math.sin(now * 0.45) * 0.6, 0), now, 0)
	end
end

-- (Away from the island there's nothing to draw.)
function RarestView.stop()
	clear()
end

return RarestView
