--!strict
--[[
  Fluent2 Checkbox — indicator 16/20 (medium/large), radius 2 (or circular),
  label body1, hover/checked/disabled states.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Checkbox = {}
Checkbox.__index = Checkbox

local SIZE = {
	small = { box = 16, font = 12, pad = 6 },
	medium = { box = 20, font = 14, pad = 8 },
	large = { box = 24, font = 16, pad = 8 },
}

function Checkbox.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Checkbox)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local sizeName: string = props.size or "medium"
	local cfg = SIZE[sizeName] or SIZE.medium
	local disabled: boolean = props.disabled == true
	local checked: boolean = props.checked == true
	local mixed: boolean = props.indeterminate == true
	local label: string = props.label or props.text or ""

	-- root row
	local root = Instance.new("TextButton")
	root.Name = props.name or "Checkbox"
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromOffset(0, cfg.box + cfg.pad * 2)
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Parent = props.parent

	Util.hlist(root, 8, Enum.VerticalAlignment.Center)
	Util.padding(root, cfg.pad, cfg.pad, cfg.pad, cfg.pad)

	-- indicator
	local indicator = Instance.new("Frame")
	indicator.Name = "Indicator"
	indicator.Size = UDim2.fromOffset(cfg.box, cfg.box)
	indicator.BorderSizePixel = 0
	Util.corner(indicator, if props.shape == "circular" then 10000 else 2)
	indicator.Parent = root

	local border = Util.stroke(indicator, { name = "Border" })

	-- check / dash glyph
	local glyph = Icons.get(if mixed then "minus" else "check", cfg.box - 8, Color3.new(1, 1, 1))
	glyph.Name = "Glyph"
	glyph.Size = UDim2.fromOffset(cfg.box - 8, cfg.box - 8)
	glyph.Visible = checked or mixed
	glyph.Parent = indicator

	-- label
	local labelInst = Instance.new("TextLabel")
	labelInst.Name = "Label"
	labelInst.BackgroundTransparency = 1
	labelInst.BorderSizePixel = 0
	labelInst.Text = label
	labelInst.TextWrapped = true
	labelInst.TextXAlignment = Enum.TextXAlignment.Left
	labelInst.Size = UDim2.new(0, 0, 1, 0)
	labelInst.AutomaticSize = Enum.AutomaticSize.X
	labelInst.Parent = root

	self.Instance = root
	self.Root = root
	self.Indicator = indicator
	self.Label = labelInst
	self.Glyph = glyph
	self._cfg = cfg
	self._disabled = disabled
	self._checked = checked
	self._mixed = mixed

	local theme = self.Theme

	local function paint()
		local col: Color3, alpha: number, borderCol: Color3, borderAlpha: number, fgCol: Color3, fgAlpha: number
		if disabled then
			if checked or mixed then
				col, alpha = theme:color("colorNeutralBackgroundDisabled")
				borderCol, borderAlpha = theme:color("colorNeutralStrokeDisabled")
				fgCol, fgAlpha = theme:color("colorNeutralForegroundDisabled")
			else
				col, alpha = theme:color("colorNeutralBackground1")
				borderCol, borderAlpha = theme:color("colorNeutralStrokeDisabled")
				fgCol, fgAlpha = theme:color("colorNeutralForegroundDisabled")
			end
		elseif checked or mixed then
			col, alpha = theme:color("colorCompoundBrandBackground")
			borderCol, borderAlpha = theme:color("colorCompoundBrandBackground")
			fgCol, fgAlpha = theme:color("colorNeutralForegroundOnBrand")
		elseif self._state == "hover" then
			col, alpha = theme:color("colorNeutralBackground1")
			borderCol, borderAlpha = theme:color("colorCompoundBrandStrokeHover")
			fgCol, fgAlpha = theme:color("colorNeutralForeground2Hover")
		else
			col, alpha = theme:color("colorNeutralBackground1")
			borderCol, borderAlpha = theme:color("colorNeutralStrokeAccessible")
			fgCol, fgAlpha = theme:color("colorNeutralForeground2")
		end
		indicator.BackgroundColor3 = col
		indicator.BackgroundTransparency = 1 - alpha
		border.Color = borderCol
		border.Transparency = 1 - borderAlpha
		labelInst.TextColor3 = fgCol
		labelInst.TextTransparency = 1 - fgAlpha
		labelInst.Font = Theme.fontForWeight(400)
		labelInst.TextSize = cfg.font
		labelInst.LineHeight = 20 / cfg.font
		glyph.Visible = checked or mixed
		Icons.setColor(glyph, fgCol)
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
		table.insert(self._conns, root.MouseButton1Click:Connect(function()
			if self._mixed then
				self._mixed = false
				self._checked = true
			else
				self._checked = not self._checked
			end
			paint()
			if props.onChange then
				(props.onChange :: any)(self._checked)
			end
		end))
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

function Checkbox.Set(self: any, key: string, value: any)
	if key == "checked" then
		self._checked = value
		self._mixed = false
		-- repaint via re-triggering theme subscription logic
		self.Ctx:setTheme(self.Theme) -- cheap repaint trigger
	elseif key == "disabled" then
		self._disabled = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "label" then
		self.Label.Text = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Checkbox.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Checkbox
