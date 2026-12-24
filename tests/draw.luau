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
		n.ignoreInset = inst.IgnoreGuiInset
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

return function(playerGui, viewport, file)
	local out = { viewport = viewport, guis = {} }
	for _, g in playerGui:GetChildren() do
		if g:IsA("ScreenGui") then
			table.insert(out.guis, dump(g))
		end
	end
	fs.writeFile(file, serde.encode("json", out))
end
