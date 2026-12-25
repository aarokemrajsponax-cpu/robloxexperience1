--!strict
-- Keeps the island moving: water falling off its edge, the fountains, the arrows on the elevator
-- running upward.

local Workspace = game:GetService("Workspace")

local LobbyView = {}

type Mover = { part: BasePart, base: CFrame, kind: string, n: number }
local movers: { Mover }? = nil
local count = 0
local lookAt = 0
local looks = 0

-- (Parts come in as the place loads, so the list is made again soon after, and then only now and then:
-- there are thousands to look through.)
local function gather(lobby: Instance): { Mover }
	local list: { Mover } = {}
	for _, d in lobby:GetDescendants() do
		if d:IsA("BasePart") then
			for _, kind in { "Fall", "Rise", "Jet" } do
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
		end
	end
	return list
end

function LobbyView.step(now: number)
	local lobby = Workspace:FindFirstChild("Lobby")
	if not lobby then
		return
	end
	if not movers or now >= lookAt then
		looks += 1
		lookAt = now + (if looks < 5 then 4 else 30)
		movers = gather(lobby)
	end
	count += 1
	for k, m in movers :: { Mover } do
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
