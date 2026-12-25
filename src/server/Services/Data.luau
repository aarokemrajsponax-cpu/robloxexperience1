--!strict
-- What the game remembers about each player, kept with ProfileStore: one server holds a player's
-- save at a time, and it's written on its own, when they leave and when the server closes. In Studio
-- without access to saving, it keeps a pretend copy, so everything still works.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local ProfileStore = require(script.Parent.Parent.Vendor.ProfileStore)

local Data = {}

export type Save = {
	money: number,
	earned: number, -- all time
	pad: number, -- waiting to be collected
	seen: number, -- when they were last here
	pets: { Economy.Owned },
	nextPet: number,
	hatching: { Economy.Hatching },
	queue: { string }, -- cocoons waiting for a nest
	levels: { speed: number, strength: number, power: number, grip: number },
	spaces: number,
	weapons: { [string]: boolean },
	weapon: string,
	abilities: { [string]: boolean },
	slots: { string }, -- the two abilities in use ("" for none)
	styles: { [string]: boolean },
	trail: string,
	aura: string,
	found: { [string]: number }, -- how many of each pet have hatched
	won: number,
	opened: number,
	rides: number,
	step: number, -- how far through the first few minutes (0: done)
	settings: { music: number, sounds: number, calm: boolean },
}

local TEMPLATE: Save = {
	money = 0,
	earned = 0,
	pad = 0,
	seen = 0,
	pets = {},
	nextPet = 1,
	hatching = {},
	queue = {},
	levels = { speed = 0, strength = 0, power = 0, grip = 0 },
	spaces = Config.Economy.spaces,
	weapons = { Bat = true },
	weapon = "Bat",
	abilities = {},
	slots = { "", "" },
	styles = {},
	trail = "",
	aura = "",
	found = {},
	won = 0,
	opened = 0,
	rides = 0,
	step = 1,
	settings = { music = 0.6, sounds = 1, calm = false },
}
Data.TEMPLATE = TEMPLATE

local store = ProfileStore.New("Players1", TEMPLATE)
local active: { [Player]: any } = {}

-- Set by Bases: a player's save has just been opened, or is about to be put away.
Data.onOpen = function(_player: Player, _save: Save) end
Data.onClose = function(_player: Player, _save: Save) end

function Data.of(player: Player): Save?
	local profile = active[player]
	return if profile and profile:IsActive() then profile.Data else nil
end

local function here(player: Player): boolean
	return table.find(Players:GetPlayers(), player) ~= nil
end

-- (Anything a save holds that the game no longer has is dropped quietly, never an error.)
local function tidy(save: Save)
	local Pets = require(ReplicatedStorage.Shared.Pets)
	for k = #save.pets, 1, -1 do
		if not Pets.byId[save.pets[k].id] then
			table.remove(save.pets, k)
		end
	end
	for k = #save.hatching, 1, -1 do
		if not Config.Rarities[save.hatching[k].rarity] then
			table.remove(save.hatching, k)
		end
	end
	for k = 1, Config.Slots do
		local name = save.slots[k]
		if not name or not Config.Abilities[name] or not save.abilities[name] then
			save.slots[k] = ""
		end
	end
	save.trail = if Config.Styles[save.trail] and save.styles[save.trail] then save.trail else ""
	save.aura = if Config.Styles[save.aura] and save.styles[save.aura] then save.aura else ""
	if not Config.Weapons[save.weapon] then
		save.weapon = "Bat"
	end
end

local function open(player: Player)
	local profile = store:StartSessionAsync(tostring(player.UserId), {
		Cancel = function()
			return not here(player)
		end,
	} :: any)
	if profile == nil then
		player:Kick("Your save couldn't be opened just now, so nothing would have been kept. Please join again.")
		return
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		active[player] = nil
		if here(player) then
			player:Kick("Your save was opened on another server. Please join again.")
		end
	end)
	if here(player) then
		tidy(profile.Data)
		active[player] = profile
		Data.onOpen(player, profile.Data)
	else
		profile:EndSession()
	end
end

local function close(player: Player)
	local profile = active[player]
	if profile then
		Data.onClose(player, profile.Data)
		active[player] = nil
		profile:EndSession()
	end
end

function Data.start()
	Players.PlayerAdded:Connect(open)
	Players.PlayerRemoving:Connect(close)
	for _, player in Players:GetPlayers() do
		task.spawn(open, player)
	end
end

return Data
