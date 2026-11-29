--!strict
--[[
  Fluent2 Text — typography component wrapping the type ramp:
  caption1/2, body1/2, subtitle1/2, title1/2/3, display.
]]

local Util = require(script.Parent.Parent.Util)

local Text = {}
Text.__index = Text

local VARIANTS: { [string]: boolean } = {
	caption1 = true, caption1Strong = true, caption2 = true, caption2Strong = true,
	body1 = true, body1Strong = true, body2 = true, body2Strong = true,
	subtitle1 = true, subtitle2 = true,
	title1 = true, title2 = true, title3 = true,
	display = true,
}

function Text.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Text)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local variant: string = props.variant or props.typography or "body1"
	if not VARIANTS[variant] then
		variant = "body1"
	end

	local root = Instance.new("TextLabel")
	root.Name = props.name or "Text"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Text = props.text or ""
	root.TextWrapped = props.wrap ~= false
	root.TextXAlignment = if props.align == "center" then Enum.TextXAlignment.Center elseif props.align == "right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	root.TextYAlignment = Enum.TextYAlignment.Top
	if props.width then
		root.Size = UDim2.fromOffset(props.width, 0)
		root.AutomaticSize = Enum.AutomaticSize.Y
	else
		root.Size = UDim2.fromOffset(0, 0)
		root.AutomaticSize = if props.wrap == false then Enum.AutomaticSize.X else Enum.AutomaticSize.Y
	end
	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self._variant = variant

	local theme = self.Theme
	local function paint()
		local typo = theme:typography(self._variant)
		root.Font = typo.font
		root.TextSize = typo.fontSize
		root.LineHeight = if typo.fontSize > 0 then typo.lineHeight / typo.fontSize else 1
		local colorToken = props.color or "colorNeutralForeground1"
		Util.applyText(root, theme, colorToken)
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Text.Set(self: any, key: string, value: any)
	if key == "text" then
		self.Root.Text = value
	elseif key == "variant" then
		self._variant = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "color" then
		self.Ctx:setTheme(self.Theme)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Text.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Text
