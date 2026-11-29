--!strict
--[[
  Fluent2 SpinButton — numeric input with increment/decrement buttons.
  height 32 (medium), buttons stacked at right edge.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local SpinButton = {}
SpinButton.__index = SpinButton

local SIZE = {
	small = { h = 24, font = 12 },
	medium = { h = 32, font = 14 },
	large = { h = 40, font = 16 },
}

local function clampNum(v: number, lo: number?, hi: number?): number
	if lo and v < lo then
		return lo
	end
	if hi and v > hi then
		return hi
	end
	return v
end

function SpinButton.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, SpinButton)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local step: number = props.step or 1
	local minV: number? = props.min
	local maxV: number? = props.max
	local disabled: boolean = props.disabled == true
	local value: number = tonumber(props.value) or 0

	local root = Instance.new("Frame")
	root.Name = props.name or "SpinButton"
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = UDim2.fromOffset(props.width or 120, cfg.h)
	Util.corner(root, 4)
	Util.applyBg(root, if disabled then Theme.getDefault() else ctx.theme, if disabled then "colorNeutralBackgroundDisabled" else "colorNeutralBackground1")
	local stroke = Util.stroke(root, { name = "Border" })

	Util.hlist(root, 0, Enum.VerticalAlignment.Center)

	local box = Instance.new("TextBox")
	box.Name = "TextBox"
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Text = tostring(value)
	box.Font = Theme.fontForWeight(400)
	box.TextSize = cfg.font
	box.LineHeight = 20 / cfg.font
	box.TextXAlignment = Enum.TextXAlignment.Center
	box.TextTruncate = Enum.TextTruncate.AtEnd
	box.Size = UDim2.new(1, -22, 1, 0)
	box.LayoutOrder = 0
	box.TextEditable = not disabled
	box.Parent = root

	-- button column
	local col = Instance.new("Frame")
	col.Name = "Buttons"
	col.BackgroundTransparency = 1
	col.BorderSizePixel = 0
	col.Size = UDim2.fromOffset(22, cfg.h)
	col.LayoutOrder = 1
	Util.vlist(col, 0, Enum.HorizontalAlignment.Center)
	col.Parent = root

	local function makeArrow(name: string, iconName: string, dir: number)
		local b = Instance.new("TextButton")
		b.Name = name
		b.Text = ""
		b.AutoButtonColor = false
		b.BackgroundTransparency = 1
		b.BorderSizePixel = 0
		b.Size = UDim2.fromOffset(22, math.floor(cfg.h / 2))
		local ic = Icons.get(iconName, 10, Color3.new(1, 1, 1))
		ic.Name = "Icon"
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.fromScale(0.5, 0.5)
		ic.Parent = b
		b.MouseButton1Click:Connect(function()
			if disabled then
				return
			end
			local cur = tonumber(box.Text) or 0
			local nextV = clampNum(cur + step * dir, minV, maxV)
			box.Text = tostring(nextV)
			if props.onChange then
				(props.onChange :: any)(nextV)
			end
		end)
		b.MouseEnter:Connect(function()
			Util.applyBg(b, self.Theme, "colorSubtleBackgroundHover")
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundTransparency = 1
		end)
		table.insert(self._conns, b.MouseButton1Click:Connect(function() end))
		b.Parent = col
		return b
	end

	local up = makeArrow("Increment", "chevron-up", 1)
	local down = makeArrow("Decrement", "chevron-down", -1)
	self._upBtn = up
	self._downBtn = down

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.TextBox = box
	self._disabled = disabled

	local theme = self.Theme
	local function paint()
		local bgToken = if disabled then "colorNeutralBackgroundDisabled" else "colorNeutralBackground1"
		local borderToken = if disabled then "colorNeutralStrokeDisabled" elseif self._state == "hover" then "colorNeutralStroke1Hover" else "colorNeutralStroke1"
		Util.applyBg(root, theme, bgToken)
		Util.applyStrokeColor(stroke, theme, borderToken)
		Util.applyText(box, theme, if disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground1")
		local arrowCol = theme:color(if disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground2")
		Icons.setColor(up:FindFirstChild("Icon") :: any, arrowCol)
		Icons.setColor(down:FindFirstChild("Icon") :: any, arrowCol)
		box.Font = Theme.fontForWeight(400)
		box.TextSize = cfg.font
		box.LineHeight = 20 / cfg.font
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
		table.insert(self._conns, box.FocusLost:Connect(function()
			local v = tonumber(box.Text) or 0
			v = clampNum(v, minV, maxV)
			box.Text = tostring(v)
			if props.onChange then
				(props.onChange :: any)(v)
			end
		end))
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function SpinButton.GetValue(self: any): number
	return tonumber(self.TextBox.Text) or 0
end

function SpinButton.Set(self: any, key: string, value: any)
	if key == "value" then
		self.TextBox.Text = tostring(value)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function SpinButton.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return SpinButton
