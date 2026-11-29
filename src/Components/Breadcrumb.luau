--!strict
--[[
  Fluent2 Breadcrumb — horizontal trail of links with chevron separators.
  Items: {"Home", "Folder", ...} or {label=..., onClick=...}.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Breadcrumb = {}
Breadcrumb.__index = Breadcrumb

function Breadcrumb.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Breadcrumb)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local items: any = props.items or {}
	local overflow: number = props.overflow or 3 -- show last N if collapsed
	local collapsed: boolean = #items > (props.max or 6)

	local root = Instance.new("Frame")
	root.Name = props.name or "Breadcrumb"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(10, 20)
	Util.hlist(root, 4, Enum.VerticalAlignment.Center)

	local function makeItem(text: string, order: number, isLast: boolean, onClick: (() -> ())?): TextLabel
		local lbl = Instance.new("TextButton")
		lbl.Name = "Item"
		lbl.Text = text
		lbl.AutoButtonColor = false
		lbl.BackgroundTransparency = 1
		lbl.BorderSizePixel = 0
		lbl.Font = Theme.fontForWeight(400)
		lbl.TextSize = 14
		lbl.LineHeight = 20 / 14
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.AutomaticSize = Enum.AutomaticSize.X
		lbl.Size = UDim2.fromOffset(0, 20)
		lbl.LayoutOrder = order
		lbl.ZIndex = 2
		if isLast then
			Util.applyText(lbl, ctx.theme, "colorNeutralForeground1")
			lbl.Font = Theme.fontForWeight(600)
		else
			Util.applyText(lbl, ctx.theme, "colorNeutralForeground2")
		end
		if onClick and not isLast then
			lbl.MouseButton1Click:Connect(onClick)
			lbl.MouseEnter:Connect(function()
				lbl.TextColor3 = self.Theme:color("colorNeutralForeground1Hover")
			end)
			lbl.MouseLeave:Connect(function()
				lbl.TextColor3 = self.Theme:color(if isLast then "colorNeutralForeground1" else "colorNeutralForeground2")
			end)
		end
		lbl.Parent = root
		return lbl
	end

	local function makeChevron(order: number)
		local chev = Icons.get("chevron-right", 12, ctx.theme:color("colorNeutralForeground3"))
		chev.Name = "Separator"
		chev.LayoutOrder = order
		chev.Parent = root
		return chev
	end

	local startIdx = 1
	local labels: { TextLabel } = {}
	local chevrons: { Frame } = {}
	if collapsed and #items > overflow then
		-- ellipsis
		makeItem("…", 1, false, nil)
		startIdx = #items - overflow + 1
		makeChevron(2)
	end
	local order = collapsed and 3 or 1
	for i = startIdx, #items do
		local it = items[i]
		local text = if type(it) == "table" then it.label or tostring(it.value) else tostring(it)
		local onClick = if type(it) == "table" then it.onClick else nil
		local isLast = i == #items
		table.insert(labels, makeItem(text, order, isLast, onClick))
		order += 1
		if not isLast then
			table.insert(chevrons, makeChevron(order))
			order += 1
		end
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self._labels = labels
	self._chevrons = chevrons

	local theme = self.Theme
	local function paint()
		for i, lbl in ipairs(labels) do
			local isLast = i == #labels
			Util.applyText(lbl, theme, if isLast then "colorNeutralForeground1" else "colorNeutralForeground2")
			lbl.Font = if isLast then Theme.fontForWeight(600) else Theme.fontForWeight(400)
			lbl.TextSize = 14
			lbl.LineHeight = 20 / 14
		end
		for _, chev in ipairs(chevrons) do
			Icons.setColor(chev, (theme:color("colorNeutralForeground3")))
		end
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Breadcrumb.Set(self: any, key: string, value: any)
	if key == "items" then
		-- simple rebuild: destroy children and recreate via new props
		for _, c in ipairs(self.Root:GetChildren()) do
			if not c:IsA("UIListLayout") then
				c:Destroy()
			end
		end
		local parent = self.Root.Parent
		local props = table.clone(self.Props)
		props.items = value
		props.parent = parent
		props.ctx = self.Ctx
		local fresh = Breadcrumb.new(props)
		-- swap internals
		for k, v in pairs(fresh) do
			(self :: any)[k] = v
		end
	elseif key == "visible" then
		self.Root.Visible = value
	end
end

function Breadcrumb.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Breadcrumb
