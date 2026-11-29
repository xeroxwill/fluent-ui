--!strict
--[[
  Fluent2 IconButton — square/circular icon-only button.
  sizes small(24)/medium(32)/large(40), icon 20/24.
]]

local Util = require(script.Parent.Parent.Util)
local Icons = require(script.Parent.Parent.Icons)

local IconButton = {}
IconButton.__index = IconButton

local SIZE = {
	small = { box = 24, icon = 16 },
	medium = { box = 32, icon = 20 },
	large = { box = 40, icon = 24 },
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
	elseif appearance == "transparent" then
		if pressed then
			return { bg = "colorTransparentBackgroundPressed", border = "colorTransparentStroke", fg = "colorNeutralForeground2BrandPressed" }
		end
		if hover then
			return { bg = "colorTransparentBackgroundHover", border = "colorTransparentStrokeInteractive", fg = "colorNeutralForeground2BrandHover" }
		end
		return { bg = "colorTransparentBackground", border = "colorTransparentStroke", fg = "colorNeutralForeground2" }
	end
	-- outline (default)
	if pressed then
		return { bg = "colorNeutralBackground1Pressed", border = "colorNeutralStroke1Pressed", fg = "colorNeutralForeground1Pressed" }
	end
	if hover then
		return { bg = "colorNeutralBackground1Hover", border = "colorNeutralStroke1Hover", fg = "colorNeutralForeground1Hover" }
	end
	return { bg = "colorNeutralBackground1", border = "colorNeutralStroke1", fg = "colorNeutralForeground1" }
end

function IconButton.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, IconButton)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local appearance: string = props.appearance or "outline"
	local disabled: boolean = props.disabled == true
	local iconName: string = props.icon or "more-horizontal"

	local root = Instance.new("TextButton")
	root.Name = props.name or "IconButton"
	root.Text = ""
	root.AutoButtonColor = false
	root.BorderSizePixel = 0
	root.Size = UDim2.fromOffset(cfg.box, cfg.box)
	local radius = if props.shape == "circular" then 10000 else if props.shape == "square" then 0 else 4
	Util.corner(root, radius)
	local stroke = Util.stroke(root, { name = "Border" })

	local icon = Icons.get(iconName, cfg.icon, Color3.new(1, 1, 1))
	icon.Name = "Icon"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Parent = root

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
	self.Icon = icon
	self._appearance = appearance
	self._disabled = disabled
	self._cfg = cfg
	self._iconName = iconName

	local theme = self.Theme
	local function paint(hover: boolean, pressed: boolean)
		local spec = tokensFor(appearance, disabled, hover, pressed)
		Util.applyBg(root, theme, spec.bg)
		Util.applyStrokeColor(stroke, theme, spec.border)
		Icons.setColor(icon, (theme:color(spec.fg)))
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

function IconButton.Set(self: any, key: string, value: any)
	if key == "icon" then
		self.Icon:Destroy()
		local cfg = self._cfg
		local icon = Icons.get(value, cfg.icon, Color3.new(1, 1, 1))
		icon.Name = "Icon"
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Parent = self.Root
		self.Icon = icon
		self._iconName = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function IconButton.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return IconButton
