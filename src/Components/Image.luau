--!strict
--[[
  Fluent2 Image — image placeholder with fit modes.
  Roblox has no <img>; we use an ImageLabel when props.imageId is given,
  otherwise a styled placeholder frame.
]]

local Util = require(script.Parent.Parent.Util)

local Image = {}
Image.__index = Image

local FIT = {
	none = Enum.ScaleType.Stretch,
	stretch = Enum.ScaleType.Stretch,
	uniform = Enum.ScaleType.Fit,
	uniformToFill = Enum.ScaleType.Crop,
	crop = Enum.ScaleType.Crop,
}

function Image.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Image)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local root: GuiObject
	local isImage = props.imageId ~= nil or props.image ~= nil

	if isImage then
		local img = Instance.new("ImageLabel")
		img.Name = props.name or "Image"
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Image = if type(props.imageId) == "number" then "rbxassetid://" .. tostring(props.imageId) else tostring(props.image or props.imageId or "")
		img.ScaleType = FIT[props.fit or "uniform"] or Enum.ScaleType.Fit
		img.Size = props.size or UDim2.fromOffset(props.width or 200, props.height or 200)
		img.ImageColor3 = props.imageColor3 or Color3.fromRGB(255, 255, 255)
		img.ImageTransparency = props.imageTransparency or 0
		img.ZIndex = props.zIndex or 1
		img.LayoutOrder = props.layoutOrder or 0
		img.Visible = props.visible ~= false
		img.Parent = props.parent
		root = img
	else
		local frame = Instance.new("Frame")
		frame.Name = props.name or "Image"
		frame.BorderSizePixel = 0
		frame.Size = props.size or UDim2.fromOffset(props.width or 200, props.height or 200)
		frame.ZIndex = props.zIndex or 1
		frame.LayoutOrder = props.layoutOrder or 0
		frame.Visible = props.visible ~= false
		Util.corner(frame, if props.radius == "circular" then 9999 else (props.radius or 0))
		Util.applyBg(frame, ctx.theme, props.bg or "colorNeutralBackground3")
		if props.ring then
			local stroke = Util.stroke(frame, { name = "Ring", thickness = 2 })
			Util.applyStrokeColor(stroke, ctx.theme, "colorNeutralStroke2")
			self.Ring = stroke
		end
		frame.Parent = props.parent
		root = frame
	end

	self.Instance = root
	self.Root = root

	table.insert(self._conns, ctx:subscribe(function(_newTheme: any)
		self.Theme = _newTheme
		if not isImage and self.Root:IsA("Frame") then
			Util.applyBg(self.Root, _newTheme, props.bg or "colorNeutralBackground3")
		end
	end))

	return self
end

function Image.Set(self: any, key: string, value: any)
	if key == "image" or key == "imageId" then
		if self.Instance:IsA("ImageLabel") then
			self.Instance.Image = if type(value) == "number" then "rbxassetid://" .. tostring(value) else tostring(value)
		end
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "size" then
		self.Root.Size = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Image.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Image
