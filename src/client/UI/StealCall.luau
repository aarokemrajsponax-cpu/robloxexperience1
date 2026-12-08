--!strict
-- (Build 112) A steal, called out. While a guest holds a piece's Take prompt in Steal a Luxe, at the
-- foot of the screen (just above the lift card) the screen shouts YOU'RE STEALING and the piece's
-- name, in letters that shake. Which letters, what colours, how big and how hard they shake go with
-- the piece's grade and its worth: a pocket watch is plain white and barely trembles; a Rare is
-- blue comic capitals; an Epic purple and pink, wobbling; a Legendary fat gold letters, shaking
-- hard; an Exclusive cyan, split into red and blue ghosts like a broken screen; a Limited every
-- colour at once, glitching apart, the whole line jolting. The harder the hold has gone on, the
-- harder it shakes.
--
-- A short glitch sounds as the hold starts. When the server says the piece is lifted: a heavier
-- glitch, the line flashes STOLEN!, and a man's voice says the piece's name (Roblox's
-- text-to-speech, AudioTextToSpeech, set in Config.StealVoice; where the device or Roblox can't
-- give it, nothing is said and the rest goes on). Let go early and the line falls away.
-- Nothing on it is a button. Still (the Movement setting): no shaking or jolts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Brand = require(ReplicatedStorage.Shared.Brand)
local Config = require(ReplicatedStorage.Shared.Config)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Plan = require(ReplicatedStorage.Shared.Luxe)
local Root = require(script.Parent.Root)
local Sound = require(script.Parent.Parent.Sound)

local StealCall = {}

local rgb = Color3.fromRGB
local function family(name: string, weight: Enum.FontWeight?): Font
	return Font.new("rbxasset://fonts/families/" .. name .. ".json", weight or Enum.FontWeight.Regular)
end

export type Style = {
	heat: number,
	font: Font,
	size: number,
	colours: { Color3 },
	shake: number,
	wobble: number,
	ghosts: boolean,
	rainbow: boolean,
	jolts: boolean,
	pulse: number,
	glitch: number,
}

-- How a steal looks, from the piece's grade (1 Common to 7 Limited) and its worth in Gilt.
function StealCall.style(order: number, worth: number): Style
	local heat = order + math.clamp((math.log10(math.max(worth, 1)) - 2.5) * 0.8, 0, 2)
	local s: Style = {
		heat = heat,
		font = Brand.Fonts.heavy,
		size = 34,
		colours = { rgb(255, 255, 255), rgb(205, 205, 215) },
		shake = 1,
		wobble = 0,
		ghosts = false,
		rainbow = false,
		jolts = false,
		pulse = 0,
		glitch = 0.8,
	}
	if order >= 7 then
		s.font = family("Bangers")
		s.size = 66
		s.colours = { rgb(255, 72, 96), rgb(255, 220, 90), rgb(90, 255, 200), rgb(120, 160, 255), rgb(230, 110, 255) }
		s.shake, s.wobble, s.ghosts, s.rainbow, s.jolts, s.pulse, s.glitch = 7, 6, true, true, true, 0.08, 3
	elseif order >= 6 then
		s.font = family("Michroma")
		s.size = 54
		s.colours = { rgb(110, 255, 225), rgb(60, 170, 255) }
		s.shake, s.wobble, s.ghosts, s.jolts, s.pulse, s.glitch = 5.5, 3, true, true, 0.06, 2.6
	elseif order >= 5 then
		s.font = family("LuckiestGuy")
		s.size = 56
		s.colours = { rgb(255, 236, 150), rgb(255, 190, 60), rgb(220, 130, 30) }
		s.shake, s.wobble, s.pulse, s.glitch = 4.5, 4, 0.06, 2.2
	elseif order >= 4 then
		s.font = family("LuckiestGuy")
		s.size = 48
		s.colours = { rgb(230, 150, 255), rgb(255, 110, 200) }
		s.shake, s.wobble, s.pulse, s.glitch = 3.2, 3, 0.04, 1.7
	elseif order >= 3 then
		s.font = family("Bangers")
		s.size = 44
		s.colours = { rgb(150, 205, 255), rgb(70, 140, 255) }
		s.shake, s.wobble, s.glitch = 2.2, 1.5, 1.3
	elseif order >= 2 then
		s.size = 36
		s.colours = { rgb(170, 240, 180), rgb(100, 200, 125) }
		s.shake, s.glitch = 1.5, 1
	end
	-- (A piece worth far more than its grade usually is: a touch more of everything.)
	local extra = heat - order
	s.shake *= 1 + extra * 0.25
	s.size = math.floor(s.size * (1 + extra * 0.06))
	return s
end

type Call = {
	holder: Frame,
	kicker: TextLabel,
	name: TextLabel,
	ghosts: { TextLabel },
	gradient: UIGradient,
	scale: UIScale,
	style: Style,
	began: number,
	hold: number,
	stolen: number?,
	home: UDim2,
	conn: RBXScriptConnection?,
}
local current: Call? = nil

local function label(parent: Instance, name: string, font: Font, size: number, colour: Color3, z: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.FontFace = font
	l.TextColor3 = colour
	l.TextSize = size
	l.TextScaled = true
	l.TextWrapped = false
	l.ZIndex = z
	l.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.MinTextSize = math.max(12, math.floor(size * 0.45))
	limit.Parent = l
	return l
end

local function clear(c: Call, fade: number)
	if current == c then
		current = nil
	end
	local h = c.holder
	for _, d in h:GetDescendants() do
		if d:IsA("TextLabel") then
			Ease.play(d, Ease.info(fade), { TextTransparency = 1 })
		elseif d:IsA("UIStroke") then
			Ease.play(d, Ease.info(fade), { Transparency = 1 })
		end
	end
	Ease.play(h, Ease.info(fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = c.home + UDim2.fromOffset(0, 26) })
	task.delay(fade + 0.05, function()
		if c.conn then
			c.conn:Disconnect()
		end
		h:Destroy()
	end)
end

-- The hold has begun on `piece` (`hold` seconds long).
function StealCall.begin(piece: Plan.Piece, hold: number)
	if current then
		clear(current :: Call, 0.1)
	end
	local grade = Plan.rarityOf[piece.rarity]
	local style = StealCall.style(if grade then grade.order else 1, piece.worth)
	local still = Ease.motionScale < 0.3
	local size = Root.size()
	local holder = Instance.new("Frame")
	holder.Name = "StealCall"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 1)
	local home = UDim2.new(0.5, 0, 1, -(Root.bottomClear() + 76 + 86 + 10))
	holder.Position = home + UDim2.fromOffset(0, 30)
	holder.Size = UDim2.fromOffset(math.min(820, size.X - 24), 30 + style.size + 18)
	holder.ZIndex = 30
	holder.Parent = Root.hud
	local kicker = label(holder, "Kicker", Brand.Fonts.heavy, if style.heat >= 5 then 26 else 22, Color3.new(1, 1, 1), 33)
	kicker.Text = "YOU'RE STEALING"
	kicker.AnchorPoint = Vector2.new(0.5, 0)
	kicker.Position = UDim2.fromScale(0.5, 0)
	kicker.Size = UDim2.new(1, 0, 0, 30)
	local kickEdge = Instance.new("UIStroke")
	kickEdge.Color = Color3.new(0, 0, 0)
	kickEdge.Thickness = 2.5
	kickEdge.Parent = kicker
	local nameColour = style.colours[1]
	-- (The red and blue ghosts behind the name: a broken screen.)
	local ghosts: { TextLabel } = {}
	if style.ghosts then
		for k, tint in { rgb(255, 40, 70), rgb(40, 220, 255) } do
			local g = label(holder, "Ghost", style.font, style.size, tint, 31)
			g.Text = string.upper(piece.name)
			g.AnchorPoint = Vector2.new(0.5, 0)
			g.Position = UDim2.new(0.5, (k == 1 and -3 or 3), 0, 30)
			g.Size = UDim2.new(1, 0, 0, style.size + 14)
			g.TextTransparency = 0.45
			table.insert(ghosts, g)
		end
	end
	local name = label(holder, "Name", style.font, style.size, Color3.new(1, 1, 1), 32)
	name.Text = string.upper(piece.name)
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.new(0.5, 0, 0, 30)
	name.Size = UDim2.new(1, 0, 0, style.size + 14)
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.new(0, 0, 0)
	edge.Thickness = if style.heat >= 5 then 4 else 3
	edge.Parent = name
	local gradient = Instance.new("UIGradient")
	local keys = {}
	for i, col in style.colours do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / math.max(1, #style.colours - 1), col))
	end
	if #keys == 1 then
		table.insert(keys, ColorSequenceKeypoint.new(1, nameColour))
	end
	gradient.Color = ColorSequence.new(keys)
	gradient.Rotation = 90
	gradient.Parent = name
	local scale = Instance.new("UIScale")
	scale.Scale = if still then 1 else 1.6
	scale.Parent = holder
	Ease.play(scale, Ease.info(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	Ease.play(holder, Ease.info(0.25, Enum.EasingStyle.Quint), { Position = home })
	local c: Call = { holder = holder, kicker = kicker, name = name, ghosts = ghosts, gradient = gradient, scale = scale, style = style, began = os.clock(), hold = math.max(0.1, hold), stolen = nil, home = home, conn = nil }
	current = c
	pcall(Sound.glitch, style.glitch * 0.6)
	local nextJolt = os.clock() + 0.25
	c.conn = RunService.RenderStepped:Connect(function()
		if not holder.Parent then
			if c.conn then
				c.conn:Disconnect()
			end
			return
		end
		local now = os.clock()
		local t = now - c.began
		local k = math.clamp(t / c.hold, 0, 1)
		if c.stolen then
			k = 1
		end
		if style.rainbow then
			gradient.Offset = Vector2.new(0, math.sin(t * 3) * 0.5)
			gradient.Rotation = 90 + math.sin(t * 2) * 40
		end
		if still then
			return
		end
		-- The shake: harder as the hold goes on, hardest once it's stolen.
		local amp = style.shake * (0.55 + 0.75 * k) * (if c.stolen then 1.5 else 1)
		local function jitter(): number
			return (math.random() * 2 - 1) * amp
		end
		name.Position = UDim2.new(0.5, jitter(), 0, 30 + jitter())
		name.Rotation = math.sin(t * 13) * style.wobble
		kicker.Position = UDim2.new(0.5, jitter() * 0.5, 0, jitter() * 0.5)
		kicker.Rotation = math.sin(t * 9 + 1) * style.wobble * 0.5
		for i, g in ghosts do
			local spread = 3 + amp * 0.8
			g.Position = UDim2.new(0.5, (if i == 1 then -spread else spread) + jitter(), 0, 30 + jitter())
			g.Rotation = name.Rotation
		end
		if style.pulse > 0 and not c.stolen then
			scale.Scale = 1 + math.sin(t * 10) * style.pulse * (0.5 + k)
		end
		-- (The hottest: now and then the whole line jolts sideways, like a picture skipping.)
		if style.jolts and now >= nextJolt then
			nextJolt = now + 0.18 + math.random() * 0.35
			holder.Position = c.home + UDim2.fromOffset((math.random() * 2 - 1) * amp * 3, 0)
			task.delay(0.05, function()
				if holder.Parent then
					holder.Position = c.home
				end
			end)
		end
	end)
end

-- The guest let go before it was lifted.
-- (The prompt's hold also ends when it's done: then the line waits for the server's word, a
-- moment at most, before it goes.)
function StealCall.release()
	local c = current
	if not c or c.stolen then
		return
	end
	if os.clock() - c.began < c.hold then
		clear(c, 0.25)
	else
		local mine = c
		task.delay(1.5, function()
			if current == mine and not mine.stolen then
				clear(mine, 0.25)
			end
		end)
	end
end

-- Says `text` in a man's voice (Config.StealVoice), if Roblox and the device can.
function StealCall.say(text: string): boolean
	local cfg = (Config.data :: any).StealVoice
	if type(cfg) ~= "table" or cfg.enabled == false then
		return false
	end
	local ok = pcall(function()
		local tts = Instance.new("AudioTextToSpeech") :: any
		tts.Name = "StealVoice"
		tts.Text = text
		tts.VoiceId = tostring(cfg.voiceId or "3")
		-- (Build 122) Ten times louder (Config.StealVoice.volume, 16): Roblox's audio objects go
		-- up to 3 each, so the rest is made up by faders in a row between the voice and the
		-- speakers, each multiplying it.
		local gain = math.max(0, tonumber(cfg.volume) or 16)
		pcall(function()
			tts.Volume = math.min(3, gain)
		end)
		local rest = gain / 3
		local source: any = tts
		local function wireTo(target: any)
			local wire = Instance.new("Wire" :: any) :: any
			wire.SourceInstance = source
			wire.TargetInstance = target
			wire.Parent = tts
			source = target
		end
		local n = 0
		while rest > 1.001 and n < 4 do
			n += 1
			local fader = Instance.new("AudioFader" :: any) :: any
			fader.Name = "Louder" .. n
			pcall(function()
				fader.Volume = math.min(3, rest)
			end)
			fader.Parent = tts
			wireTo(fader)
			rest /= 3
		end
		local out = Instance.new("AudioDeviceOutput" :: any)
		out.Parent = tts
		wireTo(out)
		tts.Parent = SoundService
		task.spawn(function()
			pcall(function()
				tts:LoadAsync()
			end)
			pcall(function()
				tts:Play()
			end)
		end)
		task.delay(8, function()
			tts:Destroy()
		end)
	end)
	return ok
end

-- The server says it's lifted: STOLEN!, a heavier glitch, and its name said aloud.
function StealCall.took(name: string)
	local c = current
	if not c then
		-- (Lifted without a hold this screen saw, a quick prompt: called out all the same.)
		local piece: Plan.Piece? = nil
		for _, p in Plan.Pieces do
			if p.name == name then
				piece = p
				break
			end
		end
		if piece then
			StealCall.begin(piece, 0.1)
			c = current
		end
	end
	if not c then
		return
	end
	c.stolen = os.clock()
	c.kicker.Text = "STOLEN!"
	c.kicker.TextColor3 = c.style.colours[1]
	if Ease.motionScale >= 0.3 then
		c.scale.Scale = 1.45
		Ease.play(c.scale, Ease.info(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	end
	pcall(Sound.glitch, c.style.glitch)
	StealCall.say(name)
	local mine = c
	task.delay(if c.style.heat >= 5 then 2.2 else 1.7, function()
		if current == mine then
			clear(mine, 0.4)
		end
	end)
end

-- (For tests.)
function StealCall.showing(): string?
	return if current then (current :: Call).kicker.Text else nil
end

return StealCall
