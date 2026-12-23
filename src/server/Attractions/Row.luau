--!strict
-- (Build 150) THE LUXE ROW: Steal a Luxe as the game its name promises (shared/LuxeRow has the rules
-- and the plan, server/Attractions/RowBuild the gallery). Everything is decided here, from what the
-- server sees: what's on a vault's plinths, its till, its lock, the runway, who carries what.
--   Every guest in the house holds a vault while they're here (the lowest free one); vaults nobody
--   holds belong to the house's rival collectors. A vault earns Gilt every second into its till,
--   wherever its owner is in the house; its owner collects at its gold pad. Saved with the guest,
--   with a share of what it earned while they were away (as the brainrots' tip jars do).
--   A vault can only be stolen from while its owner is here in the Row to defend it, and not while
--   it's locked. A thief carries the piece home (slowed); its owner tags them to take it back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Fortune = require(ReplicatedStorage.Shared.Fortune)
local AttractionList = require(ReplicatedStorage.Shared.Attractions)
local Plan = require(ReplicatedStorage.Shared.Luxe)
local LuxeRow = require(ReplicatedStorage.Shared.LuxeRow)
local LuxeBuild = require(script.Parent.LuxeBuild)
local RowBuild = require(script.Parent.RowBuild)
local Types = require(script.Parent.Types)

local Row = {}
local ID = "row"

type Item = LuxeRow.Item
type Placed = { id: string, gold: boolean?, at: number, model: Model? }
type Vault = {
	i: number,
	owner: Player?,
	rival: string?,
	items: { [number]: Placed },
	plinths: number,
	till: number,
	rate: number,
	lockUntil: number,
	shieldUntil: number,
	rivalBack: { [number]: number }, -- a rival's slot: when its taken piece is replaced
	signs: { [string]: string }, -- what each of its signs last said
}
type Carry = { from: number, owner: Player?, slot: number, item: Item, since: number, model: Model? } -- (owner: whose it was when lifted)
type OnRun = { uid: number, item: Item, born: number, model: Model? }

local now = 0
local origin = Vector3.zero
local built: RowBuild.Built? = nil
local rng = Random.new()
local vaults: { [number]: Vault } = {}
local holder: { [Player]: number } = {} -- the vault each guest holds
local carrying: { [Player]: Carry } = {}
local taggedUntil: { [Player]: number } = {}
local away: { [Player]: number } = {} -- what a vault earned while its owner was away (told once, in the Row)
local runway: { OnRun } = {}
local nextUid = 1
local nextSpawn = 0
local signTimer = 0
local attrTimer = 0
local theCtx: Types.Ctx? = nil
local stepClock = os.clock() -- when the last beat ran (the runway glides on between beats)

local function serverNow(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.time()
end

---------------------------------------------------------------------------------------------------
-- The saved page: { items = { { id, gold, s } }, plinths, till, savedAt, started }
---------------------------------------------------------------------------------------------------
local function page(ctx: Types.Ctx, player: Player): { [string]: any }?
	local data = ctx.data(player)
	if not data then
		return nil
	end
	return ctx.saved(data, ID)
end

local function save(ctx: Types.Ctx, v: Vault)
	local owner = v.owner
	if not owner then
		return
	end
	local p = page(ctx, owner)
	if not p then
		return
	end
	local list = {}
	for slot = 1, LuxeRow.PLINTHS_MAX do
		local it = v.items[slot]
		if it then
			table.insert(list, { id = it.id, gold = if it.gold then true else nil, s = slot })
		end
	end
	p.items = list
	p.plinths = v.plinths
	p.till = math.floor(v.till)
	p.savedAt = os.time()
	p.started = true
end

-- The Row's first steps, each done once ever (b: bought off the runway, c: collected the till,
-- s: stole a piece home, l: locked the vault): what the screen's checklist reads.
local FIRSTS = { "b", "c", "s", "l" }
local function firsts(ctx: Types.Ctx, player: Player): string
	local p = page(ctx, player)
	local done = if p and type(p.firsts) == "table" then p.firsts else {}
	local out = ""
	for _, k in FIRSTS do
		if done[k] == true then
			out ..= k
		end
	end
	return out
end
local function mark(ctx: Types.Ctx, player: Player, k: string)
	local p = page(ctx, player)
	if not p then
		return
	end
	if type(p.firsts) ~= "table" then
		p.firsts = {}
	end
	if p.firsts[k] ~= true then
		p.firsts[k] = true
		player:SetAttribute("RowFirsts", firsts(ctx, player))
	end
end

---------------------------------------------------------------------------------------------------
-- The pieces' models
---------------------------------------------------------------------------------------------------
local function rarityColour(rarity: string): Color3
	local r = Plan.rarityOf[rarity]
	return if r then r.colour else Color3.fromRGB(230, 230, 230)
end

-- Over each piece: its name, its grade, and what it earns (and on the runway, its price).
local function infoTag(root: BasePart, item: Item, price: number?)
	local piece = Plan.byId[item.id]
	if not piece then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "RowInfo"
	gui.Size = UDim2.new(6, 40, if price then 2.4 else 1.8, 10)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 5.2, 0)
	gui.MaxDistance = 60
	gui.LightInfluence = 0
	gui.Parent = root
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = gui
	type Line = { text: string, colour: Color3, weight: number }
	local lines: { Line } = {
		{ text = (if item.gold then "GOLD " else "") .. string.upper(piece.rarity), colour = rarityColour(piece.rarity), weight = 0.26 },
		{ text = piece.name, colour = Color3.fromRGB(255, 255, 255), weight = 0.32 },
		{ text = string.format("+%s Gilt/s", Fortune.format(LuxeRow.income(item.id, item.gold))), colour = Color3.fromRGB(150, 255, 170), weight = 0.3 },
	}
	if price then
		table.insert(lines, { text = string.format("%s Gilt", Fortune.format(price)), colour = Color3.fromRGB(255, 214, 120), weight = 0.3 })
	end
	local total = 0
	for _, l in lines do
		total += l.weight
	end
	for k, l in lines do
		local t = Instance.new("TextLabel")
		t.LayoutOrder = k
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, l.weight / total)
		t.Text = l.text
		t.TextColor3 = l.colour
		t.TextScaled = true
		t.Font = Enum.Font.GothamBold
		t.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1.5
		stroke.Color = Color3.fromRGB(8, 8, 10)
		stroke.Parent = t
	end
end

local function prompt(root: BasePart, name: string, action: string, object: string, hold: number): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.GamepadKeyCode = Enum.KeyCode.ButtonX
	p.HoldDuration = hold
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Custom
	p.Parent = root
	return p
end

-- A piece's model on a top (a plinth's, or a runway tray), without the Residence's own prompt and tag.
local function model(parent: Instance, top: BasePart, item: Item, price: number?): Model?
	local piece = Plan.byId[item.id]
	if not piece then
		return nil
	end
	local ok, m = pcall(LuxeBuild.piece, parent, top, piece, 0)
	if not ok or not m then
		return nil
	end
	local m_ = m :: Model
	for _, name in { "Take", "Grade" } do
		local d = m_:FindFirstChild(name, true)
		if d then
			d:Destroy()
		end
	end
	m_.Name = "RowPiece"
	m_:SetAttribute("Gold", if item.gold then true else nil)
	local root = m_.PrimaryPart
	if root then
		infoTag(root, item, price)
		if item.gold then
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 210, 90)
			light.Brightness = 2.2
			light.Range = 16
			light.Parent = root
		end
	end
	return m_
end

---------------------------------------------------------------------------------------------------
-- Vaults
---------------------------------------------------------------------------------------------------
local function recount(v: Vault)
	v.rate = LuxeRow.rate(v.items :: any)
end

local function partsOf(i: number): RowBuild.VaultParts?
	local b = built
	return if b then b.vaults[i] else nil
end

local function freeSlot(v: Vault): number?
	for slot = 1, v.plinths do
		if not v.items[slot] then
			return slot
		end
	end
	return nil
end

local function filled(v: Vault): number
	local n = 0
	for _ in v.items do
		n += 1
	end
	return n
end

local function holderOf(i: number): Player?
	local v = vaults[i]
	return v and v.owner
end

-- Whether its owner is here in the Row to defend it (a rival's is always "here").
local function ownerHere(ctx: Types.Ctx, v: Vault): boolean
	if v.owner then
		return ctx.inside(v.owner) == ID
	end
	return true
end

-- Locked (laser curtain), and for how long; or closed (its owner away from the Row).
local function lockState(ctx: Types.Ctx, v: Vault): (string, number)
	if v.rival then
		local locked, left = LuxeRow.rivalLocked(v.i, now)
		return if locked then "locked" else "open", left
	end
	if not v.owner then
		return "empty", 0
	end
	if not ownerHere(ctx, v) then
		return "closed", 0
	end
	if v.lockUntil > now then
		return "locked", v.lockUntil - now
	end
	return "open", 0
end

local function stealPrompts(m: Model, v: Vault, slot: number)
	local root = m.PrimaryPart
	if not root then
		return
	end
	local it = v.items[slot]
	local piece = it and Plan.byId[it.id]
	if not it or not piece then
		return
	end
	local steal = prompt(root, "Steal", "Steal", piece.name .. " · carry it to your vault", LuxeRow.STEAL_HOLD)
	local sell = prompt(root, "Sell", "Sell", string.format("%s · %s Gilt", piece.name, Fortune.format(LuxeRow.sellPrice(it.id, it.gold))), 0.6)
	sell:SetAttribute("OwnerOnly", true)
	m:SetAttribute("Vault", v.i)
	m:SetAttribute("Slot", slot)
	m:SetAttribute("Owner", if v.owner then v.owner.UserId else 0)
	local i = v.i
	steal.Triggered:Connect(function(player: Player)
		local ctx = theCtx
		if ctx then
			local r = Row.steal(ctx, player, i, slot)
			if r.ok ~= true and type(r.why) == "string" then
				ctx.notice(player, "Not that", r.why)
			end
		end
	end)
	sell.Triggered:Connect(function(player: Player)
		local ctx = theCtx
		if ctx and holder[player] == i then
			local r = Row.sell(ctx, player, slot)
			if r.ok ~= true and type(r.why) == "string" then
				ctx.notice(player, "Not that", r.why)
			end
		end
	end)
end

local function show(v: Vault, slot: number)
	local it = v.items[slot]
	local parts = partsOf(v.i)
	local b = built
	if not it or not parts or not b then
		return
	end
	if it.model then
		it.model:Destroy()
	end
	local m = model(b.pieces, parts.tops[slot], it, nil)
	it.model = m
	if m then
		stealPrompts(m, v, slot)
	end
end

local function place(v: Vault, slot: number, item: Item, fresh: boolean)
	v.items[slot] = { id = item.id, gold = item.gold, at = if fresh then now else -math.huge, model = nil }
	show(v, slot)
	recount(v)
end

local function lift(v: Vault, slot: number): Placed?
	local it = v.items[slot]
	if not it then
		return nil
	end
	if it.model then
		it.model:Destroy()
		it.model = nil
	end
	v.items[slot] = nil
	recount(v)
	return it
end

local function clearAll(v: Vault)
	for slot in v.items do
		lift(v, slot)
	end
	v.items = {}
	v.rivalBack = {}
	recount(v)
end

local function plinthsShown(v: Vault)
	local parts = partsOf(v.i)
	if not parts then
		return
	end
	local count = if v.rival then LuxeRow.RIVAL_PIECES else v.plinths
	for slot, pm in parts.plinths do
		local on = slot <= count
		-- (One not yet bought: a ghost of a plinth, unlit.)
		for _, d in pm:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = if d.Name == "Glow" then (if on then 0.4 else 1) else (if on then 0 else 0.82)
			end
		end
	end
end

local function rivalFill(v: Vault)
	for slot = 1, LuxeRow.RIVAL_PIECES do
		if not v.items[slot] then
			-- (A rival keeps finer things than the runway's first pieces: no Commons.)
			local item = LuxeRow.roll(0.55 + rng:NextNumber() * 0.45, rng:NextNumber(), rng:NextNumber())
			place(v, slot, item, false)
		end
	end
end

local function makeRival(v: Vault)
	clearAll(v)
	v.owner = nil
	v.rival = LuxeRow.Rivals[v.i] or "A rival collector"
	v.plinths = LuxeRow.RIVAL_PIECES
	v.till = 0
	v.lockUntil = 0
	v.shieldUntil = 0
	rivalFill(v)
	plinthsShown(v)
end

-- The vault's signs: its nameplate, its lock, its till and its rate (written only when they change).
local function sign(v: Vault, which: string, text: string, colour: Color3?)
	local parts = partsOf(v.i)
	if not parts or v.signs[which] == text then
		return
	end
	v.signs[which] = text
	local label: TextLabel = (parts :: any)[which]
	label.Text = text
	if colour then
		label.TextColor3 = colour
	end
end

local function signs(ctx: Types.Ctx, v: Vault)
	local parts = partsOf(v.i)
	if not parts then
		return
	end
	if v.owner then
		sign(v, "name", string.upper(v.owner.DisplayName) .. "'S VAULT")
	else
		sign(v, "name", string.upper(v.rival or "A rival collector"))
	end
	local state, left = lockState(ctx, v)
	local laserOn = state == "locked" or state == "closed"
	if state == "locked" then
		sign(v, "status", string.format("LOCKED %d:%02d", math.floor(left / 60), math.floor(left % 60)), Color3.fromRGB(255, 110, 130))
	elseif state == "closed" then
		sign(v, "status", "CLOSED · OWNER AWAY", Color3.fromRGB(200, 200, 210))
	else
		sign(v, "status", if v.rival then string.format("OPEN %d:%02d", math.floor(left / 60), math.floor(left % 60)) else "OPEN", Color3.fromRGB(140, 255, 170))
	end
	if v.signs.laser ~= tostring(laserOn) then
		v.signs.laser = tostring(laserOn)
		parts.laser.Transparency = if laserOn then 0.88 else 1
		for _, beam in parts.laser:GetChildren() do
			if beam:IsA("BasePart") then
				beam.Transparency = if laserOn then 0.05 else 1
			end
		end
	end
	if v.owner then
		sign(v, "till", Fortune.format(math.floor(v.till)) .. " GILT")
		sign(v, "rate", "+" .. Fortune.format(v.rate) .. " / s")
	else
		sign(v, "till", "")
		sign(v, "rate", "")
	end
end

-- What a guest's screen reads (attributes: they go out only when they change).
local function publish(ctx: Types.Ctx, player: Player)
	local i = holder[player]
	local v = i and vaults[i]
	if not v then
		player:SetAttribute("RowVault", nil)
		return
	end
	player:SetAttribute("RowVault", v.i)
	player:SetAttribute("RowFirsts", firsts(ctx, player))
	player:SetAttribute("RowTill", math.floor(v.till))
	player:SetAttribute("RowRate", v.rate)
	player:SetAttribute("RowPlinths", v.plinths)
	player:SetAttribute("RowFilled", filled(v))
	local state, left = lockState(ctx, v)
	player:SetAttribute("RowLock", state)
	player:SetAttribute("RowLockEnds", if state == "locked" then math.floor(serverNow() + left) else nil)
	player:SetAttribute("RowShield", if v.shieldUntil > now then math.ceil(v.shieldUntil - now) else nil)
	local c = carrying[player]
	local piece = c and Plan.byId[c.item.id]
	player:SetAttribute("RowCarry", if piece then piece.name else nil)
end

-- Takes a vault for a guest (the lowest free one; a rival's if that's all there is), with what was
-- saved in it and a share of what it earned while they were away.
local function claim(ctx: Types.Ctx, player: Player): number?
	if holder[player] then
		return holder[player]
	end
	local p = page(ctx, player)
	if not p then
		return nil
	end
	local pick: number? = nil
	for i = 1, LuxeRow.VAULTS do
		if not vaults[i].owner then
			pick = i
			break
		end
	end
	if not pick then
		return nil
	end
	local v = vaults[pick]
	clearAll(v)
	v.owner = player
	v.rival = nil
	v.signs = {}
	holder[player] = pick
	local first = p.started ~= true
	v.plinths = math.clamp(math.floor(tonumber(p.plinths) or LuxeRow.PLINTHS_START), LuxeRow.PLINTHS_START, LuxeRow.PLINTHS_MAX)
	if first then
		for k, id in LuxeRow.STARTER do
			place(v, k, { id = id }, false)
		end
	elseif type(p.items) == "table" then
		for _, e in p.items do
			if type(e) == "table" and type(e.id) == "string" and Plan.byId[e.id] then
				local slot = math.floor(tonumber(e.s) or 0)
				if slot < 1 or slot > v.plinths or v.items[slot] then
					slot = freeSlot(v) or 0
				end
				if slot >= 1 then
					place(v, slot, { id = e.id, gold = e.gold == true }, false)
				end
			end
		end
	end
	v.till = math.max(0, math.floor(tonumber(p.till) or 0))
	local savedAt = tonumber(p.savedAt)
	if savedAt and not first then
		local gone = math.clamp(os.time() - savedAt, 0, LuxeRow.OFFLINE_HOURS * 3600)
		local earned = math.floor(v.rate * LuxeRow.OFFLINE_SHARE * gone)
		if earned > 0 then
			v.till += earned
			away[player] = earned
		end
	end
	v.lockUntil = now + LuxeRow.JOIN_LOCK
	v.shieldUntil = if first then now + LuxeRow.NEWCOMER_SHIELD else 0
	plinthsShown(v)
	save(ctx, v)
	signs(ctx, v)
	publish(ctx, player)
	return pick
end

-- A guest has gone: their vault saved, and a rival's again.
local function release(ctx: Types.Ctx, player: Player)
	local i = holder[player]
	if not i then
		return
	end
	local v = vaults[i]
	save(ctx, v)
	holder[player] = nil
	away[player] = nil
	makeRival(v)
	v.signs = {}
	signs(ctx, v)
end

---------------------------------------------------------------------------------------------------
-- Carrying a stolen piece
---------------------------------------------------------------------------------------------------
local function attach(player: Player, ctx: Types.Ctx, item: Item): Model?
	local root = ctx.rootOf(player)
	local b = built
	if not root or not b then
		return nil
	end
	local ok, m = pcall(function(): Model?
		local tray = Instance.new("Part")
		tray.Size = Vector3.new(3, 0.3, 3)
		tray.Transparency = 1
		tray.CFrame = root.CFrame * CFrame.new(0, 4.2, 0)
		local mm = model(b.pieces, tray, item, nil)
		tray:Destroy()
		if not mm then
			return nil
		end
		for _, d in mm:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = false
				d.CanCollide = false
				d.CanQuery = false
				d.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = d
				weld.Part1 = root
				weld.Parent = d
			elseif d:IsA("ProximityPrompt") then
				d:Destroy()
			end
		end
		mm.Name = "Carried"
		mm.Parent = player.Character or b.pieces
		return mm
	end)
	return if ok then m else nil
end

local function dropCarry(player: Player): Carry?
	local c = carrying[player]
	if not c then
		return nil
	end
	carrying[player] = nil
	if c.model then
		c.model:Destroy()
	end
	if theCtx then
		theCtx.setSpeed(player, nil)
	end
	player:SetAttribute("RowCarry", nil)
	return c
end

-- A carried piece goes back where it came from (its slot if it's still free, else any free one).
local function giveBack(ctx: Types.Ctx, player: Player, why: string)
	local c = dropCarry(player)
	if not c then
		return
	end
	local v = vaults[c.from]
	if v.owner ~= c.owner then
		-- (The vault changed hands while it was carried: it isn't the new holder's to have.)
		publish(ctx, player)
		return
	end
	local slot = if v.items[c.slot] == nil and c.slot <= (if v.rival then LuxeRow.RIVAL_PIECES else v.plinths) then c.slot else freeSlot(v)
	if slot then
		place(v, slot, c.item, false)
		v.rivalBack[slot] = nil
	end
	if v.owner then
		save(ctx, v)
	end
	if v.owner and why == "tagged" then
		local piece = Plan.byId[c.item.id]
		ctx.send(v.owner, { op = "row", kind = "saved", piece = piece and piece.name, thief = player.DisplayName })
	end
	publish(ctx, player)
	if v.owner then
		publish(ctx, v.owner)
	end
end

---------------------------------------------------------------------------------------------------
-- What a guest does
---------------------------------------------------------------------------------------------------
local function horizontal(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function Row.buy(ctx: Types.Ctx, player: Player, uid: number): { [string]: any }
	if ctx.inside(player) ~= ID then
		return { ok = false, why = "Come into the Luxe Row first." }
	end
	local i = holder[player]
	local v = i and vaults[i]
	if not v then
		return { ok = false, why = "Every vault in this server is taken." }
	end
	local k: number? = nil
	for n, r in runway do
		if r.uid == uid then
			k = n
			break
		end
	end
	if not k then
		return { ok = false, why = "That one's gone by." }
	end
	local r = runway[k]
	local at = LuxeRow.runAt(now - r.born)
	local here = ctx.at(player, ID)
	if not at or not here or horizontal(at, here) > LuxeRow.BUY_REACH + 4 then
		return { ok = false, why = "Get closer to the runway." }
	end
	local slot = freeSlot(v)
	if not slot then
		return { ok = false, short = "Full", why = "Your vault is full: sell a piece, or add plinths." }
	end
	local price = LuxeRow.price(r.item.id, r.item.gold)
	if not ctx.spend(player, price, 0, "row_buy") then
		return { ok = false, short = "Gilt", why = string.format("That's %s Gilt.", Fortune.format(price)) }
	end
	table.remove(runway, k)
	if r.model then
		r.model:Destroy()
	end
	place(v, slot, r.item, true)
	save(ctx, v)
	local piece = Plan.byId[r.item.id]
	ctx.tally(player, "rowBought", 1)
	mark(ctx, player, "b")
	ctx.send(player, { op = "row", kind = "bought", piece = piece and piece.name, rarity = piece and piece.rarity, gold = r.item.gold, price = price, rate = LuxeRow.income(r.item.id, r.item.gold), slot = slot })
	publish(ctx, player)
	signs(ctx, v)
	return { ok = true, slot = slot, price = price }
end

function Row.steal(ctx: Types.Ctx, player: Player, i: number, slot: number): { [string]: any }
	if ctx.inside(player) ~= ID then
		return { ok = false, why = "Come into the Luxe Row first." }
	end
	local mine = holder[player]
	local home = mine and vaults[mine]
	local v = vaults[i]
	if not home or not v then
		return { ok = false, why = "You need a vault to carry it home to." }
	end
	if mine == i then
		return { ok = false, why = "That's already yours." }
	end
	if carrying[player] then
		return { ok = false, why = "Carry the one you have home first." }
	end
	if (taggedUntil[player] or -math.huge) > now then
		return { ok = false, why = "Caught: catch your breath a moment." }
	end
	if not freeSlot(home) then
		return { ok = false, short = "Full", why = "Your vault is full: sell a piece, or add plinths." }
	end
	local state = lockState(ctx, v)
	if state == "locked" then
		return { ok = false, why = "That vault is locked." }
	elseif state == "closed" or state == "empty" then
		return { ok = false, why = "Its owner is away from the Row: their vault is closed." }
	end
	if v.shieldUntil > now then
		return { ok = false, why = "That's a new guest's vault: it's safe for their first few minutes." }
	end
	local it = v.items[slot]
	if not it then
		return { ok = false, why = "Someone was quicker." }
	end
	if now - it.at < LuxeRow.FRESH_SECONDS then
		return { ok = false, why = "Just placed: give it a moment." }
	end
	local here = ctx.at(player, ID)
	local spot = LuxeRow.plinth(i, slot)
	if not here or not LuxeRow.inVault(i, here) or horizontal(here, spot) > 12 then
		return { ok = false, why = "Get closer." }
	end
	local taken = lift(v, slot) :: Placed
	local item: Item = { id = taken.id, gold = taken.gold }
	carrying[player] = { from = i, owner = v.owner, slot = slot, item = item, since = now, model = nil }
	carrying[player].model = attach(player, ctx, item)
	ctx.setSpeed(player, LuxeRow.CARRY_SPEED)
	if v.rival then
		v.rivalBack[slot] = now + LuxeRow.RIVAL_BACK
	end
	local piece = Plan.byId[item.id]
	ctx.send(player, { op = "row", kind = "lifted", piece = piece and piece.name, from = v.rival or (v.owner and v.owner.DisplayName) })
	if v.owner then
		save(ctx, v)
		ctx.send(v.owner, { op = "row", kind = "robbing", piece = piece and piece.name, thief = player.DisplayName })
		publish(ctx, v.owner)
	end
	publish(ctx, player)
	return { ok = true }
end

local function deliver(ctx: Types.Ctx, player: Player)
	local mine = holder[player]
	local home = mine and vaults[mine]
	if not home then
		return
	end
	local slot = freeSlot(home)
	if not slot then
		return
	end
	local c = dropCarry(player)
	if not c then
		return
	end
	place(home, slot, c.item, true)
	save(ctx, home)
	local from = vaults[c.from]
	local piece = Plan.byId[c.item.id]
	ctx.tally(player, "rowStolen", 1)
	mark(ctx, player, "s")
	ctx.send(player, { op = "row", kind = "stolen", piece = piece and piece.name, rarity = piece and piece.rarity, rate = LuxeRow.income(c.item.id, c.item.gold), from = from.rival or (from.owner and from.owner.DisplayName) })
	if from.owner then
		ctx.send(from.owner, { op = "row", kind = "robbed", piece = piece and piece.name, thief = player.DisplayName })
		publish(ctx, from.owner)
	end
	publish(ctx, player)
end

function Row.sell(ctx: Types.Ctx, player: Player, slot: number): { [string]: any }
	local i = holder[player]
	local v = i and vaults[i]
	if not v then
		return { ok = false, why = "You don't have a vault here." }
	end
	local it = v.items[slot]
	if not it then
		return { ok = false, why = "There's nothing on that plinth." }
	end
	local worth = LuxeRow.sellPrice(it.id, it.gold)
	lift(v, slot)
	local paid = ctx.gilt(player, worth, "row_sell")
	save(ctx, v)
	local piece = Plan.byId[it.id]
	ctx.send(player, { op = "row", kind = "sold", piece = piece and piece.name, gilt = paid })
	publish(ctx, player)
	signs(ctx, v)
	return { ok = true, gilt = paid }
end

function Row.collect(ctx: Types.Ctx, player: Player): number
	local i = holder[player]
	local v = i and vaults[i]
	if not v or v.till < 1 then
		return 0
	end
	local amount = math.floor(v.till)
	v.till -= amount
	-- (Paid in full, as the brainrots' tip jars are: what the till shows is what's paid. It fills
	-- only with time, at the vault's rate, so it can't be repeated at will.)
	local paid = ctx.prize(player, amount, "row")
	mark(ctx, player, "c")
	save(ctx, v)
	ctx.send(player, { op = "row", kind = "collected", gilt = paid })
	publish(ctx, player)
	signs(ctx, v)
	return paid
end

function Row.lock(ctx: Types.Ctx, player: Player): { [string]: any }
	local i = holder[player]
	local v = i and vaults[i]
	if not v then
		return { ok = false, why = "You don't have a vault here." }
	end
	if v.lockUntil > now then
		return { ok = false, why = "It's locked already." }
	end
	v.lockUntil = now + LuxeRow.LOCK_SECONDS
	mark(ctx, player, "l")
	ctx.send(player, { op = "row", kind = "locked", seconds = LuxeRow.LOCK_SECONDS })
	publish(ctx, player)
	signs(ctx, v)
	return { ok = true, seconds = LuxeRow.LOCK_SECONDS }
end

function Row.plinths(ctx: Types.Ctx, player: Player): { [string]: any }
	local i = holder[player]
	local v = i and vaults[i]
	if not v then
		return { ok = false, why = "You don't have a vault here." }
	end
	local price = LuxeRow.plinthPrice(v.plinths)
	if not price then
		return { ok = false, why = "Your vault has every plinth it can hold." }
	end
	if not ctx.spend(player, price, 0, "row_plinths") then
		return { ok = false, short = "Gilt", why = string.format("That's %s Gilt.", Fortune.format(price)) }
	end
	v.plinths = math.min(LuxeRow.PLINTHS_MAX, v.plinths + LuxeRow.PLINTHS_STEP)
	plinthsShown(v)
	save(ctx, v)
	ctx.send(player, { op = "row", kind = "plinths", plinths = v.plinths })
	publish(ctx, player)
	return { ok = true, plinths = v.plinths }
end

-- (From the Residence: the finest piece of a banked haul comes home to the vault, if there's room.)
function Row.receive(ctx: Types.Ctx, player: Player, id: string): boolean
	local i = holder[player]
	local v = i and vaults[i]
	if not v or not Plan.byId[id] or LuxeRow.income(id) <= 0 then
		return false
	end
	local slot = freeSlot(v)
	if not slot then
		return false
	end
	place(v, slot, { id = id }, true)
	save(ctx, v)
	publish(ctx, player)
	return true
end

---------------------------------------------------------------------------------------------------
-- The runway
---------------------------------------------------------------------------------------------------
local function runwayFrame(t: number): CFrame?
	local at = LuxeRow.runAt(t)
	if not at then
		return nil
	end
	return CFrame.new(origin + at + Vector3.new(0, 3.2, 0))
end

local function spawnPiece()
	local b = built
	local item = LuxeRow.roll(rng:NextNumber(), rng:NextNumber(), rng:NextNumber())
	local r: OnRun = { uid = nextUid, item = item, born = now, model = nil }
	nextUid += 1
	if b then
		local cf = runwayFrame(0) :: CFrame
		local tray = Instance.new("Part")
		tray.Name = "Tray"
		tray.Size = Vector3.new(3.7, 0.35, 3.7)
		tray.CFrame = cf
		tray.Anchored = true
		tray.CanCollide = false
		tray.Material = Enum.Material.Metal
		tray.Color = Color3.fromRGB(200, 160, 70)
		tray.Reflectance = 0.2
		local price = LuxeRow.price(item.id, item.gold)
		local m = model(b.runway, tray, item, price)
		if m then
			tray.Parent = m
			-- (Its pedestal, gliding with it down the carpet.)
			local column = Instance.new("Part")
			column.Name = "Pedestal"
			column.Size = Vector3.new(2.8, 2.85, 2.8)
			column.CFrame = cf * CFrame.new(0, -1.6, 0)
			column.Anchored = true
			column.CanCollide = false
			column.Material = Enum.Material.Marble
			column.Color = Color3.fromRGB(30, 29, 31)
			column.Parent = m
			m:SetAttribute("Uid", r.uid)
			m:SetAttribute("Born", serverNow())
			local root = m.PrimaryPart
			local piece = Plan.byId[item.id]
			if root and piece then
				local p = prompt(root, "Buy", "Buy", string.format("%s · %s Gilt", piece.name, Fortune.format(price)), 0)
				p.MaxActivationDistance = LuxeRow.BUY_REACH
				local uid = r.uid
				p.Triggered:Connect(function(player: Player)
					local ctx = theCtx
					if ctx then
						local res = Row.buy(ctx, player, uid)
						if res.ok ~= true and type(res.why) == "string" then
							ctx.notice(player, "Not that", res.why)
						end
					end
				end)
			end
			r.model = m
		else
			tray:Destroy()
		end
	end
	table.insert(runway, r)
end

-- Moves a model to a frame (its parts one by one where PivotTo isn't to be had).
local function pivot(m: Model, cf: CFrame)
	if pcall(function()
		m:PivotTo(cf)
	end) then
		return
	end
	local root = m.PrimaryPart
	if not root then
		return
	end
	local delta = cf * root.CFrame:Inverse()
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = delta * d.CFrame
		end
	end
end

local function moveRunway(ahead: number?)
	for k = #runway, 1, -1 do
		local r = runway[k]
		local cf = runwayFrame(now + (ahead or 0) - r.born)
		if not cf then
			if r.model then
				r.model:Destroy()
			end
			table.remove(runway, k)
		elseif r.model and r.model.Parent then
			pivot(r.model, cf)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The attraction
---------------------------------------------------------------------------------------------------
function Row.build(ctx: Types.Ctx, parent: Instance)
	theCtx = ctx
	origin = AttractionList.origin(ID)
	built = RowBuild.build(parent, origin, function(player: Player)
		if ctx.inside(player) == ID then
			ctx.sendHome(player, ID)
		end
	end, function(player: Player)
		if ctx.inside(player) == ID then
			Row.toResidence(player)
		end
	end)
	for i = 1, LuxeRow.VAULTS do
		vaults[i] = { i = i, owner = nil, rival = nil, items = {}, plinths = LuxeRow.RIVAL_PIECES, till = 0, rate = 0, lockUntil = 0, shieldUntil = 0, rivalBack = {}, signs = {} }
		makeRival(vaults[i])
		signs(ctx, vaults[i])
	end
	-- A runway already under way as the house opens.
	for k = 1, math.floor(LuxeRow.RUN_SECONDS / LuxeRow.SPAWN_EVERY) do
		spawnPiece()
		runway[#runway].born = now - k * LuxeRow.SPAWN_EVERY
	end
	nextSpawn = now + LuxeRow.SPAWN_EVERY
	moveRunway()
	-- (Smooth on everyone's screen: the runway moved every frame, not only on the house's beat.)
	pcall(function()
		RunService.Heartbeat:Connect(function()
			moveRunway(math.clamp(os.clock() - stepClock, 0, 0.25))
		end)
	end)
end

-- (Wired by server/Attractions: from the Row's east arch straight into the Residence.)
Row.toResidence = function(_player: Player) end

function Row.enter(ctx: Types.Ctx, player: Player): (CFrame?, string?)
	if not ctx.data(player) then
		return nil, "Your ledger is still being opened."
	end
	local i = claim(ctx, player)
	ctx.tally(player, "rowVisits", 1)
	if not i then
		return LuxeRow.VISITOR + Vector3.new(0, 3, 0), nil
	end
	local v = vaults[i]
	v.lockUntil = math.max(v.lockUntil, now + LuxeRow.JOIN_LOCK)
	local told = away[player]
	away[player] = nil
	task.defer(function()
		publish(ctx, player)
		signs(ctx, v)
		ctx.send(player, { op = "row", kind = "welcome", vault = i, firsts = firsts(ctx, player), away = told, till = math.floor(v.till), rate = v.rate, lock = LuxeRow.JOIN_LOCK, shield = if v.shieldUntil > now then math.ceil(v.shieldUntil - now) else nil })
	end)
	return LuxeRow.arrival(i) + Vector3.new(0, 3, 0), nil
end

function Row.leave(ctx: Types.Ctx, player: Player, why: string)
	if carrying[player] then
		giveBack(ctx, player, "left")
	end
	taggedUntil[player] = nil
	local i = holder[player]
	if i then
		save(ctx, vaults[i])
		signs(ctx, vaults[i])
	end
	if why == "gone" then
		release(ctx, player)
	elseif player.Parent then
		publish(ctx, player)
	end
end

-- A guest has arrived in the house: their vault is theirs from now on (it earns while they're anywhere).
function Row.arrived(ctx: Types.Ctx, player: Player)
	claim(ctx, player)
end

-- Pushes a guest out of a vault that isn't theirs and is shut to them.
local function pushOut(ctx: Types.Ctx, player: Player, i: number)
	local v = LuxeRow.vault(i)
	local at = origin + Vector3.new(math.clamp((ctx.at(player, ID) or Vector3.new(v.cx, 0, 0)).X, v.minX + 4, v.maxX - 4), 3, v.side * (LuxeRow.FRONT - 6))
	ctx.moved(player, 1)
	ctx.teleport(player, CFrame.lookAt(at, at - Vector3.new(0, 0, v.side)))
end

function Row.step(ctx: Types.Ctx, dt: number)
	now += dt
	stepClock = os.clock()
	-- The vaults earn.
	for _, v in vaults do
		if v.owner and v.rate > 0 then
			v.till += v.rate * dt
		end
		if v.rival then
			for slot, at in v.rivalBack do
				if now >= at and not v.items[slot] then
					v.rivalBack[slot] = nil
					local item = LuxeRow.roll(0.55 + rng:NextNumber() * 0.45, rng:NextNumber(), rng:NextNumber())
					place(v, slot, item, false)
				end
			end
		end
	end
	-- The runway.
	if now >= nextSpawn then
		nextSpawn = now + LuxeRow.SPAWN_EVERY
		spawnPiece()
	end
	moveRunway()
	-- Each guest in the Row: their pads, a shut vault, and a carried piece.
	for player, i in holder do
		if ctx.inside(player) == ID then
			local here = ctx.at(player, ID)
			if here then
				local mine = vaults[i]
				if LuxeRow.onPad(LuxeRow.collectPad(i), here) and mine.till >= 1 then
					Row.collect(ctx, player)
				end
				if LuxeRow.onPad(LuxeRow.lockPlate(i), here) and mine.lockUntil <= now then
					Row.lock(ctx, player)
				end
				local inside = LuxeRow.vaultAt(here)
				if inside and inside ~= i then
					local state = lockState(ctx, vaults[inside])
					if state == "locked" or state == "closed" then
						pushOut(ctx, player, inside)
					end
				end
				local c = carrying[player]
				if c then
					if inside == i and freeSlot(mine) then
						deliver(ctx, player)
					elseif now - c.since > 90 then
						giveBack(ctx, player, "late")
						ctx.send(player, { op = "row", kind = "dropped" })
					else
						local owner = c.owner
						if owner and vaults[c.from].owner == owner and ctx.inside(owner) == ID then
							local them = ctx.at(owner, ID)
							if them and (them - here).Magnitude <= LuxeRow.TAG_REACH then
								taggedUntil[player] = now + LuxeRow.TAGGED_SECONDS
								giveBack(ctx, player, "tagged")
								ctx.send(player, { op = "row", kind = "tagged", by = owner.DisplayName })
							end
						end
					end
				end
			end
		end
	end
	-- The signs and the screens, a few times a second.
	signTimer += dt
	if signTimer >= 0.5 then
		signTimer = 0
		for _, v in vaults do
			signs(ctx, v)
		end
	end
	attrTimer += dt
	if attrTimer >= 1 then
		attrTimer = 0
		for player in holder do
			publish(ctx, player)
		end
	end
end

function Row.state(ctx: Types.Ctx, player: Player): { [string]: any }
	local i = holder[player]
	local v = i and vaults[i]
	if not v then
		return { vault = nil }
	end
	local state, left = lockState(ctx, v)
	return { vault = i, till = math.floor(v.till), rate = v.rate, plinths = v.plinths, filled = filled(v), lock = state, lockLeft = math.ceil(left), nextPlinths = LuxeRow.plinthPrice(v.plinths) }
end

function Row.ask(ctx: Types.Ctx, player: Player, r: { [string]: unknown }): any
	if not ctx.data(player) then
		return { ok = false, why = "Your ledger is still being opened." }
	end
	local n = tonumber(r.n)
	if r.act == "buy" then
		if not n or n ~= math.floor(n) then
			return { ok = false, why = "Not that." }
		end
		return Row.buy(ctx, player, n)
	elseif r.act == "steal" then
		if not n or n ~= math.floor(n) then
			return { ok = false, why = "Not that." }
		end
		return Row.steal(ctx, player, n // 100, n % 100)
	elseif r.act == "sell" then
		if not n or n ~= math.floor(n) then
			return { ok = false, why = "Not that." }
		end
		return Row.sell(ctx, player, n)
	elseif r.act == "lock" then
		local i = holder[player]
		local here = ctx.at(player, ID)
		if not i or not here or not LuxeRow.inVault(i, here) then
			return { ok = false, why = "Lock it from inside your vault." }
		end
		return Row.lock(ctx, player)
	elseif r.act == "plinths" then
		return Row.plinths(ctx, player)
	elseif r.act == "state" then
		return Row.state(ctx, player)
	end
	return { ok = false, why = "That isn't something the house does." }
end

function Row.directory(ctx: Types.Ctx, player: Player): { [string]: any }
	local i = holder[player]
	local v = i and vaults[i]
	return { open = true, rate = if v then v.rate else 0, filled = if v then filled(v) else 0 }
end

-- (For tests.)
Row.vaults = vaults
Row.runway = runway
Row.holder = holder
Row.carrying = carrying
function Row.now(): number
	return now
end
function Row.spawnPiece()
	spawnPiece()
end
function Row.holderOf(i: number): Player?
	return holderOf(i)
end

return Row
