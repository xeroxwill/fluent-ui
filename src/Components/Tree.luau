--!strict
--[[
  Fluent2 Tree — hierarchical items with expand/collapse.
  Nodes: {text=, icon=, children={...}, expanded=, onClick=}.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local Tree = {}
Tree.__index = Tree

local ROW_H = 32
local INDENT = 16

function Tree.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Tree)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._nodes = {}

	local root = Instance.new("Frame")
	root.Name = props.name or "Tree"
	root.BorderSizePixel = 0
	root.Size = props.size or UDim2.fromOffset(props.width or 300, 0)
	root.AutomaticSize = Enum.AutomaticSize.Y
	Util.vlist(root, 0, Enum.HorizontalAlignment.Left)
	Util.applyBg(root, ctx.theme, props.bg or "colorNeutralBackground1")

	local order = 0
	local expanded: { [any]: boolean } = {}

	local function addNode(def: any, depth: number, keyPath: string)
		order += 1
		local _key = keyPath
		if expanded[keyPath] == nil then
			expanded[keyPath] = def.expanded ~= false
		end
		local isExpanded = expanded[keyPath]

		local row = Instance.new("TextButton")
		row.Name = "TreeNode"
		row.Text = ""
		row.AutoButtonColor = false
		row.BorderSizePixel = 0
		row.Size = UDim2.new(1, 0, 0, ROW_H)
		row.LayoutOrder = order
		row.ClipsDescendants = true
		Util.padding(row, 0, 8, 0, depth * INDENT)
		Util.hlist(row, 4, Enum.VerticalAlignment.Center)

		-- expand chevron (or spacer)
		local hasChildren = type(def.children) == "table" and #def.children > 0
		if hasChildren then
			local chev = Icons.get("chevron-down", 12, Color3.new(1, 1, 1))
			chev.Name = "Chevron"
			chev.Rotation = if isExpanded then 0 else -90
			chev.LayoutOrder = 0
			chev.Parent = row
			Icons.setColor(chev, (ctx.theme:color("colorNeutralForeground2")))
			row.MouseButton1Click:Connect(function()
				isExpanded = not isExpanded
				expanded[keyPath] = isExpanded
				chev.Rotation = if isExpanded then 0 else -90
				-- rebuild children visibility
				self:_refresh()
			end)
		else
			local spacer = Instance.new("Frame")
			spacer.BackgroundTransparency = 1
			spacer.Size = UDim2.fromOffset(12, 12)
			spacer.LayoutOrder = 0
			spacer.Parent = row
		end

		if def.icon then
			local icon = Icons.get(def.icon, 16, Color3.new(1, 1, 1))
			icon.Name = "Icon"
			icon.LayoutOrder = 1
			icon.Parent = row
			Icons.setColor(icon, (ctx.theme:color(if def.selected then "colorPaletteBlueForeground2" else "colorNeutralForeground2")))
		end

		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		label.Text = def.text or ""
		label.Font = Theme.fontForWeight(if def.selected then 600 else 400)
		label.TextSize = 14
		label.LineHeight = 20 / 14
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Size = UDim2.new(1, -24, 1, 0)
		label.LayoutOrder = 2
		Util.applyText(label, ctx.theme, if def.selected then "colorNeutralForeground1" else "colorNeutralForeground2")
		label.Parent = row

		if def.selected then
			Util.applyBg(row, ctx.theme, "colorNeutralBackground1Selected")
		end

		if def.onClick then
			row.MouseEnter:Connect(function()
				if not def.selected then
					Util.applyBg(row, self.Theme, "colorNeutralBackground1Hover")
				end
			end)
			row.MouseLeave:Connect(function()
				if not def.selected then
					row.BackgroundTransparency = 1
				end
			end)
			row.MouseButton1Click:Connect(function()
				-- only for leaf or selection on expand toggle too
				if not hasChildren then
					(def.onClick :: any)()
				elseif props.onSelect then
					(props.onSelect :: any)(def)
				end
			end)
		end

		row.Parent = root
		table.insert(self._nodes, { def = def, row = row, depth = depth, keyPath = keyPath, expandedRef = function()
			return expanded[keyPath]
		end })

		-- children added in _refresh
		return { def = def, depth = depth, keyPath = keyPath, expanded = function()
			return expanded[keyPath]
		end }
	end

	local flat: any = {}
	local function walk(items: any, depth: number, prefix: string)
		for i, def in ipairs(items) do
			local kp = prefix .. "/" .. i
			local entry = addNode(def, depth, kp)
			table.insert(flat, entry)
			if type(def.children) == "table" then
				walk(def.children, depth + 1, kp)
			end
		end
	end
	walk(props.nodes or props.items or {}, 0, "")
	self._flat = flat
	self._walk = walk

	function self._refresh(_self: any)
		-- show/hide rows based on ancestor expansion
		for _, entry in ipairs(self._nodes) do
			-- determine if any ancestor collapsed
			local visible = true
			local kp = entry.keyPath
			-- check each ancestor path
			local parts = string.split(kp, "/")
			-- parts[1] is "" from leading slash
			local acc = ""
			for pi = 1, #parts - 1 do
				acc ..= "/" .. parts[pi]
				if pi >= 1 and parts[pi] ~= "" then
					if expanded[acc] == false then
						visible = false
						break
					end
				end
			end
			entry.row.Visible = visible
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
		Util.applyBg(root, theme, props.bg or "colorNeutralBackground1")
		for _, entry in ipairs(self._nodes) do
			local label = entry.row:FindFirstChild("Label") :: TextLabel?
			if label then
				Util.applyText(label, theme, if entry.def.selected then "colorNeutralForeground1" else "colorNeutralForeground2")
				label.Font = Theme.fontForWeight(if entry.def.selected then 600 else 400)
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

function Tree.Set(self: any, key: string, value: any)
	if key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Tree.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Tree
