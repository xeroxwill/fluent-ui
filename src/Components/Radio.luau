--!strict
--[[
  Fluent2 Radio — indicator 16 circular, label body1.
  RadioGroup is the vertical/horizontal group container with value binding.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)

local Radio = {}
Radio.__index = Radio

local SIZE = {
	small = { dot = 16, font = 12, pad = 6 },
	medium = { dot = 20, font = 14, pad = 8 },
	large = { dot = 24, font = 16, pad = 8 },
}

function Radio.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Radio)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local disabled: boolean = props.disabled == true
	local checked: boolean = props.checked == true
	local labelText: string = props.label or props.text or ""

	local root = Instance.new("TextButton")
	root.Name = props.name or "Radio"
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(0, cfg.dot + cfg.pad * 2)
	Util.hlist(root, 8, Enum.VerticalAlignment.Center)
	Util.padding(root, cfg.pad, cfg.pad, cfg.pad, cfg.pad)
	root.Parent = props.parent

	local indicator = Instance.new("Frame")
	indicator.Name = "Indicator"
	indicator.Size = UDim2.fromOffset(cfg.dot, cfg.dot)
	indicator.BackgroundTransparency = 1
	indicator.BorderSizePixel = 0
	Util.corner(indicator, 10000)
	indicator.Parent = root

	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.Size = UDim2.fromScale(1, 1)
	ring.BackgroundTransparency = 1
	ring.BorderSizePixel = 0
	Util.corner(ring, 10000)
	local ringStroke = Util.stroke(ring, { name = "RingStroke", thickness = 1 })
	ring.Parent = indicator

	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(math.floor(cfg.dot * 0.5), math.floor(cfg.dot * 0.5))
	Util.corner(dot, 10000)
	dot.Visible = checked
	dot.Parent = indicator

	local labelInst = Instance.new("TextLabel")
	labelInst.Name = "Label"
	labelInst.BackgroundTransparency = 1
	labelInst.BorderSizePixel = 0
	labelInst.Text = labelText
	labelInst.TextWrapped = true
	labelInst.TextXAlignment = Enum.TextXAlignment.Left
	labelInst.AutomaticSize = Enum.AutomaticSize.X
	labelInst.Size = UDim2.new(0, 0, 1, 0)
	labelInst.Parent = root

	self.Instance = root
	self.Root = root
	self.Indicator = indicator
	self.Label = labelInst
	self.Dot = dot
	self._checked = checked
	self._disabled = disabled
	self._cfg = cfg

	local theme = self.Theme
	local function paint()
		local ringCol: Color3, ringAlpha: number, dotCol: Color3, fgCol: Color3
		if disabled then
			ringCol, ringAlpha = theme:color("colorNeutralStrokeDisabled")
			dotCol = theme:color("colorNeutralForegroundDisabled")
			fgCol = theme:color("colorNeutralForegroundDisabled")
		elseif checked then
			ringCol, ringAlpha = theme:color("colorCompoundBrandStroke")
			dotCol = theme:color("colorCompoundBrandForeground1")
			fgCol = theme:color("colorNeutralForeground1")
		elseif self._state == "hover" then
			ringCol, ringAlpha = theme:color("colorNeutralStrokeAccessibleHover")
			dotCol = theme:color("colorCompoundBrandForeground1Hover")
			fgCol = theme:color("colorNeutralForeground2Hover")
		else
			ringCol, ringAlpha = theme:color("colorNeutralStrokeAccessible")
			dotCol = theme:color("colorCompoundBrandForeground1")
			fgCol = theme:color("colorNeutralForeground2")
		end
		ringStroke.Color = ringCol
		ringStroke.Transparency = 1 - ringAlpha
		dot.BackgroundColor3 = dotCol
		dot.Visible = checked
		labelInst.TextColor3 = fgCol
		labelInst.TextTransparency = 0
		labelInst.Font = Theme.fontForWeight(400)
		labelInst.TextSize = cfg.font
		labelInst.LineHeight = 20 / cfg.font
	end
	self._state = "rest"
	paint()

	if not disabled then
		table.insert(self._conns, root.MouseEnter:Connect(function()
			self._state = "hover"
			paint()
		end))
		table.insert(self._conns, root.MouseLeave:Connect(function()
			self._state = "rest"
			paint()
		end))
		table.insert(self._conns, root.MouseButton1Click:Connect(function()
			if not self._checked then
				self._checked = true
				paint()
				if props.onChange then
					(props.onChange :: any)(true)
				end
				if props.onSelect then
					(props.onSelect :: any)(props.value)
				end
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

function Radio.Set(self: any, key: string, value: any)
	if key == "checked" then
		self._checked = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "label" then
		self.Label.Text = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Radio.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

-- ------------------------------------------------------------------
-- RadioGroup: vertical or horizontal group bound to a value.
-- props: items = {{value=, label=, disabled=}}, value, onChange, direction
-- ------------------------------------------------------------------

local RadioGroup = {}
RadioGroup.__index = RadioGroup

function RadioGroup.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, RadioGroup)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._radios = {}

	local root = Instance.new("Frame")
	root.Name = props.name or "RadioGroup"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.Size = UDim2.fromOffset(props.width or 300, 0)
	if props.direction == "horizontal" then
		Util.hlist(root, 12, Enum.VerticalAlignment.Center)
	else
		Util.vlist(root, 4, Enum.HorizontalAlignment.Left)
	end
	root.Parent = props.parent

	local current = props.value
	local items = props.items or {}

	local function selectValue(v: any, radio: any)
		current = v
		for _, r in ipairs(self._radios) do
			if r ~= radio then
				r:Set("checked", false)
			end
		end
		if props.onChange then
			(props.onChange :: any)(v)
		end
	end

	for i, item in ipairs(items) do
		local r: any
		r = Radio.new({
			ctx = ctx,
			label = item.label or tostring(item.value),
			checked = item.value == current,
			disabled = item.disabled,
			value = item.value,
			size = props.size,
			layoutOrder = i,
			parent = root,
			onSelect = function(v: any)
				selectValue(v, r)
			end,
		})
		table.insert(self._radios, r)
	end

	self.Instance = root
	self.Root = root

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
	end))

	return self
end

function RadioGroup.GetValue(self: any): any
	-- find checked
	for _, r in ipairs(self._radios) do
		if r._checked then
			return r.Props.value
		end
	end
	return nil
end

function RadioGroup.Set(self: any, key: string, value: any)
	if key == "value" then
		for _, r in ipairs(self._radios) do
			r:Set("checked", r.Props.value == value)
		end
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function RadioGroup.Destroy(self: any)
	Util.disconnectAll(self._conns)
	for _, r in ipairs(self._radios) do
		r:Destroy()
	end
	if self.Instance then
		self.Instance:Destroy()
	end
end

return {
	new = Radio.new,
	Group = RadioGroup,
}
