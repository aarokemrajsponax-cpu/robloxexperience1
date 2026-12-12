--!strict
-- The world's prompts (ProximityPrompts), restyled and kept tidy: one neat column of glass cards
-- just right of the guest's own figure, each with the key to press (or "Tap" on phones), the
-- action in small capitals and what it's for underneath. Tapping or clicking a card triggers it.
-- In a column on the screen rather than a card floating over each thing, two things side by
-- side (the piano and the salute beside it) never pile their cards on each other, nor on anyone's
-- name. Every card in the column is the same width, so their edges line up.
--
-- A prompt that's held (HoldDuration above 0: a lift, a terminal, a safe) says HOLD on its key,
-- fills with gold while it's held, and a tap or click on its card holds it for the guest the whole
-- way. (Until Build 77 a tap let go after a single frame, so a held prompt could never be finished
-- from its card on a phone, and every attraction's way in asked for a hold nobody could see.)

local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Caps = require(ReplicatedStorage.Shared.Caps)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Fade = require(script.Parent.Fade)
local Root = require(script.Parent.Root)
local Theme = require(script.Parent.Theme)
local Sound = require(script.Parent.Parent.Sound)
local State = require(script.Parent.Parent.State)

local Prompts = {}

-- Set by Main: other words for a prompt's action on this guest's screen (the Concierge's "Show me
-- the house" for a guest still new to the house), or nil for its own.
Prompts.actionFor = function(_prompt: ProximityPrompt): string?
	return nil
end

-- (Build 102) Other words for what a prompt names, on this guest's screen (set by Main: a Steal a
-- Luxe piece shows the exact Gilt it pays this guest), or nil for its own.
Prompts.objectFor = function(_prompt: ProximityPrompt): string?
	return nil
end

local shown: { [ProximityPrompt]: TextButton } = {}
local wires: { [ProximityPrompt]: { RBXScriptConnection } } = {}
local column: Frame? = nil
local serial = 0
-- (Build 136) Each prompt keeps the place in the column it first had, and a card whose prompt
-- blinks out for a moment (the guest edging along the boutique's shelves, at the edge of a
-- prompt's reach) waits a beat before it goes: if the prompt comes straight back, the same card
-- stays put, with no entrance played again. Until now every blink rebuilt the card at the foot of
-- the column and sprang it in, so the card under the pointer kept sliding away from it.
local order: { [ProximityPrompt]: number } = setmetatable({}, { __mode = "k" }) :: any
local leaving: { [ProximityPrompt]: number } = {}
local GRACE = 0.25
local tickets = 0

-- (Four at most at once: the nearest.)
local MOST = 4
local LEAST_W = 190
local ACTION, OBJECT = 15, 13

local function keyLabel(prompt: ProximityPrompt): string
	local kind = State.inputKind()
	if kind == "touch" then
		return "TAP"
	end
	local held = prompt.HoldDuration > 0
	local name = if kind == "gamepad" then (string.gsub(prompt.GamepadKeyCode.Name, "^Button", "")) else prompt.KeyboardKeyCode.Name
	return if held then "HOLD " .. name else name
end

-- The column: right of the middle of the screen, where the guest's figure stands, a little below
-- their name.
local function stack(): Frame
	local c = column
	if c and c.Parent then
		return c
	end
	local f = Instance.new("Frame")
	f.Name = "PromptColumn"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0, 0)
	f.Position = UDim2.new(0.5, 64, 0.5, -16)
	f.Size = UDim2.fromOffset(LEAST_W, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.Parent = Root.prompts
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 8)
	list.Parent = f
	column = f
	return f
end

-- Every card as wide as the widest of them (its key, its longer line, its margins).
local function align()
	local widest = LEAST_W
	for _, card in shown do
		widest = math.max(widest, card:GetAttribute("Wants") :: number? or LEAST_W)
	end
	widest = math.min(widest, math.max(LEAST_W, Root.size().X / 2 - 64 - 16))
	for _, card in shown do
		card.Size = UDim2.fromOffset(widest, card.Size.Y.Offset)
	end
	local c = column
	if c then
		c.Size = UDim2.fromOffset(widest, 0)
	end
end

local function build(prompt: ProximityPrompt): TextButton
	local place = order[prompt]
	if not place then
		serial += 1
		place = serial
		order[prompt] = place
	end
	local button = Instance.new("TextButton")
	button.Name = "Pill"
	button.LayoutOrder = place
	button.AutoButtonColor = false
	button.Text = ""
	-- (Build 109) Smoked obsidian glass with a fine champagne ring, a champagne key cap; a hold
	-- fills a thin line of light along its foot.
	button.BackgroundColor3 = Color3.new(1, 1, 1)
	button.BackgroundTransparency = 0.04
	button.ClipsDescendants = true
	local glass = Instance.new("UIGradient")
	glass.Rotation = 90
	glass.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 33, 40)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(13, 14, 18)),
	})
	glass.Parent = button
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Brand.Colours.gold
	stroke.Transparency = 0.5
	stroke.Parent = button

	-- (A line of champagne light drawing along the foot while the prompt is held.)
	local fill = Instance.new("Frame")
	fill.Name = "HoldFill"
	fill.BackgroundColor3 = Brand.Colours.lightGold
	fill.BackgroundTransparency = 0
	fill.BorderSizePixel = 0
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.new(0, 0, 0, 3)
	fill.ZIndex = 3
	fill.Parent = button

	local key = Instance.new("TextLabel")
	key.Name = "Key"
	key.ZIndex = 2
	key.BackgroundColor3 = Color3.new(1, 1, 1)
	key.BackgroundTransparency = 0
	key.AnchorPoint = Vector2.new(0, 0.5)
	key.Position = UDim2.new(0, 8, 0.5, 0)
	key.FontFace = Brand.Fonts.bodyBold
	key.TextSize = 14
	key.TextColor3 = Color3.fromRGB(24, 18, 8)
	key.Parent = button
	local keyCorner = Instance.new("UICorner")
	keyCorner.CornerRadius = UDim.new(0, 8)
	keyCorner.Parent = key
	local keyLeaf = Instance.new("UIGradient")
	keyLeaf.Rotation = 90
	keyLeaf.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(248, 234, 198)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 160, 92)),
	})
	keyLeaf.Parent = key

	local action = Instance.new("TextLabel")
	action.Name = "Action"
	action.ZIndex = 2
	action.BackgroundTransparency = 1
	action.FontFace = Brand.Fonts.bodyMedium
	action.TextSize = ACTION
	action.TextXAlignment = Enum.TextXAlignment.Left
	action.TextYAlignment = Enum.TextYAlignment.Center
	action.TextTruncate = Enum.TextTruncate.AtEnd
	action.TextColor3 = Color3.fromRGB(244, 238, 227)
	action.Parent = button

	local object = Instance.new("TextLabel")
	object.Name = "Object"
	object.ZIndex = 2
	object.BackgroundTransparency = 1
	object.FontFace = Brand.Fonts.body
	object.TextSize = OBJECT
	object.TextXAlignment = Enum.TextXAlignment.Left
	object.TextYAlignment = Enum.TextYAlignment.Center
	object.TextTruncate = Enum.TextTruncate.AtEnd
	object.TextColor3 = Color3.fromRGB(217, 207, 190)
	object.Parent = button

	-- The card laid out round its words: the key square (wider for "TAP"), then the words.
	local function fit()
		key.Text = keyLabel(prompt)
		action.Text = Caps(Prompts.actionFor(prompt) or prompt.ActionText)
		object.Text = Prompts.objectFor(prompt) or prompt.ObjectText
		local keyW = math.max(30, Theme.measure(key.Text, 14, Brand.Fonts.bodyBold).X + 12)
		key.Size = UDim2.fromOffset(keyW, 30)
		local left = 8 + keyW + 12
		local alone = object.Text == ""
		local high = if alone then 44 else 50
		action.Position = UDim2.fromOffset(left, if alone then 0 else 6)
		action.Size = UDim2.new(1, -(left + 12), if alone then 1 else 0, if alone then 0 else 20)
		object.Position = UDim2.fromOffset(left, 26)
		object.Size = UDim2.new(1, -(left + 12), 0, 17)
		object.Visible = not alone
		local words = math.max(Theme.measure(action.Text, ACTION, Brand.Fonts.bodyMedium).X, if alone then 0 else Theme.measure(object.Text, OBJECT, Brand.Fonts.body).X)
		button:SetAttribute("Wants", math.ceil(left + words + 16))
		button.Size = UDim2.fromOffset(button.Size.X.Offset, high)
		align()
	end
	button:SetAttribute("Wants", LEAST_W)
	button.Size = UDim2.fromOffset(LEAST_W, 50)
	-- (Let go of when the card goes: the prompt outlives it.)
	local own = wires[prompt]
	if own then
		for _, c in own do
			c:Disconnect()
		end
	end
	own = {}
	wires[prompt] = own
	table.insert(own, prompt:GetPropertyChangedSignal("ActionText"):Connect(fit))
	table.insert(own, prompt:GetPropertyChangedSignal("ObjectText"):Connect(fit))
	table.insert(own, prompt:GetPropertyChangedSignal("HoldDuration"):Connect(fit))
	table.insert(own, prompt.PromptButtonHoldBegan:Connect(function()
		fill.Size = UDim2.new(0, 0, 0, 3)
		Ease.play(fill, Ease.info(math.max(0.05, prompt.HoldDuration), Enum.EasingStyle.Linear), { Size = UDim2.new(1, 0, 0, 3) })
	end))
	table.insert(own, prompt.PromptButtonHoldEnded:Connect(function()
		Ease.play(fill, Ease.info(0.15, Enum.EasingStyle.Quad), { Size = UDim2.new(0, 0, 0, 3) })
	end))

	-- A tap or click: pressed and held for as long as the prompt asks (a moment for most), then
	-- let go. One at a time.
	local holding = false
	button.Activated:Connect(function()
		if holding then
			return
		end
		holding = true
		local need = prompt.HoldDuration
		prompt:InputHoldBegin()
		if need > 0 then
			task.wait(need + 0.08)
		else
			task.wait()
		end
		pcall(function()
			prompt:InputHoldEnd()
		end)
		holding = false
	end)
	button.Parent = stack()
	shown[prompt] = button
	fit()
	return button
end

-- Anything else that puts the world's prompts aside for a while (the piano's keyboard), by name.
local holds: { [string]: true } = {}

local function hidden(): boolean
	return Root.isOpen() or next(holds) ~= nil
end

local function refresh()
	local hide = hidden()
	ProximityPromptService.Enabled = not hide
	local c = column
	if c then
		c.Visible = not hide
	end
end

function Prompts.hold(name: string, on: boolean)
	if on then
		holds[name] = true
	else
		holds[name] = nil
	end
	refresh()
end

local function drop(prompt: ProximityPrompt)
	leaving[prompt] = nil
	local own = wires[prompt]
	if own then
		wires[prompt] = nil
		for _, c in own do
			c:Disconnect()
		end
	end
	local card = shown[prompt]
	if card then
		shown[prompt] = nil
		card:Destroy()
		align()
	end
end

function Prompts.start()
	pcall(function()
		ProximityPromptService.MaxPromptsVisible = MOST
	end)
	-- (Build 109) Every prompt in the world in the house's own style (a car's Drive and Ride along
	-- were Roblox's own, drawn over each other): set on this screen only.
	local function ours(d: Instance)
		if d:IsA("ProximityPrompt") and d.Style ~= Enum.ProximityPromptStyle.Custom then
			d.Style = Enum.ProximityPromptStyle.Custom
		end
	end
	pcall(function()
		for _, d in workspace:GetDescendants() do
			ours(d)
		end
		workspace.DescendantAdded:Connect(ours)
	end)
	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt, _inputType)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
			return
		end
		if State.seated then
			return
		end
		-- (Back within the beat it was given: the same card, still in its place, nothing replayed.)
		local still = shown[prompt]
		if leaving[prompt] and still and still.Parent then
			leaving[prompt] = nil
			refresh()
			return
		end
		drop(prompt)
		local card = build(prompt)
		refresh()
		-- (In softly, rising a few pixels into place.)
		Fade.set(card, 1)
		Fade.to(card, Ease.panel, 0)
		local lift = Instance.new("UIScale")
		lift.Scale = 0.94
		lift.Parent = card
		Ease.play(lift, Ease.info(0.24, Enum.EasingStyle.Back), { Scale = 1 })
	end)
	-- Every interaction answers with a sound the moment it's pressed (the object's own sound,
	-- where it has one, plays on top when the server answers).
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local own = prompt:GetAttribute("Sound")
		if type(own) == "string" and Sound.has(own) then
			Sound.play(own, 0.5)
		else
			Sound.ui()
		end
		local pill = shown[prompt]
		if pill then
			-- A press: the pill dips and brightens for a beat.
			local stroke = pill:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = 0
				Ease.play(stroke, Ease.info(0.35, Enum.EasingStyle.Quad), { Transparency = 0.35 })
			end
		end
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		if not shown[prompt] or not prompt.Parent then
			drop(prompt)
			return
		end
		-- (A beat's grace: see "leaving" above.)
		tickets += 1
		local mark = tickets
		leaving[prompt] = mark
		task.delay(GRACE, function()
			if leaving[prompt] == mark then
				drop(prompt)
			end
		end)
	end)
	-- While a panel is open the guest is in a menu: the prompts in the world step aside, and
	-- can't be set off behind it.
	Root.PanelsChanged:Connect(refresh)
	UserInputService.LastInputTypeChanged:Connect(function()
		for prompt, card in shown do
			local key = card:FindFirstChild("Key")
			if key and key:IsA("TextLabel") then
				key.Text = keyLabel(prompt)
			end
		end
	end)
end

function Prompts.clear()
	for prompt, card in shown do
		card:Destroy()
		shown[prompt] = nil
	end
	table.clear(leaving)
	align()
end

-- The cards showing now, for the tests.
function Prompts.cards(): { TextButton }
	local out = {}
	for _, card in shown do
		table.insert(out, card)
	end
	return out
end

return Prompts
