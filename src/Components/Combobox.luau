--!strict
--[[
  Fluent2 Combobox — editable input with filtered suggestion list.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Combobox = {}
Combobox.__index = Combobox

local SIZE = {
	small = { h = 24, font = 12 },
	medium = { h = 32, font = 14 },
	large = { h = 40, font = 16 },
}

function Combobox.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Combobox)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._open = false

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local disabled: boolean = props.disabled == true
	local freeform: boolean = props.freeform ~= false
	local items: any = props.items or {}
	local placeholder: string = props.placeholder or "Type to search"

	local norm: { { value: any, label: string } } = {}
	for _, it in ipairs(items) do
		if type(it) == "table" then
			table.insert(norm, { value = it.value, label = it.label or tostring(it.value) })
		else
			table.insert(norm, { value = it, label = tostring(it) })
		end
	end

	-- root input (like Input)
	local root = Instance.new("Frame")
	root.Name = props.name or "Combobox"
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = UDim2.fromOffset(props.width or 240, cfg.h)
	Util.corner(root, 4)
	local stroke = Util.stroke(root, { name = "Border" })
	Util.padding(root, 0, 8, 0, 12)
	Util.hlist(root, 8, Enum.VerticalAlignment.Center)

	local box = Instance.new("TextBox")
	box.Name = "TextBox"
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Text = props.value and tostring(props.value) or ""
	box.PlaceholderText = placeholder
	box.ClearTextOnFocus = false
	box.Font = Theme.fontForWeight(400)
	box.TextSize = cfg.font
	box.LineHeight = 20 / cfg.font
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.TextTruncate = Enum.TextTruncate.AtEnd
	box.Size = UDim2.new(1, -24, 1, 0)
	box.LayoutOrder = 0
	box.TextEditable = not disabled
	box.Parent = root

	local chevron = Icons.get("chevron-down", 16, Color3.new(1, 1, 1))
	chevron.Name = "Chevron"
	chevron.LayoutOrder = 1
	chevron.Parent = root

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	-- suggestions popup
	local overlay = Util.overlayFor(ctx, root)
	local flyout, surface = Util.surface(overlay, {
		name = "ComboboxPopup",
		radius = 4,
		bg = "colorNeutralBackground1",
		stroke = "colorNeutralStroke2",
		zindex = 60,
		theme = ctx.theme,
		shadow = "shadow16",
	})
	flyout.Visible = false
	local list = Instance.new("Frame")
	list.Name = "Suggestions"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.Size = UDim2.fromOffset(props.width or 240, 0)
	Util.vlist(list, 2, Enum.HorizontalAlignment.Left)
	Util.padding(list, 4, 0, 4, 0)
	list.Parent = surface

	self.Instance = root
	self.Root = root
	self.TextBox = box
	self.Chevron = chevron
	self.Flyout = flyout
	self._norm = norm
	self._disabled = disabled
	self._freeform = freeform
	self._cfg = cfg

	local theme = self.Theme
	local function paint()
		local borderToken = if disabled then "colorNeutralStrokeDisabled" elseif self._open or self._state == "hover" or self._focused then "colorNeutralStroke1Hover" else "colorNeutralStroke1"
		Util.applyBg(root, theme, if disabled then "colorNeutralBackgroundDisabled" else "colorNeutralBackground1")
		Util.applyStrokeColor(stroke, theme, borderToken)
		Util.applyText(box, theme, if disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground1")
		box.PlaceholderColor3 = theme:color("colorNeutralForeground4")
		Icons.setColor(chevron, (theme:color(if disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground2")))
		box.Font = Theme.fontForWeight(400)
		box.TextSize = cfg.font
		box.LineHeight = 20 / cfg.font
	end
	self._state = "rest"
	self._focused = false
	paint()

	local setOpen: (v: boolean) -> ()

	local function buildSuggestions(filter: string)
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		local lowerFilter = string.lower(filter)
		local shown = 0
		for _, item in ipairs(self._norm) do
			if filter == "" or string.find(string.lower(item.label), lowerFilter, 1, true) then
				shown += 1
				local row = Instance.new("TextButton")
				row.Name = "Suggestion"
				row.Text = ""
				row.AutoButtonColor = false
				row.BorderSizePixel = 0
				row.Size = UDim2.new(1, 0, 0, 30)
				row.LayoutOrder = shown
				Util.padding(row, 0, 8, 0, 8)
				Util.hlist(row, 8, Enum.VerticalAlignment.Center)

				local lbl = Instance.new("TextLabel")
				lbl.BackgroundTransparency = 1
				lbl.BorderSizePixel = 0
				lbl.Text = item.label
				lbl.Font = Theme.fontForWeight(400)
				lbl.TextSize = cfg.font
				lbl.LineHeight = 20 / cfg.font
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.TextTruncate = Enum.TextTruncate.AtEnd
				lbl.Size = UDim2.new(1, 0, 1, 0)
				lbl.Parent = row
				Util.applyText(lbl, self.Theme, "colorNeutralForeground2")

				row.MouseEnter:Connect(function()
					Util.applyBg(row, self.Theme, "colorNeutralBackground1Hover")
				end)
				row.MouseLeave:Connect(function()
					row.BackgroundTransparency = 1
				end)
				row.MouseButton1Click:Connect(function()
					box.Text = item.label
					if props.onChange then
						(props.onChange :: any)(item.value, item)
					end
					setOpen(false)
				end)
				row.Parent = list
			end
		end
		flyout.Visible = shown > 0 and self._open
		if self._open then
			Util.placeNear(flyout, root, overlay, { gap = 4, side = "bottom", align = "start" })
		end
	end

	setOpen = function(v: boolean)
		self._open = v
		if v then
			buildSuggestions(box.Text)
			self._dismiss = Util.addDismiss(self._conns, overlay, flyout, function()
				setOpen(false)
			end)
		else
			flyout.Visible = false
			if self._dismiss then
				self._dismiss:Disconnect()
				self._dismiss = nil
			end
		end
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
		table.insert(self._conns, box.Focused:Connect(function()
			self._focused = true
			setOpen(true)
			paint()
		end))
		table.insert(self._conns, box.FocusLost:Connect(function()
			self._focused = false
			paint()
			if not self._freeform then
				-- revert to matching item or empty
				local match = nil
				for _, item in ipairs(self._norm) do
					if string.lower(item.label) == string.lower(box.Text) then
						match = item
						break
					end
				end
				box.Text = if match then match.label else ""
			end
		end))
		table.insert(self._conns, box:GetPropertyChangedSignal("Text"):Connect(function()
			if self._open then
				buildSuggestions(box.Text)
			end
			if props.onInput then
				(props.onInput :: any)(box.Text)
			end
		end))
		table.insert(self._conns, chevron.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				box:CaptureFocus()
				setOpen(not self._open)
			end
		end))
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Combobox.GetValue(self: any): string
	return self.TextBox.Text
end

function Combobox.Set(self: any, key: string, value: any)
	if key == "value" then
		self.TextBox.Text = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Combobox.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Flyout then
		self.Flyout:Destroy()
	end
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Combobox
