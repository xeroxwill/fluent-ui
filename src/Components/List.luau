--!strict
--[[
  Fluent2 List / ListHeader / ListItem / ListDivider — stacked rows.
  Items: {header=...} | {divider=true} | {icon=, text=, subtext=, onClick=}.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local List = {}
List.__index = List

local ROW_H = 40
local ROW_PAD = 8

function List.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, List)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._rows = {}

	local root = Instance.new("Frame")
	root.Name = props.name or "List"
	root.BorderSizePixel = 0
	root.Size = props.size or UDim2.fromOffset(props.width or 320, 0)
	root.AutomaticSize = Enum.AutomaticSize.Y
	Util.vlist(root, 0, Enum.HorizontalAlignment.Left)
	Util.applyBg(root, ctx.theme, props.bg or "colorNeutralBackground1")

	local order = 0
	local function addRow(def: any)
		order += 1
		if def.divider then
			local div = Instance.new("Frame")
			div.Name = "ListDivider"
			div.BorderSizePixel = 0
			div.Size = UDim2.new(1, 0, 0, 1)
			div.LayoutOrder = order
			Util.applyBg(div, ctx.theme, "colorNeutralStroke2")
			div.Parent = root
			table.insert(self._rows, { def = def, inst = div })
		elseif def.header then
			local header = Instance.new("TextLabel")
			header.Name = "ListHeader"
			header.BackgroundTransparency = 1
			header.BorderSizePixel = 0
			header.Text = def.header
			header.Font = Theme.fontForWeight(600)
			header.TextSize = 14
			header.LineHeight = 20 / 14
			header.TextXAlignment = Enum.TextXAlignment.Left
			header.Size = UDim2.new(1, 0, 0, 32)
			header.LayoutOrder = order
			Util.padding(header, 8, 8, 8, 8)
			Util.applyText(header, ctx.theme, "colorNeutralForeground2")
			header.Parent = root
			table.insert(self._rows, { def = def, inst = header })
		else
			local row = Instance.new("TextButton")
			row.Name = "ListItem"
			row.Text = ""
			row.AutoButtonColor = false
			row.BorderSizePixel = 0
			row.Size = UDim2.new(1, 0, 0, if def.subtext then ROW_H + 16 else ROW_H)
			row.LayoutOrder = order
			Util.padding(row, ROW_PAD, ROW_PAD, ROW_PAD, ROW_PAD)
			Util.hlist(row, 8, Enum.VerticalAlignment.Center)

			if def.icon then
				local icon = Icons.get(def.icon, 16, Color3.new(1, 1, 1))
				icon.LayoutOrder = 0
				icon.Parent = row
				Icons.setColor(icon, (ctx.theme:color("colorNeutralForeground2")))
			end

			local texts = Instance.new("Frame")
			texts.BackgroundTransparency = 1
			texts.BorderSizePixel = 0
			texts.AutomaticSize = Enum.AutomaticSize.Y
			texts.Size = UDim2.new(1, if def.icon then -24 else 0, 0, 0)
			texts.LayoutOrder = 1
			Util.vlist(texts, 0, Enum.HorizontalAlignment.Left)
			texts.Parent = row

			local main = Instance.new("TextLabel")
			main.BackgroundTransparency = 1
			main.BorderSizePixel = 0
			main.Text = def.text or ""
			main.Font = Theme.fontForWeight(400)
			main.TextSize = 14
			main.LineHeight = 20 / 14
			main.TextXAlignment = Enum.TextXAlignment.Left
			main.Size = UDim2.new(1, 0, 0, 20)
			Util.applyText(main, ctx.theme, "colorNeutralForeground1")
			main.Parent = texts

			if def.subtext then
				local sub = Instance.new("TextLabel")
				sub.BackgroundTransparency = 1
				sub.BorderSizePixel = 0
				sub.Text = def.subtext
				sub.Font = Theme.fontForWeight(400)
				sub.TextSize = 12
				sub.LineHeight = 16 / 12
				sub.TextXAlignment = Enum.TextXAlignment.Left
				sub.Size = UDim2.new(1, 0, 0, 16)
				Util.applyText(sub, ctx.theme, "colorNeutralForeground3")
				sub.Parent = texts
			end

			-- trailing chevron
			if def.chevron then
				local chev = Icons.get("chevron-right", 12, Color3.new(1, 1, 1))
				chev.LayoutOrder = 2
				chev.Parent = row
				Icons.setColor(chev, (ctx.theme:color("colorNeutralForeground3")))
			end

			if def.onClick then
				row.MouseEnter:Connect(function()
					Util.applyBg(row, self.Theme, "colorNeutralBackground1Hover")
				end)
				row.MouseLeave:Connect(function()
					row.BackgroundTransparency = 1
				end)
				row.MouseButton1Click:Connect(function()
					(def.onClick :: any)()
				end)
			end
			row.Parent = root
			table.insert(self._rows, { def = def, inst = row })
		end
	end

	for _, def in ipairs(props.items or {}) do
		addRow(def)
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
		Util.applyBg(root, theme, props.bg or "colorNeutralBackground1")
		for _, entry in ipairs(self._rows) do
			local inst = entry.inst
			if inst:IsA("TextLabel") then
				Util.applyText(inst, theme, if entry.def.header then "colorNeutralForeground2" else "colorNeutralForeground1")
			elseif inst:IsA("Frame") then
				Util.applyBg(inst, theme, "colorNeutralStroke2")
			end
		end
	end
	paint()

	function self.Add(_self: any, def: any)
		addRow(def)
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function List.Set(self: any, key: string, value: any)
	if key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function List.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return {
	new = List.new,
	Header = nil,
	Item = nil,
	Divider = nil,
}
