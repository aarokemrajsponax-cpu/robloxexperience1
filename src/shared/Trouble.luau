--!strict
-- For testing in Studio, and only there: whatever goes wrong is shown in a small box in the corner,
-- in words that can be photographed, so nobody has to go looking in the Output window. Players of
-- the real game never see it.

local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Trouble = {}

local MOST = 4 -- different things shown
local LONG = 260 -- letters of each

local function wrong(text: string, kind: Enum.MessageType): boolean
	return kind == Enum.MessageType.MessageError or (kind == Enum.MessageType.MessageWarning and string.find(text, "[Snatch a Cocoon]", 1, true) == 1)
end

local function short(text: string): string
	return if #text > LONG then string.sub(text, 1, LONG) .. "..." else text
end

-- `tell` hears each new thing that goes wrong on this side, once.
local function listen(tell: (string) -> ())
	local known: { [string]: boolean } = {}
	local n = 0
	local function hear(text: string, kind: Enum.MessageType)
		if n < MOST and wrong(text, kind) and not known[text] then
			known[text] = true
			n += 1
			tell(short(text))
		end
	end
	LogService.MessageOut:Connect(hear)
	-- (And whatever went wrong in the moments before this was listening.)
	for _, m in LogService:GetLogHistory() do
		if os.time() - m.timestamp < 20 then
			hear(m.message, m.messageType)
		end
	end
end

function Trouble.server()
	if RunService:IsStudio() then
		local all: { string } = {}
		listen(function(text)
			table.insert(all, "(server) " .. text)
			ReplicatedStorage:SetAttribute("Trouble", table.concat(all, "\n"))
		end)
	end
end

function Trouble.client(parent: Instance)
	if not RunService:IsStudio() then
		return
	end
	local mine: { string } = {}
	local label: TextLabel? = nil
	local gui: ScreenGui? = nil
	local function show()
		local server = ReplicatedStorage:GetAttribute("Trouble")
		local text = table.concat(mine, "\n")
		if type(server) == "string" then
			text = server .. (if text == "" then "" else "\n" .. text)
		end
		if text == "" then
			return
		end
		if not label then
			local g = Instance.new("ScreenGui")
			g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			g.Name = "Trouble"
			g.ResetOnSpawn = false
			g.DisplayOrder = 100
			g.Parent = parent
			local b = Instance.new("TextButton")
			b.Name = "Box"
			b.AnchorPoint = Vector2.new(0, 1)
			b.Position = UDim2.new(0, 8, 1, -8)
			b.Size = UDim2.new(0.42, 0, 0, 0)
			b.AutomaticSize = Enum.AutomaticSize.Y
			b.BackgroundColor3 = Color3.fromRGB(60, 18, 24)
			b.BorderSizePixel = 0
			b.Text = ""
			b.Parent = g
			local pad = Instance.new("UIPadding")
			pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
			pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
			pad.Parent = b
			local t = Instance.new("TextLabel")
			t.Name = "What"
			t.Size = UDim2.new(1, 0, 0, 0)
			t.AutomaticSize = Enum.AutomaticSize.Y
			t.BackgroundTransparency = 1
			t.TextColor3 = Color3.fromRGB(255, 236, 236)
			t.TextSize = 14
			t.TextWrapped = true
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.FontFace = Font.fromEnum(Enum.Font.Code)
			t.Parent = b
			b.Activated:Connect(function()
				g.Enabled = false
			end)
			gui, label = g, t
		end
		if label and gui then
			label.Text = "Only you see this, in Studio. Something went wrong: send a picture of this box. (Click it to hide it.)\n\n" .. text
			gui.Enabled = true
		end
	end
	listen(function(text)
		table.insert(mine, text)
		show()
	end)
	ReplicatedStorage:GetAttributeChangedSignal("Trouble"):Connect(show)
	show()
end

return Trouble
