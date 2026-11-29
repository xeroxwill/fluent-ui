--!strict
--[[
  Fluent2 Label — text label, sizes small/medium/large,
  optional required asterisk (red), disabled state.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)

local Label = {}
Label.__index = Label

local SIZE = {
	small = { font = 12, weight = 400 },
	medium = { font = 14, weight = 400 },
	large = { font = 16, weight = 600 },
}

function Label.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Label)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local disabled: boolean = props.disabled == true
	local required: boolean = props.required == true
	local text: string = props.text or props.label or ""

	local root = Instance.new("TextLabel")
	root.Name = props.name or "Label"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Text = text .. (required and " *" or "")
	root.Font = Theme.fontForWeight(cfg.weight)
	root.TextSize = cfg.font
	root.LineHeight = 20 / cfg.font
	root.TextWrapped = true
	root.TextXAlignment = if props.align == "center" then Enum.TextXAlignment.Center elseif props.align == "right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	root.Size = if props.width then UDim2.fromOffset(props.width, cfg.font + 6) else UDim2.fromOffset(0, cfg.font + 6)
	if not props.width then
		root.AutomaticSize = Enum.AutomaticSize.X
	end
	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self._required = required
	self._disabled = disabled
	self._text = text
	self._weight = cfg.weight
	self._font = cfg.font

	local theme = self.Theme
	local function paint()
		Util.applyText(root, theme, if disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground1")
		root.Font = Theme.fontForWeight(cfg.weight)
		root.TextSize = cfg.font
		root.LineHeight = 20 / cfg.font
		root.Text = self._text .. (self._required and " *" or "")
		if self._required and not disabled then
			-- asterisk rendered via rich text for red color
			local red = theme:color("colorPaletteRedForeground3")
			local _fg = theme:color("colorNeutralForeground1")
			root.RichText = true
			root.Text = string.format(
				'%s<font color="#%02x%02x%02x">*</font>',
				self._text,
				math.floor(red.R * 255),
				math.floor(red.G * 255),
				math.floor(red.B * 255)
			)
			-- note: base color still applied via TextColor3
			Util.applyText(root, theme, "colorNeutralForeground1")
		end
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Label.Set(self: any, key: string, value: any)
	if key == "text" then
		self._text = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "required" then
		self._required = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "disabled" then
		self._disabled = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Label.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Label
