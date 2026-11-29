--!strict
--[[
  Fluent2 SearchBox — Input with search icon + clear button.
  expandable variant collapses to an icon button and expands on click.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Icons = require(script.Parent.Parent.Icons)

local SearchBox = {}
SearchBox.__index = SearchBox

local SIZE = {
	small = { h = 24, font = 12 },
	medium = { h = 32, font = 14 },
	large = { h = 40, font = 16 },
}

function SearchBox.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, SearchBox)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local disabled: boolean = props.disabled == true
	local expandable: boolean = props.expandable == true
	local expanded: boolean = not expandable
	local fullW: number = props.width or 240
	local iconW: number = cfg.h

	local root = Instance.new("Frame")
	root.Name = props.name or "SearchBox"
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Size = if expandable and not expanded then UDim2.fromOffset(iconW, cfg.h) else UDim2.fromOffset(fullW, cfg.h)
	Util.corner(root, 4)
	local stroke = Util.stroke(root, { name = "Border" })

	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Size = UDim2.fromScale(1, 1)
	Util.hlist(row, 6, Enum.VerticalAlignment.Center)
	row.Parent = root

	local searchIcon = Icons.get("search", 16, Color3.new(1, 1, 1))
	searchIcon.Name = "SearchIcon"
	searchIcon.LayoutOrder = 0
	searchIcon.Parent = row

	local box = Instance.new("TextBox")
	box.Name = "TextBox"
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Text = props.value or ""
	box.PlaceholderText = props.placeholder or "Search"
	box.ClearTextOnFocus = false
	box.Font = Theme.fontForWeight(400)
	box.TextSize = cfg.font
	box.LineHeight = 20 / cfg.font
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.TextTruncate = Enum.TextTruncate.AtEnd
	box.Size = UDim2.new(1, 0, 1, 0)
	box.LayoutOrder = 1
	box.Visible = expanded
	box.TextEditable = not disabled and expanded
	box.Parent = row

	local clearBtn = Instance.new("TextButton")
	clearBtn.Name = "Clear"
	clearBtn.Text = ""
	clearBtn.AutoButtonColor = false
	clearBtn.BackgroundTransparency = 1
	clearBtn.BorderSizePixel = 0
	clearBtn.Size = UDim2.fromOffset(16, 16)
	clearBtn.LayoutOrder = 2
	clearBtn.Visible = expanded and box.Text ~= ""
	local clearIcon = Icons.get("close", 12, Color3.new(1, 1, 1))
	clearIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	clearIcon.Position = UDim2.fromScale(0.5, 0.5)
	clearIcon.Parent = clearBtn
	clearBtn.Parent = row

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.TextBox = box
	self._disabled = disabled
	self._expanded = expanded
	self._expandable = expandable
	self._fullW = fullW
	self._iconW = iconW
	self._cfg = cfg

	local theme = self.Theme
	local function paint()
		local bgToken = if disabled then "colorNeutralBackgroundDisabled" else "colorNeutralBackground1"
		local borderToken = if disabled then "colorNeutralStrokeDisabled" elseif self._state == "hover" or self._focused then "colorNeutralStroke1Hover" else "colorNeutralStroke1"
		Util.applyBg(root, theme, bgToken)
		Util.applyStrokeColor(stroke, theme, borderToken)
		Util.applyText(box, theme, if disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground1")
		box.PlaceholderColor3 = theme:color("colorNeutralForeground4")
		Icons.setColor(searchIcon, (theme:color(if disabled then "colorNeutralForegroundDisabled" else "colorNeutralForeground3")))
		Icons.setColor(clearIcon, (theme:color("colorNeutralForeground3")))
		box.Font = Theme.fontForWeight(400)
		box.TextSize = cfg.font
		box.LineHeight = 20 / cfg.font
	end
	self._state = "rest"
	self._focused = false
	paint()

	local function setExpanded(v: boolean)
		self._expanded = v
		box.Visible = v
		box.TextEditable = v and not disabled
		clearBtn.Visible = v and box.Text ~= ""
		root.Size = if v then UDim2.fromOffset(self._fullW, cfg.h) else UDim2.fromOffset(self._iconW, cfg.h)
		if v then
			box:CaptureFocus()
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
		if expandable then
			table.insert(self._conns, searchIcon.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					setExpanded(true)
				end
			end))
		end
		table.insert(self._conns, box.Focused:Connect(function()
			self._focused = true
			paint()
		end))
		table.insert(self._conns, box.FocusLost:Connect(function()
			self._focused = false
			paint()
			if expandable and box.Text == "" then
				setExpanded(false)
			end
		end))
		table.insert(self._conns, box:GetPropertyChangedSignal("Text"):Connect(function()
			clearBtn.Visible = expanded and box.Text ~= "" or (self._expanded and box.Text ~= "")
			if props.onChange then
				(props.onChange :: any)(box.Text)
			end
			if props.onSearch then
				-- debounced search would go here; fire on change for simplicity
			end
		end))
		table.insert(self._conns, clearBtn.MouseButton1Click:Connect(function()
			box.Text = ""
			clearBtn.Visible = self._expanded
			if props.onChange then
				(props.onChange :: any)("")
			end
		end))
		table.insert(self._conns, box.FocusLost:Connect(function(enter: boolean)
			if enter and props.onSearch then
				(props.onSearch :: any)(box.Text)
			end
		end))
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function SearchBox.GetValue(self: any): string
	return self.TextBox.Text
end

function SearchBox.Set(self: any, key: string, value: any)
	if key == "value" then
		self.TextBox.Text = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function SearchBox.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return SearchBox
