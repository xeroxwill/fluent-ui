--!strict
--[[
  Fluent2 Card — surface container.
  sizes small/medium/large: padding 8/12/16, radius small/medium/large(6),
  flat (bg2) or elevated (shadow) or interactive (hover lift).
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)

local Card = {}
Card.__index = Card

local SIZE = {
	small = { pad = 8, radius = "Small" },
	medium = { pad = 12, radius = "Medium" },
	large = { pad = 16, radius = "Large" },
}

function Card.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Card)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local interactive: boolean = props.interactive == true
	local appearance: string = props.appearance or "flat" -- flat | elevated

	local root = Instance.new("Frame")
	root.Name = props.name or "Card"
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.AutomaticSize = if props.width then Enum.AutomaticSize.Y else Enum.AutomaticSize.XY
	root.Size = if props.width then UDim2.fromOffset(props.width, 0) else UDim2.fromOffset(0, 0)
	Util.corner(root, (Theme.getDefault()):radius(cfg.radius))
	Util.padding(root, cfg.pad, cfg.pad, cfg.pad, cfg.pad)
	Util.vlist(root, 8, Enum.HorizontalAlignment.Left)
	local stroke = Util.stroke(root, { name = "Border" })

	-- shadow frame for elevated
	local shadow: Frame? = nil
	if appearance == "elevated" then
		shadow = Instance.new("Frame")
		shadow.Name = "Shadow"
		shadow.BackgroundColor3 = Color3.new(0, 0, 0)
		shadow.BackgroundTransparency = 0.85
		shadow.BorderSizePixel = 0
		shadow.Size = UDim2.fromScale(1, 1)
		shadow.ZIndex = 0
		Util.corner(shadow, 6)
		shadow.Parent = root
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	if shadow then
		shadow.ZIndex = root.ZIndex - 1
	end
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self._cfg = cfg
	self._interactive = interactive

	local theme = self.Theme
	local function paint()
		local bgToken = if interactive and self._state == "hover" then "colorNeutralBackground1Hover" else "colorNeutralBackground2"
		if props.backgroundColor then
			bgToken = props.backgroundColor
		end
		Util.applyBg(root, theme, bgToken)
		Util.applyStrokeColor(stroke, theme, "colorNeutralStroke2")
		if shadow then
			shadow.BackgroundColor3 = theme:color("colorNeutralShadowKey")
		end
		Util.corner(root, theme:radius(cfg.radius))
	end
	self._state = "rest"
	paint()

	if interactive then
		table.insert(self._conns, root.MouseEnter:Connect(function()
			self._state = "hover"
			paint()
		end))
		table.insert(self._conns, root.MouseLeave:Connect(function()
			self._state = "rest"
			paint()
		end))
		if props.onClick then
			table.insert(self._conns, root.MouseButton1Click:Connect(function()
				(props.onClick :: any)()
			end))
		end
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

-- Add a child instance into the card's content stack.
function Card.Add(self: any, child: Instance, layoutOrder: number?)
	child.LayoutOrder = layoutOrder or (#self.Root:GetChildren() - 4)
	child.Parent = self.Root
	return child
end

function Card.Set(self: any, key: string, value: any)
	if key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Card.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Card
