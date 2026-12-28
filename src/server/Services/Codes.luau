--!strict
-- Codes: what a player typed is only ever text. The server looks it up, checks it's open, that this
-- player hasn't had it, and (for one with a limit) that there are any left, then pays what its own
-- list says. Eight tries a minute, so nobody can guess their way in.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local CodeList = require(script.Parent.Parent.CodeList)
local Bases = require(script.Parent.Bases)
local Data = require(script.Parent.Data)

local Codes = {}
Codes.TRIES = 8 -- a minute

type Code = CodeList.Code
local made: { [string]: Code } = {} -- the owner's own (kept in a data store, the same on every server)
local tries: { [Player]: { at: number, n: number } } = {}
local store: DataStore? = nil
local wait_ = 1e9

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- What was typed, made plain: capitals and digits, or nil if it can't be a code.
function Codes.clean(raw: unknown): string?
	if type(raw) ~= "string" or #raw > 40 then
		return nil
	end
	local s = string.upper((string.gsub(raw, "[%s%-_]", "")))
	if #s < 3 or #s > 20 or string.find(s, "[^A-Z0-9]") then
		return nil
	end
	return s
end

local function find(code: string): Code?
	local s = Seasons.at(now())
	if code == string.upper(s.season.id) .. string.format("%02d", s.year % 100) then
		return { cocoon = s.season.cocoon }
	end
	return made[code] or CodeList[code]
end

local function open(def: Code): boolean
	local t = now()
	if def.from and t < Seasons.utc(def.from[1], def.from[2], def.from[3]) then
		return false
	elseif def.to and t >= Seasons.utc(def.to[1], def.to[2], def.to[3]) then
		return false
	elseif def.ends and t >= def.ends then
		return false
	end
	return true
end

-- One of a limited number, counted for every server at once: yes, no, or nil if it couldn't be asked.
local function take(code: string, most: number): boolean?
	local s = store
	if not s then
		return nil
	end
	local got = false
	local ok = pcall(function()
		(s :: any):UpdateAsync("used:" .. code, function(old: any): any
			local n = if type(old) == "number" then old else 0
			got = n < most
			return if got then n + 1 else nil
		end)
	end)
	return if ok then got else nil
end

local busy: { [Player]: boolean } = {}
function Codes.redeem(player: Player, raw: unknown)
	local save = Bases.saveOf(player)
	if not save or busy[player] then
		return
	end
	local function say(ok: boolean, text: string, more: { [string]: any }?)
		local e: { [string]: any } = more or {}
		e.ok, e.text = ok, text
		Bases.show(player, "code", e)
	end
	local t = os.clock()
	local was = tries[player]
	local mine: { at: number, n: number } = if was and t - was.at < 60 then was else { at = t, n = 0 }
	tries[player] = mine
	mine.n += 1
	if mine.n > Codes.TRIES then
		return say(false, "Too many tries. Wait a minute.")
	end
	local code = Codes.clean(raw)
	local def = if code then find(code) else nil
	if not code or not def then
		return say(false, "That code doesn't work.")
	elseif save.codes[code] then
		return say(false, "You've already used that one.")
	elseif not open(def) then
		return say(false, "That code has ended.")
	end
	if def.most and not Data.trying(player) then
		busy[player] = true
		local got = take(code, def.most)
		busy[player] = nil
		if got == nil then
			return say(false, "That didn't get through. Try again.")
		elseif not got then
			return say(false, "They've all gone.")
		elseif Bases.saveOf(player) ~= save or save.codes[code] then
			return
		end
	end
	save.codes[code] = math.floor(now())
	if def.money then
		Bases.pay(player, math.clamp(def.money, 0, Codes.MONEY))
	end
	local cocoon = def.cocoon
	if cocoon and Config.Rarities[cocoon] then
		Bases.give(player, cocoon)
	else
		cocoon = nil
	end
	Bases.touch(player)
	say(true, "It worked!", { money = def.money, cocoon = cocoon })
end
Codes.MONEY = 1e6 -- the most one code can pay

---------------------------------------------------------------------------------------------------
-- The owner's own codes
---------------------------------------------------------------------------------------------------
local function proper(x: any): Code?
	if type(x) ~= "table" then
		return nil
	end
	local money, cocoon, ends, most = x.money, x.cocoon, x.ends, x.most
	local def: Code = {
		money = if type(money) == "number" and money == money and money >= 1 then math.floor(math.min(money, Codes.MONEY)) else nil,
		cocoon = if type(cocoon) == "string" and Config.Rarities[cocoon] then cocoon else nil,
		ends = if type(ends) == "number" and ends == ends then ends else nil,
		most = if type(most) == "number" and most == most and most >= 1 then math.floor(math.min(most, 1e6)) else nil,
	}
	return if def.money or def.cocoon then def else nil
end

function Codes.refresh()
	local s = store
	if not s then
		return
	end
	local ok, list = pcall(function()
		return s:GetAsync("list")
	end)
	if ok then
		local new: { [string]: Code } = {}
		if type(list) == "table" then
			for code, x in list do
				local def = proper(x)
				if def and Codes.clean(code) == code then
					new[code] = def
				end
			end
		end
		made = new
	end
end

-- Makes a code (or, with nothing for it, ends one), for every server. Says what went wrong, if it did.
function Codes.set(raw: unknown, x: any): (boolean, string)
	local code = Codes.clean(raw)
	if not code then
		return false, "3 to 20 letters and numbers, please."
	end
	local def = if x == nil then nil else proper(x)
	if x ~= nil and not def then
		return false, "A code has to give something."
	elseif x == nil and not made[code] then
		return false, "There's no code " .. code .. " of yours."
	elseif x ~= nil and (CodeList[code] or find(code)) then
		return false, code .. " is taken."
	end
	local s = store
	if not s then
		return false, "Saving isn't available here."
	end
	local ok = pcall(function()
		s:UpdateAsync("list", function(old: any): any
			local list = if type(old) == "table" then old else {}
			list[code] = def :: any
			return list
		end)
	end)
	if not ok then
		return false, "Roblox couldn't save it. Try again."
	end
	made[code] = def :: any
	return true, if def then code .. " works now." else code .. " has ended."
end

-- For the owner's panel: every code that works now, and what for.
function Codes.all(): { { code: string, def: Code, own: boolean } }
	local out = {}
	local s = Seasons.at(now())
	table.insert(out, { code = string.upper(s.season.id) .. string.format("%02d", s.year % 100), def = { cocoon = s.season.cocoon } :: Code, own = false })
	for code, def in CodeList do
		if open(def) then
			table.insert(out, { code = code, def = def, own = false })
		end
	end
	for code, def in made do
		if open(def) then
			table.insert(out, { code = code, def = def, own = true })
		end
	end
	table.sort(out, function(a, b)
		return a.code < b.code
	end)
	return out
end

function Codes.step(dt: number)
	wait_ += dt
	if wait_ >= 90 then
		wait_ = 0
		task.spawn(Codes.refresh)
	end
end

function Codes.start()
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore("Codes1")
	end)
	store = if ok then s else nil
	Bases.more.code = Codes.redeem
	game:GetService("Players").PlayerRemoving:Connect(function(player: Player)
		tries[player], busy[player] = nil, nil
	end)
end

return Codes
