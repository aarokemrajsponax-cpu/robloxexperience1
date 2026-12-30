-- Writes a screen as JSON for tools/ui/render.py to draw: a way to look at it without Studio.
local serde = require("@lune/serde")
local fs = require("@lune/fs")

local function udim2(u)
	return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset }
end
local function colour(c)
	return { c.R, c.G, c.B }
end
local function get(inst, prop)
	local ok, v = pcall(function()
		return inst[prop]
	end)
	return if ok then v else nil
end
-- Small 3D pictures (ViewportFrames) are drawn by tools/view, each once, and laid in by render.py.
local views, order = {}, {}
local function picture(inst)
	local world, camera = inst:FindFirstChildOfClass("WorldModel"), inst:FindFirstChildOfClass("Camera")
	if not world or not camera then
		return nil
	end
	local say = { tostring(camera.CFrame), tostring(camera.FieldOfView) }
	for _, p in world:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(say, tostring(p.Color) .. tostring(p.Size) .. tostring(p.CFrame) .. tostring(p.Transparency))
		end
	end
	local key = table.concat(say, "|")
	if not views[key] then
		-- (Every one's drawn square: a wide one with that much more to see, for render.py to cut to its shape.)
		local wide = inst:GetAttribute("Aspect") or 1
		local fov = math.deg(2 * math.atan(math.tan(math.rad(camera.FieldOfView / 2)) * math.max(1, wide)))
		table.insert(order, { world = world:Clone(), camera = camera.CFrame, fov = fov })
		views[key] = "view" .. #order
	end
	return views[key]
end

local function dump(inst)
	local n = { class = inst.ClassName, name = inst.Name, kids = {} }
	if inst:IsA("GuiObject") then
		n.pos = udim2(inst.Position)
		n.size = udim2(inst.Size)
		n.anchor = { inst.AnchorPoint.X, inst.AnchorPoint.Y }
		n.rot = inst.Rotation
		n.bg = colour(inst.BackgroundColor3)
		n.bgT = inst.BackgroundTransparency
		n.visible = inst.Visible
		n.z = inst.ZIndex
		n.order = inst.LayoutOrder
		n.clip = inst.ClipsDescendants
		n.auto = inst.AutomaticSize.Name
		if inst:IsA("ViewportFrame") then
			n.picture = picture(inst)
			n.aspect = inst:GetAttribute("Aspect")
			n.pictureT = inst.ImageTransparency
			n.tint = colour(inst.ImageColor3)
		end
		if inst:IsA("ImageLabel") then
			n.image = inst.Image
			n.imageT = inst.ImageTransparency
			n.tint = colour(inst.ImageColor3)
			n.scaling = inst.ScaleType.Name
			n.rect = { inst.ImageRectOffset.X, inst.ImageRectOffset.Y, inst.ImageRectSize.X, inst.ImageRectSize.Y }
		end
		if inst:IsA("CanvasGroup") then
			n.groupT = inst.GroupTransparency
		end
		if inst:IsA("ScrollingFrame") then
			local cp = get(inst, "CanvasPosition")
			if cp and (cp.X ~= 0 or cp.Y ~= 0) then
				n.canvas = { cp.X, cp.Y }
			end
		end
		if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
			n.text = inst.Text
			n.rich = get(inst, "RichText") == true
			n.textSize = inst.TextSize
			n.textColor = colour(inst.TextColor3)
			n.textT = inst.TextTransparency
			n.xAlign = inst.TextXAlignment.Name
			n.yAlign = inst.TextYAlignment.Name
			n.wrap = inst.TextWrapped
			n.scaled = inst.TextScaled
			local trunc = get(inst, "TextTruncate")
			n.truncate = if trunc then trunc.Name else "None"
			local ff = get(inst, "FontFace")
			n.weight = if ff then ff.Weight.Name else "Regular"
			n.style = if ff then ff.Style.Name else "Normal"
			n.family = if ff then ff.Family else ""
		end
	elseif inst:IsA("ScreenGui") then
		n.order = inst.DisplayOrder
		n.enabled = inst.Enabled
		n.ignoreInset = get(inst, "IgnoreGuiInset") == true
	elseif inst:IsA("UICorner") then
		n.radius = { inst.CornerRadius.Scale, inst.CornerRadius.Offset }
	elseif inst:IsA("UIGradient") then
		local cs = {}
		for _, k in inst.Color.Keypoints do
			table.insert(cs, { k.Time, k.Value.R, k.Value.G, k.Value.B })
		end
		local ts = {}
		for _, k in inst.Transparency.Keypoints do
			table.insert(ts, { k.Time, k.Value })
		end
		n.colors = cs
		n.trans = ts
		n.rot = inst.Rotation
		n.offset = { inst.Offset.X, inst.Offset.Y }
		n.enabled = inst.Enabled
	elseif inst:IsA("UIStroke") then
		n.color = colour(inst.Color)
		n.thickness = inst.Thickness
		n.trans = inst.Transparency
		n.enabled = inst.Enabled
		n.mode = get(inst, "ApplyStrokeMode") and inst.ApplyStrokeMode.Name or nil
	elseif inst:IsA("UIScale") then
		n.scale = inst.Scale
	elseif inst:IsA("UIListLayout") then
		n.dir = inst.FillDirection.Name
		n.padding = { inst.Padding.Scale, inst.Padding.Offset }
		n.hAlign = inst.HorizontalAlignment.Name
		n.vAlign = inst.VerticalAlignment.Name
	elseif inst:IsA("UIPadding") then
		n.pad = { inst.PaddingTop.Offset, inst.PaddingBottom.Offset, inst.PaddingLeft.Offset, inst.PaddingRight.Offset }
		n.padS = { inst.PaddingTop.Scale, inst.PaddingBottom.Scale, inst.PaddingLeft.Scale, inst.PaddingRight.Scale }
	elseif inst:IsA("UITextSizeConstraint") then
		n.maxText = inst.MaxTextSize
		n.minText = inst.MinTextSize
	elseif inst:IsA("UIGridLayout") then
		n.cell = udim2(inst.CellSize)
		n.cellPad = udim2(inst.CellPadding)
		n.hAlign = inst.HorizontalAlignment.Name
	elseif inst:IsA("UISizeConstraint") then
		n.max = { inst.MaxSize.X, inst.MaxSize.Y }
		n.min = { inst.MinSize.X, inst.MinSize.Y }
	end
	for _, c in inst:GetChildren() do
		table.insert(n.kids, dump(c))
	end
	return n
end

local Draw = {}

-- What the screens are looked at on: a computer, a phone, a tablet; then a small window (the game
-- beside other panels in Studio), a phone with a notch down each side, and a big screen.
Draw.devices = {
	{ "desktop", 1280, 720, false },
	{ "phone", 844, 390, true },
	{ "tablet", 1080, 810, true },
	{ "window", 1000, 560, false },
	{ "notch", 750, 390, true },
	{ "big", 1920, 1080, false },
}
-- (DEVICE=phone: only that one. tools/check.sh runs them side by side.)
do
	local only = require("@lune/process").env.DEVICE
	if only and #only > 0 then
		for k = #Draw.devices, 1, -1 do
			if Draw.devices[k][1] ~= only then
				table.remove(Draw.devices, k)
			end
		end
	end
end
-- What's on a screen: straight on it, or on its stage when it's drawn bigger or smaller.
function Draw.on(playerGui, name)
	local g = playerGui:FindFirstChild(name)
	return g and (g:FindFirstChild("Stage") or g)
end

function Draw.screen(playerGui, viewport, file)
	local out = { viewport = viewport, guis = {} }
	for _, g in playerGui:GetChildren() do
		if g:IsA("ScreenGui") then
			table.insert(out.guis, dump(g))
		end
	end
	fs.writeFile(file, serde.encode("json", out))
end

-- Whether every word can be read, whole: nothing cut off, and nothing that had to be made tiny to fit.
-- Returns the first that can't be. (Look.settle is what fits them; in the game it sees to that itself.)
local function seen(o)
	while o do
		if o:IsA("GuiObject") and not o.Visible then
			return false
		elseif o:IsA("ScreenGui") then
			return o.Enabled
		end
		o = o.Parent
	end
	return false
end
function Draw.words(playerGui, Look, allow)
	local bad = nil
	for _, t in playerGui:GetDescendants() do
		if t:IsA("TextLabel") and #t.Text > 0 then
			local before = t.TextSize
			local by = Look.settle(t)
			if seen(t) and t.TextSize < 12.5 and before >= 12.5 then
				local say = string.format("%s '%s' from %g to %g", t:GetFullName(), t.Text, before, t.TextSize)
				if not allow or not string.find(say, allow) then
					bad = bad or say
					if Draw.loud then
						print("SMALL", by, say)
					end
				end
			end
		end
	end
	return bad
end

-- Every word there is on a screen just now, one after another.
function Draw.said(gui)
	local all = {}
	for _, t in gui:GetDescendants() do
		if (t:IsA("TextLabel") or t:IsA("TextButton")) and #t.Text > 0 and seen(t) then
			-- (As they're read: not what says which of them are in another colour.)
			table.insert(all, (string.gsub(t.Text, "<[^>]*>", "")))
		end
	end
	return table.concat(all, " | ")
end

-- Every small picture used, set out a long way apart in one world, with a camera for each.
function Draw.pictures(folder)
	local roblox = require("@lune/roblox")
	local V, CF = roblox.Vector3, roblox.CFrame
	local all = roblox.Instance.new("Folder")
	local shots = {}
	for k, v in order do
		local shift = CF.new(k * 300, 0, 0)
		for _, p in v.world:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame = shift * p.CFrame
			end
		end
		v.world.Parent = all
		local at = (shift * v.camera).Position
		local ahead = (shift * v.camera) * V.new(0, 0, -10)
		table.insert(shots, { name = "view" .. k, pos = { at.X, at.Y, at.Z }, look = { ahead.X, ahead.Y, ahead.Z }, fov = v.fov, exposure = -0.6, bloom = 0, clear = true })
	end
	local rgb = roblox.Color3.fromRGB
	require("../tools/view/export")(all, { ClockTime = 14, Brightness = 2, Ambient = rgb(150, 145, 170), OutdoorAmbient = rgb(150, 145, 170), ExposureCompensation = 0 }, folder .. "/pictures.json")
	fs.writeFile(folder .. "/pictures-shots.json", serde.encode("json", shots))
end

return Draw
