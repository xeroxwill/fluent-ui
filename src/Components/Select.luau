--!strict
--[[
  Fluent2 Select — button + listbox popup, single select.
  Field-like trigger matches Input metrics (24/32/40), chevron on the right.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Select = {}
Select.__index = Select

local SIZE = {
	small = { h = 24, font = 12 },
	medium = { h = 32, font = 14 },
	large = { h = 40, font = 16 },
}

local OPTION_H = { small = 24, medium = 32, large = 36 }

function Select.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Select)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._open = false

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local optionH = OPTION_H[props.size or "medium"] or 32
	local disabled: boolean = props.disabled == true
	local placeholder: string = props.placeholder or "Select an option"
	local items: any = props.items or {} -- {{value=, label=, disabled=}} or {"a","b"}
	local selectedIndex: number? = nil

	-- normalize items
	local norm: { { value: any, label: string, disabled: boolean } } = {}
	for i, it in ipairs(items) do
		if type(it) == "table" then
			table.insert(norm, { value = it.value, label = it.label or tostring(it.value), disabled = it.disabled == true })
		else
			table.insert(norm, { value = it, label = tostring(it), disabled = false })
		end
		if props.value ~= nil and (if type(it) == "table" then it.value else it) == props.value then
			selectedIndex = #norm
		end
	end

	-- trigger
	local root = Instance.new("TextButton")
	root.Name = props.name or "Select"
	root.Text = ""
	root.AutoButtonColor = false
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = UDim2.fromOffset(props.width or 240, cfg.h)
	Util.corner(root, 4)
	local stroke = Util.stroke(root, { name = "Border" })
	Util.padding(root, 0, 8, 0, 12)
	Util.hlist(root, 8, Enum.VerticalAlignment.Center)

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Name = "Value"
	valueLabel.BackgroundTransparency = 1
	valueLabel.BorderSizePixel = 0
	valueLabel.Text = if selectedIndex then norm[selectedIndex :: number].label else placeholder
	valueLabel.Font = Theme.fontForWeight(400)
	valueLabel.TextSize = cfg.font
	valueLabel.LineHeight = 20 / cfg.font
	valueLabel.TextXAlignment = Enum.TextXAlignment.Left
	valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
	valueLabel.Size = UDim2.new(1, -24, 1, 0)
	valueLabel.LayoutOrder = 0
	valueLabel.Parent = root

	local chevron = Icons.get("chevron-down", 16, Color3.new(1, 1, 1))
	chevron.Name = "Chevron"
	chevron.LayoutOrder = 1
	chevron.Parent = root

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	-- popup listbox
	local overlay = Util.overlayFor(ctx, root)
	local flyout, surface = Util.surface(overlay, {
		name = "SelectPopup",
		radius = 4,
		bg = "colorNeutralBackground1",
		stroke = "colorNeutralStroke2",
		zindex = 60,
		theme = ctx.theme,
		shadow = "shadow16",
	})
	flyout.Visible = false

	local list = Instance.new("Frame")
	list.Name = "Options"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.Size = UDim2.fromOffset(props.width or 240, 0)
	Util.vlist(list, 2, Enum.HorizontalAlignment.Left)
	Util.padding(list, 4, 0, 4, 0)
	list.Parent = surface

	self.Instance = root
	self.Root = root
	self.ValueLabel = valueLabel
	self.Chevron = chevron
	self.Flyout = flyout
	self.Surface = surface
	self._cfg = cfg
	self._disabled = disabled
	self._norm = norm
	self._selectedIndex = selectedIndex
	self._optionH = optionH

	local theme = self.Theme
	local function paint()
		local bgToken = if disabled then "colorNeutralBackgroundDisabled" else if self._open then "colorNeutralBackground1" else "colorNeutralBackground1"
		local borderToken = if disabled then "colorNeutralStrokeDisabled" elseif self._open or self._state == "hover" then "colorNeutralStroke1Hover" else "colorNeutralStroke1"
		Util.applyBg(root, theme, bgToken)
		Util.applyStrokeColor(stroke, theme, borderToken)
		Util.applyText(valueLabel, theme, if disabled then "colorNeutralForegroundDisabled" elseif selectedIndex then "colorNeutralForeground1" else "colorNeutralForeground4")
		Icons.setColor(chevron, (theme:color(if disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground2")))
		valueLabel.Font = Theme.fontForWeight(400)
		valueLabel.TextSize = cfg.font
		valueLabel.LineHeight = 20 / cfg.font
	end
	self._state = "rest"
	paint()

	local setOpen: (v: boolean) -> ()

	local function buildOptions()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		for i, item in ipairs(self._norm) do
			local row = Instance.new("TextButton")
			row.Name = "Option" .. i
			row.Text = ""
			row.AutoButtonColor = false
			row.BorderSizePixel = 0
			row.Size = UDim2.new(1, 0, 0, optionH)
			row.LayoutOrder = i
			Util.padding(row, 0, 8, 0, 8)
			Util.hlist(row, 8, Enum.VerticalAlignment.Center)

			local check = Icons.get("check", 14, Color3.new(1, 1, 1))
			check.Name = "Check"
			check.LayoutOrder = 0
			check.Visible = self._selectedIndex == i
			check.Parent = row

			local lbl = Instance.new("TextLabel")
			lbl.Name = "Label"
			lbl.BackgroundTransparency = 1
			lbl.BorderSizePixel = 0
			lbl.Text = item.label
			lbl.Font = Theme.fontForWeight(400)
			lbl.TextSize = cfg.font
			lbl.LineHeight = 20 / cfg.font
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Size = UDim2.new(1, -22, 1, 0)
			lbl.LayoutOrder = 1
			lbl.Parent = row

			-- paint row
			local t = self.Theme
			if item.disabled then
				Util.applyText(lbl, t, "colorNeutralForegroundDisabled")
				Icons.setColor(check, (t:color("colorNeutralForegroundDisabled")))
			else
				Util.applyText(lbl, t, "colorNeutralForeground2")
				Icons.setColor(check, (t:color("colorCompoundBrandForeground1")))
			end

			if not item.disabled then
				row.MouseEnter:Connect(function()
					Util.applyBg(row, self.Theme, "colorNeutralBackground1Hover")
				end)
				row.MouseLeave:Connect(function()
					row.BackgroundTransparency = 1
				end)
				row.MouseButton1Click:Connect(function()
					self._selectedIndex = i
					valueLabel.Text = item.label
					if props.onChange then
						(props.onChange :: any)(item.value, item)
					end
					setOpen(false)
				end)
			end
			row.Parent = list
		end
	end

	setOpen = function(v: boolean)
		self._open = v
		flyout.Visible = v
		if v then
			buildOptions()
			Util.placeNear(flyout, root, overlay, { gap = 4, side = "bottom", align = "start" })
			-- close on outside click
			self._dismiss = Util.addDismiss(self._conns, overlay, flyout, function()
				setOpen(false)
			end)
		else
			if self._dismiss then
				self._dismiss:Disconnect()
				self._dismiss = nil
			end
		end
		-- rotate chevron
		Util.tween(chevron, { Rotation = if v then 180 else 0 }, 0.15)
		paint()
	end
	self.SetOpen = setOpen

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
			setOpen(not self._open)
		end))
	else
		root.Active = false
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
		if self._open then
			buildOptions()
		end
	end))

	return self
end

function Select.GetValue(self: any): any
	if self._selectedIndex then
		return self._norm[self._selectedIndex].value
	end
	return nil
end

function Select.Set(self: any, key: string, value: any)
	if key == "value" then
		for i, item in ipairs(self._norm) do
			if item.value == value then
				self._selectedIndex = i
				self.ValueLabel.Text = item.label
				break
			end
		end
	elseif key == "disabled" then
		self._disabled = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Select.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Flyout then
		self.Flyout:Destroy()
	end
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Select
