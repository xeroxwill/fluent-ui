--!strict
--[[
  Fluent2 Nav — navigation rail/sidebar with NavCategory + NavItems.
  Items: {header=, items={{icon=, text=, onClick=, selected=}}}.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Nav = {}
Nav.__index = Nav

local ITEM_H = 36

function Nav.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Nav)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._rows = {}

	local width: number = props.width or 260
	local categories: any = props.categories or { { items = props.items or {} } }

	local root = Instance.new("Frame")
	root.Name = props.name or "Nav"
	root.BorderSizePixel = 0
	root.Size = UDim2.fromOffset(width, 0)
	root.AutomaticSize = Enum.AutomaticSize.Y
	Util.vlist(root, 2, Enum.HorizontalAlignment.Left)
	Util.padding(root, 4, 0, 4, 0)
	Util.applyBg(root, ctx.theme, props.bg or "colorSubtleBackground")

	local order = 0
	local function addRow(def: any, isHeader: boolean)
		order += 1
		if isHeader then
			local header = Instance.new("TextLabel")
			header.Name = "NavCategoryHeader"
			header.BackgroundTransparency = 1
			header.BorderSizePixel = 0
			header.Text = def.header or def.text
			header.Font = Theme.fontForWeight(600)
			header.TextSize = 12
			header.LineHeight = 16 / 12
			header.TextXAlignment = Enum.TextXAlignment.Left
			header.Size = UDim2.new(1, -16, 0, 24)
			header.LayoutOrder = order
			Util.padding(header, 8, 0, 4, 16)
			Util.applyText(header, ctx.theme, "colorNeutralForeground3")
			header.Parent = root
			table.insert(self._rows, { inst = header, def = def, header = true })
		else
			local row = Instance.new("TextButton")
			row.Name = "NavItem"
			row.Text = ""
			row.AutoButtonColor = false
			row.BorderSizePixel = 0
			row.Size = UDim2.new(1, -8, 0, ITEM_H)
			row.LayoutOrder = order
			row.ClipsDescendants = true
			Util.corner(row, 4)
			Util.padding(row, 0, 12, 0, 12)
			Util.hlist(row, 8, Enum.VerticalAlignment.Center)

			-- selected indicator (2px bar on left)
			local indicator = Instance.new("Frame")
			indicator.Name = "Indicator"
			indicator.BorderSizePixel = 0
			indicator.Size = UDim2.fromOffset(3, ITEM_H - 8)
			indicator.AnchorPoint = Vector2.new(0, 0.5)
			indicator.Position = UDim2.new(0, 0, 0.5, 0)
			indicator.Visible = def.selected == true
			indicator.ZIndex = 2
			Util.applyBg(indicator, ctx.theme, "colorBrandBackground")
			indicator.Parent = row

			if def.icon then
				local icon = Icons.get(def.icon, 16, Color3.new(1, 1, 1))
				icon.LayoutOrder = 1
				icon.Parent = row
				Icons.setColor(icon, (ctx.theme:color(if def.selected then "colorNeutralForeground1" else "colorNeutralForeground2")))
			end

			local label = Instance.new("TextLabel")
			label.Name = "Label"
			label.BackgroundTransparency = 1
			label.BorderSizePixel = 0
			label.Text = def.text or ""
			label.Font = Theme.fontForWeight(if def.selected then 600 else 400)
			label.TextSize = 14
			label.LineHeight = 20 / 14
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextTruncate = Enum.TextTruncate.AtEnd
			label.Size = UDim2.new(1, -24, 1, 0)
			label.LayoutOrder = 2
			Util.applyText(label, ctx.theme, if def.selected then "colorNeutralForeground1" else "colorNeutralForeground2")
			label.Parent = row

			local state = "rest"
			local function paintRow()
				local t = self.Theme
				if def.disabled then
					row.BackgroundTransparency = 1
					Util.applyText(label, t, "colorNeutralForegroundDisabled")
					return
				end
				if def.selected then
					Util.applyBg(row, t, "colorNeutralBackground1")
					Util.applyText(label, t, "colorNeutralForeground1")
					label.Font = Theme.fontForWeight(600)
					indicator.Visible = true
					Util.applyBg(indicator, t, "colorBrandBackground")
				elseif state == "hover" then
					Util.applyBg(row, t, "colorNeutralBackground1Hover")
					Util.applyText(label, t, "colorNeutralForeground1")
				elseif state == "pressed" then
					Util.applyBg(row, t, "colorNeutralBackground1Pressed")
					Util.applyText(label, t, "colorNeutralForeground1")
				else
					row.BackgroundTransparency = 1
					Util.applyText(label, t, "colorNeutralForeground2")
					label.Font = Theme.fontForWeight(400)
					indicator.Visible = false
				end
				indicator.Visible = def.selected == true
				if row:FindFirstChild("Icon") or def.icon then
					-- recolor icon
				end
			end
			self._rows[#self._rows + 1] = { inst = row, def = def, paint = paintRow }

			if not def.disabled then
				row.MouseEnter:Connect(function()
					state = "hover"
					paintRow()
				end)
				row.MouseLeave:Connect(function()
					state = "rest"
					paintRow()
				end)
				row.MouseButton1Down:Connect(function()
					state = "pressed"
					paintRow()
				end)
				row.MouseButton1Up:Connect(function()
					state = "rest"
					paintRow()
				end)
				row.MouseButton1Click:Connect(function()
					if def.onClick then
						(def.onClick :: any)()
					end
					if props.onSelect then
						(props.onSelect :: any)(def)
					end
				end)
			end
			paintRow()
			row.Parent = root
		end
	end

	for _, cat in ipairs(categories) do
		if cat.header then
			addRow(cat, true)
		end
		local items = cat.items or cat
		if type(items) == "table" then
			for _, it in ipairs(items) do
				if type(it) == "table" and (it.text or it.icon) then
					addRow(it, false)
				end
			end
		end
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
		Util.applyBg(root, theme, props.bg or "colorSubtleBackground")
		for _, entry in ipairs(self._rows) do
			if entry.paint then
				entry.paint()
			elseif entry.inst:IsA("TextLabel") then
				Util.applyText(entry.inst, theme, "colorNeutralForeground3")
			end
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

function Nav.Set(self: any, key: string, value: any)
	if key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Nav.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Nav
