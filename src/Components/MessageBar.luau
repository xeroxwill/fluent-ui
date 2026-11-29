--!strict
--[[
  Fluent2 MessageBar — inline alert strip.
  minHeight 36, radius 4, bg colorNeutralBackground3 (info) or status bg1,
  leading intent icon, dismiss + action buttons.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local MessageBar = {}
MessageBar.__index = MessageBar

local INTENTS: { [string]: { icon: string, bg: string, border: string, fg: string } } = {
	info = { icon = "info-circle", bg = "colorNeutralBackground3", border = "colorNeutralStroke2", fg = "colorNeutralForeground2" },
	success = { icon = "success-circle", bg = "colorStatusSuccessBackground1", border = "colorStatusSuccessBorder1", fg = "colorStatusSuccessForeground1" },
	warning = { icon = "warning", bg = "colorStatusWarningBackground1", border = "colorStatusWarningBorder1", fg = "colorStatusWarningForeground3" },
	error = { icon = "error-circle", bg = "colorStatusDangerBackground1", border = "colorStatusDangerBorder1", fg = "colorStatusDangerForeground1" },
}

function MessageBar.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, MessageBar)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local intent: string = props.intent or props.type or "info"
	local intentSpec = INTENTS[intent] or INTENTS.info
	local text: string = props.text or props.message or ""
	local multiline: boolean = props.multiline == true
	local dismissible: boolean = props.dismissible ~= false
	local actions = props.actions -- {{text=, onClick=}}

	local root = Instance.new("Frame")
	root.Name = props.name or "MessageBar"
	root.BorderSizePixel = 0
	root.AutomaticSize = if multiline then Enum.AutomaticSize.Y else Enum.AutomaticSize.X
	root.Size = if props.width then UDim2.fromOffset(props.width, 36) else UDim2.new(1, 0, 0, 36)
	if multiline then
		root.AutomaticSize = Enum.AutomaticSize.Y
		root.Size = if props.width then UDim2.fromOffset(props.width, 0) else UDim2.new(1, 0, 0, 0)
	end
	Util.corner(root, 4)
	local stroke = Util.stroke(root, { name = "Border" })
	Util.padding(root, 8, 8, 8, 12)

	local hrow = Instance.new("Frame")
	hrow.Name = "Row"
	hrow.BackgroundTransparency = 1
	hrow.BorderSizePixel = 0
	hrow.Size = UDim2.fromScale(1, 0)
	hrow.AutomaticSize = Enum.AutomaticSize.Y
	Util.hlist(hrow, 8, if multiline then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center)
	hrow.Parent = root

	-- icon
	local icon = Icons.get(intentSpec.icon, 20, Color3.new(1, 1, 1))
	icon.Name = "Icon"
	icon.LayoutOrder = 0
	icon.Parent = hrow

	-- text
	local label = Instance.new("TextLabel")
	label.Name = "Message"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = text
	label.Font = Theme.fontForWeight(400)
	label.TextSize = 14
	label.LineHeight = 20 / 14
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Size = UDim2.new(1, -60, 0, 20)
	label.AutomaticSize = if multiline then Enum.AutomaticSize.Y else Enum.AutomaticSize.None
	label.LayoutOrder = 1
	label.Parent = hrow

	-- actions + dismiss at right
	if actions and #actions > 0 then
		for i, action in ipairs(actions) do
			local btn = Instance.new("TextButton")
			btn.Name = "Action" .. i
			btn.Text = action.text or ""
			btn.AutoButtonColor = false
			btn.BackgroundTransparency = 1
			btn.BorderSizePixel = 0
			btn.Font = Theme.fontForWeight(600)
			btn.TextSize = 14
			btn.LineHeight = 20 / 14
			btn.AutomaticSize = Enum.AutomaticSize.X
			btn.Size = UDim2.fromOffset(0, 20)
			btn.LayoutOrder = 2 + i
			btn.MouseButton1Click:Connect(function()
				if action.onClick then
					action.onClick()
				end
			end)
			btn.MouseEnter:Connect(function()
				btn.BackgroundTransparency = 0.9
			end)
			btn.MouseLeave:Connect(function()
				btn.BackgroundTransparency = 1
			end)
			btn.Parent = hrow
			table.insert(self._conns, { Disconnect = function() end })
			self["Action" .. i] = btn
		end
	end

	if dismissible then
		local dismiss = Instance.new("TextButton")
		dismiss.Name = "Dismiss"
		dismiss.Text = ""
		dismiss.AutoButtonColor = false
		dismiss.BackgroundTransparency = 1
		dismiss.BorderSizePixel = 0
		dismiss.Size = UDim2.fromOffset(20, 20)
		dismiss.LayoutOrder = 99
		local dIcon = Icons.get("close", 12, Color3.new(1, 1, 1))
		dIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		dIcon.Position = UDim2.fromScale(0.5, 0.5)
		dIcon.Parent = dismiss
		dismiss.MouseButton1Click:Connect(function()
			if props.onDismiss then
				(props.onDismiss :: any)()
			else
				root.Visible = false
			end
		end)
		dismiss.Parent = hrow
		self.DismissIcon = dIcon
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.Label = label
	self.Icon = icon
	self._intent = intent

	local theme = self.Theme
	local function paint()
		local spec = INTENTS[self._intent] or INTENTS.info
		Util.applyBg(root, theme, spec.bg)
		Util.applyStrokeColor(stroke, theme, spec.border)
		Util.applyText(label, theme, "colorNeutralForeground1")
		Icons.setColor(icon, (theme:color(spec.fg)))
		if self.DismissIcon then
			Icons.setColor(self.DismissIcon, (theme:color("colorNeutralForeground3")))
		end
		for i = 1, 4 do
			local btn = self["Action" .. i]
			if btn then
				Util.applyText(btn, theme, spec.fg)
			end
		end
		label.Font = Theme.fontForWeight(400)
		label.TextSize = 14
		label.LineHeight = 20 / 14
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function MessageBar.Set(self: any, key: string, value: any)
	if key == "text" then
		self.Label.Text = value
	elseif key == "intent" then
		self._intent = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function MessageBar.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return MessageBar
