--!strict
--[[
  Fluent2 Popover — anchored non-modal surface.
  radius medium(4), border transparentStroke, shadow16,
  padding small(12)/medium(16)/large(20), optional arrow.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)

local Popover = {}
Popover.__index = Popover

local PADDING = { small = 12, medium = 16, large = 20 }

function Popover.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Popover)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._open = false

	local anchor: Instance = props.anchor
	local size: string = props.size or "medium"
	local pad = PADDING[size] or 16

	local overlay = Util.overlayFor(ctx, anchor)
	local flyout, surface = Util.surface(overlay, {
		name = props.name or "Popover",
		radius = 4,
		bg = if props.appearance == "inverted" then "colorNeutralBackgroundInverted" else "colorNeutralBackground1",
		stroke = "colorTransparentStroke",
		zindex = 65,
		theme = ctx.theme,
		shadow = "shadow16",
	})
	flyout.Visible = false
	Util.padding(surface, pad, pad, pad, pad)

	-- content slot
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.Size = UDim2.new(1, 0, 0, 0)
	Util.vlist(content, 8, Enum.HorizontalAlignment.Left)
	content.Parent = surface
	self.Content = content

	if props.content then
		local t = Instance.new("TextLabel")
		t.Name = "Text"
		t.BackgroundTransparency = 1
		t.BorderSizePixel = 0
		t.Text = props.content
		t.Font = Theme.fontForWeight(400)
		t.TextSize = 14
		t.LineHeight = 20 / 14
		t.TextWrapped = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.AutomaticSize = Enum.AutomaticSize.Y
		t.Size = UDim2.fromOffset(props.width or 240, 20)
		content.Size = UDim2.fromOffset(props.width or 240, 0)
		Util.applyText(t, ctx.theme, if props.appearance == "inverted" then "colorNeutralForegroundInverted" else "colorNeutralForeground2")
		t.Parent = content
		self.Text = t
	end
	if typeof(props.contentInstance) == "Instance" then
		(props.contentInstance :: Instance).Parent = content
	end

	self.Instance = flyout
	self.Root = flyout
	self.Surface = surface

	local theme = self.Theme
	local function paint()
		if self.Text then
			Util.applyText(self.Text, theme, if props.appearance == "inverted" then "colorNeutralForegroundInverted" else "colorNeutralForeground2")
		end
	end
	paint()

	function self.Open(_self: any?)
		if self._open or not anchor then
			return
		end
		self._open = true
		flyout.Visible = true
		Util.placeNear(flyout, anchor, overlay, { gap = 6, side = props.side or "bottom", align = props.align or "start" })
		self._dismiss = Util.addDismiss(self._conns, overlay, flyout, function()
			self:Close()
		end)
		if props.onOpen then
			(props.onOpen :: any)()
		end
	end

	function self.Close(_self: any?)
		if not self._open then
			return
		end
		self._open = false
		flyout.Visible = false
		if self._dismiss then
			self._dismiss:Disconnect()
			self._dismiss = nil
		end
		if props.onClose then
			(props.onClose :: any)()
		end
	end

	if anchor and props.autoOpen ~= false then
		table.insert(self._conns, anchor.MouseButton1Click:Connect(function()
			self:Open()
		end))
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Popover.Set(self: any, key: string, value: any)
	if key == "content" and self.Text then
		self.Text.Text = value
	elseif key == "visible" then
		self.Root.Visible = value
	end
end

function Popover.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Popover
