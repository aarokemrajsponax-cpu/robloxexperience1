--!strict
-- Orin talking, two ways. The card is a conversation: his picture, his words, and what you can answer.
-- The slip is him saying something in passing: smaller, out of the way, and gone by itself. It draws
-- only what it's given; Controllers/Orin decides what that is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local OrinView = require(script.Parent.Parent.Views.OrinView)
local Look = require(script.Parent.Look)

local Talk = {}

export type Choice = { text: string, colour: Color3?, shut: boolean?, new: boolean? }

local VIOLET = Color3.fromRGB(122, 88, 206)
local LILAC = Color3.fromRGB(204, 186, 255)
local BUBBLE, UNDER = Color3.fromRGB(106, 78, 206), Color3.fromRGB(50, 36, 116) -- what he says it on: his own colour
local GLOW = Color3.fromRGB(160, 118, 255)
local INKED = Color3.fromRGB(44, 22, 112) -- the edge of his letters
local KEY = "#FFE066" -- the words worth catching
local SPEED = 58 -- letters a second

type Box = {
	pop: UIScale,
	glow: { UIStroke }?, -- near, then far
	shine: Frame?,
	said: number, -- seconds since he began on this line
	frame: GuiObject,
	scale: UIScale,
	words: TextLabel,
	face: (mood: string) -> (),
	age: number,
	open: boolean,
	letters: number,
	of: number,
}
local gui: ScreenGui? = nil
local stage: GuiBase2d? = nil
local small, touch = false, false
local size = Vector2.new(1280, 720)
local card: Box? = nil
local slip: Box? = nil
local boxes: { Box } = {} -- whichever of them have been made
local answers: { TextButton } = {}
local picked: number? = nil -- which answer a gamepad is on
local blip = 0

Talk.calm = false -- (his words are just there)
-- Set by Controllers/Orin. (`k`: which answer; 1 when there's only one.)
Talk.onAnswer = function(_k: number) end
Talk.onBack = function() end
Talk.onClose = function() end
Talk.onSlip = function() end -- the slip was pressed: on to the next line
Talk.onHush = function() end -- ...or waved away
Talk.onSay = function(_say: string) end -- a line of his has begun, for his voice (Fx/Voice)...
Talk.onQuiet = function() end -- ...and that's enough of it
Talk.onGo = function() end -- ...or its own button was: "Show me", or "Yes"
Talk.onNo = function() end -- ...or the one that says no, if he was asking

local M: { [string]: number } = {} -- measurements, for this screen

function Talk.mount(parent: Instance, isTouch: boolean, screen: Vector2)
	touch, size = isTouch, screen
	small = math.min(screen.X, screen.Y) < 500
	gui, stage = Look.gui(parent, "Talk", 12)
	if small then
		M = { wide = math.min(476, screen.X - 24), high = 152, face = 132, left = 122, text = 17, rows = 3, button = 44, letter = 14, low = 6, tag = 14 }
	else
		M = { wide = math.min(760, screen.X - 40), high = 200, face = 206, left = 186, text = 24, rows = 3, button = 48, letter = 18, low = if isTouch then 26 else 20, tag = 20 }
	end
end

local function letters(t: string): number
	return utf8.len(t) or #t
end

-- The words worth catching in what he says, in a brighter colour: what he shouts, how much or how many, what
-- kind of cocoon, and what things in the game are called. With none of those, the first thing it's about.
-- Never more than three bits of it, or none of them would stand out.
local NAMED: { [string]: boolean } = { Boost = true, Vespera = true, Weapons = true, Shop = true, Goals = true, Style = true, Orin = false, golden = true, starlit = true, evolve = true, free = true }
for name in Config.Rarities do
	NAMED[name] = name ~= "Secret" -- (that's a word he uses for other things)
end
local ABOUT = { "cocoon", "raccoon", "elevator", "pet", "weapon", "abilit", "grip", "friend", "phone", "money", "battle", "swing", "trail", "season", "treadmill", "training", "punching", "portal", "twist", "arrows", "arena", "nests", "stand", "zero", "pad", "gate" }
local function shape(text: string): string
	return (string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end
function Talk.mark(say: string): string
	local list = string.split(say, " ")
	local lit: { [number]: boolean } = {}
	local runs = 0
	local function light(k: number)
		if not lit[k] and (runs < 3 or lit[k - 1]) then
			runs += if lit[k - 1] then 0 else 1
			lit[k] = true
		end
	end
	for k, word in list do
		local bare = string.gsub(string.gsub(word, "^[^%w%$%+]+", ""), "[^%w%%]+$", "")
		local plain = string.gsub(bare, "'%a+$", "")
		local loud = #plain > 1 and string.find(plain, "^%u+$") ~= nil and plain ~= "TV"
		if loud or string.find(bare, "^[%$%+]?%$?%d[%d%.,:]*[KMBTQ%%]?$") or NAMED[plain] then
			light(k)
		end
	end
	if runs == 0 then
		for k, word in list do
			local low = string.gsub(string.lower(word), "^%A+", "")
			for _, about in ABOUT do
				if runs == 0 and string.sub(low, 1, #about) == about then
					light(k)
				end
			end
		end
	end
	local out = {}
	for k, word in list do
		local open = if lit[k] and not lit[k - 1] then '<font color="' .. KEY .. '">' else ""
		table.insert(out, open .. shape(word) .. (if lit[k] and not lit[k + 1] then "</font>" else ""))
	end
	return table.concat(out, " ")
end
-- His letters: a soft edge in his own colour, and they come up to their size as he begins.
local function voiced(words: TextLabel): UIScale
	words.RichText = true
	Look.outline(words, if small then 2 else 2.5, INKED).Transparency = 0.15
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = words
	return pop
end

local function name(f: Instance, left: number, high: number)
	local tag = Look.box(f, "Tag", UDim2.fromOffset(high * 3.6, high * 1.5), UDim2.fromOffset(left, -high * 0.8), VIOLET)
	Look.round(tag, -1)
	Look.edge(tag, Look.INK, 2.5)
	tag.ZIndex = 5
	local t = Look.text(tag, "Name", high, true)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "Orin"
	t.ZIndex = 6
	Look.outline(t, 2)
end

local function cross(f: Instance, across: number, press: () -> ()): TextButton
	local b, t = Look.button(f, "Close", UDim2.fromOffset(across, across), Palette.Red, "X", across * 0.5, press)
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(1, -4, 0, if small then -8 else 4) -- (off his words)
	b.ZIndex = 6
	t.ZIndex = 7
	return b
end

-- (Each is made the first time it's wanted, and kept.)
local function makeCard(): Box
	local f = Look.box(stage :: GuiBase2d, "Card", UDim2.fromOffset(M.wide, M.high), UDim2.new(0.5, 0, 1, -M.low), Look.WHITE)
	f.AnchorPoint = Vector2.new(0.5, 1)
	f.Active = true
	Look.round(f, if small then 16 else 22)
	Look.shade(f, Look.NIGHT, Look.NIGHTEST)
	Look.edge(f, LILAC, if small then 2.5 else 3.5)
	local scale = Instance.new("UIScale")
	scale.Parent = f
	local box = Look.box(f, "Picture", UDim2.fromOffset(M.face, M.face * 1.3), UDim2.new(0, if small then -8 else -14, 1, 0))
	box.AnchorPoint = Vector2.new(0, 1)
	box.ClipsDescendants = true
	local _, face = OrinView.portrait(box)
	name(f, M.left, M.tag)
	local words = Look.text(f, "Words", M.text, true)
	words.TextXAlignment, words.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
	words.TextWrapped = true
	words.TextTruncate = Enum.TextTruncate.None
	words.Position = UDim2.fromOffset(M.left, if small then 14 else 22)
	local hall = Look.box(f, "Answers", UDim2.new(1, -M.left - 14, 0, M.button * 2 + 8), UDim2.new(0, M.left, 1, if small then -8 else -14))
	hall.AnchorPoint = Vector2.new(0, 1)
	cross(f, if touch then 44 else 38, function()
		Talk.onClose()
	end)
	return { frame = f, scale = scale, words = words, pop = voiced(words), said = 0, face = face, age = 0, open = false, letters = 0, of = 0 }
end

-- At home the slip is low in the middle, above whatever you're standing by. In a fight that's where
-- you are, so it's up at the side.
local aside = false
local function tall(): number
	return if small then 76 else 100
end
-- As big as the words can be and still all be there, in three lines at most.
local function sized(words: TextLabel, wide: number, most: number)
	local n = letters(Look.plain(words.Text))
	local s = most
	while s > most - 5 and math.ceil(n * s * 0.56 / wide + 0.15) * s * 1.2 > tall() - 8 do
		s -= 1
	end
	words.TextSize = s
end
local function lay(b: GuiObject, across: number)
	local words, key, no = b:FindFirstChild("Words") :: TextLabel, b:FindFirstChild("Go") :: GuiObject, b:FindFirstChild("No") :: GuiObject
	-- (Longer by what there is to press on it: his words keep their room.)
	local more = (if key.Visible then (if small then 60 else 132) else 0) + (if no.Visible then (if small then 74 else 110) else 0)
	local shut = b:FindFirstChild("Close") :: GuiObject?
	if shut then
		-- (Up on a phone's battle screen the corner's where the cocoons are: halfway down, there.)
		shut.Position = if aside and small then UDim2.new(1, -4, 0.5, 0) else UDim2.new(1, -4, 0, if small then -8 else 4)
	end
	if aside then
		b.AnchorPoint = Vector2.zero
		b.Size = UDim2.fromOffset(if small then 320 else 440, across / 1.3)
		-- (His feelers clear of the Leave button, and the rest of him under the row of cocoons.)
		b.Position = UDim2.fromOffset(12, if small then 108 elseif touch then 170 else 164)
		sized(words, b.Size.X.Offset + words.Size.X.Offset, if small then 17 else 21)
	else
		b.AnchorPoint = Vector2.new(0.5, 1)
		b.Size = UDim2.fromOffset(math.min(more + (if touch then (if small then 410 else 600) else math.max(430, size.X * 0.32)), size.X - 24), across / 1.3) -- (on a computer, Roblox's chat has the bottom right corner)
		b.Position = UDim2.new(0.5, 0, 1, if small then -72 elseif touch then -120 else -114)
		sized(words, b.Size.X.Offset + words.Size.X.Offset, if small then 19 else 24)
	end
end

-- (With something to press, his words have that much less room.)
local function share(b: GuiObject, go: string?, no: string?)
	local across = tall() * 1.3
	local words, key, other = b:FindFirstChild("Words") :: TextLabel, b:FindFirstChild("Go") :: GuiObject, b:FindFirstChild("No") :: GuiObject
	local one, gap = if small then 88 else 122, if small then 6 else 10
	-- (With two answers, each of them's a short word.)
	one = if no then (if small then 76 else 104) else one
	local wide = if go then one + (if no then one + gap else 0) + 6 else 0
	key.Visible, other.Visible = go ~= nil, go ~= nil and no ~= nil
	key.Size = UDim2.fromOffset(one, key.Size.Y.Offset)
	other.Size = key.Size
	local right = if small then -14 elseif touch then -26 else -18
	other.Position = UDim2.new(1, right, 0.5, 0)
	key.Position = UDim2.new(1, right - (if no then one + gap else 0), 0.5, 0)
	words.Size = UDim2.new(1, -across - (if small then 28 elseif touch then 38 else 22) - wide, 1, -8)
	lay(b, across)
end

local function makeSlip(): Box
	local high = tall()
	local b = Instance.new("TextButton")
	b.Name = "Slip"
	b.Text = ""
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	b.BackgroundColor3 = Look.WHITE
	b.Parent = stage
	Look.round(b, if small then 14 else 18)
	Look.shade(b, BUBBLE, UNDER)
	Look.edge(b, LILAC, if small then 2 else 3)
	-- (Round that, a light of his own that comes and goes; and one that crosses it as he starts to talk.)
	local glow = {}
	for k = 1, 2 do
		local thick = if k == 1 then (if small then 2 else 3) else (if small then 5 else 7)
		local off = (if small then 2 else 3) + (if k == 1 then 0 else thick * 0.42)
		local ring = Look.box(b, "Ring" .. k, UDim2.new(1, off * 2, 1, off * 2), UDim2.fromOffset(-off, -off))
		ring.ZIndex = 0
		Look.round(ring, (if small then 14 else 18) + off)
		table.insert(glow, Look.edge(ring, GLOW, thick, 0.7))
	end
	local shine = Look.box(b, "Shine", UDim2.fromScale(1, 1), nil, Look.WHITE, 0.7)
	shine.Visible = false
	Look.round(shine, if small then 14 else 18)
	Look.shade(shine, Look.WHITE, Look.WHITE, 18).Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.38, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.62, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	b.Activated:Connect(function()
		Talk.onSlip()
	end)
	local scale = Instance.new("UIScale")
	scale.Parent = b
	local across = high * 1.3
	local box = Look.box(b, "Picture", UDim2.fromOffset(across, across * 1.3), UDim2.new(0, -6, 1, 0))
	box.AnchorPoint = Vector2.new(0, 1)
	box.ClipsDescendants = true
	local _, face = OrinView.portrait(box)
	local words = Look.text(b, "Words", if small then 17 else 20, true)
	words.TextXAlignment = Enum.TextXAlignment.Left
	words.TextWrapped = true
	words.TextTruncate = Enum.TextTruncate.None
	words.AnchorPoint = Vector2.new(0, 0.5)
	words.Position = UDim2.new(0, across + 3, 0.5, 0)
	local size_ = UDim2.fromOffset(if small then 88 else 122, if small then 44 else 48)
	local no, never = Look.button(b, "No", size_, Palette.Slate, "No", if small then 16 else 20, function()
		Talk.onNo()
	end)
	local go, said = Look.button(b, "Go", size_, Palette.Yellow, "Show me", if small then 16 else 20, function()
		Talk.onGo()
	end)
	for _, x in { no, go } do
		x.AnchorPoint = Vector2.new(1, 0.5)
		x.ZIndex = 5
	end
	never.ZIndex, said.ZIndex = 6, 6
	local beat = Instance.new("UIScale")
	beat.Name = "Beat"
	beat.Parent = go
	cross(b, if touch then 44 else 34, function()
		Talk.onHush()
	end)
	share(b, nil)
	return { frame = b, scale = scale, words = words, pop = voiced(words), glow = glow, shine = shine, said = 0, face = face, age = 0, open = false, letters = 0, of = 0 }
end

local function fill(b: Box, say: string, mood: string?)
	Talk.onSay(say)
	b.words.Text = Talk.mark(say)
	b.words.MaxVisibleGraphemes = 0
	b.letters, b.of, b.said = 0, letters(say), 0
	b.face(mood or "Happy")
	if not b.open then
		b.open, b.age = true, 0
		b.frame.Visible = true
	end
end

-- What he says, and what you can say to it. One answer: it just goes on. `back`: a way back up.
function Talk.show(say: string, mood: string?, choices: { Choice }, back: boolean?)
	if not gui then
		return
	end
	local b: Box = card or makeCard()
	if not card then
		card = b
		table.insert(boxes, b)
	end
	fill(b, say, mood)
	local hall = b.frame:FindFirstChild("Answers") :: Frame
	hall:ClearAllChildren()
	table.clear(answers)
	picked = nil
	local wide = M.wide - M.left - 14
	local gap = 8
	local one = #choices == 1
	local rows = if one then 1 else 2
	-- (Two rows of answers leave a phone room for one line of words: with more to say, the card's taller.)
	local room, pads, line = M.wide - M.left - (if small then 26 else 34), (if small then 22 else 36) + rows * (M.button + gap), M.text * 1.2
	local lines = math.ceil(letters(say) * M.text * 0.58 / room)
	local high = math.max(M.high, math.ceil(pads + lines * line))
	b.frame.Size = UDim2.fromOffset(M.wide, high)
	b.words.Size = UDim2.fromOffset(room, high - pads)
	local cw = (wide - gap * 2) / 3
	for k, c in choices do
		-- (A long answer gets a wide button.)
		local w = if one then math.clamp(#c.text * M.letter * 0.62 + 40, cw, wide) else cw
		local n = k - 1
		local colour = if c.shut then Palette.StoneDark else c.colour or VIOLET
		local a, t = Look.button(hall, "Answer" .. k, UDim2.fromOffset(w, M.button), colour, c.text, math.min(M.letter, math.floor((w - 12) / (math.max(1, #c.text) * 0.56))), function()
			Talk.onAnswer(k)
		end)
		if one then
			a.AnchorPoint = Vector2.new(1, 1)
			a.Position = UDim2.fromScale(1, 1)
		else
			a.Position = UDim2.fromOffset((n % 3) * (cw + gap), (n // 3) * (M.button + gap))
		end
		if c.shut then
			t.TextColor3 = Look.SOFT
		end
		local lift = Instance.new("UIScale")
		lift.Name = "Lift"
		lift.Parent = a
		if c.new then
			local dot = Look.box(a, "Dot", UDim2.fromOffset(14, 14), UDim2.new(1, -9, 0, -4), Palette.Gold)
			Look.round(dot, -1)
			Look.edge(dot, Look.WHITE, 2)
			dot.ZIndex = 4
		end
		table.insert(answers, a)
	end
	local up = b.frame:FindFirstChild("Back")
	if up then
		up:Destroy()
	end
	if back then
		local across = if touch then 44 else 38
		local a = Look.button(b.frame, "Back", UDim2.fromOffset(across * 1.9, across), Palette.Slate, "Back", M.letter, function()
			Talk.onBack()
		end)
		a.AnchorPoint = Vector2.new(1, 0.5)
		a.Position = UDim2.new(1, -across * 0.5 - 10, 0, if small then -8 else 4)
		a.ZIndex = 6
	end
end

function Talk.hide()
	Talk.onQuiet()
	local b = card
	if b and b.open then
		b.open, b.age = false, 0
	end
end

-- Something in passing. `go`: with a button on it that takes them there, and what's on that. `no`: it's a
-- question, and that's the other answer.
function Talk.slip(say: string, mood: string?, go: string?, no: string?)
	if gui then
		local b: Box = slip or makeSlip()
		if not slip then
			slip = b
			table.insert(boxes, b)
		end
		local function call(name: string, text: string?)
			local t = (b.frame:FindFirstChild(name) :: Instance):FindFirstChildWhichIsA("TextLabel", true)
			if t and text then
				t.Text = text
			end
		end
		call("Go", go)
		call("No", no)
		fill(b, say, mood)
		share(b.frame, go, no)
	end
end
function Talk.side(on: boolean)
	if aside ~= on then
		aside = on
		if slip then
			lay(slip.frame, tall() * 1.3)
		end
	end
end
function Talk.unslip()
	local b = slip
	if b and b.open then
		Talk.onQuiet()
		-- (Out of sight already? Then there's nothing to put away.)
		b.open, b.age = false, if b.frame.Visible then 0 else 1
	end
end
-- (Out of sight for now, not finished with.)
function Talk.tuck(away: boolean)
	local b = slip
	if b then
		if away and b.open and b.frame.Visible then
			Talk.onQuiet()
		end
		b.frame.Visible = not away and (b.open or b.age < 0.14)
	end
end

-- Has it all been said? And say the rest at once.
function Talk.said(): boolean
	for _, b in boxes do
		if b.open then
			return b.letters >= b.of
		end
	end
	return true
end
function Talk.finish()
	for _, b in boxes do
		b.letters = b.of
	end
end

-- A gamepad moving between the answers; the one it's on is drawn a little bigger.
function Talk.move(by: number)
	if #answers > 0 then
		picked = ((picked or (if by > 0 then 0 else 1)) + by - 1) % #answers + 1
	end
end
function Talk.picked(): number?
	return picked
end

function Talk.step(dt: number)
	blip = math.max(0, blip - dt)
	for _, b in boxes do
		b.age += dt
		if b.open then
			local x = math.clamp(b.age / 0.26, 0, 1) - 1
			b.scale.Scale = math.max(0.05, 1 + 2.4 * x ^ 3 + 1.4 * x ^ 2)
			if b.letters < b.of and b.age > 0.12 and b.frame.Visible then
				b.letters = math.min(b.of, b.letters + dt * SPEED)
				if blip == 0 then
					-- (A small voice: a note every few letters.)
					blip = if b == card then 0.13 else 0.2
					Look.sound("orin")
				end
			end
			b.words.MaxVisibleGraphemes = if b.letters >= b.of then -1 else math.floor(b.letters)
			-- (A line begins a shade small, goes a shade over, and settles.)
			b.said += dt
			local p = if Talk.calm then 0 else math.clamp(b.said / 0.32, 0, 1) - 1
			b.pop.Scale = 1 + 0.42 * p ^ 3 + 0.3 * p ^ 2
			local glow, shine = b.glow, b.shine
			if glow then
				-- (Brightest while he's saying it.)
				local much = if Talk.calm then 0.5 else 0.5 + 0.5 * math.sin(b.age * 3.2)
				local dim = if b.letters < b.of then 0 else 0.12
				glow[1].Transparency, glow[2].Transparency = 0.2 + dim + 0.25 * much, 0.6 + dim + 0.2 * much
			end
			if shine then
				local s = (b.said - 0.1) / 0.8
				shine.Visible = s > 0 and s < 1 and not Talk.calm
				local band = if shine.Visible then shine:FindFirstChildOfClass("UIGradient") else nil
				if band then
					band.Offset = Vector2.new(-0.75 + 1.5 * s, 0)
				end
			end
		elseif b.age < 0.14 then
			b.scale.Scale = math.max(0.05, 1 - b.age / 0.14)
		else
			b.frame.Visible = false
		end
	end
	local up = slip
	if up and up.open then
		-- (It beats, a little: it's the one thing on there to press.)
		local beat = (up.frame:FindFirstChild("Go") :: Instance):FindFirstChild("Beat") :: UIScale
		-- (Not when there are two of them: neither is the right answer.)
		beat.Scale = if (up.frame:FindFirstChild("No") :: GuiObject).Visible then 1 else 1 + math.max(0, math.sin(up.age * 5)) ^ 3 * 0.07
	end
	for k, a in answers do
		local s = a:FindFirstChild("Lift") :: UIScale?
		if s then
			s.Scale = if k == picked then 1.07 else 1
		end
	end
end

function Talk.talking(): boolean
	return not Talk.said()
end

function Talk.unmount()
	if gui then
		gui:Destroy()
		gui, stage = nil, nil
	end
	card, slip = nil, nil
	table.clear(boxes)
	table.clear(answers)
end

return Talk
