--!strict
--[[
  Fluent2 Rating — star rating (text glyphs ★ ☆).
  sizes small(14)/medium(20)/large(28); 0..max stars, optional half steps.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)

local Rating = {}
Rating.__index = Rating

function Rating.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Rating)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local maxStars: number = props.max or 5
	local value: number = props.value or 0
	local interactive: boolean = props.interactive == true
	local size: string = props.size or "medium"
	local fontSize = if size == "small" then 14 elseif size == "large" then 28 else 20
	local filledColor: string = props.filledColor or "colorPaletteDarkOrangeForeground1"
	local emptyColor: string = props.emptyColor or "colorNeutralForeground3"

	local root = Instance.new("Frame")
	root.Name = props.name or "Rating"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(10, fontSize + 4)
	Util.hlist(root, 2, Enum.VerticalAlignment.Center)

	local starLabels: { TextLabel } = {}
	self._starLabels = starLabels

	for i = 1, maxStars do
		local star = Instance.new(interactive and "TextButton" or "TextLabel")
		star.Name = "Star" .. i
		star.Text = "★"
		star.BackgroundTransparency = 1
		star.BorderSizePixel = 0
		star.Font = Theme.fontForWeight(400)
		star.TextSize = fontSize
		star.Size = UDim2.fromOffset(fontSize + 2, fontSize + 4)
		star.LayoutOrder = i
		if interactive then
			local btn = star :: TextButton
			btn.AutoButtonColor = false
			local idx = i
			btn.MouseButton1Click:Connect(function()
				self:SetValue(idx)
				if props.onChange then
					(props.onChange :: any)(idx)
				end
			end)
			btn.MouseEnter:Connect(function()
				self:_preview(idx)
			end)
			btn.MouseLeave:Connect(function()
				self:_preview(nil)
			end)
		end
		star.Parent = root
		table.insert(starLabels, star :: any)
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self._value = value
	self._max = maxStars
	self._filledColor = filledColor
	self._emptyColor = emptyColor
	self._previewValue = nil

	local theme = self.Theme
	local function paint()
		local shown = self._previewValue or self._value
		for i, star in ipairs(starLabels) do
			local filled = i <= math.floor(shown)
			star.TextColor3 = theme:color(if filled then filledColor else emptyColor)
			star.TextTransparency = 0
		end
	end
	paint()
	self._paint = paint

	function self.SetValue(_self: any, v: number)
		self._value = math.clamp(v, 0, self._max)
		paint()
	end
	function self.GetValue(_self: any): number
		return self._value
	end
	function self._preview(_self: any, v: number?)
		self._previewValue = v
		paint()
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Rating.Set(self: any, key: string, value: any)
	if key == "value" then
		self:SetValue(value)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "layoutOrder" or key == "zIndex" or key == "position" then
		(self.Root :: any)[key] = value
	end
end

function Rating.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Rating
