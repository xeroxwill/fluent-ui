--!strict
--[[
  Fluent2 CompoundButton — two-line button (primary text + description).
  Same metrics as Button.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local CompoundButton = {}
CompoundButton.__index = CompoundButton

local SIZE = {
	small = { h = 30, padV = 3, padH = 8, minW = 64, font = 12, descFont = 12, icon = 16 },
	medium = { h = 44, padV = 5, padH = 12, minW = 96, font = 14, descFont = 12, icon = 20 },
	large = { h = 56, padV = 8, padH = 16, minW = 96, font = 16, descFont = 14, icon = 24 },
}

local function tokensFor(appearance: string, disabled: boolean, hover: boolean, pressed: boolean): { bg: string, border: string, fg: string }
	if disabled then
		return { bg = "colorNeutralBackgroundDisabled", border = "colorTransparentStrokeDisabled", fg = "colorNeutralForegroundDisabled" }
	end
	if appearance == "primary" then
		if pressed then
			return { bg = "colorBrandBackgroundPressed", border = "colorTransparentStroke", fg = "colorNeutralForegroundOnBrand" }
		end
		if hover then
			return { bg = "colorBrandBackgroundHover", border = "colorTransparentStrokeInteractive", fg = "colorNeutralForegroundOnBrand" }
		end
		return { bg = "colorBrandBackground", border = "colorTransparentStroke", fg = "colorNeutralForegroundOnBrand" }
	elseif appearance == "subtle" then
		if pressed then
			return { bg = "colorSubtleBackgroundPressed", border = "colorTransparentStroke", fg = "colorNeutralForeground2Pressed" }
		end
		if hover then
			return { bg = "colorSubtleBackgroundHover", border = "colorTransparentStrokeInteractive", fg = "colorNeutralForeground2Hover" }
		end
		return { bg = "colorSubtleBackground", border = "colorTransparentStroke", fg = "colorNeutralForeground2" }
	end
	-- secondary/default
	if pressed then
		return { bg = "colorNeutralBackground1Pressed", border = "colorNeutralStroke1Pressed", fg = "colorNeutralForeground1Pressed" }
	end
	if hover then
		return { bg = "colorNeutralBackground1Hover", border = "colorNeutralStroke1Hover", fg = "colorNeutralForeground1Hover" }
	end
	return { bg = "colorNeutralBackground1", border = "colorNeutralStroke1", fg = "colorNeutralForeground1" }
end

function CompoundButton.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, CompoundButton)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local appearance: string = props.appearance or "secondary"
	local disabled: boolean = props.disabled == true
	local text: string = props.text or "Label"
	local desc: string = props.description or ""

	local root = Instance.new("TextButton")
	root.Name = props.name or "CompoundButton"
	root.Text = ""
	root.AutoButtonColor = false
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	Util.corner(root, 4)
	local stroke = Util.stroke(root, { name = "Border" })

	Util.hlist(root, 8, Enum.VerticalAlignment.Center)
	Util.padding(root, cfg.padV, cfg.padH, cfg.padV, cfg.padH)

	local icon: Frame? = nil
	if props.icon then
		icon = Icons.get(props.icon, cfg.icon, Color3.new(1, 1, 1))
		icon.Name = "Icon"
		icon.LayoutOrder = 0
		icon.Parent = root
	end

	local texts = Instance.new("Frame")
	texts.Name = "Texts"
	texts.BackgroundTransparency = 1
	texts.BorderSizePixel = 0
	texts.AutomaticSize = Enum.AutomaticSize.X
	texts.Size = UDim2.fromOffset(0, cfg.h - cfg.padV * 2)
	texts.LayoutOrder = 1
	Util.vlist(texts, 0)
	texts.Parent = root

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = text
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Bottom
	label.Font = Theme.fontForWeight(600)
	label.TextSize = cfg.font
	label.LineHeight = 20 / cfg.font
	label.Size = UDim2.new(0, 0, 1, 0)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Parent = texts

	local descLabel = Instance.new("TextLabel")
	descLabel.Name = "Description"
	descLabel.BackgroundTransparency = 1
	descLabel.BorderSizePixel = 0
	descLabel.Text = desc
	descLabel.TextWrapped = true
	descLabel.TextXAlignment = Enum.TextXAlignment.Left
	descLabel.TextYAlignment = Enum.TextYAlignment.Top
	descLabel.Font = Theme.fontForWeight(400)
	descLabel.TextSize = cfg.descFont
	descLabel.LineHeight = 16 / cfg.descFont
	descLabel.Size = UDim2.new(0, 0, 1, 0)
	descLabel.AutomaticSize = Enum.AutomaticSize.X
	descLabel.Visible = desc ~= ""
	descLabel.Parent = texts

	-- size: min width + content
	local iconW = if icon then cfg.icon + 8 else 0
	local textW = Util.textWidth(text, cfg.font, label.Font)
	local descW = if desc ~= "" then Util.textWidth(desc, cfg.descFont, descLabel.Font) else 0
	local contentW = math.max(textW, descW)
	root.Size = UDim2.fromOffset(math.max(cfg.minW, math.ceil(contentW + iconW + cfg.padH * 2)), cfg.h)

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.Label = label
	self.Description = descLabel
	self._disabled = disabled
	self._appearance = appearance

	local theme = self.Theme
	local function paint(hover: boolean, pressed: boolean)
		local spec = tokensFor(appearance, disabled, hover, pressed)
		Util.applyBg(root, theme, spec.bg)
		Util.applyStrokeColor(stroke, theme, spec.border)
		Util.applyText(label, theme, spec.fg)
		-- description: dimmer fg token
		local descToken = if disabled then "colorNeutralForegroundDisabled" elseif spec.fg == "colorNeutralForegroundOnBrand" then "colorNeutralForegroundOnBrand" else "colorNeutralForeground3"
		Util.applyText(descLabel, theme, descToken)
		if icon then
			Icons.setColor(icon, (theme:color(spec.fg)))
		end
	end
	paint(false, false)

	if not disabled then
		table.insert(self._conns, root.MouseEnter:Connect(function()
			paint(true, false)
		end))
		table.insert(self._conns, root.MouseLeave:Connect(function()
			paint(false, false)
		end))
		table.insert(self._conns, root.MouseButton1Down:Connect(function()
			paint(true, true)
		end))
		table.insert(self._conns, root.MouseButton1Up:Connect(function()
			paint(true, false)
		end))
		if props.onClick then
			table.insert(self._conns, root.MouseButton1Click:Connect(function()
				(props.onClick :: any)()
			end))
		end
	else
		root.Active = false
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint(false, false)
	end))

	return self
end

function CompoundButton.Set(self: any, key: string, value: any)
	if key == "text" then
		self.Label.Text = value
	elseif key == "description" then
		self.Description.Text = value
		self.Description.Visible = value ~= ""
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function CompoundButton.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return CompoundButton
