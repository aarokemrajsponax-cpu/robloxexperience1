--!strict
-- What the phone's games share: choosing who plays, tapping, the score, and what's said at the end. A game
-- (Phone/Flaps, Phone/Dunks) only says what's in its world and how it moves.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Look = require(script.Parent.Parent.UI.Look)
local Host = require(script.Parent.Host)

local Arcade = {}

-- One game being played. `step` says how many have been scored since the last one, and whether that was that.
export type Play = {
	pet: (id: string, finish: string?) -> (),
	reset: () -> (),
	tap: () -> (),
	step: (now: number, dt: number, going: boolean) -> (number, boolean),
	away: () -> (),
	bot: (() -> boolean)?, -- (for the tests: whether somebody who can see what's coming would tap now)
	peek: (() -> any)?,
}
export type Say = (text: string, colour: Color3) -> ()
export type Spec = {
	name: string, -- what its score is kept under
	how: string, -- one line
	build: (back: Frame, host: Host.Host, say: Say) -> Play,
}

local AGAIN = 0.6 -- a tap meant for the game that's just ended doesn't start another

function Arcade.app(name: string, spec: Spec): Host.App
	local host: Host.Host? = nil
	local play: Play? = nil
	local state = "ready" -- ready, go, held (put away in the middle of one), over
	local score, since = 0, 0
	local parts: { [string]: any } = {}
	local tiles: { { button: TextButton, edge: UIStroke, mine: Host.Mine } } = {}
	local shout: { t: TextLabel, scale: UIScale, age: number }? = nil

	local function say(text: string, colour: Color3)
		local s = shout
		if s then
			s.t.Text, s.t.TextColor3, s.age = text, colour, 0
			s.t.Visible = true
		end
	end
	local function draw()
		local h = host
		if not h then
			return
		end
		local small = h.wide
		parts.score.Visible = state ~= "ready"
		parts.score.Text = tostring(score)
		parts.hint.Visible = state ~= "go" and state ~= "over"
		parts.hint.Text = if state == "held" then "Tap to carry on" else spec.how
		parts.pick.Visible = state == "ready" or state == "over"
		parts.card.Visible = state == "over"
		local mine = h.pet()
		parts.who.Text = Pets.title(mine.id, mine.finish)
		for _, t in tiles do
			local on = t.mine.id == mine.id and t.mine.finish == mine.finish
			t.edge.Color, t.edge.Thickness = if on then Palette.Yellow else Look.INK, if on then 3.5 else 2
		end
		if state == "over" then
			local best = h.best(spec.name)
			parts.best.Text = "Your best: " .. best
			local who, theirs = h.rival(spec.name)
			parts.rival.Text = if who and theirs > best then who .. " has " .. theirs .. ". Beat that!" elseif who then "Best in this server!" else ""
			parts.score.TextSize = if small then 40 else 60
		end
	end
	local function start()
		local h, p = host, play
		if h and p then
			state, score = "go", 0
			p.reset()
			h.begin(spec.name)
			p.tap()
			draw()
		end
	end
	local function tap()
		local p = play
		if not p then
			return
		end
		if state == "go" then
			p.tap()
		elseif state == "held" then
			state = "go"
			p.tap()
			draw()
		elseif state == "ready" or since > AGAIN then
			start()
		end
	end

	local app: any = { name = name }
	function app.open(h: Host.Host)
		host = h
		state, since = "ready", 0
		local small = h.wide
		local back = Look.box(h.screen, "World", UDim2.fromScale(1, 1))
		back.ClipsDescendants = true
		local p = spec.build(back, h, say)
		play = p
		local mine = h.pet()
		p.pet(mine.id, mine.finish)
		p.reset()

		-- (A finger down is a tap: waiting for it to lift would be a tenth of a second late.)
		local pad = Instance.new("TextButton")
		pad.Name = "Tap"
		pad.Text = ""
		pad.AutoButtonColor = false
		pad.BackgroundTransparency = 1
		pad.Size = UDim2.fromScale(1, 1)
		pad.Parent = h.screen
		pad.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				tap()
			end
		end)

		parts.score = Look.text(h.screen, "Score", if small then 44 else 66, true)
		parts.score.Position = UDim2.fromOffset(0, if small then 30 else 48)
		parts.score.Size = UDim2.new(1, 0, 0, if small then 54 else 80)
		Look.outline(parts.score, if small then 3 else 4.5)
		local t = Look.text(h.screen, "Shout", if small then 28 else 38, true)
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromScale(0.5, if small then 0.42 else 0.3)
		t.Size = UDim2.new(1, 0, 0, 60)
		t.Visible = false
		Look.outline(t, 3)
		local scale = Instance.new("UIScale")
		scale.Parent = t
		shout = { t = t, scale = scale, age = 9 }
		parts.hint = Look.text(h.screen, "Hint", if small then 20 else 24, true)
		parts.hint.AnchorPoint = Vector2.new(0.5, 0.5)
		parts.hint.Position = UDim2.fromScale(0.5, if small then 0.28 else 0.24)
		parts.hint.Size = UDim2.new(1, -20, 0, 34)
		Look.outline(parts.hint, 2.5)

		-- How it went.
		local card = Look.box(h.screen, "Card", UDim2.fromOffset(if small then 300 else 262, if small then 104 else 150), UDim2.new(0.5, 0, 0, if small then 92 else 150), Look.NIGHTEST, 0.08)
		card.AnchorPoint = Vector2.new(0.5, 0)
		Look.round(card, 18)
		Look.edge(card, Look.WHITE, 2.5, 0.1)
		parts.card = card
		parts.best = Look.text(card, "Best", if small then 18 else 23, true, Palette.Yellow)
		parts.best.Position = UDim2.fromOffset(0, if small then 5 else 12)
		parts.best.Size = UDim2.new(1, 0, 0, if small then 24 else 30)
		parts.rival = Look.text(card, "Rival", if small then 14 else 16, true, Look.LILAC)
		parts.rival.Position = UDim2.fromOffset(8, if small then 29 else 43)
		parts.rival.Size = UDim2.new(1, -16, 0, 22)
		local again = Look.button(card, "Again", UDim2.fromOffset(if small then 168 else 190, if small then 44 else 58), Palette.Lime, "AGAIN", if small then 21 else 28, start)
		again.AnchorPoint = Vector2.new(0.5, 1)
		again.Position = UDim2.new(0.5, 0, 1, if small then -6 else -12)

		-- Who's playing.
		local tile = if small then 50 else 62
		local pick = Look.box(h.screen, "Pick", UDim2.new(1, 0, 0, tile + (if small then 34 else 46)), UDim2.fromScale(0, 1), Look.NIGHTEST, 0.3)
		pick.AnchorPoint = Vector2.new(0, 1)
		parts.pick = pick
		parts.who = Look.text(pick, "Who", if small then 15 else 18, true)
		parts.who.Position = UDim2.fromOffset(0, if small then 2 else 5)
		parts.who.Size = UDim2.new(1, 0, 0, if small then 20 else 26)
		local row = Instance.new("ScrollingFrame")
		row.Name = "Row"
		row.BackgroundTransparency = 1
		row.BorderSizePixel = 0
		row.Position = UDim2.fromOffset(0, if small then 23 else 32)
		row.Size = UDim2.new(1, 0, 0, tile + 8)
		row.ScrollingDirection = Enum.ScrollingDirection.X
		row.ScrollBarThickness = 0
		row.Parent = pick
		table.clear(tiles)
		local list = h.pets()
		for k, one in list do
			if k > 30 then
				break
			end
			local b = Instance.new("TextButton")
			b.Name = "Pet" .. k
			b.Text = ""
			b.AutoButtonColor = false
			b.BorderSizePixel = 0
			b.BackgroundColor3 = Look.rarity((Pets.byId[one.id] or Pets.list[1]).rarity):Lerp(Look.NIGHTEST, 0.45)
			b.Size = UDim2.fromOffset(tile, tile)
			b.Position = UDim2.fromOffset(10 + (k - 1) * (tile + 8), 4)
			b.Parent = row
			Look.round(b, 14)
			h.pic(b, one.id, one.finish)
			table.insert(tiles, { button = b, edge = Look.edge(b, Look.INK, 2), mine = one })
			b.Activated:Connect(function()
				h.choose(one)
				h.sound("pop")
				if play then
					play.pet(one.id, one.finish)
				end
				draw()
			end)
		end
		row.CanvasSize = UDim2.fromOffset(12 + math.min(30, #list) * (tile + 8), 0)
		draw()
	end
	function app.step(now: number, dt: number)
		local h, p = host, play
		if not h or not p then
			return
		end
		since += dt
		local more, done = p.step(now, dt, state == "go")
		if state == "go" and more > 0 then
			score += more
			draw()
		end
		if state == "go" and done then
			state, since = "over", 0
			local first = h.best(spec.name) == 0
			if h.score(spec.name, score) and not first then
				say("NEW BEST!", Palette.Yellow)
				h.sound("settle", { pitch = 1.2 })
			end
			draw()
		end
		local s = shout
		if s and s.age < 1.2 then
			s.age += dt
			local x = math.min(1, s.age / 0.16)
			s.scale.Scale = 0.5 + 0.5 * x + math.sin(x * math.pi) * 0.25
			s.t.TextTransparency = math.clamp((s.age - 0.7) / 0.4, 0, 1)
			local stroke = s.t:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = s.t.TextTransparency
			end
			s.t.Visible = s.age < 1.15
		end
	end
	-- The round's about to begin, or they've gone back to the first page: it waits for them.
	function app.pause()
		if state == "go" then
			state = "held"
			draw()
		end
	end
	function app.close()
		if play then
			play.away()
		end
		host, play, shout = nil, nil, nil
		table.clear(tiles)
		table.clear(parts)
	end
	function app.key(): boolean
		if play then
			tap()
			return true
		end
		return false
	end
	function app.peek()
		return { state = state, score = score, play = play, tap = tap }
	end
	return app
end

return Arcade
