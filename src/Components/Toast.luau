--!strict
--[[
  Fluent2 Toast — transient notification + Toaster container.
  Toaster: fixed width 292, stacked, positioned top/bottom + start/end.
  Toast: intent icon, title, description, action, dismiss, auto-hide.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Toast = {}
Toast.__index = Toast

local TOASTER_WIDTH = 292

local INTENTS: { [string]: { icon: string, fg: string } } = {
	info = { icon = "info-circle", fg = "colorNeutralForeground2" },
	success = { icon = "success-circle", fg = "colorPaletteGreenForeground1" },
	warning = { icon = "warning", fg = "colorPaletteDarkOrangeForeground1" },
	error = { icon = "error-circle", fg = "colorPaletteRedForeground1" },
	brand = { icon = "info-circle", fg = "colorBrandForeground1" },
}

-- ---------------------------------------------------------------- Toaster --
local Toaster = {}
Toaster.__index = Toaster

function Toaster.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Toaster)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._toasts = {}

	local position: string = props.position or "bottom-end" -- top|bottom + start|center|end
	local overlay = Util.overlayFor(ctx, nil)

	local root = Instance.new("Frame")
	root.Name = "Toaster"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromOffset(TOASTER_WIDTH, 100)
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.ZIndex = 95
	Util.vlist(root, 8, Enum.HorizontalAlignment.Right)

	-- anchor to corner
	if string.find(position, "top") then
		root.AnchorPoint = Vector2.new(0.5, 0)
		root.Position = UDim2.new(0.5, 0, 0, 16)
	else
		root.AnchorPoint = Vector2.new(0.5, 1)
		root.Position = UDim2.new(0.5, 0, 1, -16)
	end
	if string.find(position, "start") then
		root.AnchorPoint = Vector2.new(0, root.AnchorPoint.Y)
		root.Position = UDim2.new(0, 16, root.Position.Y.Scale, root.Position.Y.Offset)
	elseif string.find(position, "end") then
		root.AnchorPoint = Vector2.new(1, root.AnchorPoint.Y)
		root.Position = UDim2.new(1, -16, root.Position.Y.Scale, root.Position.Y.Offset)
	end
	root.Parent = overlay

	self.Instance = root
	self.Root = root
	self._overlay = overlay

	function self.Show(_self: any, toastProps: any)
		local merged: any = { ctx = ctx, parent = root }
		for k, v in pairs(toastProps or {}) do
			merged[k] = v
		end
		local toast = Toast.new(merged)
		table.insert(self._toasts, toast)
		-- auto-remove
		local lifetime = toastProps.duration or 5
		if lifetime > 0 then
			task.delay(lifetime, function()
				local destroyFn = (toast :: any).Destroy
				if destroyFn then
					(toast :: any):Destroy()
				end
				for i, t in ipairs(self._toasts) do
					if t == toast then
						table.remove(self._toasts, i)
						break
					end
				end
			end)
		end
		return toast
	end

	-- convenience methods: toaster:Success("Saved") etc.
	local function withExtra(intent: string, title: string, description: string?, extra: any?): any
		local t: any = { intent = intent, title = title, description = description }
		if type(extra) == "table" then
			for k, v in pairs(extra) do
				t[k] = v
			end
		end
		return t
	end
	function self.Success(_self: any, title: string, description: string?, extra: any?)
		return self:Show(withExtra("success", title, description, extra))
	end
	function self.Error(_self: any, title: string, description: string?, extra: any?)
		return self:Show(withExtra("error", title, description, extra))
	end
	function self.Info(_self: any, title: string, description: string?, extra: any?)
		return self:Show(withExtra("info", title, description, extra))
	end
	function self.Warning(_self: any, title: string, description: string?, extra: any?)
		return self:Show(withExtra("warning", title, description, extra))
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
	end))

	return self
end

function Toaster.Destroy(self: any)
	Util.disconnectAll(self._conns)
	for _, t in ipairs(self._toasts) do
		t:Destroy()
	end
	if self.Instance then
		self.Instance:Destroy()
	end
end

-- ------------------------------------------------------------------ Toast --
function Toast.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Toast)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local intent: string = props.intent or "info"
	local intentSpec = INTENTS[intent] or INTENTS.info
	local title: string = props.title or ""
	local description: string = props.description or ""

	local root = Instance.new("Frame")
	root.Name = props.name or "Toast"
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.Size = UDim2.fromOffset(TOASTER_WIDTH, 0)
	root.ZIndex = 96
	Util.corner(root, 4)
	Util.applyBg(root, ctx.theme, "colorNeutralBackground1")
	local stroke = Util.stroke(root, { name = "Border" })
	Util.applyStrokeColor(stroke, ctx.theme, "colorNeutralStroke2")
	Util.padding(root, 12, 12, 12, 12)
	Util.vlist(root, 4, Enum.HorizontalAlignment.Left)

	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.Size = UDim2.new(1, 0, 0, 0)
	Util.hlist(row, 8, Enum.VerticalAlignment.Top)
	row.Parent = root

	local icon = Icons.get(intentSpec.icon, 20, Color3.new(1, 1, 1))
	icon.Name = "Icon"
	icon.LayoutOrder = 0
	icon.Parent = row

	local texts = Instance.new("Frame")
	texts.Name = "Texts"
	texts.BackgroundTransparency = 1
	texts.BorderSizePixel = 0
	texts.AutomaticSize = Enum.AutomaticSize.Y
	texts.Size = UDim2.new(1, -44, 0, 0)
	Util.vlist(texts, 2, Enum.HorizontalAlignment.Left)
	texts.LayoutOrder = 1
	texts.Parent = row

	if title ~= "" then
		local titleInst = Instance.new("TextLabel")
		titleInst.Name = "Title"
		titleInst.BackgroundTransparency = 1
		titleInst.BorderSizePixel = 0
		titleInst.Text = title
		titleInst.Font = Theme.fontForWeight(600)
		titleInst.TextSize = 14
		titleInst.LineHeight = 20 / 14
		titleInst.TextWrapped = true
		titleInst.TextXAlignment = Enum.TextXAlignment.Left
		titleInst.Size = UDim2.new(1, 0, 0, 20)
		Util.applyText(titleInst, ctx.theme, "colorNeutralForeground1")
		titleInst.Parent = texts
		self.Title = titleInst
	end

	if description ~= "" then
		local desc = Instance.new("TextLabel")
		desc.Name = "Description"
		desc.BackgroundTransparency = 1
		desc.BorderSizePixel = 0
		desc.Text = description
		desc.Font = Theme.fontForWeight(400)
		desc.TextSize = 12
		desc.LineHeight = 16 / 12
		desc.TextWrapped = true
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.TextYAlignment = Enum.TextYAlignment.Top
		desc.AutomaticSize = Enum.AutomaticSize.Y
		desc.Size = UDim2.new(1, 0, 0, 16)
		Util.applyText(desc, ctx.theme, "colorNeutralForeground3")
		desc.Parent = texts
		self.Description = desc
	end

	-- action link
	if props.actionText then
		local action = Instance.new("TextButton")
		action.Name = "Action"
		action.Text = props.actionText
		action.AutoButtonColor = false
		action.BackgroundTransparency = 1
		action.BorderSizePixel = 0
		action.Font = Theme.fontForWeight(600)
		action.TextSize = 14
		action.LineHeight = 20 / 14
		action.TextXAlignment = Enum.TextXAlignment.Left
		action.AutomaticSize = Enum.AutomaticSize.X
		action.Size = UDim2.fromOffset(0, 20)
		action.LayoutOrder = 2
		Util.applyText(action, ctx.theme, "colorBrandForegroundLink")
		action.MouseButton1Click:Connect(function()
			if props.onAction then
				(props.onAction :: any)()
			end
			self:Destroy()
		end)
		action.Parent = texts
		self.Action = action
	end

	-- dismiss
	local dismiss = Instance.new("TextButton")
	dismiss.Name = "Dismiss"
	dismiss.Text = ""
	dismiss.AutoButtonColor = false
	dismiss.BackgroundTransparency = 1
	dismiss.BorderSizePixel = 0
	dismiss.Size = UDim2.fromOffset(20, 20)
	dismiss.AnchorPoint = Vector2.new(1, 0)
	dismiss.Position = UDim2.new(1, -4, 0, 4)
	dismiss.ZIndex = 97
	local dIcon = Icons.get("close", 12, Color3.new(1, 1, 1))
	dIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	dIcon.Position = UDim2.fromScale(0.5, 0.5)
	dIcon.Parent = dismiss
	dismiss.MouseButton1Click:Connect(function()
		self:Destroy()
	end)
	dismiss.Parent = root
	self.DismissIcon = dIcon

	if props.parent then
		root.Parent = props.parent
	end

	self.Instance = root
	self.Root = root
	self.Icon = icon

	local theme = self.Theme
	local function paint()
		Util.applyBg(root, theme, "colorNeutralBackground1")
		Util.applyStrokeColor(stroke, theme, "colorNeutralStroke2")
		Icons.setColor(icon, (theme:color(intentSpec.fg)))
		if self.Title then
			Util.applyText(self.Title, theme, "colorNeutralForeground1")
		end
		if self.Description then
			Util.applyText(self.Description, theme, "colorNeutralForeground3")
		end
		if self.Action then
			Util.applyText(self.Action, theme, "colorBrandForegroundLink")
		end
		if self.DismissIcon then
			Icons.setColor(self.DismissIcon, (theme:color("colorNeutralForeground3")))
		end
	end
	paint()

	-- slide-in entrance
	root.Position = UDim2.fromOffset(20, 0)
	root.BackgroundTransparency = 1
	Util.tween(root, { Position = UDim2.fromOffset(0, 0) }, 0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	task.defer(function()
		local _, alpha = theme:color("colorNeutralBackground1")
		root.BackgroundTransparency = 1 - alpha
		paint()
	end)

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Toast.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return {
	new = Toast.new,
	Toaster = Toaster.new,
}
