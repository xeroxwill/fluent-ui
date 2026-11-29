--!strict
--[[
  Fluent2 InfoLabel — Label with an info icon that shows a Popover
  (or tooltip-style flyout) with additional description text.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local InfoLabel = {}
InfoLabel.__index = InfoLabel

function InfoLabel.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, InfoLabel)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._open = false

	local required: boolean = props.required == true
	local labelText: string = props.label or props.text or ""
	local info: string = props.info or props.description or ""

	local root = Instance.new("Frame")
	root.Name = props.name or "InfoLabel"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(0, 20)
	Util.hlist(root, 4, Enum.VerticalAlignment.Center)

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = labelText .. (required and " *" or "")
	label.RichText = required
	label.Font = Theme.fontForWeight(400)
	label.TextSize = 14
	label.LineHeight = 20 / 14
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, 20)
	label.LayoutOrder = 0
	label.Parent = root

	-- info button
	local infoBtn = Instance.new("TextButton")
	infoBtn.Name = "InfoButton"
	infoBtn.Text = ""
	infoBtn.AutoButtonColor = false
	infoBtn.BackgroundTransparency = 1
	infoBtn.BorderSizePixel = 0
	infoBtn.Size = UDim2.fromOffset(16, 16)
	infoBtn.LayoutOrder = 1
	local infoIcon = Icons.get("info-circle", 16, Color3.new(1, 1, 1))
	infoIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	infoIcon.Position = UDim2.fromScale(0.5, 0.5)
	infoIcon.Parent = infoBtn
	infoBtn.Parent = root

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.Label = label
	self.InfoIcon = infoIcon
	self._required = required
	self._labelText = labelText

	-- flyout surface (hidden by default)
	local overlay = Util.overlayFor(ctx, root)
	local flyout, surface = Util.surface(overlay, {
		name = "InfoFlyout",
		radius = 4,
		bg = "colorNeutralBackground1",
		stroke = "colorNeutralStroke2",
		zindex = 50,
		theme = ctx.theme,
	})
	flyout.Visible = false
	local infoText = Instance.new("TextLabel")
	infoText.Name = "InfoText"
	infoText.BackgroundTransparency = 1
	infoText.BorderSizePixel = 0
	infoText.Text = info
	infoText.Font = Theme.fontForWeight(400)
	infoText.TextSize = 14
	infoText.LineHeight = 20 / 14
	infoText.TextWrapped = true
	infoText.TextXAlignment = Enum.TextXAlignment.Left
	infoText.TextYAlignment = Enum.TextYAlignment.Top
	infoText.Size = UDim2.fromOffset(220, 20)
	infoText.AutomaticSize = Enum.AutomaticSize.Y
	Util.padding(surface, 8, 12, 8, 12)
	infoText.Parent = surface
	self.Flyout = flyout
	self.InfoText = infoText

	local function setOpen(v: boolean)
		self._open = v
		flyout.Visible = v
		if v then
			Util.placeNear(flyout, infoBtn, overlay, { gap = 6, side = "bottom", align = "start" })
		end
	end

	local function theme0()
		return self.Theme
	end

	local function paint()
		Util.applyText(label, theme0(), "colorNeutralForeground1")
		label.RichText = false
		if self._required then
			local red = theme0():color("colorPaletteRedForeground3")
			label.RichText = true
			label.Text = string.format('%s<font color="#%02x%02x%02x">*</font>', self._labelText,
				math.floor(red.R * 255), math.floor(red.G * 255), math.floor(red.B * 255))
		end
		Icons.setColor(infoIcon, (theme0():color(if self._state == "hover" then "colorNeutralForeground2" else "colorNeutralForeground3")))
		Util.applyText(infoText, theme0(), "colorNeutralForeground2")
		infoText.Font = Theme.fontForWeight(400)
		infoText.TextSize = 14
		infoText.LineHeight = 20 / 14
	end
	self._state = "rest"

	paint()

	if info ~= "" then
		table.insert(self._conns, infoBtn.MouseEnter:Connect(function()
			self._state = "hover"
			paint()
			setOpen(true)
		end))
		table.insert(self._conns, infoBtn.MouseLeave:Connect(function()
			self._state = "rest"
			paint()
			-- delay close slightly so users can move to the flyout
			task.delay(0.3, function()
				if not self._open or not flyout.Parent then
					return
				end
				-- keep open if mouse is over flyout
				setOpen(false)
			end)
		end))
		table.insert(self._conns, infoBtn.MouseButton1Click:Connect(function()
			setOpen(not self._open)
		end))
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		paint()
	end))

	return self
end

function InfoLabel.Set(self: any, key: string, value: any)
	if key == "label" then
		self._labelText = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "info" and self.InfoText then
		self.InfoText.Text = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function InfoLabel.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Flyout then
		self.Flyout:Destroy()
	end
	if self.Instance then
		self.Instance:Destroy()
	end
end

return InfoLabel
