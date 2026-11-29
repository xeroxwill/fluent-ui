--!strict
--[[
  Fluent2 Badge — status/count pill.
  sizes: tiny(6) / extra-small(10) / small(16) / medium(20) / large(24) / extra-large(32)
  appearances: filled (default) | ghost | outline
  colors: brand | danger | success | warning | important | informative | subtle | severe
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)

local Badge = {}
Badge.__index = Badge

local SIZE = {
	tiny = { h = 6, w = 6, font = 4, pad = 0 },
	["extra-small"] = { h = 10, w = 10, font = 6, pad = 0 },
	small = { h = 16, minW = 16, font = 12, pad = 2 },
	medium = { h = 20, minW = 20, font = 12, pad = 4 },
	large = { h = 24, minW = 24, font = 12, pad = 4 },
	["extra-large"] = { h = 32, minW = 32, font = 14, pad = 6 },
}

-- color -> {filled bg, filled fg, ghost bg, ghost fg, outline border}
local COLOR_TOKENS: { [string]: { string } } = {
	brand = { "colorBrandBackground", "colorNeutralForegroundOnBrand", "colorBrandBackground2", "colorBrandForeground2", "colorBrandStroke1" },
	danger = { "colorPaletteRedBackground3", "colorNeutralForegroundOnBrand", "colorPaletteRedBackground1", "colorPaletteRedForeground1", "colorPaletteRedBorder1" },
	success = { "colorPaletteGreenBackground3", "colorNeutralForegroundOnBrand", "colorPaletteGreenBackground1", "colorPaletteGreenForeground1", "colorPaletteGreenBorder1" },
	warning = { "colorPaletteYellowBackground3", "colorNeutralForeground1Static", "colorPaletteYellowBackground1", "colorPaletteYellowForeground1", "colorPaletteYellowBorder1" },
	severe = { "colorPaletteDarkOrangeBackground3", "colorNeutralForegroundOnBrand", "colorPaletteDarkOrangeBackground1", "colorPaletteDarkOrangeForeground1", "colorPaletteDarkOrangeBorder1" },
	important = { "colorNeutralForeground1", "colorNeutralBackground1", "colorNeutralBackground3", "colorNeutralForeground2", "colorNeutralStroke1" },
	informative = { "colorNeutralBackground5", "colorNeutralForeground3", "colorNeutralBackground3", "colorNeutralForeground2", "colorNeutralStroke1" },
	subtle = { "colorNeutralBackground1", "colorNeutralForeground1", "colorNeutralBackground3", "colorNeutralForeground2", "colorNeutralStroke1" },
}

function Badge.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Badge)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local appearance: string = props.appearance or "filled"
	local colorName: string = props.color or "informative"
	local text: string = props.text or props.label or ""
	local cfgAny = cfg :: any
	local dotOnly: boolean = cfgAny.w ~= nil and cfg.minW == nil and text == ""

	local root = Instance.new("Frame")
	root.Name = props.name or "Badge"
	root.BorderSizePixel = 0
	local w: number
	if dotOnly then
		w = cfgAny.w
	else
		w = math.max(cfg.minW or 0, 0)
	end
	root.Size = UDim2.fromOffset(w, cfg.h)
	if not dotOnly then
		root.AutomaticSize = Enum.AutomaticSize.X
		Util.padding(root, 0, cfg.pad, 0, cfg.pad)
	end
	Util.corner(root, if props.shape == "square" then 0 elseif props.shape == "rounded" then 4 else 10000)
	Util.hlist(root, 4, Enum.VerticalAlignment.Center)

	if not dotOnly and text ~= "" then
		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		label.Text = text
		label.Font = Theme.fontForWeight(600)
		label.TextSize = cfg.font
		label.LineHeight = 16 / cfg.font
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Size = UDim2.fromOffset(0, cfg.h)
		label.Parent = root
		self.Label = label
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self._appearance = appearance
	self._color = colorName
	self._cfg = cfg

	local theme = self.Theme
	local function paint()
		local tokens = COLOR_TOKENS[colorName] or COLOR_TOKENS.informative
		local bgToken: string, fgToken: string, borderToken: string
		if appearance == "ghost" then
			bgToken, fgToken, borderToken = tokens[3], tokens[4], "colorTransparentStroke"
		elseif appearance == "outline" then
			bgToken, fgToken, borderToken = "colorTransparentBackground", tokens[4], tokens[5]
		else
			bgToken, fgToken, borderToken = tokens[1], tokens[2], "colorTransparentStroke"
		end
		Util.applyBg(root, theme, bgToken)
		if appearance == "outline" then
			Util.applyStrokeColor(Util.findStroke(root, "BadgeStroke") or Util.stroke(root, { name = "BadgeStroke" }), theme, borderToken)
		end
		if self.Label then
			Util.applyText(self.Label, theme, fgToken)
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

function Badge.Set(self: any, key: string, value: any)
	if key == "text" and self.Label then
		self.Label.Text = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Badge.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Badge
