--!strict
-- Puts little things away while they're too far off to see: what's indoors in bases down the road,
-- flowers, the bars of windows, the panels in an arena's walls. (There are eight houses full, and you're
-- only ever near one or two, so a phone has far less to draw. And from the island, every small thing in
-- the arena is put away, and the other way about.) The server's own copy is never touched: this is only what this
-- screen shows. Groups are made by Kit.group.

local Workspace = game:GetService("Workspace")

local Near = {}

type Group = { model: Model, home: Instance, at: Vector3, near: number }
local groups: { Group } = {}
local known: { [Instance]: boolean } = {}
local nextOne = 0
local lookAt = 0
local EACH = 6 -- how many are looked at each time
local JUMP = 150 -- (moved this far since last time: you've been taken somewhere, so all of them at once)
local was: Vector3? = nil

local function add(d: Instance)
	-- (Most of what's in a base is walls: they aren't asked twice.)
	if not d:IsA("Model") or known[d] then
		return
	end
	local at, near = d:GetAttribute("At"), d:GetAttribute("Near")
	if typeof(at) == "Vector3" and type(near) == "number" and d.Parent then
		known[d] = true
		table.insert(groups, { model = d, home = d.Parent, at = at, near = near })
	end
end

-- (Where they are: in the "Small" folder of the island and of the arena, or straight inside a place as
-- its "Far"; and straight inside each base.)
local function gather()
	local lobby, arena = Workspace:FindFirstChild("Lobby"), Workspace:FindFirstChild("Arena")
	for _, place in { lobby or false, arena or false } do
		local small, far = place and place:FindFirstChild("Small"), place and place:FindFirstChild("Far")
		if far then
			add(far)
		end
		if small then
			for _, d in small:GetChildren() do
				add(d)
			end
		end
	end
	local bases = lobby and lobby:FindFirstChild("Bases")
	if bases then
		for _, base in bases:GetChildren() do
			for _, d in base:GetChildren() do
				add(d)
			end
		end
	end
end

function Near.step(now: number, eye: Vector3)
	local jumped = was == nil or (eye - was :: Vector3).Magnitude > JUMP
	was = eye
	if now >= lookAt or jumped then
		lookAt = now + 5
		gather()
	end
	for _ = 1, if jumped then #groups else math.min(EACH, #groups) do
		nextOne = nextOne % #groups + 1
		local g = groups[nextOne]
		local far = (g.at - eye).Magnitude
		-- (A little further to go than to come back, so nothing comes and goes on the line.)
		if g.model.Parent and far > g.near * 1.12 then
			g.model.Parent = nil
		elseif not g.model.Parent and far < g.near and g.home.Parent then
			g.model.Parent = g.home
		end
	end
end

return Near
