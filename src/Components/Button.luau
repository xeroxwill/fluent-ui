--!strict
--[[
  Fluent2 Button — sizes small/medium/large,
  appearances primary/secondary/outline/subtle/transparent.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Button = {}
Button.__index = Button

local SIZE = {
	small = { h = 24, padV = 3, padH = 8, padVIcon = 1, minW = 64, font = 12, weight = 400, icon = 16 },
	medium = { h = 32, padV = 5, padH = 12, padVIcon = 5, minW = 96, font = 14, weight = 600, icon = 20 },
	large = { h = 40, padV = 8, padH = 16, padVIcon = 7, minW = 96, font = 16, weight = 600, icon = 24 },
}

local function appearanceTokens(appearance: string, disabled: boolean): { bg: string, border: string, fg: string }
	if disabled then
		return { bg = "colorNeutralBackgroundDisabled", border = "colorTransparentStrokeDisabled", fg = "colorNeutralForegroundDisabled" }
	end
	if appearance == "primary" then
		return { bg = "colorBrandBackground", border = "colorTransparentStroke", fg = "colorNeutralForegroundOnBrand" }
	elseif appearance == "outline" then
		return { bg = "colorTransparentBackground", border = "colorNeutralStroke1", fg = "colorNeutralForeground1" }
	elseif appearance == "subtle" then
		return { bg = "colorSubtleBackground", border = "colorTransparentStroke", fg = "colorNeutralForeground2" }
	elseif appearance == "transparent" then
		return { bg = "colorTransparentBackground", border = "colorTransparentStroke", fg = "colorNeutralForeground2" }
	end
	-- secondary (default)
	return { bg = "colorNeutralBackground1", border = "colorNeutralStroke1", fg = "colorNeutralForeground1" }
end

local function hoverTokens(appearance: string): { bg: string, border: string, fg: string }
	if appearance == "primary" then
		return { bg = "colorBrandBackgroundHover", border = "colorTransparentStrokeInteractive", fg = "colorNeutralForegroundOnBrand" }
	elseif appearance == "outline" then
		return { bg = "colorTransparentBackgroundHover", border = "colorNeutralStroke1Hover", fg = "colorNeutralForeground1Hover" }
	elseif appearance == "subtle" then
		return { bg = "colorSubtleBackgroundHover", border = "colorTransparentStrokeInteractive", fg = "colorNeutralForeground2Hover" }
	elseif appearance == "transparent" then
		return { bg = "colorTransparentBackgroundHover", border = "colorTransparentStrokeInteractive", fg = "colorNeutralForeground2BrandHover" }
	end
	return { bg = "colorNeutralBackground1Hover", border = "colorNeutralStroke1Hover", fg = "colorNeutralForeground1Hover" }
end

local function pressedTokens(appearance: string): { bg: string, border: string, fg: string }
	if appearance == "primary" then
		return { bg = "colorBrandBackgroundPressed", border = "colorTransparentStroke", fg = "colorNeutralForegroundOnBrand" }
	elseif appearance == "outline" then
		return { bg = "colorTransparentBackgroundPressed", border = "colorNeutralStroke1Pressed", fg = "colorNeutralForeground1Pressed" }
	elseif appearance == "subtle" then
		return { bg = "colorSubtleBackgroundPressed", border = "colorTransparentStroke", fg = "colorNeutralForeground2Pressed" }
	elseif appearance == "transparent" then
		return { bg = "colorTransparentBackgroundPressed", border = "colorTransparentStroke", fg = "colorNeutralForeground2BrandPressed" }
	end
	return { bg = "colorNeutralBackground1Pressed", border = "colorNeutralStroke1Pressed", fg = "colorNeutralForeground1Pressed" }
end

function Button.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Button)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._state = "rest"

	local sizeName: string = props.size or "medium"
	local cfg = SIZE[sizeName] or SIZE.medium
	local appearance: string = props.appearance or "secondary"
	local disabled: boolean = props.disabled == true
	local text: string = props.text or props.label or "Button"
	local hasIcon = props.icon ~= nil and props.icon ~= false

	-- root
	local root = Instance.new("TextButton")
	root.Name = props.name or "Button"
	root.AutoButtonColor = false
	root.Text = ""
	root.Font = Theme.fontForWeight(cfg.weight)
	root.TextSize = cfg.font
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Selectable = true
	Util.corner(root, if props.shape == "circular" then 10000 else if props.shape == "square" then 0 else 4)

	local stroke = Util.stroke(root, { name = "Border" })

	-- content: horizontal list [icon] [label]
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Size = UDim2.fromScale(1, 1)
	Util.hlist(content, 8, Enum.VerticalAlignment.Center)
	content.Parent = root

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = text
	label.Font = root.Font
	label.TextSize = root.TextSize
	label.LineHeight = 20 / cfg.font
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Size = UDim2.new(1, 0, 1, 0)
	label.Parent = content

	local iconFrame: Frame? = nil
	if hasIcon then
		iconFrame = (props.iconInstance or nil)
		if not iconFrame then
			iconFrame = Icons.get(props.icon, cfg.icon, Color3.new(1, 1, 1))
		end
		iconFrame.Name = "Icon"
		iconFrame.Size = UDim2.fromOffset(cfg.icon, cfg.icon)
		-- icon before label
		iconFrame.LayoutOrder = 0
		label.LayoutOrder = 1
		iconFrame.Parent = content
	end

	-- width: measured content + padding, floored at minW
	local function measure(): number
		local iconW = if iconFrame then cfg.icon + 8 else 0
		local textW = Util.textWidth(text, cfg.font, root.Font)
		return math.max(cfg.minW, math.ceil(textW + iconW + cfg.padH * 2))
	end

	root.Size = UDim2.fromOffset(measure(), cfg.h)
	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	if props.anchorPoint then
		root.AnchorPoint = props.anchorPoint
	end
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.Label = label
	self.Icon = iconFrame
	self._cfg = cfg
	self._appearance = appearance
	self._disabled = disabled
	self._text = text

	local theme = self.Theme
	local function paint(spec: { bg: string, border: string, fg: string })
		Util.applyBg(root, theme, spec.bg)
		Util.applyStrokeColor(stroke, theme, spec.border)
		Util.applyText(label, theme, spec.fg)
		if iconFrame then
			local col = theme:color(spec.fg)
			Icons.setColor(iconFrame, col)
			iconFrame.Visible = true
		end
	end

	local function setState(state: string)
		if disabled then
			return
		end
		self._state = state
		if state == "hover" then
			paint(hoverTokens(appearance))
		elseif state == "pressed" then
			paint(pressedTokens(appearance))
		else
			paint(appearanceTokens(appearance, false))
		end
	end

	paint(appearanceTokens(appearance, disabled))

	if not disabled then
		table.insert(self._conns, root.MouseEnter:Connect(function()
			setState("hover")
		end))
		table.insert(self._conns, root.MouseLeave:Connect(function()
			setState("rest")
		end))
		table.insert(self._conns, root.MouseButton1Down:Connect(function()
			setState("pressed")
		end))
		table.insert(self._conns, root.MouseButton1Up:Connect(function()
			setState("hover")
		end))
		if props.onClick then
			table.insert(self._conns, root.MouseButton1Click:Connect(function()
				(props.onClick :: any)()
			end))
		end
	else
		root.Active = false
		root.Selectable = false
	end

	-- theme reactivity
	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		if disabled then
			paint(appearanceTokens(appearance, true))
		else
			paint(appearanceTokens(appearance, false))
		end
	end))

	return self
end

function Button.Set(self: any, key: string, value: any)
	if key == "text" then
		self._text = value
		self.Label.Text = value
		local cfg = self._cfg
		local iconW = if self.Icon then cfg.icon + 8 else 0
		local w = math.max(cfg.minW, math.ceil(Util.textWidth(value, cfg.font, self.Label.Font) + iconW + cfg.padH * 2))
		self.Root.Size = UDim2.fromOffset(w, cfg.h)
	elseif key == "disabled" then
		self._disabled = value
		local theme = self.Theme
		local spec = appearanceTokens(self._appearance, value)
		Util.applyBg(self.Root, theme, spec.bg)
		Util.applyStrokeColor(Util.findStroke(self.Root, "Border") :: any, theme, spec.border)
		Util.applyText(self.Label, theme, spec.fg)
		self.Root.Active = not value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "appearance" then
		self._appearance = value
		local spec = appearanceTokens(value, self._disabled)
		local theme = self.Theme
		Util.applyBg(self.Root, theme, spec.bg)
		Util.applyStrokeColor(Util.findStroke(self.Root, "Border") :: any, theme, spec.border)
		Util.applyText(self.Label, theme, spec.fg)
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Button.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Button
