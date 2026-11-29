--!strict
--[[
  Fluent2 Tooltip — hover flyout.
  pad 4/11/6/11, radius 4, maxW 240, bg colorNeutralBackground1,
  font caption1 (12), delayed show (500ms default).
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)

local Tooltip = {}
Tooltip.__index = Tooltip

function Tooltip.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Tooltip)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._visible = false
	self._showTimer = nil

	local anchor: Instance = props.anchor or props.target
	local text: string = props.text or props.content or ""
	local delay: number = props.delay or 0.5
	local maxW: number = props.maxWidth or 240

	local overlay = Util.overlayFor(ctx, anchor)
	local flyout, surface = Util.surface(overlay, {
		name = props.name or "Tooltip",
		radius = 4,
		bg = "colorNeutralBackground1",
		stroke = "colorNeutralStroke2",
		zindex = 90,
		theme = ctx.theme,
		shadow = "shadow8",
	})
	flyout.Visible = false
	Util.padding(surface, 4, 11, 6, 11)

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = text
	label.Font = Theme.fontForWeight(400)
	label.TextSize = 12
	label.LineHeight = 16 / 12
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Size = UDim2.fromOffset(maxW, 16)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Parent = surface
	self.Label = label
	self.Instance = flyout
	self.Root = flyout

	local theme = self.Theme
	local function paint()
		Util.applyBg(surface, theme, "colorNeutralBackground1")
		Util.applyText(label, theme, "colorNeutralForeground1")
		label.Font = Theme.fontForWeight(400)
		label.TextSize = 12
		label.LineHeight = 16 / 12
	end
	paint()

	local function show()
		if self._visible or not anchor then
			return
		end
		self._visible = true
		flyout.Visible = true
		Util.placeNear(flyout, anchor, overlay, { gap = 6, side = props.side or "top", align = props.align or "center" })
	end

	local function hide()
		self._visible = false
		flyout.Visible = false
	end
	self.Show = show
	self.Hide = hide

	if anchor then
		table.insert(self._conns, anchor.MouseEnter:Connect(function()
			if self._showTimer then
				task.cancel(self._showTimer)
			end
			self._showTimer = task.delay(delay, show)
		end))
		table.insert(self._conns, anchor.MouseLeave:Connect(function()
			if self._showTimer then
				task.cancel(self._showTimer)
				self._showTimer = nil
			end
			hide()
		end))
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Tooltip.Set(self: any, key: string, value: any)
	if key == "text" then
		self.Label.Text = value
	elseif key == "visible" then
		self.Root.Visible = value
	end
end

function Tooltip.Destroy(self: any)
	if self._showTimer then
		task.cancel(self._showTimer)
	end
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Tooltip
