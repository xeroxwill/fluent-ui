--!strict
--[[
  Fluent2 Divider — horizontal/vertical hairline separator.
]]

local Util = require(script.Parent.Parent.Util)

local Divider = {}
Divider.__index = Divider

function Divider.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Divider)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local vertical: boolean = props.orientation == "vertical" or props.vertical == true
	local thickness: number = props.thickness or 1

	local root = Instance.new("Frame")
	root.Name = props.name or "Divider"
	root.BorderSizePixel = 0
	if vertical then
		root.Size = UDim2.fromOffset(thickness, props.length or 24)
	else
		root.Size = UDim2.fromOffset(props.length or 200, thickness)
		if props.length == nil then
			root.Size = UDim2.new(1, 0, 0, thickness)
		end
	end
	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root

	local theme = self.Theme
	local function paint()
		Util.applyBg(root, theme, "colorNeutralStroke2")
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Divider.Set(self: any, key: string, value: any)
	if key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Divider.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Divider
