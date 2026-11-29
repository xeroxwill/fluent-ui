--!strict
--[[
  Fluent2 Icon — thin-line icon wrapper around the Icons registry.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Icon = {}
Icon.__index = Icon

function Icon.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Icon)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local name: string = props.name or "info-circle"
	local size: number = props.size or 16
	local colorToken: string = props.color or "colorNeutralForeground2"

	local inst = Icons.get(name, size, ctx.theme:color(colorToken))
	inst.Name = props.name or "Icon"
	inst.Position = props.position or inst.Position
	inst.LayoutOrder = props.layoutOrder or inst.LayoutOrder
	inst.Visible = props.visible ~= false
	inst.ZIndex = props.zIndex or 1
	inst.Parent = props.parent

	self.Instance = inst
	self._colorToken = colorToken
	self._size = size

	local theme = self.Theme
	local function paint()
		Icons.setColor(inst, (theme:color(colorToken)))
		inst.Size = UDim2.fromOffset(size, size)
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Icon.Set(self: any, key: string, value: any)
	if key == "name" then
		-- rebuild
		local old = self.Instance
		local parent = old.Parent
		local pos, order, z, vis = old.Position, old.LayoutOrder, old.ZIndex, old.Visible
		local new = Icons.get(value, self._size, self.Theme:color(self._colorToken))
		new.Name = value
		new.Position = pos
		new.LayoutOrder = order
		new.ZIndex = z
		new.Visible = vis
		new.Parent = parent
		old:Destroy()
		self.Instance = new
	elseif key == "size" then
		self._size = value
		self.Instance.Size = UDim2.fromOffset(value, value)
	elseif key == "color" then
		self._colorToken = value
		Icons.setColor(self.Instance, (self.Theme:color(value)))
	elseif key == "visible" then
		self.Instance.Visible = value
	end
end

function Icon.Get(name: string, size: number?, colorToken: string?): Frame
	return Icons.get(name, size or 16, colorToken and Theme.color(colorToken) or Color3.new(1, 1, 1))
end

function Icon.Has(name: string): boolean
	return Icons.has(name)
end

function Icon.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Icon
