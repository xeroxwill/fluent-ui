--!strict
--[[
  Fluent2 TabList — horizontal tab strip with underline indicator.
  Tabs: {key=, label=, icon=, disabled=}.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local TabList = {}
TabList.__index = TabList

local TAB_H = 40
local TAB_PAD = { small = { 4, 6 }, medium = { 6, 10 }, large = { 10, 14 } } -- vertical, horizontal

function TabList.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, TabList)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._tabs = {}

	local tabs: any = props.tabs or {}
	local selectedKey: any = props.selected or (if tabs[1] then (if type(tabs[1]) == "table" then tabs[1].key or tabs[1].label else tabs[1]) else nil)
	local size: string = props.size or "medium"
	local padV, padH = TAB_PAD[size][1], TAB_PAD[size][2]

	local root = Instance.new("Frame")
	root.Name = props.name or "TabList"
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(10, TAB_H)
	Util.hlist(root, 2, Enum.VerticalAlignment.Bottom)

	-- bottom divider
	local divider = Instance.new("Frame")
	divider.Name = "Divider"
	divider.BorderSizePixel = 0
	divider.Size = UDim2.new(1, 0, 0, 1)
	divider.AnchorPoint = Vector2.new(0, 1)
	divider.Position = UDim2.fromScale(0, 1)
	divider.ZIndex = 3
	Util.applyBg(divider, ctx.theme, "colorNeutralStroke2")
	divider.Parent = root

	-- moving indicator
	local indicator = Instance.new("Frame")
	indicator.Name = "Indicator"
	indicator.BorderSizePixel = 0
	indicator.Size = UDim2.fromOffset(0, 2)
	indicator.AnchorPoint = Vector2.new(0, 1)
	indicator.Position = UDim2.fromScale(0, 1)
	indicator.ZIndex = 4
	indicator.Visible = false
	Util.applyBg(indicator, ctx.theme, "colorBrandBackground")
	Util.corner(indicator, 1)
	indicator.Parent = root

	local function moveIndicator(target: TextButton?)
		if not target then
			indicator.Visible = false
			return
		end
		indicator.Visible = true
		-- parent-relative position
		local pos = target.Position
		local _sizeUDim = target.Size
		Util.tween(indicator, {
			Size = UDim2.fromOffset(math.floor(target.AbsoluteSize.X), 2),
			Position = UDim2.fromOffset(math.floor(pos.X.Offset), TAB_H),
		}, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end

	local buttons: { [any]: TextButton } = {}
	self._buttons = buttons
	self._indicator = indicator

	local function select(key: any, fire: boolean?)
		if key == selectedKey and fire ~= true then
			-- still move indicator (initial)
		end
		selectedKey = key
		for k, btn in pairs(buttons) do
			local isSelected = k == selectedKey
			btn.Font = Theme.fontForWeight(if isSelected then 600 else 400)
			Util.applyText(btn, self.Theme, if isSelected then "colorNeutralForeground1" else "colorNeutralForeground2")
			if btn:FindFirstChild("Icon") then
				-- icon is a sibling Frame named by Icons.get
			end
		end
		moveIndicator(buttons[selectedKey])
		if fire and props.onSelect then
			(props.onSelect :: any)(selectedKey)
		end
	end
	self._select = select

	local order = 0
	for _, tab in ipairs(tabs) do
		order += 1
		local key = if type(tab) == "table" then tab.key or tab.label else tab
		local label = if type(tab) == "table" then tab.label or tostring(tab.key) else tostring(tab)
		local disabled = if type(tab) == "table" then tab.disabled == true else false

		local btn = Instance.new("TextButton")
		btn.Name = "Tab"
		btn.Text = label
		btn.AutoButtonColor = false
		btn.BorderSizePixel = 0
		btn.Font = Theme.fontForWeight(400)
		btn.TextSize = if size == "large" then 16 else 14
		btn.LineHeight = 20 / (if size == "large" then 16 else 14)
		btn.AutomaticSize = Enum.AutomaticSize.X
		btn.Size = UDim2.fromOffset(0, TAB_H)
		btn.LayoutOrder = order
		btn.ZIndex = 2
		btn.BackgroundColor3 = Color3.new(0, 0, 0)
		btn.BackgroundTransparency = 1
		Util.padding(btn, padV, padH, padV, padH)

		if type(tab) == "table" and tab.icon then
			-- icon + label as hlist: convert button into frame-like with inner label
			-- simpler: prepend icon via rich text not available; use a child frame
			btn.Text = ""
			Util.hlist(btn, 6, Enum.VerticalAlignment.Center)
			local icon = Icons.get(tab.icon, 16, Color3.new(1, 1, 1))
			icon.LayoutOrder = 0
			icon.Parent = btn
			local inner = Instance.new("TextLabel")
			inner.BackgroundTransparency = 1
			inner.BorderSizePixel = 0
			inner.Text = label
			inner.Font = Theme.fontForWeight(400)
			inner.TextSize = if size == "large" then 16 else 14
			inner.LineHeight = 20 / (if size == "large" then 16 else 14)
			inner.AutomaticSize = Enum.AutomaticSize.X
			inner.Size = UDim2.fromOffset(0, 20)
			inner.LayoutOrder = 1
			inner.ZIndex = 2
			inner.Name = "InnerLabel"
			inner.Parent = btn
			Util.applyText(inner, ctx.theme, "colorNeutralForeground2")
			-- hover handlers use inner
			if not disabled then
				btn.MouseEnter:Connect(function()
					Util.applyBg(btn, self.Theme, "colorTransparentBackground")
					btn.BackgroundTransparency = 0
					Util.applyBg(btn, self.Theme, "colorNeutralBackground1Hover")
					Util.applyText(inner, self.Theme, "colorNeutralForeground1")
				end)
				btn.MouseLeave:Connect(function()
					btn.BackgroundTransparency = 1
					Util.applyText(inner, self.Theme, if key == selectedKey then "colorNeutralForeground1" else "colorNeutralForeground2")
				end)
			end
		end

		if disabled then
			Util.applyText(if btn:FindFirstChild("InnerLabel") then (btn:FindFirstChild("InnerLabel") :: TextLabel) else btn, ctx.theme, "colorNeutralForegroundDisabled")
			btn.Active = false
		else
			if not btn:FindFirstChild("InnerLabel") then
				Util.applyText(btn, ctx.theme, "colorNeutralForeground2")
			end
			btn.MouseButton1Click:Connect(function()
				select(key, true)
			end)
		end

		btn.Parent = root
		buttons[key] = btn
		table.insert(self._tabs, { key = key, btn = btn })
	end

	-- set initial selection after layout
	task.defer(function()
		select(selectedKey, false)
	end)

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root

	local theme = self.Theme
	local function paint()
		Util.applyBg(divider, theme, "colorNeutralStroke2")
		Util.applyBg(indicator, theme, "colorBrandBackground")
		for key, btn in pairs(buttons) do
			local inner = btn:FindFirstChild("InnerLabel") :: TextLabel?
			local target = if inner then inner else btn
			Util.applyText(target, theme, if key == selectedKey then "colorNeutralForeground1" else "colorNeutralForeground2")
			target.Font = Theme.fontForWeight(if key == selectedKey then 600 else 400)
		end
		moveIndicator(buttons[selectedKey])
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function TabList.Select(self: any, key: any)
	if self._select then
		self:_select(key, true)
	end
end

function TabList.GetSelected(self: any): any
	for key in pairs(self._buttons) do
		-- need stored selectedKey
	end
	return self.Props.selected
end

function TabList.Set(self: any, key: string, value: any)
	if key == "selected" then
		self:Select(value)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function TabList.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return TabList
