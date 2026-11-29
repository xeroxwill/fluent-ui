--!strict
--[[
  Fluent2 MenuButton — button with attached chevron that opens a Menu.
]]

local Util = require(script.Parent.Parent.Util)
local Icons = require(script.Parent.Parent.Icons)
local Button = require(script.Parent.Button)
local Menu = require(script.Parent.Menu)

local MenuButton = {}
MenuButton.__index = MenuButton

function MenuButton.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, MenuButton)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local size: string = props.size or "medium"
	local h = if size == "small" then 24 elseif size == "large" then 40 else 32

	local root = Instance.new("Frame")
	root.Name = props.name or "MenuButton"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(10, h)
	Util.hlist(root, -1, Enum.VerticalAlignment.Top)

	local mainBtn = Button.new({
		ctx = ctx,
		text = props.text or "Menu",
		appearance = props.appearance or "secondary",
		size = size,
		icon = props.icon,
		parent = root,
		layoutOrder = 0,
		onClick = function()
			self.Menu:Open()
			if props.onClick then
				(props.onClick :: any)()
			end
		end,
	})
	mainBtn.Root.ClipsDescendants = true
	mainBtn.Root.Size = UDim2.fromOffset(props.width or (70 + if props.icon then 24 else 0), h)

	local chevronBtn = Instance.new("TextButton")
	chevronBtn.Name = "MenuPart"
	chevronBtn.Text = ""
	chevronBtn.AutoButtonColor = false
	chevronBtn.BorderSizePixel = 0
	chevronBtn.Size = UDim2.fromOffset(24, h)
	chevronBtn.LayoutOrder = 1
	chevronBtn.ZIndex = 2
	Util.applyBg(chevronBtn, ctx.theme, if props.appearance == "primary" then "colorBrandBackground" else "colorNeutralBackground1")
	local stroke = Util.stroke(chevronBtn, { name = "Border" })
	Util.applyStrokeColor(stroke, ctx.theme, if props.appearance == "primary" then "colorTransparentStroke" else "colorNeutralStroke1")
	local chev = Icons.get("chevron-down", if size == "large" then 16 else 14, Color3.new(1, 1, 1))
	chev.AnchorPoint = Vector2.new(0.5, 0.5)
	chev.Position = UDim2.fromScale(0.5, 0.5)
	chev.Parent = chevronBtn
	Icons.setColor(chev, (ctx.theme:color(if props.appearance == "primary" then "colorNeutralForegroundOnBrand" else "colorNeutralForeground2")))
	chevronBtn.MouseButton1Click:Connect(function()
		self.Menu:Open()
	end)
	chevronBtn.Parent = root

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.Main = mainBtn
	self.ChevronButton = chevronBtn
	self.Menu = Menu.new({
		ctx = ctx,
		anchor = chevronBtn,
		items = props.menuItems or {},
		autoOpen = false,
		onSelect = props.onSelect,
	})
	table.insert(self._conns, self.Menu)

	local theme = self.Theme
	local function paint()
		local primary = props.appearance == "primary"
		Util.applyBg(chevronBtn, theme, if primary then "colorBrandBackground" else "colorNeutralBackground1")
		Util.applyStrokeColor(stroke, theme, if primary then "colorTransparentStroke" else "colorNeutralStroke1")
		Icons.setColor(chev, (theme:color(if primary then "colorNeutralForegroundOnBrand" else "colorNeutralForeground2")))
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function MenuButton.Set(self: any, key: string, value: any)
	if key == "text" and self.Main then
		self.Main:Set("text", value)
	elseif key == "items" and self.Menu then
		self.Menu:Set("items", value)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function MenuButton.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Main then
		self.Main:Destroy()
	end
	if self.Menu then
		self.Menu:Destroy()
	end
	if self.Instance then
		self.Instance:Destroy()
	end
end

return MenuButton
