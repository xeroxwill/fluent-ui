--!strict
--[[
  Fluent2 Input — text field.
  heights 24/32/40, radius 4 (underline: bottom-border only),
  appearances outline (default) / underline / filled-darker / filled-lighter.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Input = {}
Input.__index = Input

local SIZE = {
	small = { h = 24, padRoot = 6, padInput = 2, font = 12 },
	medium = { h = 32, padRoot = 10, padInput = 2, font = 14 },
	large = { h = 40, padRoot = 12, padInput = 6, font = 16 },
}

function Input.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Input)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local appearance: string = props.appearance or "outline"
	local disabled: boolean = props.disabled == true
	local placeholder: string = props.placeholder or ""
	local value: string = props.value or ""

	-- root = container (handles padding + appearance bg/border)
	local root = Instance.new("Frame")
	root.Name = props.name or "Input"
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = UDim2.fromOffset(props.width or 240, cfg.h)
	Util.corner(root, if appearance == "underline" then 4 else 4)
	Util.padding(root, cfg.padRoot, 8, cfg.padRoot, 8)
	local stroke = Util.stroke(root, { name = "Border" })

	-- content row: [leading icon] [textbox] [trailing]
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Size = UDim2.fromScale(1, 1)
	Util.hlist(row, 6, Enum.VerticalAlignment.Center)
	row.Parent = root

	local leading: Frame? = nil
	if props.leadingIcon then
		leading = Icons.get(props.leadingIcon, 16, Color3.new(1, 1, 1))
		leading.Name = "Leading"
		leading.LayoutOrder = 0
		leading.Parent = row
	end

	local box = Instance.new("TextBox")
	box.Name = "TextBox"
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Text = value
	box.PlaceholderText = placeholder
	box.ClearTextOnFocus = false
	box.Font = Theme.fontForWeight(400)
	box.TextSize = cfg.font
	box.LineHeight = 20 / cfg.font
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.TextYAlignment = Enum.TextYAlignment.Center
	box.TextWrapped = true
	box.TextTruncate = Enum.TextTruncate.AtEnd
	box.Size = UDim2.new(1, 0, 1, 0)
	box.LayoutOrder = 1
	box.TextEditable = not disabled
	box.Parent = row

	-- trailing: clear button when text present
	local trailing = Instance.new("Frame")
	trailing.Name = "Trailing"
	trailing.BackgroundTransparency = 1
	trailing.BorderSizePixel = 0
	trailing.AutomaticSize = Enum.AutomaticSize.X
	trailing.Size = UDim2.fromOffset(0, 16)
	trailing.LayoutOrder = 2
	trailing.Visible = false
	Util.hlist(trailing, 4, Enum.VerticalAlignment.Center)
	trailing.Parent = row

	local clearBtn = Instance.new("TextButton")
	clearBtn.Name = "Clear"
	clearBtn.Text = ""
	clearBtn.AutoButtonColor = false
	clearBtn.BackgroundTransparency = 1
	clearBtn.BorderSizePixel = 0
	clearBtn.Size = UDim2.fromOffset(16, 16)
	local clearIcon = Icons.get("close", 12, Color3.new(1, 1, 1))
	clearIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	clearIcon.Position = UDim2.fromScale(0.5, 0.5)
	clearIcon.Parent = clearBtn
	clearBtn.Parent = trailing

	if props.trailingIcon then
		local ti = Icons.get(props.trailingIcon, 16, Color3.new(1, 1, 1))
		ti.Name = "TrailingIcon"
		ti.LayoutOrder = 1
		ti.Parent = trailing
		trailing.Visible = true
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.TextBox = box
	self.Leading = leading
	self.Trailing = trailing
	self._cfg = cfg
	self._appearance = appearance
	self._disabled = disabled
	self._focused = false

	local theme = self.Theme

	local function paint()
		local bgToken: string, borderToken: string, fgToken: string
		if disabled then
			bgToken = "colorNeutralBackgroundDisabled"
			borderToken = "colorNeutralStrokeDisabled"
			fgToken = "colorNeutralForegroundDisabled"
		elseif appearance == "underline" then
			bgToken = "colorTransparentBackground"
			borderToken = if self._focused then "colorNeutralStroke1Pressed" elseif self._state == "hover" then "colorNeutralStroke1Hover" else "colorNeutralStroke1"
			fgToken = "colorNeutralForeground1"
		elseif appearance == "filled-darker" then
			bgToken = "colorNeutralBackground3"
			borderToken = if self._focused then "colorNeutralStroke1Pressed" elseif self._state == "hover" then "colorNeutralStroke1Hover" else "colorTransparentStroke"
			fgToken = "colorNeutralForeground1"
		elseif appearance == "filled-lighter" then
			bgToken = "colorNeutralBackground1"
			borderToken = if self._focused then "colorNeutralStroke1Pressed" elseif self._state == "hover" then "colorNeutralStroke1Hover" else "colorTransparentStroke"
			fgToken = "colorNeutralForeground1"
		else
			-- outline
			bgToken = "colorNeutralBackground1"
			borderToken = if self._focused then "colorNeutralStroke1Pressed" elseif self._state == "hover" then "colorNeutralStroke1Hover" else "colorNeutralStroke1"
			fgToken = "colorNeutralForeground1"
		end
		Util.applyBg(root, theme, bgToken)
		Util.applyStrokeColor(stroke, theme, borderToken)
		Util.applyText(box, theme, fgToken)
		local phCol = theme:color("colorNeutralForeground4")
		box.PlaceholderColor3 = phCol
		if leading then
			Icons.setColor(leading, (theme:color("colorNeutralForeground3")))
		end
		Icons.setColor(clearIcon, (theme:color("colorNeutralForeground3")))
		box.Font = Theme.fontForWeight(400)
		box.TextSize = cfg.font
		box.LineHeight = 20 / cfg.font
	end
	self._state = "rest"
	paint()

	local function updateTrailing()
		if props.trailingIcon then
			trailing.Visible = true
		else
			trailing.Visible = box.Text ~= ""
		end
	end
	updateTrailing()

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
			paint()
		end))
		table.insert(self._conns, box.FocusLost:Connect(function(enter: boolean)
			self._focused = false
			paint()
			if props.onBlur then
				(props.onBlur :: any)(box.Text, enter)
			end
		end))
		table.insert(self._conns, box:GetPropertyChangedSignal("Text"):Connect(function()
			updateTrailing()
			if props.onChange then
				(props.onChange :: any)(box.Text)
			end
		end))
		table.insert(self._conns, clearBtn.MouseButton1Click:Connect(function()
			box.Text = ""
			updateTrailing()
			if props.onChange then
				(props.onChange :: any)("")
			end
			if props.onClear then
				(props.onClear :: any)()
			end
		end))
		if props.onEnter then
			table.insert(self._conns, box.FocusLost:Connect(function(enter: boolean)
				if enter then
					(props.onEnter :: any)(box.Text)
				end
			end))
		end
	else
		box.TextEditable = false
		box.Active = false
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Input.GetValue(self: any): string
	return self.TextBox.Text
end

function Input.Set(self: any, key: string, value: any)
	if key == "value" then
		self.TextBox.Text = value
	elseif key == "placeholder" then
		self.TextBox.PlaceholderText = value
	elseif key == "disabled" then
		self._disabled = value
		self.TextBox.TextEditable = not value
		self.Ctx:setTheme(self.Theme)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Input.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Input
