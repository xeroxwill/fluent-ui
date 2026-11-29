--!strict
--[[
  Fluent2 Accordion — collapsible sections.
  Items: {header=, content= | contentInstance=, expanded=}.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Accordion = {}
Accordion.__index = Accordion

local HEADER_H = 48

function Accordion.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Accordion)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._sections = {}

	local root = Instance.new("Frame")
	root.Name = props.name or "Accordion"
	root.BorderSizePixel = 0
	root.Size = props.size or UDim2.fromOffset(props.width or 400, 0)
	root.AutomaticSize = Enum.AutomaticSize.Y
	Util.vlist(root, 0, Enum.HorizontalAlignment.Left)
	Util.applyBg(root, ctx.theme, props.bg or "colorNeutralBackground1")

	local order = 0
	for _, item in ipairs(props.items or {}) do
		order += 1
		local expanded: boolean = item.expanded == true

		local section = Instance.new("Frame")
		section.Name = "Section"
		section.BackgroundTransparency = 1
		section.BorderSizePixel = 0
		section.AutomaticSize = Enum.AutomaticSize.Y
		section.Size = UDim2.new(1, 0, 0, 0)
		section.LayoutOrder = order
		Util.vlist(section, 0, Enum.HorizontalAlignment.Left)
		section.Parent = root

		-- header button
		local header = Instance.new("TextButton")
		header.Name = "Header"
		header.Text = ""
		header.AutoButtonColor = false
		header.BorderSizePixel = 0
		header.Size = UDim2.new(1, 0, 0, HEADER_H)
		Util.padding(header, 0, 12, 0, 12)
		Util.hlist(header, 8, Enum.VerticalAlignment.Center)
		Util.applyBg(header, ctx.theme, props.bg or "colorNeutralBackground1")

		local chev = Icons.get("chevron-down", 14, Color3.new(1, 1, 1))
		chev.Name = "Chevron"
		chev.Rotation = if expanded then 0 else -90
		chev.LayoutOrder = 0
		chev.Parent = header
		Icons.setColor(chev, (ctx.theme:color("colorNeutralForeground2")))

		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.BackgroundTransparency = 1
		title.BorderSizePixel = 0
		title.Text = item.header or item.title or ""
		title.Font = Theme.fontForWeight(600)
		title.TextSize = 14
		title.LineHeight = 20 / 14
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextTruncate = Enum.TextTruncate.AtEnd
		title.Size = UDim2.new(1, -24, 1, 0)
		title.LayoutOrder = 1
		Util.applyText(title, ctx.theme, "colorNeutralForeground1")
		title.Parent = header

		-- content
		local content = Instance.new("Frame")
		content.Name = "Content"
		content.BackgroundTransparency = 1
		content.BorderSizePixel = 0
		content.AutomaticSize = Enum.AutomaticSize.Y
		content.Size = UDim2.new(1, 0, 0, 0)
		content.Visible = expanded
		Util.padding(content, 0, 12, 12, 12 + 22)
		Util.vlist(content, 8, Enum.HorizontalAlignment.Left)

		if item.content then
			local body = Instance.new("TextLabel")
			body.BackgroundTransparency = 1
			body.BorderSizePixel = 0
			body.Text = item.content
			body.Font = Theme.fontForWeight(400)
			body.TextSize = 14
			body.LineHeight = 20 / 14
			body.TextWrapped = true
			body.TextXAlignment = Enum.TextXAlignment.Left
			body.TextYAlignment = Enum.TextYAlignment.Top
			body.AutomaticSize = Enum.AutomaticSize.Y
			body.Size = UDim2.new(1, 0, 0, 20)
			Util.applyText(body, ctx.theme, "colorNeutralForeground2")
			body.Parent = content
		end
		if typeof(item.contentInstance) == "Instance" then
			(item.contentInstance :: Instance).Parent = content
		end
		content.Parent = section

		-- divider
		if order < #props.items then
			local div = Instance.new("Frame")
			div.Name = "Divider"
			div.BorderSizePixel = 0
			div.Size = UDim2.new(1, 0, 0, 1)
			div.LayoutOrder = order + 0.5
			Util.applyBg(div, ctx.theme, "colorNeutralStroke2")
			div.Parent = root
		end

		header.MouseEnter:Connect(function()
			Util.applyBg(header, self.Theme, "colorNeutralBackground1Hover")
		end)
		header.MouseLeave:Connect(function()
			Util.applyBg(header, self.Theme, props.bg or "colorNeutralBackground1")
		end)
		header.MouseButton1Click:Connect(function()
			expanded = not expanded
			content.Visible = expanded
			Util.tween(chev, { Rotation = if expanded then 0 else -90 }, 0.15)
			if item.onToggle then
				(item.onToggle :: any)(expanded)
			end
		end)

		header.Parent = section
		table.insert(self._sections, { header = header, content = content, chev = chev, title = title })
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
		for _, s in ipairs(self._sections) do
			Util.applyBg(s.header, theme, props.bg or "colorNeutralBackground1")
			Util.applyText(s.title, theme, "colorNeutralForeground1")
			Icons.setColor(s.chev, (theme:color("colorNeutralForeground2")))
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

function Accordion.Set(self: any, key: string, value: any)
	if key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Accordion.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Accordion
