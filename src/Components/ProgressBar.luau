--!strict
--[[
  Fluent2 ProgressBar — determinate/indeterminate progress.
  thickness medium=2 / large=4? From styles: barThicknessValues medium/large;
  radius medium(4) / none for square shape; track colorNeutralBackground6.
]]

local Util = require(script.Parent.Parent.Util)

local ProgressBar = {}
ProgressBar.__index = ProgressBar

local THICKNESS = { small = 2, medium = 2, large = 4 }

-- color variant -> token for the bar
local COLOR_TOKENS: { [string]: string } = {
	brand = "colorCompoundBrandBackground",
	danger = "colorPaletteRedBackground3",
	warning = "colorPaletteDarkOrangeBackground3",
	success = "colorPaletteGreenBackground3",
}

function ProgressBar.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, ProgressBar)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local thickness: number = THICKNESS[props.size or "medium"] or 2
	local shape: string = props.shape or "rounded" -- rounded | square
	local colorName: string = props.color or "brand"
	local maxV: number = props.max or 100
	local value: number = math.max(0, math.min(maxV, props.value or 0))
	local indeterminate: boolean = props.indeterminate == true
	local width: number? = props.width

	local root = Instance.new("Frame")
	root.Name = props.name or "ProgressBar"
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = if width then UDim2.fromOffset(width, thickness) else UDim2.new(1, 0, 0, thickness)
	Util.corner(root, if shape == "rounded" then 10000 else 0)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.Size = if indeterminate then UDim2.fromScale(0.4, 1) else UDim2.fromScale(if maxV > 0 then value / maxV else 0, 1)
	Util.corner(fill, if shape == "rounded" then 10000 else 0)
	fill.Parent = root

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.Fill = fill
	self._max = maxV
	self._indeterminate = indeterminate
	self._color = colorName

	local theme = self.Theme
	local function paint()
		Util.applyBg(root, theme, "colorNeutralBackground6")
		Util.applyBg(fill, theme, COLOR_TOKENS[colorName] or "colorCompoundBrandBackground")
	end
	paint()

	-- indeterminate sweep animation
	if indeterminate then
		local t = 0
		table.insert(self._conns, game:GetService("RunService").Heartbeat:Connect(function(dt: number)
			t = (t + dt * 0.7) % 1.4
			local phase = t % 1
			-- move a 40% window across the track
			local startPos = -0.4 + phase * 1.4
			fill.Position = UDim2.fromScale(math.max(0, math.min(1, startPos)), 0)
			fill.Size = UDim2.fromScale(0.4, 1)
		end))
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function ProgressBar.Set(self: any, key: string, value: any)
	if key == "value" then
		if not self._indeterminate then
			local f = if self._max > 0 then math.max(0, math.min(1, value / self._max)) else 0
			Util.tween(self.Fill, { Size = UDim2.fromScale(f, 1) }, 0.2)
		end
	elseif key == "max" then
		self._max = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function ProgressBar.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return ProgressBar
