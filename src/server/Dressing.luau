--!strict
-- What a guest wears, and how the house shows it: the nameplate over every guest (with their
-- Mark, and their frame), the table they sit at (felt, rims and lamp in their style), and their
-- house look. Equipping is checked here; chimes, trails, card backs and flourishes are drawn on
-- the guest's own screen from what they wear.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Names = require(ReplicatedStorage.Shared.Names)
local Brand = require(ReplicatedStorage.Shared.Brand)
local Caps = require(ReplicatedStorage.Shared.Caps)
local Config = require(ReplicatedStorage.Shared.Config)
local GemList = require(ReplicatedStorage.Shared.GemShop)
local Ledger = require(ReplicatedStorage.Shared.Ledger)
local Levels = require(ReplicatedStorage.Shared.Levels)
local FortuneRules = require(ReplicatedStorage.Shared.Fortune)
local PrestigeRules = require(ReplicatedStorage.Shared.Prestige)
local Rating = require(ReplicatedStorage.Shared.Rating)
local Trophies = require(ReplicatedStorage.Shared.Trophies)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)

local Profiles = require(script.Parent.Profiles)

local Dressing = {}

local descriptions: { [Player]: HumanoidDescription } = {}
local dressed: { [Model]: Player } = {}

-- Any item id, including the Ledger's editions.
function Dressing.item(id: string): Wardrobe.Item?
	local medal = string.match(id, "^soiree:([%d%-]+):medal$")
	if medal then
		return Wardrobe.soireeMedal(medal)
	end
	return Wardrobe.get(id) or Ledger.item(id)
end

local function equippedItem(data: Profiles.Data, kind: string): Wardrobe.Item?
	local id = data.equipped[kind]
	if type(id) ~= "string" or id == "" then
		return nil
	end
	return Dressing.item(id)
end

---------------------------------------------------------------------------------------------------
-- Nameplates
---------------------------------------------------------------------------------------------------
-- A guest's Circle crest: its glyph and colour, or nil (set by Main from CircleService).
Dressing.crestOf = function(_data: Profiles.Data): (string?, Color3?)
	return nil, nil
end

function Dressing.nameplate(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not head or not head:IsA("BasePart") then
		return
	end
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local data = Profiles.get(player)
	local old = head:FindFirstChild("Nameplate")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Nameplate"
	gui.Size = UDim2.fromOffset(200, 34)
	gui.StudsOffset = Vector3.new(0, 2.4, 0)
	gui.ClipsDescendants = false
	gui.MaxDistance = 45
	gui.LightInfluence = 0
	gui.Adornee = head
	local plate = Instance.new("Frame")
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	plate.Position = UDim2.fromScale(0.5, 0.5)
	plate.Size = UDim2.new(1, 0, 1, 0)
	plate.AutomaticSize = Enum.AutomaticSize.None
	plate.BackgroundColor3 = Color3.fromRGB(12, 13, 16)
	plate.BackgroundTransparency = 0.35
	plate.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 2)
	corner.Parent = plate
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 1
	stroke.Color = Brand.Colours.deepGold
	stroke.Transparency = 0.4
	stroke.Parent = plate
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, -12, 1, 0)
	name.Position = UDim2.fromOffset(6, 0)
	name.FontFace = Brand.Fonts.bodyMedium
	name.TextScaled = true
	name.TextColor3 = Brand.Colours.bone
	name.Text = Names.of(player)
	name.Parent = plate
	-- (Build 130) An Ascended guest: the plate's edge in their level's colour, its numeral by the name.
	local ascended = player:GetAttribute("Ascension")
	if type(ascended) == "number" and ascended >= 1 then
		local Asc = require(ReplicatedStorage.Shared.Ascension)
		stroke.Color = Asc.colour(ascended)
		stroke.Thickness = 2
		stroke.Transparency = 0
		name.RichText = true
		local c = Asc.colour(ascended)
		name.Text = string.format('<font color="#%02X%02X%02X">✦%s</font> %s', math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255), Asc.numeral(ascended), (string.gsub(string.gsub(string.gsub(Names.of(player), "&", "&amp;"), "<", "&lt;"), ">", "&gt;")))
		name:SetAttribute("Ascension", ascended)
	end
	local sizeLimit = Instance.new("UITextSizeConstraint")
	sizeLimit.MaxTextSize = 18
	sizeLimit.Parent = name
	-- The guest's level, in a disc at the plate's left end, its colour by tier (bronze to ruby).
	local level = player:GetAttribute("Level")
	if type(level) == "number" then
		local disc = Instance.new("TextLabel")
		disc.Name = "Level"
		disc.AnchorPoint = Vector2.new(0, 0.5)
		disc.Position = UDim2.new(0, 3, 0.5, 0)
		disc.Size = UDim2.new(0, 28, 0, 28)
		disc.BackgroundColor3 = Color3.fromRGB(16, 14, 12)
		disc.BackgroundTransparency = 0.05
		disc.FontFace = Brand.Fonts.bodyBold
		disc.TextScaled = true
		disc.TextColor3 = Levels.colour(level)
		disc.Text = tostring(level)
		local dc = Instance.new("UICorner")
		dc.CornerRadius = UDim.new(1, 0)
		dc.Parent = disc
		local ds = Instance.new("UIStroke")
		ds.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ds.Thickness = 2
		ds.Color = Levels.colour(level)
		ds.Parent = disc
		local dp = Instance.new("UIPadding")
		dp.PaddingLeft = UDim.new(0, 4)
		dp.PaddingRight = UDim.new(0, 4)
		dp.PaddingTop = UDim.new(0, 5)
		dp.PaddingBottom = UDim.new(0, 5)
		dp.Parent = disc
		disc.Parent = plate
		name.Position = UDim2.fromOffset(34, 0)
		name.Size = UDim2.new(1, -40, 1, 0)
	end
	-- At the plate's right end, a guest's laurel of Maison Prestige: its numeral in its colour.
	local laurel = player:GetAttribute("Prestige")
	local laurelColour = if type(laurel) == "number" then PrestigeRules.colour(laurel) else nil
	if laurelColour then
		local l = PrestigeRules.get(laurel :: number) :: PrestigeRules.Level
		local chip = Instance.new("TextLabel")
		chip.Name = "Laurel"
		chip.AnchorPoint = Vector2.new(1, 0.5)
		chip.Position = UDim2.new(1, -3, 0.5, 0)
		chip.Size = UDim2.new(0, 30, 0, 22)
		chip.BackgroundColor3 = Color3.fromRGB(16, 14, 12)
		chip.BackgroundTransparency = 0.05
		chip.FontFace = Brand.Fonts.display
		chip.TextScaled = true
		chip.TextColor3 = laurelColour
		chip.Text = l.numeral
		local cc = Instance.new("UICorner")
		cc.CornerRadius = UDim.new(0, 4)
		cc.Parent = chip
		local cs = Instance.new("UIStroke")
		cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		cs.Thickness = 1.5
		cs.Color = laurelColour
		cs.Parent = chip
		local cp = Instance.new("UIPadding")
		cp.PaddingLeft = UDim.new(0, 3)
		cp.PaddingRight = UDim.new(0, 3)
		cp.PaddingTop = UDim.new(0, 3)
		cp.PaddingBottom = UDim.new(0, 3)
		cp.Parent = chip
		chip.Parent = plate
		name.Size = UDim2.new(name.Size.X.Scale, name.Size.X.Offset - 32, 1, 0)
	end
	-- Above the name: OWNER for the owner, else the title the guest wears (the Gem Shop), else
	-- their laurel's title.
	local owner = player:GetAttribute("MaisonAdmin") == true
	local title = player:GetAttribute("Title")
	if type(title) ~= "string" then
		title = player:GetAttribute("PrestigeTitle")
	end
	if owner or type(title) == "string" then
		-- (Build 96) A title from the Gem Shop stands out: its own colour, its glyph either side,
		-- a sheen of white running into that colour, a dark outline, a size up.
		local worn = if data and not owner then GemList.byId[(data :: any).gemShop and (data :: any).gemShop.title or ""] else nil
		local gemTitle = worn ~= nil and worn.kind == "title" and worn.name == title
		local line = Instance.new("TextLabel")
		line.Name = "Title"
		line.BackgroundTransparency = 1
		line.AnchorPoint = Vector2.new(0.5, 1)
		line.Position = UDim2.new(0.5, 0, 0, -1)
		line.Size = UDim2.new(1, 0, if gemTitle then 0.8 else 0.6, 0)
		line.FontFace = Brand.Fonts.bodyBold
		line.TextScaled = true
		line.TextStrokeTransparency = if gemTitle then 0.1 else 0.4
		line.TextStrokeColor3 = Color3.fromRGB(10, 8, 6)
		line.TextColor3 = if owner then Color3.fromRGB(255, 214, 90) elseif gemTitle and worn and typeof(worn.style.colour) == "Color3" then worn.style.colour else Brand.Colours.lightGold
		line.Text = if owner then "👑 OWNER 👑" elseif gemTitle and worn then worn.glyph .. " " .. Caps(title :: string) .. " " .. worn.glyph else Caps(title :: string)
		line.Parent = plate
		if gemTitle and worn and typeof(worn.style.colour) == "Color3" then
			line.TextColor3 = Color3.new(1, 1, 1)
			local g = Instance.new("UIGradient")
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, worn.style.colour),
				ColorSequenceKeypoint.new(0.5, worn.style.colour:Lerp(Color3.new(1, 1, 1), 0.65)),
				ColorSequenceKeypoint.new(1, worn.style.colour),
			})
			g.Parent = line
			gui:SetAttribute("TitleShine", true)
		end
		if owner then
			plate.BackgroundColor3 = Color3.fromRGB(26, 18, 4)
			plate.BackgroundTransparency = 0.1
			stroke.Color = Color3.fromRGB(255, 200, 80)
			stroke.Thickness = 2
			stroke.Transparency = 0
			name.TextColor3 = Color3.fromRGB(255, 230, 160)
		end
	end
	if data then
		local frame = equippedItem(data, "nameplate")
		if not frame and data.blackCard.active then
			frame = Wardrobe.get("plate_blackcard")
		end
		if not frame and data.goldKey then
			frame = Wardrobe.get("plate_goldkey")
		end
		if not frame and laurelColour and not owner then
			-- (No frame worn: the laurel's colour borders the plate.)
			stroke.Color = laurelColour
			stroke.Thickness = if (laurel :: number) >= PrestigeRules.TOP then 2.5 else 2
			stroke.Transparency = 0
		end
		if frame then
			plate.BackgroundColor3 = frame.style.fill or plate.BackgroundColor3
			plate.BackgroundTransparency = 0.1
			stroke.Color = Color3.new(1, 1, 1)
			stroke.Thickness = 2.5
			stroke.Transparency = 0
			if frame.style.line then
				name.TextColor3 = frame.style.line
			end
			-- (Build 96) A worn frame stands out: a wider plate, a thick frame in its colours
			-- (running from one to the next), a soft glow round it; a showpiece frame's sheen
			-- sweeps across it on every screen (client World/PlateShine).
			local main = typeof(frame.style.frame) == "Color3" and frame.style.frame or Brand.Colours.gold
			local second = typeof(frame.style.line) == "Color3" and frame.style.line or main
			local stops = {}
			if type(frame.style.sweep) == "table" and #frame.style.sweep >= 2 then
				for i, c in frame.style.sweep do
					table.insert(stops, ColorSequenceKeypoint.new((i - 1) / (#frame.style.sweep - 1), c))
				end
			else
				stops = { ColorSequenceKeypoint.new(0, main), ColorSequenceKeypoint.new(0.5, second), ColorSequenceKeypoint.new(1, main) }
			end
			local sg = Instance.new("UIGradient")
			sg.Name = "Sweep"
			sg.Color = ColorSequence.new(stops)
			sg.Parent = stroke
			gui.Size = UDim2.fromOffset(if frame.style.shine then 236 else 216, if frame.style.shine then 40 else 36)
			if frame.style.shine then
				stroke.Thickness = 3.5
				local glow = Instance.new("Frame")
				glow.Name = "Glow"
				glow.BackgroundTransparency = 1
				glow.AnchorPoint = Vector2.new(0.5, 0.5)
				glow.Position = UDim2.fromScale(0.5, 0.5)
				glow.Size = UDim2.new(1, 8, 1, 8)
				glow.ZIndex = 0
				local gc = Instance.new("UICorner")
				gc.CornerRadius = UDim.new(0, 6)
				gc.Parent = glow
				local gs = Instance.new("UIStroke")
				gs.Thickness = 4
				gs.Transparency = 0.55
				gs.Color = main
				gs.Parent = glow
				glow.Parent = plate
				-- The sheen: a band of light the client sweeps across the plate.
				local sheen = Instance.new("UIGradient")
				sheen.Name = "Sheen"
				sheen.Color = ColorSequence.new(Color3.new(1, 1, 1))
				sheen.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.42, 1),
					NumberSequenceKeypoint.new(0.5, 0.65),
					NumberSequenceKeypoint.new(0.58, 1),
					NumberSequenceKeypoint.new(1, 1),
				})
				sheen.Rotation = 20
				sheen.Offset = Vector2.new(-1, 0)
				local band = Instance.new("Frame")
				band.Name = "SheenBand"
				band.BackgroundColor3 = Color3.new(1, 1, 1)
				band.BackgroundTransparency = 0
				band.BorderSizePixel = 0
				band.Size = UDim2.fromScale(1, 1)
				band.ZIndex = 2
				local bc = Instance.new("UICorner")
				bc.CornerRadius = UDim.new(0, 2)
				bc.Parent = band
				sheen.Parent = band
				band.Parent = plate
				gui:SetAttribute("Shine", true)
			end
		end
		-- The Mark, as a small stamped word beside the name (after the placement evenings).
		local below = 0
		if data.duel.matches >= Config.data.Library.placementMatches and data.settings.showMark ~= "Off" then
			local mark = Instance.new("TextLabel")
			mark.BackgroundTransparency = 1
			mark.AnchorPoint = Vector2.new(0.5, 0)
			mark.Position = UDim2.new(0.5, 0, 1, 1)
			mark.Size = UDim2.new(1, 0, 0.5, 0)
			mark.FontFace = Brand.Fonts.bodyMedium
			mark.TextScaled = true
			mark.TextColor3 = Brand.Colours.gold
			mark.Text = Caps(Rating.mark(data.duel.r).label)
			mark.Parent = plate
			below += 1
		end
		-- (Build 119) The guest's wealth rank under the plate, in its colour, for everyone to see
		-- (unless they keep their Fortune private). The richest guest in the server wears the crown.
		local rankNo = player:GetAttribute("FortuneRank")
		local richest = player:GetAttribute("RichestHere") == true
		if data.settings.showFortune ~= "Off" and ((type(rankNo) == "number" and rankNo >= 2) or richest) then
			local n = if type(rankNo) == "number" then rankNo else 1
			local r = FortuneRules.Ranks[math.clamp(n, 1, #FortuneRules.Ranks)]
			local look = FortuneRules.look(n)
			local line = Instance.new("TextLabel")
			line.Name = "Rank"
			line.BackgroundTransparency = 1
			line.AnchorPoint = Vector2.new(0.5, 0)
			line.Position = UDim2.new(0.5, 0, 1 + 0.5 * below, 1 + 2 * below)
			line.Size = UDim2.new(1, 20, 0.5, 0)
			line.FontFace = Brand.Fonts.bodyBold
			line.TextScaled = true
			line.TextStrokeTransparency = 0.3
			line.TextStrokeColor3 = Color3.fromRGB(10, 8, 6)
			line.TextColor3 = if richest then Color3.fromRGB(255, 214, 90) else look.colour
			local rankText = if n >= 2 then look.glyph .. " " .. Caps(r.name) else ""
			line.Text = if richest then ("👑 RICHEST HERE" .. (if rankText ~= "" then "  ·  " .. rankText else "")) else rankText
			line.Parent = plate
			gui:SetAttribute("Rank", r.id)
		end
		if richest then
			name.Text = "👑 " .. name.Text
			gui:SetAttribute("Richest", true)
		end
		-- A gold star while the guest is the evening's benefactor (they gave the house a Salute).
		local until_ = player:GetAttribute("BenefactorUntil")
		if type(until_) == "number" and until_ > os.time() then
			local star = Instance.new("TextLabel")
			star.Name = "Benefactor"
			star.BackgroundTransparency = 1
			star.AnchorPoint = Vector2.new(0, 0.5)
			star.Position = UDim2.new(1, 2, 0.5, 0)
			star.Size = UDim2.new(0.18, 0, 1, 0)
			star.FontFace = Brand.Fonts.display
			star.TextScaled = true
			star.TextColor3 = Brand.Colours.lightGold
			star.Text = "★"
			star.Parent = plate
		end
		-- The Circle's crest at the plate's left end (each can be hidden in Settings).
		local glyph, colour = Dressing.crestOf(data)
		if glyph and data.settings.showCrest ~= "Off" then
			local crest = Instance.new("TextLabel")
			crest.Name = "Crest"
			crest.BackgroundTransparency = 1
			crest.AnchorPoint = Vector2.new(1, 0.5)
			crest.Position = UDim2.new(0, -2, 0.5, 0)
			crest.Size = UDim2.new(0.18, 0, 1, 0)
			crest.FontFace = Brand.Fonts.display
			crest.TextScaled = true
			crest.TextColor3 = colour or Brand.Colours.gold
			crest.Text = glyph
			crest.Parent = plate
		end
	end
	gui.Parent = head
end

---------------------------------------------------------------------------------------------------
-- Tables
---------------------------------------------------------------------------------------------------
local function remember(part: Instance, attr: string, value: any)
	if part:GetAttribute(attr) == nil then
		part:SetAttribute(attr, value)
	end
end

local function styleTable(model: Model, felt: Color3?, rim: Color3?, lamp: Color3?)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "Felt" and felt then
				remember(d, "HouseColour", d.Color)
				d.Color = felt
			elseif string.sub(d.Name, 1, 7) == "CaseRim" and rim then
				remember(d, "HouseColour", d.Color)
				d.Color = rim
			end
		elseif d:IsA("SpotLight") and d.Name == "TableLight" and lamp then
			remember(d, "HouseColour", d.Color)
			d.Color = lamp
		end
	end
end

-- Dresses the table a guest sits at in their table style and lamp style.
function Dressing.dressTable(model: Model, player: Player)
	local data = Profiles.get(player)
	if not data then
		return
	end
	local tableStyle = equippedItem(data, "table")
	if not tableStyle and data.goldKey then
		tableStyle = Wardrobe.get("table_goldkey")
	end
	local lampStyle = equippedItem(data, "lamp")
	dressed[model] = player
	if not tableStyle and not lampStyle then
		return
	end
	styleTable(
		model,
		if tableStyle then tableStyle.style.felt else nil,
		if tableStyle then tableStyle.style.rim else nil,
		if lampStyle then lampStyle.style.colour else nil
	)
end

-- Back to the house's own colours when the guest leaves.
function Dressing.undressTable(model: Model)
	if not dressed[model] then
		return
	end
	dressed[model] = nil
	for _, d in model:GetDescendants() do
		local c = d:GetAttribute("HouseColour")
		if typeof(c) == "Color3" then
			if d:IsA("BasePart") then
				d.Color = c
			elseif d:IsA("Light") then
				d.Color = c
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- House looks
---------------------------------------------------------------------------------------------------
function Dressing.look(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local data = Profiles.get(player)
	if not humanoid or not data then
		return
	end
	local base = descriptions[player]
	if not base then
		local ok, desc = pcall(function()
			return Players:GetHumanoidDescriptionFromUserId(math.max(1, player.UserId))
		end)
		if not ok or not desc then
			return
		end
		base = desc
		descriptions[player] = desc
	end
	-- (Build 127) The uploaded clothing of the look worn on the body, if any.
	local bodyId = Dressing.outfit(data).body
	local item = if bodyId then Dressing.item(bodyId) else nil
	local desc = base:Clone()
	if item and Wardrobe.deliverable(item) and Wardrobe.drawnOf(item) == nil then
		local look = (Config.data.Assets :: any).Looks[item.style.outfit]
		if look then
			if (look.shirt or 0) ~= 0 then
				desc.Shirt = look.shirt
			end
			if (look.pants or 0) ~= 0 then
				desc.Pants = look.pants
			end
			if (look.accessories or "") ~= "" then
				desc.HatAccessory = look.accessories
			end
		end
	end
	pcall(function()
		humanoid:ApplyDescriptionAsync(desc)
	end)
end

-- (Build 110) What everyone sees a guest wearing from the Boutique's wardrobe: their trail (a
-- streak of light behind them as they move), their aura and a drawn outfit (a crown, a chain, a
-- cape...). Each screen draws them from these attributes (client/World/Wearables, Auras).
function Dressing.wearables(player: Player)
	local data = Profiles.get(player)
	if not data then
		return
	end
	local function worn(kind: string): string?
		local item = equippedItem(data, kind)
		if item and Dressing.canWear(data, item) then
			return item.id
		end
		return nil
	end
	player:SetAttribute("WornTrail", worn("trail"))
	player:SetAttribute("WornAura", worn("aura"))
	-- (Build 127) Every piece of the outfit the house draws, head to back ("WornOutfits", by id,
	-- comma between); "WornOutfit" keeps the one put on last.
	local drawn = {}
	local outfit = Dressing.outfit(data)
	for _, slot in Wardrobe.Slots do
		local id = outfit[slot]
		local item = id and Dressing.item(id)
		if item and Dressing.canWear(data, item) and Wardrobe.drawnOf(item) ~= nil then
			table.insert(drawn, item.id)
		end
	end
	player:SetAttribute("WornOutfits", if #drawn > 0 then table.concat(drawn, ",") else nil)
	local look = equippedItem(data, "look")
	local lastOn = look ~= nil and table.find(drawn, look.id) ~= nil
	player:SetAttribute("WornOutfit", if look and lastOn then look.id elseif #drawn > 0 then drawn[#drawn] else nil)
end

-- (Build 127) The outfit worn, piece by piece: { [slot] = id }. Kept in `equipped` as
-- "look:<slot>" (an older save's single look moves into its slot the first time it's read).
function Dressing.outfit(data: Profiles.Data): { [string]: string }
	local e = data.equipped
	if e["look:migrated"] == nil then
		e["look:migrated"] = "1"
		local old = e.look
		local item = if type(old) == "string" and old ~= "" then Dressing.item(old) else nil
		if item and item.kind == "look" then
			e["look:" .. Wardrobe.slotOf(item)] = item.id
		end
	end
	local out = {}
	for _, slot in Wardrobe.Slots do
		local id = e["look:" .. slot]
		if type(id) == "string" and id ~= "" then
			out[slot] = id
		end
	end
	return out
end

-- (Build 127) Whether a piece is on now (an outfit piece in its slot, anything else as worn).
function Dressing.wearing(data: Profiles.Data, item: Wardrobe.Item): boolean
	if item.kind == "look" then
		return Dressing.outfit(data)[Wardrobe.slotOf(item)] == item.id
	end
	return data.equipped[item.kind] == item.id
end

---------------------------------------------------------------------------------------------------
-- Equipping
---------------------------------------------------------------------------------------------------
-- Whether a guest may wear an item (owned, or a Gold Key piece while they hold the key).
function Dressing.canWear(data: Profiles.Data, item: Wardrobe.Item): boolean
	if item.source == "goldKey" then
		return data.goldKey
	elseif item.source == "blackCard" and item.kind == "nameplate" then
		return data.blackCard.active
	elseif item.source == "trophy" then
		-- (Build 92: a House Trophy is had the moment the guest's own count of its feat reaches it.)
		return Trophies.earned(data, item.id)
	elseif item.source == "tour" then
		-- (Build 121) The house tour's gift.
		local f = (data :: any).flags
		return type(f) == "table" and f.tourGift ~= nil
	elseif item.source == "level" then
		-- (Build 122) A level's piece: had once the guest has reached that level.
		local L = (data :: any).level
		return type(L) == "table" and (tonumber(L.best) or 1) >= (tonumber((item :: any).level) or math.huge)
	elseif item.source == "rank" then
		-- (Build 119) A wealth rank's piece: had once the guest's Fortune has reached its rank.
		local e = (data :: any).empire
		return type(e) == "table" and (tonumber(e.rank) or 1) >= (tonumber((item :: any).rank) or math.huge)
	elseif item.source == "prestige" then
		-- (Maison Prestige's pieces come with their laurel, and stay with it.)
		local p = (data :: any).prestige
		return type(p) == "table" and (tonumber(p.level) or 0) >= (tonumber((item :: any).prestige) or math.huge)
	end
	return data.owned[item.id] == true
end

-- Wears an item (or, with an empty id, the house default for that kind). An outfit piece goes on
-- its own part of the body and keeps the rest of the outfit on (Build 127); an empty id with a
-- `slot` takes off that piece alone, and with none the whole outfit.
function Dressing.equip(player: Player, kind: string, id: string, slot: string?): boolean
	local data = Profiles.get(player)
	if not data or not Wardrobe.KindNames[kind] then
		return false
	end
	local item: Wardrobe.Item? = nil
	if id ~= "" then
		item = Dressing.item(id)
		if not item or item.kind ~= kind or not Dressing.canWear(data, item) or not Wardrobe.deliverable(item) then
			return false
		end
	end
	if kind == "look" then
		Dressing.outfit(data) -- (an older save's look into its slot first)
		if item then
			data.equipped["look:" .. Wardrobe.slotOf(item)] = item.id
		elseif slot then
			data.equipped["look:" .. slot] = nil
		else
			for _, s in Wardrobe.Slots do
				data.equipped["look:" .. s] = nil
			end
		end
		-- (What "look" holds: the piece put on last, or what's still on.)
		local rest = Dressing.outfit(data)
		local still = ""
		for _, s in Wardrobe.Slots do
			still = rest[s] or still
		end
		id = if item then item.id else still
	end
	data.equipped[kind] = id
	if kind == "nameplate" then
		Dressing.nameplate(player)
	elseif kind == "look" then
		Dressing.look(player)
	end
	if kind == "trail" or kind == "aura" or kind == "look" then
		Dressing.wearables(player)
	end
	-- A seated guest's table changes at once.
	for model, who in dressed do
		if who == player then
			Dressing.undressTable(model)
			Dressing.dressTable(model, player)
		end
	end
	return true
end

-- The table a guest is sitting at, for re-dressing after an equip.
function Dressing.seatedAt(model: Model, player: Player)
	dressed[model] = player
end

-- Dresses any table as a guest sits and undresses it as they leave (every service marks its
-- tables with the occupant's user id).
local function watchTable(model: Model)
	model:GetAttributeChangedSignal("Occupant"):Connect(function()
		local id = model:GetAttribute("Occupant")
		Dressing.undressTable(model)
		if type(id) == "number" then
			local player = Players:GetPlayerByUserId(id)
			if player then
				Dressing.dressTable(model, player)
			end
		end
	end)
end

function Dressing.start()
	local CollectionService = game:GetService("CollectionService")
	for _, m in CollectionService:GetTagged("MaisonTable") do
		if m:IsA("Model") then
			watchTable(m)
		end
	end
	local function spawned(player: Player)
		task.wait(0.5)
		if player.Parent == Players then
			Dressing.nameplate(player)
			Dressing.look(player)
			Dressing.wearables(player)
		end
	end
	local function hook(player: Player)
		player.CharacterAdded:Connect(function()
			spawned(player)
		end)
		-- The plate follows the level, the title and the owner's mark as they change.
		local pending = false
		local function redraw()
			if pending then
				return
			end
			pending = true
			task.delay(0.2, function()
				pending = false
				if player.Parent == Players then
					Dressing.nameplate(player)
				end
			end)
		end
		for _, attr in { "Level", "Title", "MaisonAdmin", "FortuneRank", "RichestHere" } do
			player:GetAttributeChangedSignal(attr):Connect(redraw)
		end
		if player.Character then
			task.spawn(spawned, player)
		end
	end
	for _, player in Players:GetPlayers() do
		hook(player)
	end
	Players.PlayerAdded:Connect(hook)
	Profiles.Loaded:Connect(function(player: Player)
		task.spawn(spawned, player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		descriptions[player] = nil
		for model, who in dressed do
			if who == player then
				Dressing.undressTable(model)
			end
		end
	end)
end

return Dressing
