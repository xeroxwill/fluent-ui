--!strict
--[[
  Fluent2 Link — inline/block text link, brand foreground + underline,
  hover brand-hover, disabled state.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Link = {}
Link.__index = Link

function Link.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Link)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local disabled: boolean = props.disabled == true
	local text: string = props.text or props.label or "Link"

	local root = Instance.new("TextButton")
	root.Name = props.name or "Link"
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(0, 20)
	Util.hlist(root, 4, Enum.VerticalAlignment.Center)

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = text
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.new(0, 0, 1, 0)
	label.Parent = root

	local underline = Instance.new("Frame")
	underline.Name = "Underline"
	underline.BorderSizePixel = 0
	underline.Size = UDim2.new(1, 0, 0, 1)
	underline.Visible = false
	underline.Parent = label

	local trailing: Frame? = nil
	if props.icon then
		trailing = Icons.get(props.icon, 16, Color3.new(1, 1, 1))
		trailing.Name = "Icon"
		trailing.LayoutOrder = 1
		trailing.Parent = root
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.Label = label
	self._disabled = disabled

	local theme = self.Theme
	local function paint()
		local fgToken: string
		if disabled then
			fgToken = "colorNeutralForegroundDisabled"
		elseif self._state == "hover" then
			fgToken = "colorBrandForegroundLinkHover"
		elseif self._state == "pressed" then
			fgToken = "colorBrandForegroundLinkPressed"
		else
			fgToken = "colorBrandForegroundLink"
		end
		Util.applyText(label, theme, fgToken)
		if trailing then
			Icons.setColor(trailing, (theme:color(fgToken)))
		end
		label.Font = Theme.fontForWeight(400)
		label.TextSize = props.fontSize or 14
		label.LineHeight = 20 / (props.fontSize or 14)
		-- underline on hover (block links always underlined when inline=false)
		local showUnderline = (self._state ~= "rest" and not disabled) or props.underline == true
		underline.Visible = showUnderline and not disabled
		underline.BackgroundColor3 = theme:color(fgToken)
	end
	self._state = "rest"
	paint()

	if not disabled then
		table.insert(self._conns, root.MouseEnter:Connect(function()
			self._state = "hover"
			paint()
		end))
		table.insert(self._conns, root.MouseLeave:Connect(function()
			self._state = "rest"
			paint()
		end))
		table.insert(self._conns, root.MouseButton1Down:Connect(function()
			self._state = "pressed"
			paint()
		end))
		table.insert(self._conns, root.MouseButton1Up:Connect(function()
			self._state = "hover"
			paint()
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
		paint()
	end))

	return self
end

function Link.Set(self: any, key: string, value: any)
	if key == "text" then
		self.Label.Text = value
	elseif key == "disabled" then
		self._disabled = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Link.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Link
