--!strict
-- The big notice: a rare cocoon in this round, somebody's rare pet, a season beginning, a word from
-- the owner. One at a time, with a picture; the rest wait their turn.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pet = require(ReplicatedStorage.Shared.Models.Pet)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Decree = require(script.Parent.Decree)
local Hud = require(script.Parent.Hud)
local Look = require(script.Parent.Look)

local Herald = {}

-- `pet` (in `finish`), `cocoon` or `icon`: its picture. `first`: ahead of any
-- that are waiting. (A Secret, Ethereal or Blessed one is told bigger, in its own colour and for longer:
-- most days there won't be one.) `say`: it's the owner speaking, on a card of their own (Decree).
export type Notice = { title: string, line: string?, colour: Color3, pet: string?, finish: string?, cocoon: string?, icon: string?, life: number?, sound: string?, first: boolean?, say: Decree.Said? }

local gui: ScreenGui? = nil
local stage: GuiBase2d? = nil
local small, wide = false, 560
local middle = 0 -- how far right of the middle of the screen it stands
local across_ = 1280
-- Set by Home: at home there are menu buttons down the left and PLAY down the right, and it stands between them.
Herald.home = false
local queue: { Notice } = {}
local now_: { title: string, frame: Frame, scale: UIScale, shine: Frame?, edge: UIStroke?, age: number, life: number, foot: number, step: ((age: number) -> ())?, away: boolean, times: number }? = nil
local up = 1 -- 0: out of the way of something else

function Herald.mount(parent: Instance, screen: Vector2)
	small = math.min(screen.X, screen.Y) < 500
	across_ = screen.X
	wide = math.min(if small then math.clamp(screen.X - 438, 340, 430) else 700, screen.X - 40) -- (clear of the buttons either side)
	if gui then
		gui:Destroy()
		now_ = nil
	end
	gui, stage = Look.gui(parent, "Herald", 28)
end

-- What kind of cocoon it's about, if it's one of the three finest.
local function finest(n: Notice): string?
	local about = if n.pet then Pets.byId[n.pet] else nil
	local rarity = if about then about.rarity else n.cocoon
	return if Pets.finest(rarity) then rarity else nil
end

local function draw(n: Notice)
	local g = stage
	if not g then
		return
	end
	local top = finest(n)
	local from, to = if small then 306 else 192, across_ - (if small then 182 else 250)
	local beside = Herald.home and to - from >= 300
	local wide = if beside then math.min(wide, to - from) else wide
	-- (In the middle of the screen if there's room.)
	middle = if beside then math.clamp(across_ / 2, from + wide / 2, to - wide / 2) - across_ / 2 else 0
	local say = n.say
	if say then
		-- (Room for the crown over its top edge.)
		local y = if small then 118 else 166
		local card = Decree.make(g, say, math.min(across_ - 24, if beside then math.max(wide, math.min(to - from, 760)) elseif small then 460 else 760), small)
		card.frame.Position = UDim2.new(0.5, middle, 0, y)
		Look.sound(n.sound or "notice")
		now_ = { title = n.title, frame = card.frame, scale = card.scale, shine = nil, edge = nil, age = 0, life = (n.life or 4) + card.takes, foot = y + card.high, step = card.step, away = false, times = 0 }
		return
	end
	-- (Two rows for a line that would have to be tiny on one.)
	local room = wide - (if n.pet or n.cocoon or n.icon then (if small then 80 else 132) else 16) - 16
	local rows = if n.line and room / (#n.line * 0.54) < (if small then 14 else 18) then 2 else 1
	local tall = if top then (if small then 6 else 14) else 0
	local high = (if small then 56 else 90) + (rows - 1) * (if small then 18 else 25) + tall
	local f = Look.box(g, "Notice", UDim2.fromOffset(wide, high), UDim2.new(0.5, middle, 0, if small then 106 else 152), Look.WHITE)
	f.AnchorPoint = Vector2.new(0.5, 0)
	Look.round(f, if small then 14 else 20)
	local edge: UIStroke? = nil
	if top then
		Look.shade(f, Look.ends(n.colour, -0.45, -0.8))
		edge = Look.edge(f, Palette.Rarity[top].glow, if small then 3.5 else 5)
	else
		Look.shade(f, Look.NIGHT, Look.NIGHTEST)
		Look.edge(f, n.colour, if small then 3 else 4)
	end
	local scale = Instance.new("UIScale")
	scale.Parent = f
	-- (A light that sweeps across it once.)
	local clip = Look.box(f, "Clip", UDim2.fromScale(1, 1))
	clip.ClipsDescendants = true
	Look.round(clip, if small then 14 else 20)
	local shine = Look.box(clip, "Shine", UDim2.new(0, high * 0.6, 2, 0), UDim2.fromScale(-0.3, -0.5), if top then Palette.Rarity[top].glow else n.colour, 0.72)
	shine.Rotation = 18
	-- (The picture stands a little proud of the card.)
	local across = (if small then 54 else 86) * 1.36 + tall
	local box = Look.box(f, "Picture", UDim2.fromOffset(across, across), UDim2.new(0, if small then 2 else 6, 0.5, -high * 0.06))
	box.AnchorPoint = Vector2.new(0, 0.5)
	box.ZIndex = 2
	local pet, cocoon = n.pet, n.cocoon
	if pet then
		Pet.frame(Look.model(box, "Pet", function(world)
			Pet.build(pet, CFrame.new(), world, n.finish)
		end, Vector3.new(-3.2, 3, -11.4), Vector3.new(0, 1.95, 0), 30))
	elseif cocoon then
		Hud.eggIcon(box, cocoon)
	elseif n.icon then
		Hud.icon(box, n.icon)
	end
	local left = if pet or cocoon or n.icon then across + (if small then 6 else 14) else 16
	local size = (if small then 19 else 30) + (if top then (if small then 2 else 5) else 0)
	-- (A long name shrinks to fit rather than losing its end.)
	size = math.min(size, math.floor((wide - left - 16) / (math.max(1, #n.title) * 0.56)))
	local title = Look.text(f, "Title", size, true, Look.bright(n.colour))
	title.Text = n.title
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Size = UDim2.new(1, -left - 14, 0, if small then 26 else 40)
	title.Position = if n.line then UDim2.fromOffset(left, if small then 4 + tall / 2 else 9 + tall / 2) else UDim2.new(0, left, 0.5, if small then -12 else -18)
	title.ZIndex = 3
	Look.outline(title, if small then 2 else 3)
	if n.line then
		local line = Look.text(f, "Line", math.min(if small then 15 else 20, math.floor((wide - left - 16) * rows / (#n.line * 0.54 * (if rows > 1 then 1.1 else 1)))), true, Look.WHITE)
		line.Text = n.line
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.Size = UDim2.new(1, -left - 14, 0, (if small then 19 else 26) * rows)
		line.TextWrapped = rows > 1
		line.TextYAlignment = if rows > 1 then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
		line.Position = UDim2.fromOffset(left, (if small then 29 else 48) + tall * 0.7)
		line.ZIndex = 3
		Look.outline(line, 2)
	end
	Look.sound(n.sound or "notice")
	if top then
		Look.sound("bloomWake")
	end
	now_ = { title = n.title, frame = f, scale = scale, shine = shine, edge = edge, age = 0, life = (n.life or 4) + (if top then 1.4 else 0), foot = (if small then 106 else 152) + high, away = false, times = 0 }
end

function Herald.show(n: Notice)
	-- (Never a long wait: beyond a few, the oldest are dropped.)
	if #queue >= 4 then
		table.remove(queue, 1)
	end
	table.insert(queue, if n.first then 1 else #queue + 1, n)
end

-- How far down the screen the one that's up reaches; nil when there's none.
function Herald.foot(): number?
	local n = now_
	return if n and up > 0.5 and n.age < n.life - 0.15 then n.foot else nil
end

-- One that's no use any more: they've done what it says.
function Herald.over(title: string)
	for k = #queue, 1, -1 do
		if queue[k].title == title then
			table.remove(queue, k)
		end
	end
	local n = now_
	if n and n.title == title then
		n.age = math.max(n.age, n.life - 0.2)
	end
end
function Herald.clear()
	table.clear(queue)
	local n = now_
	if n then
		n.age = math.max(n.age, n.life - 0.2)
	end
end

-- Is one up, or on its way?
function Herald.busy(): boolean
	return now_ ~= nil or #queue > 0
end

-- `hold`: something else has the screen; whatever is waiting goes on waiting.
function Herald.step(dt: number, hold: boolean?)
	local n = now_
	-- (Out of the way, and back again, with a small motion of its own.)
	up = if n then math.clamp(up + (if hold then -dt else dt) / 0.12, 0, 1) elseif hold then 0 else 1
	if gui then
		gui.Enabled = up > 0
	end
	if hold then
		if n then
			n.scale.Scale = math.max(0.02, up)
			-- (Read already? Then it needn't come back.)
			-- (Nor if it's been put away twice: the same news over and over is worse than half of it.)
			if up == 0 and not n.away then
				n.away = true
				n.times += 1
			end
			if up == 0 and (n.age > math.max(1.6, n.life * 0.5) or (n.times >= 2 and not n.step)) then
				n.frame:Destroy()
				now_ = nil
			end
		end
		return
	end
	if n then
		n.away = false
		n.age += dt
		-- (The owner is heard out.)
		local life = if #queue > 0 and not n.step then math.min(n.life, 2.6) else n.life
		if n.age >= life then
			n.frame:Destroy()
			now_ = nil
		else
			local x = math.clamp(n.age / 0.3, 0, 1) - 1
			local off = math.clamp((life - n.age) / 0.18, 0.02, 1)
			n.scale.Scale = math.max(0.05, 1 + 2.9 * x ^ 3 + 1.9 * x ^ 2) * off * math.max(0.02, up)
			if n.edge then
				-- (Its edge breathes, slowly.)
				n.edge.Transparency = 0.22 - 0.22 * math.cos(n.age * 3)
			end
			if n.shine then
				n.shine.Position = UDim2.fromScale(-0.3 + math.clamp((n.age - 0.3) / 0.9, 0, 1) * 1.6, -0.5)
			end
			if n.step then
				n.step(n.age)
			end
		end
	elseif #queue > 0 then
		local next_ = table.remove(queue, 1)
		if next_ then
			draw(next_)
		end
	end
end

return Herald
