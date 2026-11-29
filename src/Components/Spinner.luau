--!strict
--[[
  Fluent2 Spinner — rotating activity indicator.
  sizes: small(16) medium(20) large(24) xlarge(28) xxlarge(32) xxxlarge(36) huge(40)
  Implementation: a ring of dots (mask trick not available in Roblox),
  built from segment frames with brand stroke color + track ring.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)

local Spinner = {}
Spinner.__index = Spinner

local SIZE = {
	small = 16, medium = 20, large = 24,
	xlarge = 28, xxlarge = 32, xxxlarge = 36, huge = 40,
}

local SEGMENTS = 8

function Spinner.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Spinner)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local size: number = SIZE[props.size or "medium"] or 20
	local label: string? = props.label
	local labelPosition: string = props.labelPosition or "bottom" -- bottom | right | hidden

	local root = Instance.new("Frame")
	root.Name = props.name or "Spinner"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromOffset(size, size)

	-- rotating container
	local rot = Instance.new("Frame")
	rot.Name = "Rotor"
	rot.BackgroundTransparency = 1
	rot.BorderSizePixel = 0
	rot.Size = UDim2.fromScale(1, 1)
	rot.Parent = root

	-- segments: fading arc of small rounded bars around the circle
	local radius = size / 2
	local barW = math.max(2, math.floor(size * 0.18))
	local barH = math.max(3, math.floor(size * 0.28))
	for i = 1, SEGMENTS do
		local angle = (i / SEGMENTS) * 360
		local rad = math.rad(angle - 90)
		local bar = Instance.new("Frame")
		bar.Name = "Seg" .. i
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size = UDim2.fromOffset(barW, barH)
		bar.Position = UDim2.fromOffset(
			math.floor(radius + math.cos(rad) * (radius - barH / 2)),
			math.floor(radius + math.sin(rad) * (radius - barH / 2))
		)
		bar.Rotation = angle
		Util.corner(bar, 10000)
		-- opacity fades along the arc
		bar.Name = "Seg" .. i
		bar:SetAttribute("Index", i)
		bar.Parent = rot
	end

	-- label
	local labelInst: TextLabel? = nil
	if label and labelPosition ~= "hidden" then
		labelInst = Instance.new("TextLabel")
		labelInst.Name = "Label"
		labelInst.BackgroundTransparency = 1
		labelInst.BorderSizePixel = 0
		labelInst.Text = label
		labelInst.Font = Theme.fontForWeight(400)
		labelInst.TextSize = 14
		labelInst.LineHeight = 20 / 14
		labelInst.TextWrapped = true
		if labelPosition == "right" then
			root.Size = UDim2.fromOffset(size + 8 + math.ceil(Util.textWidth(label, 14, labelInst.Font)), math.max(size, 20))
			labelInst.Position = UDim2.fromOffset(size + 8, 0)
			labelInst.Size = UDim2.new(1, -(size + 8), 1, 0)
			labelInst.TextXAlignment = Enum.TextXAlignment.Left
		else
			root.Size = UDim2.fromOffset(math.max(size, 120), size + 6 + 20)
			labelInst.Position = UDim2.fromOffset(0, size + 6)
			labelInst.Size = UDim2.new(1, 0, 0, 20)
			labelInst.TextXAlignment = Enum.TextXAlignment.Center
		end
		labelInst.Parent = root
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.Rotor = rot
	self.Label = labelInst

	local theme = self.Theme
	local function paint()
		for i = 1, SEGMENTS do
			local bar = rot:FindFirstChild("Seg" .. i)
			if bar then
				-- brand color with decreasing alpha around the ring
				local col = theme:color("colorBrandStroke1")
				local seg = bar :: any
				seg.BackgroundColor3 = col
				seg.BackgroundTransparency = 0.15 + ((i - 1) / SEGMENTS) * 0.75
			end
		end
		if labelInst then
			Util.applyText(labelInst, theme, "colorNeutralForeground2")
		end
	end
	paint()

	-- continuous rotation
	local speed = props.speed or 1.5 -- seconds per revolution
	table.insert(self._conns, game:GetService("RunService").Heartbeat:Connect(function(dt: number)
		rot.Rotation = (rot.Rotation + dt * (360 / speed)) % 360
	end))

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Spinner.Set(self: any, key: string, value: any)
	if key == "visible" then
		self.Root.Visible = value
	elseif key == "label" and self.Label then
		self.Label.Text = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Spinner.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Spinner
