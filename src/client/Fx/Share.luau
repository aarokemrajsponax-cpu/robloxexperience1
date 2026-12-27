--!strict
-- A picture of a moment worth showing off, and Roblox's own way of sending it to somebody: the phone's
-- share sheet, with a link to the game on it (or a picture to keep, where there's no such thing). Only
-- ever because a player pressed for it.

local CaptureService = game:GetService("CaptureService")

local Share = {}
Share.WAIT = 3 -- seconds a picture gets to be taken in, before it's given up on

local busy = false

-- `clear` takes what shouldn't be in the picture off the screen and `back` puts it back, whatever
-- happens. `told`: whether there was a picture to send.
function Share.now(clear: () -> (), back: () -> (), told: (ok: boolean) -> ())
	if busy then
		return
	end
	busy = true
	local over = false
	local function done(ok: boolean)
		if not over then
			over, busy = true, false
			back()
			told(ok)
		end
	end
	clear()
	-- (A moment for the screen to be drawn without them.)
	task.delay(0.1, function()
		local asked = pcall(function()
			CaptureService:CaptureScreenshot(function(id: any)
				if over then
					return
				end
				local sent = pcall(function()
					CaptureService:PromptShareCapture(Content.fromUri(id), "hatch", function() end, function() end)
				end)
				done(sent)
			end)
		end)
		if not asked then
			done(false)
		end
	end)
	task.delay(Share.WAIT, function()
		done(false)
	end)
end

return Share
