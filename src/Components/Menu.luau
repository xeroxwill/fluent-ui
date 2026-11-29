--!strict
--[[
  Fluent2 Menu — popup menu with items, dividers, groups.
  MenuList / MenuItem / MenuDivider / MenuGroup are built in.
  Open via Menu.new{anchor=..., items={...}} or the returned :Open()/:Close().
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Menu = {}
Menu.__index = Menu

local ITEM_H = 32

type MenuItemDef = {
	text: string?,
	divider: boolean?,
	group: string?,
	icon: string?,
	disabled: boolean?,
	checked: boolean?,
	onClick: (() -> ())?,
	value: any?,
}

function Menu.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Menu)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._open = false

	local anchor: Instance = props.anchor
	local items: { MenuItemDef } = props.items or {}
	local minWidth: number = props.minWidth or 180

	-- popup shell
	local overlay = Util.overlayFor(ctx, anchor)
	local flyout, surface = Util.surface(overlay, {
		name = props.name or "Menu",
		radius = 4,
		bg = "colorNeutralBackground1",
		stroke = "colorNeutralStroke2",
		zindex = 70,
		theme = ctx.theme,
		shadow = "shadow16",
	})
	flyout.Visible = false

	local list = Instance.new("Frame")
	list.Name = "Items"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.Size = UDim2.fromOffset(minWidth, 0)
	Util.vlist(list, 2, Enum.HorizontalAlignment.Left)
	Util.padding(list, 4, 0, 4, 0)
	list.Parent = surface

	self.Instance = flyout
	self.Root = flyout
	self.Surface = surface
	self.List = list

	local function paintItem(row: TextButton, item: MenuItemDef, label: TextLabel, icon: Frame?)
		local t = self.Theme
		if item.disabled then
			Util.applyText(label, t, "colorNeutralForegroundDisabled")
			if icon then
				Icons.setColor(icon, (t:color("colorNeutralForegroundDisabled")))
			end
		elseif self._hoverItem == item then
			Util.applyText(label, t, "colorNeutralForeground2Hover")
			if icon then
				Icons.setColor(icon, (t:color("colorNeutralForeground2Hover")))
			end
		else
			Util.applyText(label, t, "colorNeutralForeground2")
			if icon then
				Icons.setColor(icon, (t:color("colorNeutralForeground2")))
			end
		end
		label.Font = Theme.fontForWeight(400)
		label.TextSize = 14
		label.LineHeight = 20 / 14
	end

	local painted: { { row: TextButton, item: MenuItemDef, label: TextLabel, icon: Frame? } } = {}
	self._painted = painted

	local function build()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("TextButton") or c:IsA("Frame") then
				c:Destroy()
			end
		end
		table.clear(painted)
		local order = 0
		for _, item in ipairs(items) do
			order += 1
			if item.divider then
				local div = Instance.new("Frame")
				div.Name = "Divider"
				div.BorderSizePixel = 0
				div.Size = UDim2.new(1, -8, 0, 1)
				div.LayoutOrder = order
				Util.applyBg(div, self.Theme, "colorNeutralStroke2")
				div.Parent = list
			elseif item.group then
				local header = Instance.new("TextLabel")
				header.Name = "GroupHeader"
				header.BackgroundTransparency = 1
				header.BorderSizePixel = 0
				header.Text = string.upper(item.group)
				header.Font = Theme.fontForWeight(600)
				header.TextSize = 12
				header.LineHeight = 16 / 12
				header.TextXAlignment = Enum.TextXAlignment.Left
				header.Size = UDim2.new(1, -8, 0, 20)
				header.LayoutOrder = order
				Util.applyText(header, self.Theme, "colorNeutralForeground3")
				header.Parent = list
			else
				local row = Instance.new("TextButton")
				row.Name = "MenuItem"
				row.Text = ""
				row.AutoButtonColor = false
				row.BorderSizePixel = 0
				row.Size = UDim2.new(1, -8, 0, ITEM_H)
				row.LayoutOrder = order
				Util.corner(row, 4)
				Util.padding(row, 0, 8, 0, 8)
				Util.hlist(row, 8, Enum.VerticalAlignment.Center)

				local icon: Frame? = nil
				if item.icon then
					icon = Icons.get(item.icon, 16, Color3.new(1, 1, 1))
					icon.Name = "Icon"
					icon.LayoutOrder = 0
					icon.Parent = row
				end

				local label = Instance.new("TextLabel")
				label.Name = "Label"
				label.BackgroundTransparency = 1
				label.BorderSizePixel = 0
				label.Text = item.text or ""
				label.TextXAlignment = Enum.TextXAlignment.Left
				label.TextTruncate = Enum.TextTruncate.AtEnd
				label.Size = UDim2.new(1, if item.checked then -30 else if icon then -24 else 0, 1, 0)
				label.LayoutOrder = 1
				label.Parent = row

				if item.checked then
					local check = Icons.get("check", 14, Color3.new(1, 1, 1))
					check.Name = "Check"
					check.LayoutOrder = 2
					check.Parent = row
					Icons.setColor(check, (self.Theme:color("colorCompoundBrandForeground1")))
				end

				if not item.disabled then
					row.MouseEnter:Connect(function()
						self._hoverItem = item
						Util.applyBg(row, self.Theme, "colorNeutralBackground1Hover")
						paintItem(row, item, label, icon)
					end)
					row.MouseLeave:Connect(function()
						self._hoverItem = nil
						row.BackgroundTransparency = 1
						paintItem(row, item, label, icon)
					end)
					row.MouseButton1Click:Connect(function()
						if item.onClick then
							item.onClick()
						end
						if props.onSelect then
							(props.onSelect :: any)(item.value, item)
						end
						self:Close()
					end)
				end
				paintItem(row, item, label, icon)
				row.Parent = list
				table.insert(painted, { row = row, item = item, label = label, icon = icon })
			end
		end
	end
	self._build = build

	function self.Open(_self: any?)
		if self._open then
			return
		end
		self._open = true
		build()
		flyout.Visible = true
		Util.placeNear(flyout, anchor, overlay, { gap = 4, side = props.side or "bottom", align = props.align or "start" })
		self._dismiss = Util.addDismiss(self._conns, overlay, flyout, function()
			self:Close()
		end)
		if props.onOpen then
			(props.onOpen :: any)()
		end
	end

	function self.Close(_self: any?)
		if not self._open then
			return
		end
		self._open = false
		flyout.Visible = false
		if self._dismiss then
			self._dismiss:Disconnect()
			self._dismiss = nil
		end
		if props.onClose then
			(props.onClose :: any)()
		end
	end

	-- open on anchor click by default
	if anchor and props.autoOpen ~= false then
		table.insert(self._conns, anchor.MouseButton1Click:Connect(function()
			self:Open()
		end))
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		if self._open then
			build()
		end
	end))

	return self
end

function Menu.Set(self: any, key: string, value: any)
	if key == "items" then
		self.Props.items = value
		if self._open and self._build then
			self:_build()
		end
	elseif key == "visible" then
		self.Root.Visible = value
	end
end

function Menu.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

-- Static list variants (for embedding, not popup)
local MenuList = {}
function MenuList.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, { __index = MenuList })
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._items = {}

	local root = Instance.new("Frame")
	root.Name = props.name or "MenuList"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.Size = UDim2.fromOffset(props.width or 200, 0)
	Util.vlist(root, 2, Enum.HorizontalAlignment.Left)
	Util.padding(root, 4, 0, 4, 0)
	root.Parent = props.parent
	self.Instance = root
	self.Root = root

	for i, item in ipairs(props.items or {}) do
		self:Add(item, i)
	end
	return self
end

function MenuList.Add(self: any, item: MenuItemDef, order: number?)
	local root = self.Root
	order = order or (#self._items + 1)
	if item.divider then
		local div = Instance.new("Frame")
		div.BorderSizePixel = 0
		div.Size = UDim2.new(1, -8, 0, 1)
		div.LayoutOrder = order
		Util.applyBg(div, self.Theme, "colorNeutralStroke2")
		div.Parent = root
		table.insert(self._items, { def = item, inst = div })
		return div
	end
	local row = Instance.new("TextButton")
	row.Name = "MenuItem"
	row.Text = ""
	row.AutoButtonColor = false
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, -8, 0, ITEM_H)
	row.LayoutOrder = order
	Util.corner(row, 4)
	Util.padding(row, 0, 8, 0, 8)
	Util.hlist(row, 8, Enum.VerticalAlignment.Center)
	if item.icon then
		local icon = Icons.get(item.icon, 16, Color3.new(1, 1, 1))
		icon.Parent = row
		Icons.setColor(icon, (self.Theme:color("colorNeutralForeground2")))
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = item.text or ""
	label.Font = Theme.fontForWeight(400)
	label.TextSize = 14
	label.LineHeight = 20 / 14
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Size = UDim2.new(1, 0, 1, 0)
	label.Parent = row
	Util.applyText(label, self.Theme, if item.disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground2")
	if not item.disabled then
		row.MouseEnter:Connect(function()
			Util.applyBg(row, self.Theme, "colorNeutralBackground1Hover")
		end)
		row.MouseLeave:Connect(function()
			row.BackgroundTransparency = 1
		end)
		row.MouseButton1Click:Connect(function()
			if item.onClick then
				item.onClick()
			end
		end)
	end
	row.Parent = root
	table.insert(self._items, { def = item, inst = row })
	return row
end

function MenuList.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return {
	new = Menu.new,
	List = MenuList,
	Item = nil, -- items are plain defs; see Menu.new items
}
