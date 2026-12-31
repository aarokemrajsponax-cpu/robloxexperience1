--!strict
-- Keeps the island moving: water falling off its edge, the fountains, the arrows on the elevator
-- running upward.

local Workspace = game:GetService("Workspace")

local LobbyView = {}

type Mover = { part: BasePart, base: CFrame, kind: string, n: number }
local movers: { Mover } = {}
local count = 0
local lookAt = 0
local looks = 0

-- (Parts come in as the place loads, so the list is made again soon after, and then only now and then. There
-- are thousands to look through, so it's never done all in one frame; and nothing that moves is among the little
-- things: see Kit.group.)
local LOOKING = 0.0007 -- seconds of a frame
local KINDS = { "Fall", "Rise", "Jet" }
local still: { Instance } = {} -- left to look at...
local list: { Mover } = {} -- ...and what's been found so far
local function gather()
	local from = os.clock()
	while #still > 0 and os.clock() - from < LOOKING do
		local d = table.remove(still) :: Instance
		if d:IsA("BasePart") then
			for _, kind in KINDS do
				local n = d:GetAttribute(kind)
				if type(n) == "number" then
					local base = d:GetAttribute("Base")
					if typeof(base) ~= "CFrame" then
						base = d.CFrame
						d:SetAttribute("Base", base)
					end
					table.insert(list, { part = d, base = base :: CFrame, kind = kind, n = n })
				end
			end
		elseif d:GetAttribute("Near") == nil then
			for _, one in d:GetChildren() do
				table.insert(still, one)
			end
		end
	end
	if #still == 0 then
		movers = list
	end
end

function LobbyView.step(now: number)
	local lobby = Workspace:FindFirstChild("Lobby")
	if not lobby then
		return
	end
	if now >= lookAt then
		looks += 1
		lookAt = now + (if looks < 5 then 4 else 30)
		still, list = lobby:GetChildren(), {}
	end
	if #still > 0 then
		gather()
	end
	count += 1
	for k, m in movers do
		if m.kind == "Rise" then
			local t = (now * 0.7 + m.n * 0.5) % 1
			m.part.Transparency = 0.75 - 0.75 * math.sin(t * math.pi)
			m.part.CFrame = m.base + Vector3.new(0, t * 1.6 - 0.8, 0)
		elseif m.kind == "Jet" then
			if (count + k) % 2 == 0 then
				m.part.CFrame = m.base * CFrame.new(0, math.sin(now * 5 + m.n * 1.1) * 0.45, math.sin(now * 3.2 + m.n * 2) * 0.12)
			end
		elseif (count + k) % 3 == 0 then
			m.part.CFrame = m.base * CFrame.new(math.sin(now * 2.2 + m.n * 2) * 0.35, 0, math.sin(now * 3.1 + m.n) * 0.25)
			m.part.Transparency = 0.25 + math.sin(now * 4 + m.n * 3) * 0.08
		end
	end
end

return LobbyView
