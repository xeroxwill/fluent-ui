--!strict
--[[
  Fluent2 SplitButton — primary action + attached dropdown chevron.
]]

local Util = require(script.Parent.Parent.Util)
local Icons = require(script.Parent.Parent.Icons)
local Button = require(script.Parent.Button)

local SplitButton = {}
SplitButton.__index = SplitButton

function SplitButton.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, SplitButton)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local size: string = props.size or "medium"

	local root = Instance.new("Frame")
	root.Name = props.name or "SplitButton"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(10, if size == "small" then 24 elseif size == "large" then 40 else 32)
	Util.hlist(root, -1, Enum.VerticalAlignment.Top) -- overlap by 1px to merge

	-- main part
	local mainBtn = Button.new({
		ctx = ctx,
		text = props.text or "Split",
		appearance = props.appearance or "primary",
		size = size,
		icon = props.icon,
		onClick = props.onClick,
		parent = root,
		layoutOrder = 0,
	})
	mainBtn.Root.ClipsDescendants = true
	mainBtn.Root.Size = UDim2.fromOffset(props.width or (60 + if props.icon then 24 else 0), if size == "small" then 24 elseif size == "large" then 40 else 32)

	-- chevron part (attached)
	local chevronBtn = Instance.new("TextButton")
	chevronBtn.Name = "MenuPart"
	chevronBtn.Text = ""
	chevronBtn.AutoButtonColor = false
	chevronBtn.BorderSizePixel = 0
	chevronBtn.Size = UDim2.fromOffset(24, if size == "small" then 24 elseif size == "large" then 40 else 32)
	chevronBtn.LayoutOrder = 1
	chevronBtn.ZIndex = 2
	Util.applyBg(chevronBtn, ctx.theme, "colorBrandBackground")
	local stroke = Util.stroke(chevronBtn, { name = "Border" })
	Util.applyStrokeColor(stroke, ctx.theme, if props.appearance == "primary" then "colorTransparentStroke" else "colorNeutralStroke1")
	local chev = Icons.get("chevron-down", if size == "large" then 16 else 14, Color3.new(1, 1, 1))
	chev.AnchorPoint = Vector2.new(0.5, 0.5)
	chev.Position = UDim2.fromScale(0.5, 0.5)
	chev.Parent = chevronBtn
	Icons.setColor(chev, (ctx.theme:color("colorNeutralForegroundOnBrand")))

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.Main = mainBtn
	self.ChevronButton = chevronBtn

	-- optional menu
	if props.menuItems then
		local Menu = require(script.Parent.Menu)
		self.Menu = Menu.new({
			ctx = ctx,
			anchor = chevronBtn,
			items = props.menuItems,
			autoOpen = false,
		})
		chevronBtn.MouseButton1Click:Connect(function()
			self.Menu:Open()
		end)
		table.insert(self._conns, self.Menu)
	end

	local theme = self.Theme
	local function paint()
		local primary = props.appearance == "primary"
		Util.applyBg(chevronBtn, theme, if primary then "colorBrandBackground" else if size == "large" then "colorNeutralBackground1" else "colorNeutralBackground1")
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

function SplitButton.Set(self: any, key: string, value: any)
	if key == "text" and self.Main then
		self.Main:Set("text", value)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function SplitButton.Destroy(self: any)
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

return SplitButton
