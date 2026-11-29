--!strict
--[[
  Fluent2 TagPicker — input that accepts tags (Tag chips) with suggestions.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Tag = require(script.Parent.Tag)

local TagPicker = {}
TagPicker.__index = TagPicker

local SIZE = {
	small = { h = 24, font = 12 },
	medium = { h = 32, font = 14 },
	large = { h = 40, font = 16 },
}

function TagPicker.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, TagPicker)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}
	self._open = false

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local disabled: boolean = props.disabled == true
	local placeholder: string = props.placeholder or "Add a tag"
	local suggestions: any = props.suggestions or {}
	local tags: { any } = {}
	if type(props.tags) == "table" then
		for _, t in ipairs(props.tags) do
			table.insert(tags, t)
		end
	end

	-- root container grows with tags (wrapping row)
	local root = Instance.new("Frame")
	root.Name = props.name or "TagPicker"
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = UDim2.fromOffset(props.width or 300, cfg.h)
	Util.corner(root, 4)
	local stroke = Util.stroke(root, { name = "Border" })
	Util.padding(root, 4, 8, 4, 8)

	local layout = Instance.new("UIListLayout")
	layout.Name = "Layout"
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = root

	-- tag instances live directly in root with LayoutOrder >= 1
	local box = Instance.new("TextBox")
	box.Name = "TextBox"
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Text = ""
	box.PlaceholderText = placeholder
	box.ClearTextOnFocus = false
	box.Font = Theme.fontForWeight(400)
	box.TextSize = cfg.font
	box.LineHeight = 20 / cfg.font
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.Size = UDim2.fromOffset(80, cfg.h - 8)
	box.LayoutOrder = 1000
	box.TextEditable = not disabled
	box.Parent = root

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	-- suggestions popup
	local overlay = Util.overlayFor(ctx, root)
	local flyout, surface = Util.surface(overlay, {
		name = "TagPickerPopup",
		radius = 4,
		bg = "colorNeutralBackground1",
		stroke = "colorNeutralStroke2",
		zindex = 60,
		theme = ctx.theme,
		shadow = "shadow16",
	})
	flyout.Visible = false
	local list = Instance.new("Frame")
	list.Name = "Suggestions"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.Size = UDim2.fromOffset(props.width or 300, 0)
	Util.vlist(list, 2, Enum.HorizontalAlignment.Left)
	Util.padding(list, 4, 0, 4, 0)
	list.Parent = surface

	self.Instance = root
	self.Root = root
	self.TextBox = box
	self.Flyout = flyout
	self._tags = tags
	self._disabled = disabled
	self._cfg = cfg

	local theme = self.Theme
	local function paint()
		local borderToken = if disabled then "colorNeutralStrokeDisabled" elseif self._state == "hover" or self._focused then "colorNeutralStroke1Hover" else "colorNeutralStroke1"
		Util.applyBg(root, theme, if disabled then "colorNeutralBackgroundDisabled" else "colorNeutralBackground1")
		Util.applyStrokeColor(stroke, theme, borderToken)
		Util.applyText(box, theme, if disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground1")
		box.PlaceholderColor3 = theme:color("colorNeutralForeground4")
		box.Font = Theme.fontForWeight(400)
		box.TextSize = cfg.font
		box.LineHeight = 20 / cfg.font
	end
	self._state = "rest"
	self._focused = false
	paint()

	local function layoutOrderFor(index: number): number
		return index -- tags occupy 1..n
	end

	local tagObjects: { any } = {}
	self._tagObjects = tagObjects

	local function rebuildTags()
		-- destroy old tag instances
		for _, t in ipairs(tagObjects) do
			t:Destroy()
		end
		table.clear(tagObjects)
		for i, tagVal in ipairs(self._tags) do
			local chip = Tag.new({
				ctx = ctx,
				text = tostring(tagVal),
				size = if cfg.h <= 24 then "extra-small" else "small",
				dismissible = not disabled,
				layoutOrder = layoutOrderFor(i),
				parent = root,
				onDismiss = function()
					self:RemoveTag(tagVal)
				end,
			})
			table.insert(tagObjects, chip)
		end
		box.LayoutOrder = 1000
		-- grow height if wrapping needed: keep fixed height for now
	end

	local function rebuildSuggestions()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("TextButton") then
				c:Destroy()
			end
		end
		local filter = string.lower(box.Text)
		local shown = 0
		for _, s in ipairs(suggestions) do
			local label = if type(s) == "table" then s.label or tostring(s.value) else tostring(s)
			local value = if type(s) == "table" then s.value else s
			if filter == "" or string.find(string.lower(label), filter, 1, true) then
				-- skip already-selected
				local already = false
				for _, t in ipairs(self._tags) do
					if t == value then
						already = true
						break
					end
				end
				if not already then
					shown += 1
					local row = Instance.new("TextButton")
					row.Name = "Suggestion"
					row.Text = ""
					row.AutoButtonColor = false
					row.BorderSizePixel = 0
					row.Size = UDim2.new(1, 0, 0, 30)
					row.LayoutOrder = shown
					Util.padding(row, 0, 8, 0, 8)
					Util.hlist(row, 8, Enum.VerticalAlignment.Center)
					local lbl = Instance.new("TextLabel")
					lbl.BackgroundTransparency = 1
					lbl.BorderSizePixel = 0
					lbl.Text = label
					lbl.Font = Theme.fontForWeight(400)
					lbl.TextSize = cfg.font
					lbl.TextXAlignment = Enum.TextXAlignment.Left
					lbl.Size = UDim2.new(1, 0, 1, 0)
					lbl.Parent = row
					Util.applyText(lbl, self.Theme, "colorNeutralForeground2")
					row.MouseEnter:Connect(function()
						Util.applyBg(row, self.Theme, "colorNeutralBackground1Hover")
					end)
					row.MouseLeave:Connect(function()
						row.BackgroundTransparency = 1
					end)
					row.MouseButton1Click:Connect(function()
						self:AddTag(value)
						box.Text = ""
						rebuildSuggestions()
						if props.onAdd then
							(props.onAdd :: any)(value)
						end
					end)
					row.Parent = list
				end
			end
		end
		flyout.Visible = shown > 0 and self._open
		if self._open and shown > 0 then
			Util.placeNear(flyout, root, overlay, { gap = 4, side = "bottom", align = "start" })
		end
	end

	local function setOpen(v: boolean)
		self._open = v
		if v then
			rebuildSuggestions()
			self._dismiss = Util.addDismiss(self._conns, overlay, flyout, function()
				setOpen(false)
			end)
		else
			flyout.Visible = false
			if self._dismiss then
				self._dismiss:Disconnect()
				self._dismiss = nil
			end
		end
		paint()
	end

	function self.AddTag(_self: any, value: any)
		for _, t in ipairs(self._tags) do
			if t == value then
				return
			end
		end
		table.insert(self._tags, value)
		rebuildTags()
	end

	function self.RemoveTag(_self: any, value: any)
		for i, t in ipairs(self._tags) do
			if t == value then
				table.remove(self._tags, i)
				break
			end
		end
		rebuildTags()
		if props.onRemove then
			(props.onRemove :: any)(value)
		end
	end

	if not disabled then
		table.insert(self._conns, root.MouseEnter:Connect(function()
			self._state = "hover"
			paint()
		end))
		table.insert(self._conns, root.MouseLeave:Connect(function()
			self._state = "rest"
			paint()
		end))
		table.insert(self._conns, box.Focused:Connect(function()
			self._focused = true
			setOpen(true)
			paint()
		end))
		table.insert(self._conns, box.FocusLost:Connect(function(enter: boolean)
			self._focused = false
			paint()
			if enter and box.Text ~= "" then
				local val = box.Text
				self:AddTag(val)
				box.Text = ""
				if props.onAdd then
					(props.onAdd :: any)(val)
				end
				setOpen(false)
			end
		end))
		table.insert(self._conns, box:GetPropertyChangedSignal("Text"):Connect(function()
			if self._open then
				rebuildSuggestions()
			end
		end))
	end

	rebuildTags()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function TagPicker.GetTags(self: any): { any }
	return table.clone(self._tags)
end

function TagPicker.Set(self: any, key: string, value: any)
	if key == "tags" then
		self._tags = value
		-- rebuild via remove/add API
		local picker = self
		for i = #self._tagObjects, 1, -1 do
			self._tagObjects[i]:Destroy()
			table.remove(self._tagObjects, i)
		end
		table.clear(self._tags)
		for _, v in ipairs(value) do
			picker:AddTag(v)
		end
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function TagPicker.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Flyout then
		self.Flyout:Destroy()
	end
	if self.Instance then
		self.Instance:Destroy()
	end
end

return TagPicker
