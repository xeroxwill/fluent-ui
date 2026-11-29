--!strict
--[[
  Fluent2 Textarea — multiline input, min-heights 40/52/64 (S/M/L).
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)

local Textarea = {}
Textarea.__index = Textarea

local SIZE = {
	small = { minH = 40, font = 12 },
	medium = { minH = 52, font = 14 },
	large = { minH = 64, font = 16 },
}

function Textarea.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Textarea)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local disabled: boolean = props.disabled == true
	local appearance: string = props.appearance or "outline"

	local root = Instance.new("Frame")
	root.Name = props.name or "Textarea"
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = UDim2.fromOffset(props.width or 300, props.height or cfg.minH)
	Util.corner(root, 4)
	Util.padding(root, 8, 12, 8, 12)
	local stroke = Util.stroke(root, { name = "Border" })

	local box = Instance.new("TextBox")
	box.Name = "TextBox"
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Text = props.value or ""
	box.PlaceholderText = props.placeholder or ""
	box.ClearTextOnFocus = false
	box.MultiLine = true
	box.TextWrapped = true
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.TextYAlignment = Enum.TextYAlignment.Top
	box.Font = Theme.fontForWeight(400)
	box.TextSize = cfg.font
	box.LineHeight = 20 / cfg.font
	box.Size = UDim2.fromScale(1, 1)
	box.Parent = root

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.TextBox = box
	self._disabled = disabled
	self._appearance = appearance

	local theme = self.Theme
	local function paint()
		local bgToken: string, borderToken: string
		if disabled then
			bgToken = "colorNeutralBackgroundDisabled"
			borderToken = "colorNeutralStrokeDisabled"
		elseif appearance == "filled-darker" then
			bgToken = "colorNeutralBackground3"
			borderToken = if self._focused then "colorNeutralStroke1Pressed" elseif self._state == "hover" then "colorNeutralStroke1Hover" else "colorTransparentStroke"
		else
			bgToken = "colorNeutralBackground1"
			borderToken = if self._focused then "colorNeutralStroke1Pressed" elseif self._state == "hover" then "colorNeutralStroke1Hover" else "colorNeutralStroke1"
		end
		Util.applyBg(root, theme, bgToken)
		Util.applyStrokeColor(stroke, theme, borderToken)
		Util.applyText(box, theme, "colorNeutralForeground1")
		box.PlaceholderColor3 = theme:color("colorNeutralForeground4")
		box.Font = Theme.fontForWeight(400)
		box.TextSize = cfg.font
		box.LineHeight = 20 / cfg.font
	end
	self._state = "rest"
	self._focused = false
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
		table.insert(self._conns, box.Focused:Connect(function()
			self._focused = true
			paint()
		end))
		table.insert(self._conns, box.FocusLost:Connect(function()
			self._focused = false
			paint()
		end))
		table.insert(self._conns, box:GetPropertyChangedSignal("Text"):Connect(function()
			if props.onChange then
				(props.onChange :: any)(box.Text)
			end
		end))
	else
		box.TextEditable = false
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Textarea.GetValue(self: any): string
	return self.TextBox.Text
end

function Textarea.Set(self: any, key: string, value: any)
	if key == "value" then
		self.TextBox.Text = value
	elseif key == "placeholder" then
		self.TextBox.PlaceholderText = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Textarea.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Textarea
