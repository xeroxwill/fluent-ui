--!strict
--[[
  Fluent2 Skeleton — loading placeholder.
  shapes: text | rect | circle; shimmer animation via gradient sweep.
]]

local Util = require(script.Parent.Parent.Util)

local Skeleton = {}
Skeleton.__index = Skeleton

function Skeleton.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Skeleton)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local shape: string = props.shape or "rect" -- rect | text | circle
	local w: number = props.width or 120
	local h: number = props.height or 16

	local root = Instance.new("Frame")
	root.Name = props.name or "Skeleton"
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	if shape == "circle" then
		root.Size = UDim2.fromOffset(w, w)
		Util.corner(root, 10000)
	elseif shape == "text" then
		root.Size = UDim2.fromOffset(w, h)
		Util.corner(root, 4)
	else
		root.Size = UDim2.fromOffset(w, h)
		Util.corner(root, if props.radius then props.radius else 4)
	end

	-- shimmer gradient
	local gradient = Instance.new("UIGradient")
	gradient.Name = "Shimmer"
	gradient.Rotation = 20
	gradient.Parent = root

	-- base skeleton color set on root; gradient overlays lighter band
	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.Gradient = gradient
	self._shape = shape

	local theme = self.Theme
	local function paint()
		Util.applyBg(root, theme, "colorNeutralBackground4")
		local hi = theme:color("colorNeutralBackground6")
		local lo = theme:color("colorNeutralBackground4")
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, lo),
			ColorSequenceKeypoint.new(0.5, hi),
			ColorSequenceKeypoint.new(1, lo),
		})
	end
	paint()

	-- shimmer sweep
	local t = 0
	local active = props.animate ~= false
	table.insert(self._conns, game:GetService("RunService").Heartbeat:Connect(function(dt: number)
		if not active or not root.Parent then
			return
		end
		t = (t + dt * 0.6) % 1
		gradient.Offset = Vector2.new(-1 + t * 2, 0)
	end))

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Skeleton.Set(self: any, key: string, value: any)
	if key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Skeleton.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Skeleton
