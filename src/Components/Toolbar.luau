--!strict
--[[
  Fluent2 Toolbar — horizontal command bar with overflow.
  Items: {icon=, text=, onClick=, disabled=, separator=true}.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Toolbar = {}
Toolbar.__index = Toolbar

local TOOLBAR_H = 40

function Toolbar.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Toolbar)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._buttons = {}

	local root = Instance.new("Frame")
	root.Name = props.name or "Toolbar"
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(10, TOOLBAR_H)
	Util.corner(root, 4)
	Util.applyBg(root, ctx.theme, props.bg or "colorSubtleBackground")
	Util.padding(root, 4, 4, 4, 4)
	Util.hlist(root, 2, Enum.VerticalAlignment.Center)

	local order = 0
	local function addBtn(def: any)
		order += 1
		if def.separator then
			local sep = Instance.new("Frame")
			sep.Name = "Separator"
			sep.BorderSizePixel = 0
			sep.Size = UDim2.fromOffset(1, 20)
			sep.LayoutOrder = order
			Util.applyBg(sep, ctx.theme, "colorNeutralStroke2")
			sep.Parent = root
			table.insert(self._buttons, { sep = true, inst = sep })
			return
		end
		local btn = Instance.new("TextButton")
		btn.Name = "ToolbarButton"
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.BorderSizePixel = 0
		btn.Size = UDim2.fromOffset(def.text and 0 or 32, 32)
		btn.LayoutOrder = order
		Util.corner(btn, 4)
		if def.text then
			Util.hlist(btn, 6, Enum.VerticalAlignment.Center)
			Util.padding(btn, 0, 8, 0, 8)
			btn.AutomaticSize = Enum.AutomaticSize.X
			if def.icon then
				local icon = Icons.get(def.icon, 16, Color3.new(1, 1, 1))
				icon.Parent = btn
				Icons.setColor(icon, (ctx.theme:color("colorNeutralForeground2")))
			end
			local lbl = Instance.new("TextLabel")
			lbl.BackgroundTransparency = 1
			lbl.BorderSizePixel = 0
			lbl.Text = def.text
			lbl.Font = Theme.fontForWeight(400)
			lbl.TextSize = 14
			lbl.LineHeight = 20 / 14
			lbl.AutomaticSize = Enum.AutomaticSize.X
			lbl.Size = UDim2.fromOffset(0, 20)
			lbl.ZIndex = 2
			Util.applyText(lbl, ctx.theme, "colorNeutralForeground2")
			lbl.Parent = btn
		else
			if def.icon then
				local icon = Icons.get(def.icon, 16, Color3.new(1, 1, 1))
				icon.AnchorPoint = Vector2.new(0.5, 0.5)
				icon.Position = UDim2.fromScale(0.5, 0.5)
				icon.Parent = btn
				Icons.setColor(icon, (ctx.theme:color("colorNeutralForeground2")))
			end
		end

		if def.disabled then
			btn.Active = false
		else
			btn.MouseEnter:Connect(function()
				Util.applyBg(btn, self.Theme, "colorNeutralBackground1Hover")
			end)
			btn.MouseLeave:Connect(function()
				btn.BackgroundTransparency = 1
			end)
			btn.MouseButton1Down:Connect(function()
				Util.applyBg(btn, self.Theme, "colorNeutralBackground1Pressed")
			end)
			btn.MouseButton1Up:Connect(function()
				btn.BackgroundTransparency = 1
			end)
			btn.MouseButton1Click:Connect(function()
				if def.onClick then
					(def.onClick :: any)()
				end
			end)
		end
		btn.Parent = root
		table.insert(self._buttons, { inst = btn, def = def })
	end

	for _, def in ipairs(props.items or {}) do
		addBtn(def)
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root

	function self.Add(_self: any, def: any)
		addBtn(def)
	end

	local theme = self.Theme
	local function paint()
		Util.applyBg(root, theme, props.bg or "colorSubtleBackground")
		for _, entry in ipairs(self._buttons) do
			if entry.sep then
				Util.applyBg(entry.inst, theme, "colorNeutralStroke2")
			else
				-- recolor icon children
				for _, child in ipairs(entry.inst:GetChildren()) do
					if child:IsA("Frame") then
						Icons.setColor(child, (theme:color("colorNeutralForeground2")))
					elseif child:IsA("TextLabel") then
						Util.applyText(child, theme, "colorNeutralForeground2")
					end
				end
			end
		end
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Toolbar.Set(self: any, key: string, value: any)
	if key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Toolbar.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Toolbar
