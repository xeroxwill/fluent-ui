--!strict
--[[
  Fluent2 Persona — avatar + name + secondary text (+ status).
  Sizes: small(24), medium(32), large(40), jumbo(64), huge(96), giant(120).
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)
local Avatar = require(script.Parent.Avatar)

local Persona = {}
Persona.__index = Persona

local AVATAR = { small = 24, medium = 32, large = 40, jumbo = 64, huge = 96, giant = 120 }

function Persona.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Persona)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local size: string = props.size or "medium"
	local avatarPx = AVATAR[size] or 32
	local name: string = props.name or props.personaName or ""
	local secondary: string = props.secondary or props.email or ""

	local root = Instance.new("Frame")
	root.Name = props.name or "Persona"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(10, avatarPx)
	Util.hlist(root, 8, Enum.VerticalAlignment.Center)

	local avatar = Avatar.new({
		ctx = ctx,
		px = avatarPx,
		size = nil,
		name = name,
		initials = props.initials,
		status = props.status,
		imageId = props.imageId,
		ring = props.ring,
		parent = root,
		layoutOrder = 0,
	})

	local texts = Instance.new("Frame")
	texts.Name = "Texts"
	texts.BackgroundTransparency = 1
	texts.BorderSizePixel = 0
	texts.AutomaticSize = Enum.AutomaticSize.Y
	texts.Size = UDim2.fromOffset(0, avatarPx)
	texts.LayoutOrder = 1
	Util.vlist(texts, 0, Enum.HorizontalAlignment.Left)
	texts.Parent = root

	local nameSize = if size == "small" or size == "medium" then 14 else if size == "large" then 16 else 20
	local nameInst = Instance.new("TextLabel")
	nameInst.Name = "Name"
	nameInst.BackgroundTransparency = 1
	nameInst.BorderSizePixel = 0
	nameInst.Text = name
	nameInst.Font = Theme.fontForWeight(400)
	nameInst.TextSize = nameSize
	nameInst.LineHeight = (nameSize + 4) / nameSize
	nameInst.TextXAlignment = Enum.TextXAlignment.Left
	nameInst.TextTruncate = Enum.TextTruncate.AtEnd
	nameInst.Size = UDim2.new(0, props.textWidth or 160, 0, nameSize + 4)
	Util.applyText(nameInst, ctx.theme, "colorNeutralForeground1")
	nameInst.Parent = texts
	self.NameLabel = nameInst

	if secondary ~= "" then
		local sec = Instance.new("TextLabel")
		sec.Name = "Secondary"
		sec.BackgroundTransparency = 1
		sec.BorderSizePixel = 0
		sec.Text = secondary
		sec.Font = Theme.fontForWeight(400)
		sec.TextSize = 12
		sec.LineHeight = 16 / 12
		sec.TextXAlignment = Enum.TextXAlignment.Left
		sec.TextTruncate = Enum.TextTruncate.AtEnd
		sec.Size = UDim2.new(0, props.textWidth or 160, 0, 16)
		Util.applyText(sec, ctx.theme, "colorNeutralForeground3")
		sec.Parent = texts
		self.SecondaryLabel = sec
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self.Avatar = avatar

	local theme = self.Theme
	local function paint()
		Util.applyText(nameInst, theme, "colorNeutralForeground1")
		if self.SecondaryLabel then
			Util.applyText(self.SecondaryLabel, theme, "colorNeutralForeground3")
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

function Persona.Set(self: any, key: string, value: any)
	if key == "name" and self.NameLabel then
		self.NameLabel.Text = value
	elseif key == "secondary" and self.SecondaryLabel then
		self.SecondaryLabel.Text = value
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "layoutOrder" or key == "zIndex" or key == "position" then
		(self.Root :: any)[key] = value
	end
end

function Persona.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Avatar then
		self.Avatar:Destroy()
	end
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Persona
