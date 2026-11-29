--!strict
--[[
  Fluent2 Slider — horizontal (and vertical) range control.
  small: thumb 16, rail 2, minHeight 24, minWidth 120
  medium: thumb 20, rail 4, minHeight 32, minWidth 120
  thumb = brand fill + white inset ring + 1px stroke1 border.
]]

local UserInputService = game:GetService("UserInputService")

local Util = require(script.Parent.Parent.Util)

local Slider = {}
Slider.__index = Slider

local SIZE = {
	small = { thumb = 16, rail = 2, minH = 24, minW = 120, labelPad = 4 },
	medium = { thumb = 20, rail = 4, minH = 32, minW = 120, labelPad = 6 },
}

local function clamp(v: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, v))
end

function Slider.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Slider)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local minV: number = props.min or 0
	local maxV: number = props.max or 100
	local step: number = props.step or 1
	local value: number = clamp(props.value or minV, minV, maxV)
	local disabled: boolean = props.disabled == true
	local vertical: boolean = props.orientation == "vertical"
	local trackW: number = props.width or cfg.minW
	local trackH: number = cfg.minH

	-- root container
	local root = Instance.new("Frame")
	root.Name = props.name or "Slider"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = if vertical
		then UDim2.fromOffset(cfg.thumb + 16, trackW)
		else UDim2.fromOffset(trackW, trackH)
	root.Parent = props.parent

	-- rail + fill live in an inner "track" frame centered in root
	local _railPad = cfg.thumb -- room for thumb overhang
	local trackFrame = Instance.new("Frame")
	trackFrame.Name = "TrackFrame"
	trackFrame.BackgroundTransparency = 1
	trackFrame.BorderSizePixel = 0
	if vertical then
		trackFrame.AnchorPoint = Vector2.new(0.5, 0)
		trackFrame.Position = UDim2.fromScale(0.5, 0)
		trackFrame.Size = UDim2.fromOffset(cfg.rail, trackW)
	else
		trackFrame.AnchorPoint = Vector2.new(0, 0.5)
		trackFrame.Position = UDim2.fromScale(0, 0.5)
		trackFrame.Size = UDim2.fromOffset(trackW, cfg.rail)
	end
	trackFrame.Parent = root

	-- rail background
	local rail = Instance.new("Frame")
	rail.Name = "Rail"
	rail.Size = UDim2.fromScale(1, 1)
	rail.BorderSizePixel = 0
	Util.corner(rail, 10000)
	rail.Parent = trackFrame

	-- active fill (brand)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	Util.corner(fill, 10000)
	fill.Parent = trackFrame

	-- thumb
	local thumb = Instance.new("Frame")
	thumb.Name = "Thumb"
	thumb.Size = UDim2.fromOffset(cfg.thumb, cfg.thumb)
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.BorderSizePixel = 0
	Util.corner(thumb, 10000)
	thumb.ZIndex = 3
	thumb.Parent = root
	-- white inset ring
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromScale(0.6, 0.6)
	ring.BorderSizePixel = 0
	Util.corner(ring, 10000)
	ring.ZIndex = 2
	ring.Parent = thumb
	local thumbStroke = Util.stroke(thumb, { name = "ThumbStroke" })

	self.Instance = root
	self.Root = root
	self.Rail = rail
	self.Fill = fill
	self.Thumb = thumb
	self._cfg = cfg
	self._min = minV
	self._max = maxV
	self._step = step
	self._value = value
	self._disabled = disabled
	self._vertical = vertical
	self._trackW = trackW

	local theme = self.Theme

	local function fraction(): number
		if maxV == minV then
			return 0
		end
		return (self._value - minV) / (maxV - minV)
	end

	local function layout()
		local f = fraction()
		if self._vertical then
			-- bottom = value
			thumb.Position = UDim2.fromOffset(math.floor(cfg.thumb / 2), math.floor(trackW - f * trackW))
			fill.AnchorPoint = Vector2.new(0, 1)
			fill.Position = UDim2.fromScale(0, 1)
			fill.Size = UDim2.fromScale(1, f)
		else
			thumb.Position = UDim2.fromOffset(math.floor(f * trackW), math.floor(root.AbsoluteSize.Y > 0 and root.AbsoluteSize.Y / 2 or cfg.minH / 2))
			fill.AnchorPoint = Vector2.new(0, 0)
			fill.Position = UDim2.fromScale(0, 0)
			fill.Size = UDim2.fromScale(f, 1)
		end
	end

	local function paint()
		-- rail
		local railCol, railAlpha = theme:color("colorNeutralStrokeAccessible")
		if self._disabled then
			railCol, railAlpha = theme:color("colorNeutralBackgroundDisabled")
		end
		rail.BackgroundColor3 = railCol
		rail.BackgroundTransparency = 1 - railAlpha
		-- fill
		local fillCol, fillAlpha = theme:color("colorCompoundBrandBackground")
		if self._disabled then
			fillCol, fillAlpha = theme:color("colorNeutralForegroundDisabled")
		end
		fill.BackgroundColor3 = fillCol
		fill.BackgroundTransparency = 1 - fillAlpha
		-- thumb
		local thumbCol, thumbAlpha = theme:color(if self._disabled then "colorNeutralBackgroundDisabled" else "colorCompoundBrandBackground")
		thumb.BackgroundColor3 = thumbCol
		thumb.BackgroundTransparency = 1 - thumbAlpha
		ring.BackgroundColor3 = theme:color("colorNeutralBackground1")
		ring.BackgroundTransparency = 0
		local borderCol, borderAlpha = theme:color(if self._disabled then "colorNeutralForegroundDisabled" else "colorNeutralStroke1")
		thumbStroke.Color = borderCol
		thumbStroke.Transparency = 1 - borderAlpha
		layout()
	end

	-- interaction: click/drag on root
	local dragging = false
	local function valueFromPosition(x: number, y: number): number
		local f: number
		if self._vertical then
			f = 1 - clamp((y - root.AbsolutePosition.Y) / math.max(trackW, 1), 0, 1)
		else
			f = clamp((x - root.AbsolutePosition.X) / math.max(trackW, 1), 0, 1)
		end
		local raw = minV + f * (maxV - minV)
		local snapped = math.round(raw / step) * step
		return clamp(snapped, minV, maxV)
	end

	local function setValue(v: number)
		v = clamp(v, minV, maxV)
		if v ~= self._value then
			self._value = v
			layout()
			if props.onChange then
				(props.onChange :: any)(v)
			end
		end
	end

	paint()

	if not disabled then
		table.insert(self._conns, root.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				setValue(valueFromPosition(input.Position.X, input.Position.Y))
			end
		end))
		table.insert(self._conns, UserInputService.InputChanged:Connect(function(input: InputObject)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				setValue(valueFromPosition(input.Position.X, input.Position.Y))
			end
		end))
		table.insert(self._conns, UserInputService.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))
	else
		root.Active = false
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Slider.GetValue(self: any): number
	return self._value
end

function Slider.Set(self: any, key: string, value: any)
	if key == "value" then
		self._value = clamp(value, self._min, self._max)
		self.Ctx:setTheme(self.Theme)
	elseif key == "disabled" then
		self._disabled = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Slider.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Slider
