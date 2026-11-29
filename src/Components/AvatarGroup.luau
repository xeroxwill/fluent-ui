--!strict
--[[
  Fluent2 AvatarGroup — overlapping avatars with overflow "+N".
  Ring/overlap like GroupAvatar.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Avatar = require(script.Parent.Avatar)

local AvatarGroup = {}
AvatarGroup.__index = AvatarGroup

local SIZES = { ["extra-small"] = 24, small = 28, medium = 32, large = 40, ["extra-large"] = 48, jumbo = 64 }
local FONT = { [24] = 12, [28] = 12, [32] = 14, [40] = 14, [48] = 16, [64] = 20 }

function AvatarGroup.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, AvatarGroup)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local size: string = props.size or "medium"
	local px = SIZES[size] or 32
	local maxVisible: number = props.max or 4
	local people: any = props.people or props.avatars or {} -- {{name=, status=, imageId=}}

	local root = Instance.new("Frame")
	root.Name = props.name or "AvatarGroup"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromOffset(10, px)
	root.AutomaticSize = Enum.AutomaticSize.X

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, -math.floor(px * 0.25)) -- overlap
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = root

	self._avatars = {} :: { any }
	self._people = people
	self._max = maxVisible
	self._px = px
	self._sizeName = size

	local function rebuild()
		for _, a in ipairs(self._avatars) do
			a:Destroy()
		end
		table.clear(self._avatars)
		for i, person in ipairs(people) do
			if i <= maxVisible then
				local av = Avatar.new({
					ctx = ctx,
					size = size,
					name = person.name,
					initials = person.initials,
					status = person.status,
					imageId = person.imageId,
					ring = true,
					layoutOrder = i,
					parent = root,
				})
				table.insert(self._avatars, av)
			end
		end
		if #people > maxVisible then
			-- overflow badge
			local over = Instance.new("Frame")
			over.Name = "Overflow"
			over.BorderSizePixel = 0
			over.Size = UDim2.fromOffset(px, px)
			over.LayoutOrder = maxVisible + 1
			over.ZIndex = 2
			Util.corner(over, 9999)
			Util.applyBg(over, ctx.theme, "colorNeutralBackground1")
			local ringStroke = Util.stroke(over, { name = "Ring", thickness = 2 })
			Util.applyStrokeColor(ringStroke, ctx.theme, "colorNeutralStroke2")
			local lbl = Instance.new("TextLabel")
			lbl.BackgroundTransparency = 1
			lbl.BorderSizePixel = 0
			lbl.Text = "+" .. tostring(#people - maxVisible)
			lbl.Font = Theme.fontForWeight(400)
			lbl.TextSize = FONT[px] or 14
			lbl.TextXAlignment = Enum.TextXAlignment.Center
			lbl.Size = UDim2.fromScale(1, 1)
			Util.applyText(lbl, ctx.theme, "colorNeutralForeground1")
			lbl.Parent = over
			over.Parent = root
			self._overflow = over
		end
		-- size root height
		root.Size = UDim2.fromOffset(10, px)
	end

	rebuild()
	self._rebuild = rebuild

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root

	return self
end

function AvatarGroup.Set(self: any, key: string, value: any)
	if key == "people" or key == "max" then
		if key == "people" then
			self._people = value
		else
			self._max = value
		end
		local rebuildFn = (self :: any)._rebuild
		if rebuildFn then
			rebuildFn(self)
		end
	elseif key == "visible" then
		self.Root.Visible = value
	end
end

function AvatarGroup.Destroy(self: any)
	Util.disconnectAll(self._conns)
	for _, a in ipairs(self._avatars) do
		a:Destroy()
	end
	if self.Instance then
		self.Instance:Destroy()
	end
end

return AvatarGroup
