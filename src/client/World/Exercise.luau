--!strict
-- (Build 122) The treadmills, on this guest's screen: E on one (the Luxe Lounge's, or the one in
-- their Suite's gym) asks the server to put them on it (server/Seating checks it's real, near and,
-- the golden one, theirs). While the server says they're on it ("Exercise" = "treadmill") they run
-- by themselves, in their character's own run, and a Get off key at the foot of the screen steps
-- them down. Every second on it (or on the Suite's spin bike, ridden from its seat) trains Speed for
-- Steal a Luxe, counted on the server.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Root = require(script.Parent.Parent.UI.Root)
local Theme = require(script.Parent.Parent.UI.Theme)
local Toast = require(script.Parent.Parent.UI.Toast)
local Sound = require(script.Parent.Parent.Sound)

local Exercise = {}

local player = Players.LocalPlayer
local busy = false
local track: AnimationTrack? = nil
local offKey: TextButton? = nil

local function ask(request: { [string]: any }): any
	local ok, result = pcall(function()
		return Remotes.func("SitAsk"):InvokeServer(request)
	end)
	return if ok then result else nil
end

-- On the treadmill nearest this guest: the Lounge's (`suite` false) or their Suite gym's.
function Exercise.run(suite: boolean)
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		local r = ask({ op = "run", suite = suite })
		if type(r) == "table" and r.ok then
			pcall(function()
				Sound.play("chair", 0.35)
			end)
		elseif type(r) == "table" and type(r.why) == "string" then
			Toast.show("The treadmill", r.why, 3)
		end
		busy = false
	end)
end

function Exercise.off()
	task.spawn(ask, { op = "stand" })
end

-- The character's own run (its Animate script's), looped while on the belt.
local function runTrack(character: Model): AnimationTrack?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local animate = character:FindFirstChild("Animate")
	if not animator or not animate then
		return nil
	end
	local source: Animation? = nil
	for _, name in { "run", "walk" } do
		local folder = animate:FindFirstChild(name)
		local anim = folder and folder:FindFirstChildOfClass("Animation")
		if anim and anim.AnimationId ~= "" then
			source = anim
			break
		end
	end
	if not source then
		return nil
	end
	local ok, t = pcall(function()
		return (animator :: Animator):LoadAnimation(source :: Animation)
	end)
	if not ok or not t then
		return nil
	end
	t.Looped = true
	t.Priority = Enum.AnimationPriority.Action
	return t
end

local function showOff(on: boolean)
	if on and not offKey then
		local k = Theme.key(Root.hud, "Get off", true, Exercise.off, 170)
		k.Name = "GetOff"
		k.AnchorPoint = Vector2.new(0.5, 1)
		k.Position = UDim2.new(0.5, 0, 1, -96)
		offKey = k
	elseif not on and offKey then
		offKey:Destroy()
		offKey = nil
	end
end

local function refresh()
	local using = player:GetAttribute("Exercise")
	local onBelt = using == "treadmill"
	showOff(onBelt)
	local character = player.Character
	if onBelt and character and not track then
		local t = runTrack(character)
		if t then
			t:Play(0.2)
			pcall(function()
				t:AdjustSpeed(1.15)
			end)
		end
		track = t
	elseif not onBelt and track then
		pcall(function()
			(track :: AnimationTrack):Stop(0.2)
		end)
		track = nil
	end
end

-- Whether this guest runs on a treadmill now.
function Exercise.running(): boolean
	return player:GetAttribute("Exercise") == "treadmill"
end

function Exercise.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt:GetAttribute("Use") ~= "treadmill" then
			return
		end
		-- The Lounge's treadmills carry the house's prompt; the Suite's is a piece of the guest's
		-- own Suite (its UsePrompt).
		Exercise.run(prompt.Name ~= "TreadmillPrompt")
	end)
	player:GetAttributeChangedSignal("Exercise"):Connect(refresh)
	player.CharacterAdded:Connect(function()
		track = nil
		task.defer(refresh)
	end)
	refresh()
end

return Exercise
