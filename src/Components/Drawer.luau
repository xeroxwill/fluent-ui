--!strict
--[[
  Fluent2 Drawer — side sheet panel (left/right/bottom) with backdrop.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Drawer = {}
Drawer.__index = Drawer

local WIDTHS = { small = 320, medium = 400, large = 560 }

function Drawer.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Drawer)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._open = false

	local side: string = props.side or "right" -- left | right | bottom
	local size: string = props.size or "medium"
	local width: number = props.width or WIDTHS[size] or 400

	local overlay = Util.overlayFor(ctx, nil)

	-- backdrop
	local backdrop = Instance.new("Frame")
	backdrop.Name = "DrawerBackdrop"
	backdrop.BorderSizePixel = 0
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.ZIndex = 80
	backdrop.Visible = false
	backdrop.Active = true
	Util.applyBg(backdrop, ctx.theme, "colorBackgroundOverlay")
	backdrop.Parent = overlay

	-- panel
	local panel = Instance.new("Frame")
	panel.Name = "DrawerPanel"
	panel.BorderSizePixel = 0
	panel.ZIndex = 81
	panel.Visible = false
	panel.ClipsDescendants = true
	if side == "bottom" then
		panel.Size = UDim2.new(1, 0, 0, props.height or 320)
		panel.AnchorPoint = Vector2.new(0, 1)
		panel.Position = UDim2.fromScale(0, 1)
	else
		panel.Size = UDim2.fromOffset(width, 1)
		panel.AnchorPoint = if side == "left" then Vector2.new(0, 0) else Vector2.new(1, 0)
		panel.Position = if side == "left" then UDim2.fromScale(0, 0) else UDim2.fromScale(1, 0)
		panel.AutomaticSize = Enum.AutomaticSize.Y
	end
	Util.applyBg(panel, ctx.theme, "colorNeutralBackground1")
	local stroke = Util.stroke(panel, { name = "DrawerStroke" })
	Util.applyStrokeColor(stroke, ctx.theme, "colorNeutralStroke2")
	Util.padding(panel, 24, 24, 24, 24)
	Util.vlist(panel, 8, Enum.HorizontalAlignment.Left)
	panel.Parent = backdrop

	-- header: title + close
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.BackgroundTransparency = 1
	header.BorderSizePixel = 0
	header.AutomaticSize = Enum.AutomaticSize.Y
	header.Size = UDim2.new(1, 0, 0, 32)
	Util.hlist(header, 8, Enum.VerticalAlignment.Center)
	header.Parent = panel

	local titleInst = Instance.new("TextLabel")
	titleInst.Name = "Title"
	titleInst.BackgroundTransparency = 1
	titleInst.BorderSizePixel = 0
	titleInst.Text = props.title or ""
	titleInst.Font = Theme.fontForWeight(600)
	titleInst.TextSize = 24
	titleInst.LineHeight = 32 / 24
	titleInst.TextWrapped = true
	titleInst.TextXAlignment = Enum.TextXAlignment.Left
	titleInst.Size = UDim2.new(1, -32, 0, 32)
	Util.applyText(titleInst, ctx.theme, "colorNeutralForeground1")
	titleInst.Parent = header
	self.Title = titleInst

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "Close"
	closeBtn.Text = ""
	closeBtn.AutoButtonColor = false
	closeBtn.BackgroundTransparency = 1
	closeBtn.BorderSizePixel = 0
	closeBtn.Size = UDim2.fromOffset(24, 24)
	local cIcon = Icons.get("close", 16, Color3.new(1, 1, 1))
	cIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	cIcon.Position = UDim2.fromScale(0.5, 0.5)
	cIcon.Parent = closeBtn
	Icons.setColor(cIcon, (ctx.theme:color("colorNeutralForeground3")))
	closeBtn.MouseButton1Click:Connect(function()
		self:Close()
	end)
	closeBtn.Parent = header
	self.CloseIcon = cIcon

	-- body
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Size = UDim2.new(1, 0, 0, 0)
	Util.vlist(body, 8, Enum.HorizontalAlignment.Left)
	body.Parent = panel
	self.Body = body

	if props.bodyText then
		local bodyInst = Instance.new("TextLabel")
		bodyInst.Name = "BodyText"
		bodyInst.BackgroundTransparency = 1
		bodyInst.BorderSizePixel = 0
		bodyInst.Text = props.bodyText
		bodyInst.Font = Theme.fontForWeight(400)
		bodyInst.TextSize = 14
		bodyInst.LineHeight = 20 / 14
		bodyInst.TextWrapped = true
		bodyInst.TextXAlignment = Enum.TextXAlignment.Left
		bodyInst.TextYAlignment = Enum.TextYAlignment.Top
		bodyInst.AutomaticSize = Enum.AutomaticSize.Y
		bodyInst.Size = UDim2.new(1, 0, 0, 20)
		Util.applyText(bodyInst, ctx.theme, "colorNeutralForeground2")
		bodyInst.Parent = body
		self.BodyText = bodyInst
	end

	if typeof(props.bodyInstance) == "Instance" then
		(props.bodyInstance :: Instance).Parent = body
	end

	self.Instance = panel
	self.Backdrop = backdrop
	self.Panel = panel
	self._side = side
	self._width = width

	local theme = self.Theme
	local function paint()
		Util.applyBg(backdrop, theme, "colorBackgroundOverlay")
		Util.applyBg(panel, theme, "colorNeutralBackground1")
		Util.applyStrokeColor(stroke, theme, "colorNeutralStroke2")
		Util.applyText(titleInst, theme, "colorNeutralForeground1")
		if self.BodyText then
			Util.applyText(self.BodyText, theme, "colorNeutralForeground2")
		end
		if self.CloseIcon then
			Icons.setColor(self.CloseIcon, (theme:color("colorNeutralForeground3")))
		end
	end
	paint()

	function self.Open(_self: any?)
		if self._open then
			return
		end
		self._open = true
		backdrop.Visible = true
		panel.Visible = true
		-- slide in
		if side == "bottom" then
			panel.Position = UDim2.fromScale(0, 1)
			Util.tween(panel, { Position = UDim2.fromScale(0, 1) }, 0.001)
			-- animate from below: temporarily offset
			panel.Position = UDim2.new(0, 0, 1, panel.AbsoluteSize.Y > 0 and panel.AbsoluteSize.Y or 300)
		elseif side == "left" then
			panel.Position = UDim2.fromOffset(-width, 0)
			Util.tween(panel, { Position = UDim2.fromOffset(0, 0) }, 0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		else
			panel.Position = UDim2.fromOffset(width, 0)
			Util.tween(panel, { Position = UDim2.fromOffset(0, 0) }, 0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		end
		backdrop.BackgroundTransparency = 1
		Util.tween(backdrop, { BackgroundTransparency = 1 - (select(2, theme:color("colorBackgroundOverlay"))) }, 0.2)
		self._dismiss = Util.addDismiss(self._conns, overlay, panel, function()
			if props.dismissOnBackdrop ~= false then
				self:Close()
			end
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
		local done = function()
			backdrop.Visible = false
			panel.Visible = false
		end
		if side == "left" then
			Util.tween(panel, { Position = UDim2.fromOffset(-width, 0) }, 0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
		elseif side == "right" then
			Util.tween(panel, { Position = UDim2.fromOffset(width, 0) }, 0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
		end
		task.delay(0.16, done)
		if self._dismiss then
			self._dismiss:Disconnect()
			self._dismiss = nil
		end
		if props.onClose then
			(props.onClose :: any)()
		end
	end

	if props.open then
		task.defer(function()
			self:Open()
		end)
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Drawer.Set(self: any, key: string, value: any)
	if key == "title" and self.Title then
		self.Title.Text = value
	elseif key == "visible" then
		self.Panel.Visible = value
	end
end

function Drawer.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Backdrop then
		self.Backdrop:Destroy()
	end
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Drawer
