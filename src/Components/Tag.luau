--!strict
--[[
  Fluent2 Tag — compact label chip with optional dismiss.
  heights: extra-small(20) / small(24) / medium(32)
  variants: neutral (default) | brand
  optional secondary text, dismiss button, icon.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Tag = {}
Tag.__index = Tag

local SIZE = {
	["extra-small"] = { h = 20, font = 12, padL = 6, padR = 4, iconFont = 12, gap = 4 },
	small = { h = 24, font = 12, padL = 8, padR = 6, iconFont = 12, gap = 6 },
	medium = { h = 32, font = 14, padL = 10, padR = 8, iconFont = 14, gap = 8 },
}

function Tag.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Tag)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local variant: string = props.variant or props.color or "neutral" -- neutral | brand
	local disabled: boolean = props.disabled == true
	local text: string = props.text or props.label or ""
	local secondary: string = props.secondary or ""
	local dismissible: boolean = props.dismissible == true

	local root = Instance.new("Frame")
	root.Name = props.name or "Tag"
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(0, cfg.h)
	Util.corner(root, 4)
	local stroke = Util.stroke(root, { name = "Border" })
	Util.hlist(root, cfg.gap, Enum.VerticalAlignment.Center)
	Util.padding(root, 0, cfg.padR, 0, cfg.padL)

	if props.icon then
		local ic = Icons.get(props.icon, math.floor(cfg.h * 0.5), Color3.new(1, 1, 1))
		ic.Name = "Icon"
		ic.LayoutOrder = 0
		ic.Parent = root
		self.Icon = ic
	end

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = text
	label.Font = Theme.fontForWeight(400)
	label.TextSize = cfg.font
	label.LineHeight = 20 / cfg.font
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, cfg.h)
	label.LayoutOrder = 1
	label.Parent = root

	if secondary ~= "" then
		local sec = Instance.new("TextLabel")
		sec.Name = "Secondary"
		sec.BackgroundTransparency = 1
		sec.BorderSizePixel = 0
		sec.Text = secondary
		sec.Font = Theme.fontForWeight(400)
		sec.TextSize = cfg.font
		sec.LineHeight = 20 / cfg.font
		sec.TextXAlignment = Enum.TextXAlignment.Left
		sec.AutomaticSize = Enum.AutomaticSize.X
		sec.Size = UDim2.fromOffset(0, cfg.h)
		sec.LayoutOrder = 2
		sec.Parent = root
		self.Secondary = sec
	end

	if dismissible then
		local dismiss = Instance.new("TextButton")
		dismiss.Name = "Dismiss"
		dismiss.Text = ""
		dismiss.AutoButtonColor = false
		dismiss.BackgroundTransparency = 1
		dismiss.BorderSizePixel = 0
		dismiss.Size = UDim2.fromOffset(20, cfg.h)
		dismiss.LayoutOrder = 3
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
		dismiss.Parent = root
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
	self._variant = variant
	self._disabled = disabled

	local theme = self.Theme
	local function paint()
		local bgToken: string, fgToken: string, borderToken: string
		if disabled then
			bgToken, fgToken, borderToken = "colorNeutralBackgroundDisabled", "colorNeutralForegroundDisabled", "colorTransparentStrokeDisabled"
		elseif variant == "brand" then
			bgToken, fgToken, borderToken = "colorBrandBackground2", "colorBrandForeground2", "colorBrandStroke1"
		else
			bgToken, fgToken, borderToken = "colorNeutralBackground3", "colorNeutralForeground2", "colorTransparentStroke"
		end
		Util.applyBg(root, theme, bgToken)
		Util.applyStrokeColor(stroke, theme, borderToken)
		Util.applyText(label, theme, fgToken)
		if self.Secondary then
			Util.applyText(self.Secondary, theme, if disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground3")
		end
		if self.Icon then
			Icons.setColor(self.Icon, (theme:color(fgToken)))
		end
		if self.DismissIcon then
			Icons.setColor(self.DismissIcon, (theme:color(if disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground3")))
		end
		label.Font = Theme.fontForWeight(400)
		label.TextSize = cfg.font
		label.LineHeight = 20 / cfg.font
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Tag.Set(self: any, key: string, value: any)
	if key == "text" then
		self.Label.Text = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Tag.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Tag
