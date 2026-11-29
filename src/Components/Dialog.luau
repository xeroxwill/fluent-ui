--!strict
--[[
  Fluent2 Dialog — modal surface.
  SURFACE_PADDING 24, DIALOG_GAP 8, radius xLarge(8), maxWidth 600,
  backdrop colorBackgroundOverlay, shadow64.
  Sub-parts: DialogTitle / DialogBody (Content) / DialogActions / DialogFooter.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Dialog = {}
Dialog.__index = Dialog

local PAD = 24
local GAP = 8

function Dialog.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Dialog)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._open = false

	local title: string = props.title or ""
	local content: string = props.content or props.body or ""
	local actions: any = props.actions or {} -- {{text=, appearance=, onClick=}}
	local footer: string = props.footer or ""
	local _modal: boolean = props.modal ~= false

	-- overlay: backdrop + centered surface
	local overlay = Util.overlayFor(ctx, nil)
	local backdrop = Instance.new("Frame")
	backdrop.Name = "DialogBackdrop"
	backdrop.BorderSizePixel = 0
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.ZIndex = 80
	backdrop.Visible = false
	backdrop.Active = true
	Util.applyBg(backdrop, ctx.theme, "colorBackgroundOverlay")
	backdrop.Parent = overlay

	local surface = Instance.new("Frame")
	surface.Name = "DialogSurface"
	surface.BorderSizePixel = 0
	surface.ClipsDescendants = true
	surface.AnchorPoint = Vector2.new(0.5, 0.5)
	surface.Position = UDim2.fromScale(0.5, 0.5)
	surface.Size = UDim2.fromOffset(props.width or 480, 100)
	surface.AutomaticSize = Enum.AutomaticSize.Y
	surface.ZIndex = 81
	surface.Visible = false
	Util.corner(surface, 8)
	Util.applyBg(surface, ctx.theme, "colorNeutralBackground1")
	local stroke = Util.stroke(surface, { name = "DialogStroke" })
	Util.applyStrokeColor(stroke, ctx.theme, "colorTransparentStroke")
	Util.padding(surface, PAD, PAD, PAD, PAD)
	Util.vlist(surface, GAP, Enum.HorizontalAlignment.Left)
	surface.Parent = backdrop

	-- content container (title/body/actions/footer slots)
	local contentFrame = Instance.new("Frame")
	contentFrame.Name = "Content"
	contentFrame.BackgroundTransparency = 1
	contentFrame.BorderSizePixel = 0
	contentFrame.AutomaticSize = Enum.AutomaticSize.Y
	contentFrame.Size = UDim2.new(1, 0, 0, 0)
	Util.vlist(contentFrame, GAP, Enum.HorizontalAlignment.Left)
	contentFrame.Parent = surface
	self.ContentFrame = contentFrame

	-- title
	local titleInst: TextLabel? = nil
	if title ~= "" then
		titleInst = Instance.new("TextLabel")
		titleInst.Name = "Title"
		titleInst.BackgroundTransparency = 1
		titleInst.BorderSizePixel = 0
		titleInst.Text = title
		titleInst.Font = Theme.fontForWeight(600)
		titleInst.TextSize = 24
		titleInst.LineHeight = 32 / 24
		titleInst.TextWrapped = true
		titleInst.TextXAlignment = Enum.TextXAlignment.Left
		titleInst.Size = UDim2.new(1, 0, 0, 32)
		titleInst.LayoutOrder = 0
		Util.applyText(titleInst, ctx.theme, "colorNeutralForeground1")
		titleInst.Parent = contentFrame
		self.Title = titleInst
	end

	-- body
	local bodyInst: TextLabel? = nil
	if content ~= "" then
		bodyInst = Instance.new("TextLabel")
		bodyInst.Name = "Body"
		bodyInst.BackgroundTransparency = 1
		bodyInst.BorderSizePixel = 0
		bodyInst.Text = content
		bodyInst.Font = Theme.fontForWeight(400)
		bodyInst.TextSize = 14
		bodyInst.LineHeight = 20 / 14
		bodyInst.TextWrapped = true
		bodyInst.TextXAlignment = Enum.TextXAlignment.Left
		bodyInst.TextYAlignment = Enum.TextYAlignment.Top
		bodyInst.Size = UDim2.new(1, 0, 0, 20)
		bodyInst.AutomaticSize = Enum.AutomaticSize.Y
		bodyInst.LayoutOrder = 1
		Util.applyText(bodyInst, ctx.theme, "colorNeutralForeground2")
		bodyInst.Parent = contentFrame
		self.Body = bodyInst
	end

	-- custom slot: props.bodyInstance
	if typeof(props.bodyInstance) == "Instance" then
		(props.bodyInstance :: Instance).LayoutOrder = 1
		(props.bodyInstance :: Instance).Parent = contentFrame
	end

	-- actions row (right-aligned)
	local actionsRow: Frame? = nil
	if #actions > 0 then
		actionsRow = Instance.new("Frame")
		actionsRow.Name = "Actions"
		actionsRow.BackgroundTransparency = 1
		actionsRow.BorderSizePixel = 0
		actionsRow.AutomaticSize = Enum.AutomaticSize.Y
		actionsRow.Size = UDim2.new(1, 0, 0, 32)
		actionsRow.LayoutOrder = 2
		local al = Util.hlist(actionsRow, 8, Enum.VerticalAlignment.Center)
		al.HorizontalAlignment = Enum.HorizontalAlignment.Right
		actionsRow.Parent = contentFrame
		self.Actions = actionsRow

		local Button = require(script.Parent.Button)
		for i, action in ipairs(actions) do
			local btn = Button.new({
				ctx = ctx,
				text = action.text or "OK",
				appearance = action.appearance or "secondary",
				size = "medium",
				layoutOrder = i,
				parent = actionsRow,
				onClick = function()
					if action.onClick then
						action.onClick()
					end
					if action.close ~= false then
						self:Close()
					end
				end,
			})
			table.insert(self._conns, btn)
		end
	end

	-- footer
	local footerInst: TextLabel? = nil
	if footer ~= "" then
		footerInst = Instance.new("TextLabel")
		footerInst.Name = "Footer"
		footerInst.BackgroundTransparency = 1
		footerInst.BorderSizePixel = 0
		footerInst.Text = footer
		footerInst.Font = Theme.fontForWeight(400)
		footerInst.TextSize = 12
		footerInst.LineHeight = 16 / 12
		footerInst.TextWrapped = true
		footerInst.TextXAlignment = Enum.TextXAlignment.Left
		footerInst.Size = UDim2.new(1, 0, 0, 16)
		footerInst.AutomaticSize = Enum.AutomaticSize.Y
		footerInst.LayoutOrder = 3
		Util.applyText(footerInst, ctx.theme, "colorNeutralForeground3")
		footerInst.Parent = contentFrame
		self.Footer = footerInst
	end

	-- close button (optional, top-right)
	if props.dismissible ~= false then
		local closeBtn = Instance.new("TextButton")
		closeBtn.Name = "Close"
		closeBtn.Text = ""
		closeBtn.AutoButtonColor = false
		closeBtn.BackgroundTransparency = 1
		closeBtn.BorderSizePixel = 0
		closeBtn.Size = UDim2.fromOffset(24, 24)
		closeBtn.AnchorPoint = Vector2.new(1, 0)
		closeBtn.Position = UDim2.new(1, -8, 0, 8)
		closeBtn.ZIndex = 82
		local cIcon = Icons.get("close", 16, Color3.new(1, 1, 1))
		cIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		cIcon.Position = UDim2.fromScale(0.5, 0.5)
		cIcon.Parent = closeBtn
		Icons.setColor(cIcon, (ctx.theme:color("colorNeutralForeground3")))
		closeBtn.MouseButton1Click:Connect(function()
			self:Close()
		end)
		closeBtn.Parent = surface
		self.CloseIcon = cIcon
	end

	self.Instance = surface
	self.Backdrop = backdrop
	self.Surface = surface
	self._title = title
	self._content = content
	self._maxWidth = props.width or 480

	local theme = self.Theme
	local function paint()
		Util.applyBg(backdrop, theme, "colorBackgroundOverlay")
		Util.applyBg(surface, theme, "colorNeutralBackground1")
		Util.applyStrokeColor(stroke, theme, "colorTransparentStroke")
		if titleInst then
			Util.applyText(titleInst, theme, "colorNeutralForeground1")
		end
		if bodyInst then
			Util.applyText(bodyInst, theme, "colorNeutralForeground2")
		end
		if footerInst then
			Util.applyText(footerInst, theme, "colorNeutralForeground3")
		end
		if self.CloseIcon then
			Icons.setColor(self.CloseIcon, (theme:color("colorNeutralForeground3")))
		end
		surface.Position = UDim2.fromScale(0.5, 0.5)
	end
	paint()

	local function layoutSize()
		-- width fixed; height auto via AutomaticSize
		surface.Size = UDim2.fromOffset(self._maxWidth, 100)
	end
	layoutSize()

	function self.Open(_self: any?)
		if self._open then
			return
		end
		self._open = true
		backdrop.Visible = true
		surface.Visible = true
		layoutSize()
		-- entrance: fade backdrop, scale surface
		backdrop.BackgroundTransparency = 1
		Util.tween(backdrop, { BackgroundTransparency = 1 - (select(2, theme:color("colorBackgroundOverlay"))) }, 0.2)
		local scale = Instance.new("UIScale")
		scale.Name = "EnterScale"
		scale.Scale = 0.95
		scale.Parent = surface
		Util.tween(scale, { Scale = 1 }, 0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		-- escape key + backdrop click
		self._dismiss = Util.addDismiss(self._conns, overlay, surface, function()
			if props.dismissOnBackdrop ~= false then
				self:Close()
			end
		end)
		-- re-parent dismiss catcher below surface ZIndex
		if props.onOpen then
			(props.onOpen :: any)()
		end
	end

	function self.Close(_self: any?)
		if not self._open then
			return
		end
		self._open = false
		backdrop.Visible = false
		surface.Visible = false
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

function Dialog.Set(self: any, key: string, value: any)
	if key == "title" and self.Title then
		self.Title.Text = value
	elseif key == "content" and self.Body then
		self.Body.Text = value
	elseif key == "visible" then
		self.Surface.Visible = value
	end
end

function Dialog.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Backdrop then
		self.Backdrop:Destroy()
	end
	if self.Instance then
		self.Instance:Destroy()
	end
end

-- Static sub-component constructors for building custom dialogs
local DialogParts = {}

function DialogParts.Title(props: any?): TextLabel
	local ctx = props.ctx or Util.makeCtx(props)
	local inst = Instance.new("TextLabel")
	inst.Name = "DialogTitle"
	inst.BackgroundTransparency = 1
	inst.BorderSizePixel = 0
	inst.Text = props.text or ""
	inst.Font = Theme.fontForWeight(600)
	inst.TextSize = 24
	inst.LineHeight = 32 / 24
	inst.TextWrapped = true
	inst.TextXAlignment = Enum.TextXAlignment.Left
	inst.Size = UDim2.new(1, 0, 0, 32)
	Util.applyText(inst, ctx.theme, "colorNeutralForeground1")
	inst.Parent = props.parent
	return inst
end

function DialogParts.Body(props: any?): TextLabel
	local ctx = props.ctx or Util.makeCtx(props)
	local inst = Instance.new("TextLabel")
	inst.Name = "DialogBody"
	inst.BackgroundTransparency = 1
	inst.BorderSizePixel = 0
	inst.Text = props.text or ""
	inst.Font = Theme.fontForWeight(400)
	inst.TextSize = 14
	inst.LineHeight = 20 / 14
	inst.TextWrapped = true
	inst.TextXAlignment = Enum.TextXAlignment.Left
	inst.TextYAlignment = Enum.TextYAlignment.Top
	inst.AutomaticSize = Enum.AutomaticSize.Y
	inst.Size = UDim2.new(1, 0, 0, 20)
	Util.applyText(inst, ctx.theme, "colorNeutralForeground2")
	inst.Parent = props.parent
	return inst
end

function DialogParts.Actions(props: any?): Frame
	local _ctx = props.ctx or Util.makeCtx(props)
	local row = Instance.new("Frame")
	row.Name = "DialogActions"
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.Size = UDim2.new(1, 0, 0, 32)
	local hl = Util.hlist(row, 8, Enum.VerticalAlignment.Center)
	hl.HorizontalAlignment = Enum.HorizontalAlignment.Right
	row.Parent = props.parent
	return row
end

function DialogParts.Footer(props: any?): TextLabel
	local ctx = props.ctx or Util.makeCtx(props)
	local inst = Instance.new("TextLabel")
	inst.Name = "DialogFooter"
	inst.BackgroundTransparency = 1
	inst.BorderSizePixel = 0
	inst.Text = props.text or ""
	inst.Font = Theme.fontForWeight(400)
	inst.TextSize = 12
	inst.LineHeight = 16 / 12
	inst.TextWrapped = true
	inst.TextXAlignment = Enum.TextXAlignment.Left
	inst.AutomaticSize = Enum.AutomaticSize.Y
	inst.Size = UDim2.new(1, 0, 0, 16)
	Util.applyText(inst, ctx.theme, "colorNeutralForeground3")
	inst.Parent = props.parent
	return inst
end

return {
	new = Dialog.new,
	Title = DialogParts.Title,
	Body = DialogParts.Body,
	Actions = DialogParts.Actions,
	Footer = DialogParts.Footer,
}
