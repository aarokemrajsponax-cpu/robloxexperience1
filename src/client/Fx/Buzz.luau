--!strict
-- A gamepad or a phone shaken in your hands, for a moment. (Nothing happens on what can't, or with the calm
-- setting on.)

local HapticService = game:GetService("HapticService")
local SoundService = game:GetService("SoundService")
local Effects = require(script.Parent.Effects)

local Buzz = {}

local PAD = Enum.UserInputType.Gamepad1
local ends = 0
local taps: { [string]: any } = {}

local function motor(strength: number)
	pcall(function()
		HapticService:SetMotor(PAD, Enum.VibrationMotor.Large, strength)
	end)
end

-- `strength`: 0 to 1.
function Buzz.now(strength: number, seconds: number)
	if Effects.calm then
		return
	end
	local till = os.clock() + seconds
	ends = math.max(ends, till)
	motor(strength)
	task.delay(seconds, function()
		if ends <= till then
			motor(0)
		end
	end)
	-- (A phone's is one tap, a light one or a hard one.)
	pcall(function()
		local kind = if strength > 0.6 then "GameplayExplosion" elseif strength > 0.25 then "GameplayCollision" else "UIClick"
		local e = taps[kind]
		if not e then
			e = (Instance.new :: any)("HapticEffect")
			e.Type = (Enum :: any).HapticEffectType[kind]
			e.Parent = SoundService
			taps[kind] = e
		end
		e:Play()
	end)
end

return Buzz
