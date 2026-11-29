--!strict
--[[
  Fluent2 FluentProvider — wraps a subtree with theme + layering.
  Equivalent to FluentProvider web component; in Luau this is just a
  container Frame plus a ctx. Fluent2.new already acts as the provider;
  this module exposes a reusable sub-provider for nested regions.
]]

local Util = require(script.Parent.Parent.Util)

local FluentProvider = {}
FluentProvider.__index = FluentProvider

function FluentProvider.new(props: any?): any
	props = props or {}
	local parentCtx = props.ctx or Util.makeCtx(props)
	local ctx = Util.makeCtx({
		parent = parentCtx,
		theme = if props.theme then props.theme else parentCtx.theme,
	})
	local self = setmetatable({}, FluentProvider)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local root = Instance.new("Frame")
	root.Name = props.name or "FluentProvider"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = props.size or UDim2.fromScale(1, 1)
	root.ClipsDescendants = props.clips ~= false
	if props.layer then
		root.ZIndex = props.layer
	end
	root.Parent = props.parent

	self.Instance = root
	self.Root = root

	if props.direction then
		local d = Instance.new("UIPadding") -- direction is mostly logical; store as attribute
		root:SetAttribute("Direction", props.direction)
		d:Destroy()
	end
	if props.theme then
		root:SetAttribute("ThemeName", props.theme.Name or "")
	end

	function self.GetContext(_self: any): any
		return ctx
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
	end))

	return self
end

function FluentProvider.SetTheme(self: any, theme: any)
	self.Ctx:setTheme(theme)
	self.Theme = theme
end

function FluentProvider.Set(self: any, key: string, value: any)
	if key == "theme" then
		self:SetTheme(value)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "size" then
		self.Root.Size = value
	end
end

function FluentProvider.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return FluentProvider
