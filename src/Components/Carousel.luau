--!strict
--[[
  Fluent2 Carousel — horizontal paging viewport with dots + arrows.
  Children added via Add(instance) or props.children (array of instances).
]]

local Util = require(script.Parent.Parent.Util)
local Icons = require(script.Parent.Parent.Icons)

local Carousel = {}
Carousel.__index = Carousel

function Carousel.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Carousel)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._index = 1
	self._slides = {}

	local width: number = props.width or 400
	local height: number = props.height or 240
	local autoPlay: number = props.autoPlay or 0 -- seconds; 0 = off

	local root = Instance.new("Frame")
	root.Name = props.name or "Carousel"
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = UDim2.fromOffset(width, height)
	Util.corner(root, if props.radius == nil then 4 else props.radius)
	Util.applyBg(root, ctx.theme, props.bg or "colorNeutralBackground3")

	-- viewport: only one slide visible; slides stacked, we offset content
	local viewport = Instance.new("Frame")
	viewport.Name = "Viewport"
	viewport.BackgroundTransparency = 1
	viewport.BorderSizePixel = 0
	viewport.ClipsDescendants = true
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Parent = root
	self._viewport = viewport

	-- content row that shifts
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Size = UDim2.fromScale(1, 1)
	viewport.Content = nil
	content.Parent = viewport
	self._content = content

	-- arrows
	local function arrow(dir: number, xPos: number)
		local btn = Instance.new("TextButton")
		btn.Name = if dir > 0 then "Next" else "Prev"
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.BorderSizePixel = 0
		btn.Size = UDim2.fromOffset(28, 28)
		btn.AnchorPoint = Vector2.new(0.5, 0.5)
		btn.Position = UDim2.new(xPos, 0, 0.5, 0)
		btn.ZIndex = 5
		Util.corner(btn, 9999)
		Util.applyBg(btn, ctx.theme, "colorNeutralBackground1")
		local st = Util.stroke(btn, { name = "Border", thickness = 1 })
		Util.applyStrokeColor(st, ctx.theme, "colorNeutralStroke2")
		local icon = Icons.get(if dir > 0 then "chevron-right" else "chevron-left", 14, Color3.new(1, 1, 1))
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.ZIndex = 6
		icon.Parent = btn
		btn.MouseButton1Click:Connect(function()
			self:Step(dir)
		end)
		btn.Parent = root
		return btn
	end
	if props.arrows ~= false then
		self._prevBtn = arrow(-1, 20)
		self._nextBtn = arrow(1, 1 - 20)
	end

	-- dots
	local dots = Instance.new("Frame")
	dots.Name = "Dots"
	dots.BackgroundTransparency = 1
	dots.BorderSizePixel = 0
	dots.AutomaticSize = Enum.AutomaticSize.X
	dots.Size = UDim2.fromOffset(10, 8)
	dots.AnchorPoint = Vector2.new(0.5, 1)
	dots.Position = UDim2.new(0.5, 0, 1, -8)
	dots.ZIndex = 5
	Util.hlist(dots, 6, Enum.VerticalAlignment.Center)
	dots.Parent = root
	self._dots = dots

	local function rebuildDots()
		for _, c in ipairs(dots:GetChildren()) do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for i = 1, #self._slides do
			local d = Instance.new("Frame")
			d.Name = "Dot" .. i
			d.BorderSizePixel = 0
			d.Size = UDim2.fromOffset(if i == self._index then 16 else 6, 6)
			d.ZIndex = 6
			Util.corner(d, 9999)
			Util.applyBg(d, ctx.theme, if i == self._index then "colorBrandBackground" else "colorNeutralForeground4")
			d.Parent = dots
		end
	end
	self._rebuildDots = rebuildDots

	local function relayout()
		local n = #self._slides
		for i, slide in ipairs(self._slides) do
			slide.Size = UDim2.fromScale(1 / math.max(n, 1), 1)
			slide.Position = UDim2.fromScale((i - 1) / math.max(n, 1), 0)
		end
		-- shift content
		local target = -((self._index - 1) / math.max(n, 1)) * width
		Util.tween(content, { Position = UDim2.fromOffset(target, 0) }, 0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		rebuildDots()
	end
	self._relayout = relayout

	function self.Add(_self: any, slideInstance: Instance)
		slideInstance.Parent = content
		slideInstance.ZIndex = 1
		table.insert(self._slides, slideInstance)
		relayout()
		return slideInstance
	end

	function self.Step(_self: any, dir: number)
		local n = #self._slides
		if n == 0 then
			return
		end
		self._index = ((self._index - 1 + dir) % n) + 1
		relayout()
		if props.onIndexChange then
			(props.onIndexChange :: any)(self._index)
		end
	end

	function self.GoTo(_self: any, idx: number)
		local n = #self._slides
		if n == 0 then
			return
		end
		self._index = math.clamp(idx, 1, n)
		relayout()
	end

	-- initial slides
	for _, s in ipairs(props.slides or props.children or {}) do
		if typeof(s) == "Instance" then
			self:Add(s)
		end
	end

	-- autoplay
	if autoPlay > 0 then
		table.insert(self._conns, Util.track(function()
			task.wait(autoPlay)
			if self._index then
				self:Step(1)
			end
		end))
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root

	local theme = self.Theme
	local function paint()
		Util.applyBg(root, theme, props.bg or "colorNeutralBackground3")
		rebuildDots()
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Carousel.Set(self: any, key: string, value: any)
	if key == "index" then
		self:GoTo(value)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Carousel.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Carousel
