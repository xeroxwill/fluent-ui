--!strict
--[[
  Fluent2 Field — label + control + hint/validation message wrapper.
  horizontal layout puts the label to the left (33% width).
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Field = {}
Field.__index = Field

function Field.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Field)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local horizontal: boolean = props.horizontal == true
	local required: boolean = props.required == true
	local labelText: string = props.label or ""
	local hint: string = props.hint or ""
	local errorText: string = props.error or ""

	local root = Instance.new("Frame")
	root.Name = props.name or "Field"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.Size = if props.width then UDim2.fromOffset(props.width, 0) else UDim2.fromOffset(props.controlWidth or 300, 0)
	if horizontal then
		local h = Util.hlist(root, 8, Enum.VerticalAlignment.Top)
		h.FillDirection = Enum.FillDirection.Horizontal
	else
		Util.vlist(root, 4, Enum.HorizontalAlignment.Left)
	end

	-- label
	local labelInst: TextLabel? = nil
	if labelText ~= "" then
		labelInst = Instance.new("TextLabel")
		labelInst.Name = "Label"
		labelInst.BackgroundTransparency = 1
		labelInst.BorderSizePixel = 0
		labelInst.Text = labelText .. (required and " *" or "")
		labelInst.RichText = required
		labelInst.Font = Theme.fontForWeight(400)
		labelInst.TextSize = 14
		labelInst.LineHeight = 20 / 14
		labelInst.TextWrapped = true
		labelInst.TextXAlignment = Enum.TextXAlignment.Left
		if horizontal then
			labelInst.Size = UDim2.fromOffset(math.floor((props.controlWidth or 300) * 0.33), 20)
			labelInst.AutomaticSize = Enum.AutomaticSize.None
		else
			labelInst.Size = UDim2.new(1, 0, 0, 20)
		end
		labelInst.LayoutOrder = 0
		labelInst.Parent = root
		self.Label = labelInst
	end

	-- control slot: either props.control (an instance) or props.controlProps
	local slot = Instance.new("Frame")
	slot.Name = "Control"
	slot.BackgroundTransparency = 1
	slot.BorderSizePixel = 0
	slot.AutomaticSize = Enum.AutomaticSize.Y
	slot.Size = UDim2.new(if horizontal then 0 else 1, if horizontal then 0 else 0, 0, 0)
	if horizontal then
		slot.Size = UDim2.fromOffset(props.controlWidth or 300, 0)
	end
	slot.LayoutOrder = 1
	slot.Parent = root
	self.ControlSlot = slot

	if typeof(props.control) == "Instance" then
		(props.control :: Instance).Parent = slot
		self.Control = props.control
	end

	-- hint / error message
	local message = Instance.new("TextLabel")
	message.Name = "Message"
	message.BackgroundTransparency = 1
	message.BorderSizePixel = 0
	message.Font = Theme.fontForWeight(400)
	message.TextSize = 12
	message.LineHeight = 16 / 12
	message.TextWrapped = true
	message.TextXAlignment = Enum.TextXAlignment.Left
	message.Size = UDim2.new(1, 0, 0, 16)
	message.LayoutOrder = 2
	message.Visible = hint ~= "" or errorText ~= ""
	message.Text = if errorText ~= "" then errorText else hint
	message.Parent = root
	self.Message = message

	-- validation icon (shown on error)
	local errIcon = Icons.get("error-circle", 12, Color3.new(1, 1, 1))
	errIcon.Name = "ErrorIcon"
	errIcon.Visible = errorText ~= ""
	errIcon.LayoutOrder = 3
	errIcon.Parent = root
	self.ErrorIcon = errIcon

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self._required = required
	self._error = errorText
	self._hint = hint

	local theme = self.Theme
	local function paint()
		if labelInst then
			Util.applyText(labelInst, theme, "colorNeutralForeground1")
			labelInst.RichText = false
			local red = theme:color("colorPaletteRedForeground3")
			if self._required then
				labelInst.RichText = true
				labelInst.Text = string.format(
					'%s<font color="#%02x%02x%02x">*</font>',
					self.Label.Text:gsub("%s*$", ""):gsub(" \\*$", ""),
					math.floor(red.R * 255),
					math.floor(red.G * 255),
					math.floor(red.B * 255)
				)
			end
		end
		message.Visible = self._error ~= "" or self._hint ~= ""
		message.Text = if self._error ~= "" then self._error else self._hint
		if self._error ~= "" then
			Util.applyText(message, theme, "colorStatusDangerForeground1")
			errIcon.Visible = true
			Icons.setColor(errIcon, (theme:color("colorStatusDangerForeground1")))
		else
			Util.applyText(message, theme, "colorNeutralForeground3")
			errIcon.Visible = false
		end
		message.Font = Theme.fontForWeight(400)
		message.TextSize = 12
		message.LineHeight = 16 / 12
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Field.Set(self: any, key: string, value: any)
	if key == "error" then
		self._error = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "hint" then
		self._hint = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "label" and self.Label then
		self.Label.Text = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Field.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Field
